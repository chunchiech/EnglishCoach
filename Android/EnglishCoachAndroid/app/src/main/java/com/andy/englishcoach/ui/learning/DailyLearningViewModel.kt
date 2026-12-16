package com.andy.englishcoach.ui.learning

import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewModelScope
import com.andy.englishcoach.ad.DailyRewardQuotaManager
import com.andy.englishcoach.ad.DailyRewardType
import com.andy.englishcoach.billing.DefaultBillingRepository
import com.andy.englishcoach.billing.PremiumEntitlementProvider
import com.andy.englishcoach.data.model.DailyLearningUiState
import com.andy.englishcoach.data.model.ToeicTarget
import com.andy.englishcoach.data.model.VocabularyAutoPlayState
import com.andy.englishcoach.data.model.VocabularyPlaybackPhase
import com.andy.englishcoach.data.preference.SettingsPreferences
import com.andy.englishcoach.data.repository.DailyLearningRepository
import com.andy.englishcoach.speaking.ContextualSpeakingUiState
import com.andy.englishcoach.speaking.SpeakingPracticePhase
import com.andy.englishcoach.speaking.SpeakingTextComparisonEngine
import com.andy.englishcoach.speaking.WordExampleContextUiState
import com.andy.englishcoach.translation.engine.TranslationService
import com.andy.englishcoach.translation.model.TranslationDirection
import com.andy.englishcoach.translation.speech.SpeechRecognitionService
import com.andy.englishcoach.util.TtsManager
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.util.Locale
import java.util.concurrent.atomic.AtomicLong

/**
 * ViewModel for the Daily Learning screen.
 * Coordinates word loading, card flips, navigation, learned state marking, and TTS pronunciation.
 */
class DailyLearningViewModel(
    private val repository: DailyLearningRepository,
    private val ttsManager: TtsManager? = null,
    private val settingsPreferences: SettingsPreferences? = null,
    private val entitlementProvider: PremiumEntitlementProvider = DefaultBillingRepository(),
    private val preferences: com.andy.englishcoach.data.preference.DailyLearningPreferences? = null,
    private val ioDispatcher: CoroutineDispatcher = Dispatchers.IO,
    private val quotaManagerProvider: (() -> DailyRewardQuotaManager)? = null,
    private val speechService: SpeechRecognitionService? = null,
    private val translationService: TranslationService? = null
) : ViewModel() {

    private val _uiState = MutableStateFlow(DailyLearningUiState())
    val uiState: StateFlow<DailyLearningUiState> = _uiState.asStateFlow()

    private val _speakingState = MutableStateFlow(ContextualSpeakingUiState())
    val speakingState: StateFlow<ContextualSpeakingUiState> = _speakingState.asStateFlow()

    private val _wordExampleState = MutableStateFlow(WordExampleContextUiState())
    val wordExampleState: StateFlow<WordExampleContextUiState> = _wordExampleState.asStateFlow()

    val currentlySpeakingText: StateFlow<String?> =
        ttsManager?.currentlySpeakingText ?: MutableStateFlow(null)

    private val wordExampleTranslateToken = AtomicLong(0L)

    private val speakingSessionToken = AtomicLong(0L)
    @Volatile
    private var activeListeningToken: Long = 0L
    @Volatile
    private var pendingStopGraceToken: Long = 0L
    private var stopGraceJob: kotlinx.coroutines.Job? = null
    private var recordingDropRecoveryJob: kotlinx.coroutines.Job? = null

    private var lastAutoSpokenWordIndex: Int = -1
    @Volatile
    private var isScreenActive: Boolean = false
    private var hasAutoSpokenExampleForCurrentCard: Boolean = false
    private var inMemoryWordGrants: Int = 0

    val rewardedWordGrantsCount: Int
        get() = preferences?.getDailyRewardedComboGrants(repository.getTodayDateString()) ?: inMemoryWordGrants

    fun canClaimRewardedWords(): Boolean {
        if (entitlementProvider.isPremium) return false
        val qm = quotaManagerProvider?.invoke()
        if (qm != null && !qm.canClaimDailyReward(isPremium = entitlementProvider.isPremium)) {
            return false
        }
        return rewardedWordGrantsCount < 1
    }

    fun grantRewardedWords(sessionId: String? = null): Boolean {
        if (!canClaimRewardedWords()) return false
        val qm = quotaManagerProvider?.invoke()
        if (qm != null) {
            return qm.claimDailyReward(
                type = DailyRewardType.COMBO,
                sessionId = sessionId,
                isPremium = entitlementProvider.isPremium
            ) {
                applyRewardedWordsGrant()
                true
            }
        }
        applyRewardedWordsGrant()
        return true
    }

    private fun applyRewardedWordsGrant() {
        val today = repository.getTodayDateString()
        if (preferences != null) {
            preferences.recordRewardedComboGrant(today)
        } else {
            inMemoryWordGrants++
        }
        _uiState.update {
            it.copy(
                canClaimRewardedCombo = false,
                hasClaimedRewardedCombo = true,
                showComboUnlockedPrompt = true
            )
        }
        loadTodayWords()
    }

    fun refreshAfterComboGrant() {
        _uiState.update {
            it.copy(
                canClaimRewardedCombo = false,
                hasClaimedRewardedCombo = true,
                showComboUnlockedPrompt = true
            )
        }
        loadTodayWords()
    }

    fun dismissComboUnlockedPrompt() {
        _uiState.update { it.copy(showComboUnlockedPrompt = false) }
    }

    fun grantRewardedCombo(sessionId: String? = null): Boolean = grantRewardedWords(sessionId)

    init {
        observeSpeechService()
        // Do NOT load words here. loadTodayWords() is only called when user explicitly
        // taps "開始今日練習" from Dashboard (see MainActivity.onStartLearning).
        // This prevents auto-speak on app launch, Home, Onboarding, or Daily Reminder screens.
    }

    private fun observeSpeechService() {
        val service = speechService ?: return
        viewModelScope.launch {
            service.transcript.collect { partial ->
                val state = _speakingState.value
                if (state.isRecording && activeListeningToken == speakingSessionToken.get()) {
                    _speakingState.update { it.copy(partialTranscript = partial) }
                }
            }
        }
        viewModelScope.launch {
            service.soundLevel.collect { level ->
                if (_speakingState.value.isRecording && activeListeningToken == speakingSessionToken.get()) {
                    _speakingState.update { it.copy(soundLevel = level) }
                }
            }
        }
        viewModelScope.launch {
            service.finalResult.collect { finalTranscript ->
                val state = _speakingState.value
                val currentToken = speakingSessionToken.get()
                val matchesActive = activeListeningToken != 0L && activeListeningToken == currentToken
                val matchesGrace = pendingStopGraceToken != 0L && pendingStopGraceToken == currentToken
                if ((matchesActive || matchesGrace) && finalTranscript.isNotBlank()) {
                    pendingStopGraceToken = 0L
                    stopGraceJob?.cancel()
                    recordingDropRecoveryJob?.cancel()
                    applyRecognizedResult(finalTranscript, state.targetSentence)
                }
            }
        }
        viewModelScope.launch {
            service.isRecording.collect { recording ->
                if (!recording && _speakingState.value.phase == SpeakingPracticePhase.LISTENING && activeListeningToken != 0L) {
                    val tokenAtDrop = activeListeningToken
                    recordingDropRecoveryJob?.cancel()
                    recordingDropRecoveryJob = viewModelScope.launch {
                        kotlinx.coroutines.delay(800L)
                        if (_speakingState.value.phase == SpeakingPracticePhase.LISTENING && activeListeningToken == tokenAtDrop) {
                            activeListeningToken = 0L
                            _speakingState.update {
                                it.copy(
                                    phase = SpeakingPracticePhase.IDLE,
                                    partialTranscript = "",
                                    soundLevel = 0f
                                )
                            }
                        }
                    }
                }
            }
        }
        viewModelScope.launch {
            service.error.collect { errorMsg ->
                if (errorMsg != null && activeListeningToken != 0L && activeListeningToken == speakingSessionToken.get()) {
                    activeListeningToken = 0L
                    pendingStopGraceToken = 0L
                    stopGraceJob?.cancel()
                    recordingDropRecoveryJob?.cancel()
                    _speakingState.update {
                        it.copy(
                            phase = SpeakingPracticePhase.ERROR,
                            soundLevel = 0f,
                            errorMessage = errorMsg
                        )
                    }
                }
            }
        }
    }

    // MARK: - M10 Vocabulary TTS playback engine (callback driven, single-utterance guard)

    /**
     * Monotonic playback generation. Every new utterance or stop bumps it, and every TTS callback
     * compares its captured token against the current one, so stale onDone/onStop callbacks from a
     * previous card can never advance the sequence or start overlapping audio.
     * Only read/written on the main thread.
     */
    private var playbackToken: Long = 0L
    private var pausedPhase: VocabularyPlaybackPhase = VocabularyPlaybackPhase.IDLE

    private fun postToMain(block: () -> Unit) {
        viewModelScope.launch(Dispatchers.Main.immediate) { block() }
    }

    /** Stops any utterance owned by this screen and invalidates pending callbacks. */
    private fun stopPlaybackInternal() {
        playbackToken++
        ttsManager?.stop()
        _uiState.update { it.copy(speakingText = null, playbackPhase = VocabularyPlaybackPhase.IDLE) }
    }

    /**
     * Speaks exactly one utterance at a per-utterance [rate]. [onFinished] runs only when the TTS
     * engine reports onDone for THIS utterance (never on stop/flush, never via fixed delays).
     */
    private fun beginUtterance(
        text: String,
        rate: Float,
        phase: VocabularyPlaybackPhase,
        onFinished: (() -> Unit)? = null
    ) {
        val tts = ttsManager ?: return
        val trimmed = text.trim()
        if (trimmed.isBlank()) {
            onFinished?.invoke()
            return
        }
        // Mutual exclusion: microphone must never be open while TTS plays.
        cancelSpeakingIfListening()
        playbackToken++
        val token = playbackToken
        tts.stop()
        _uiState.update { it.copy(speakingText = trimmed, playbackPhase = phase) }
        tts.speakAutoDaily(
            text = trimmed,
            locale = Locale.US,
            speechRate = rate,
            pitch = TtsManager.DEFAULT_PITCH,
            onStart = null,
            onDone = {
                postToMain {
                    if (token == playbackToken) {
                        _uiState.update { it.copy(speakingText = null) }
                        onFinished?.invoke()
                    }
                }
            },
            onError = { message ->
                postToMain {
                    if (token == playbackToken) {
                        _uiState.update { it.copy(speakingText = null) }
                        if (_uiState.value.autoPlayState == VocabularyAutoPlayState.PLAYING) {
                            pausedPhase = phase
                            _uiState.update {
                                it.copy(
                                    autoPlayState = VocabularyAutoPlayState.PAUSED,
                                    autoPlayMessage = "語音播放失敗，請點擊繼續重試" + (message?.let { m -> "（$m）" } ?: "")
                                )
                            }
                        }
                    }
                }
            },
            onStop = {
                postToMain {
                    if (token == playbackToken) {
                        _uiState.update { it.copy(speakingText = null) }
                    }
                }
            }
        )
    }

    private fun speakWordOnce(word: com.andy.englishcoach.data.model.Word) {
        beginUtterance(word.word, TtsManager.VOCABULARY_WORD_SPEECH_RATE, VocabularyPlaybackPhase.WORD)
    }

    private fun speakExampleOnce(text: String) {
        beginUtterance(text, TtsManager.VOCABULARY_EXAMPLE_SPEECH_RATE, VocabularyPlaybackPhase.EXAMPLE)
    }

    fun onScreenEntered() {
        isScreenActive = true
        val state = _uiState.value
        if (!state.isLoading && !state.isCompleted && state.words.isNotEmpty()) {
            val word = state.words.getOrNull(state.currentIndex) ?: return
            checkAndAutoSpeakWord(state.currentIndex, word)
        }
    }

    fun onScreenExited() {
        isScreenActive = false
        stopPlaybackInternal()
        _uiState.update { it.copy(autoPlayState = VocabularyAutoPlayState.OFF) }
    }

    private fun checkAndAutoSpeakWord(index: Int, word: com.andy.englishcoach.data.model.Word) {
        if (!isScreenActive) return
        if (_uiState.value.autoPlayState == VocabularyAutoPlayState.PLAYING) {
            lastAutoSpokenWordIndex = index
            hasAutoSpokenExampleForCurrentCard = false
            playAutoSequenceFromWord()
            return
        }
        if (settingsPreferences?.isAutoSpeakEnabled() == false) return
        if (index != lastAutoSpokenWordIndex) {
            lastAutoSpokenWordIndex = index
            hasAutoSpokenExampleForCurrentCard = false
            speakWordOnce(word)
        }
    }

    private fun checkAndAutoSpeakExample(word: com.andy.englishcoach.data.model.Word) {
        if (settingsPreferences?.isAutoSpeakEnabled() == false) return
        if (!hasAutoSpokenExampleForCurrentCard) {
            hasAutoSpokenExampleForCurrentCard = true
            val example = word.example.trim()
            if (example.isNotBlank()) {
                speakExampleOnce(example)
            }
        }
    }

    // MARK: - Continuous auto-play chain: word -> (flip) example -> next card

    private fun playAutoSequenceFromWord() {
        val word = _uiState.value.currentWord ?: return
        _uiState.update { it.copy(isCardFlipped = false, autoPlayReachedEnd = false, autoPlayMessage = null) }
        beginUtterance(word.word, TtsManager.VOCABULARY_WORD_SPEECH_RATE, VocabularyPlaybackPhase.WORD) {
            onAutoWordFinished()
        }
    }

    private fun playAutoSequenceExample() {
        val word = _uiState.value.currentWord ?: return
        val example = word.example.trim()
        if (example.isBlank()) {
            onAutoExampleFinished()
            return
        }
        hasAutoSpokenExampleForCurrentCard = true
        _uiState.update { it.copy(isCardFlipped = true) }
        beginUtterance(example, TtsManager.VOCABULARY_EXAMPLE_SPEECH_RATE, VocabularyPlaybackPhase.EXAMPLE) {
            onAutoExampleFinished()
        }
    }

    private fun onAutoWordFinished() {
        if (_uiState.value.autoPlayState != VocabularyAutoPlayState.PLAYING) return
        playAutoSequenceExample()
    }

    private fun onAutoExampleFinished() {
        val state = _uiState.value
        if (state.autoPlayState != VocabularyAutoPlayState.PLAYING) return
        if (state.isLastCard) {
            // Never auto-complete the session: the learner confirms with 「完成」 (iOS flow parity).
            pausedPhase = VocabularyPlaybackPhase.IDLE
            _uiState.update {
                it.copy(
                    autoPlayState = VocabularyAutoPlayState.PAUSED,
                    playbackPhase = VocabularyPlaybackPhase.IDLE,
                    autoPlayReachedEnd = true,
                    autoPlayMessage = "已播放完今日最後一張單字卡，點擊「完成」開始測驗"
                )
            }
            return
        }
        onNextCard()
    }

    /** Turns continuous auto-play on (starts from the current card's word) or off (stops audio). */
    fun setAutoPlayEnabled(enabled: Boolean) {
        if (enabled) {
            if (_uiState.value.currentWord == null) return
            closeSpeakingPracticeIfOpenSilently()
            _uiState.update { it.copy(autoPlayState = VocabularyAutoPlayState.PLAYING) }
            playAutoSequenceFromWord()
        } else {
            pausedPhase = VocabularyPlaybackPhase.IDLE
            stopPlaybackInternal()
            _uiState.update {
                it.copy(
                    autoPlayState = VocabularyAutoPlayState.OFF,
                    autoPlayReachedEnd = false,
                    autoPlayMessage = null
                )
            }
        }
    }

    fun toggleAutoPlay() {
        setAutoPlayEnabled(_uiState.value.autoPlayState == VocabularyAutoPlayState.OFF)
    }

    fun pauseAutoPlay() {
        val state = _uiState.value
        if (state.autoPlayState != VocabularyAutoPlayState.PLAYING) return
        pausedPhase = state.playbackPhase
        stopPlaybackInternal()
        _uiState.update { it.copy(autoPlayState = VocabularyAutoPlayState.PAUSED) }
    }

    fun resumeAutoPlay() {
        val state = _uiState.value
        if (state.autoPlayState != VocabularyAutoPlayState.PAUSED || state.currentWord == null) return
        closeSpeakingPracticeIfOpenSilently()
        _uiState.update {
            it.copy(autoPlayState = VocabularyAutoPlayState.PLAYING, autoPlayMessage = null, autoPlayReachedEnd = false)
        }
        if (state.autoPlayReachedEnd) {
            playAutoSequenceFromWord()
        } else if (pausedPhase == VocabularyPlaybackPhase.EXAMPLE && state.isCardFlipped) {
            playAutoSequenceExample()
        } else {
            playAutoSequenceFromWord()
        }
        pausedPhase = VocabularyPlaybackPhase.IDLE
    }

    /** Play/Pause primary control. */
    fun toggleAutoPlayPause() {
        when (_uiState.value.autoPlayState) {
            VocabularyAutoPlayState.OFF -> setAutoPlayEnabled(true)
            VocabularyAutoPlayState.PLAYING -> pauseAutoPlay()
            VocabularyAutoPlayState.PAUSED -> resumeAutoPlay()
        }
    }

    /** Replays the current card from its word; continues the chain if auto-play is running. */
    fun replayCurrentCard() {
        val word = _uiState.value.currentWord ?: return
        if (_uiState.value.autoPlayState == VocabularyAutoPlayState.PLAYING) {
            playAutoSequenceFromWord()
        } else {
            speakWordOnce(word)
        }
    }

    /** A manual action interrupts the continuous chain so audio never overlaps. */
    private fun pauseAutoPlayForManualAction() {
        val state = _uiState.value
        if (state.autoPlayState == VocabularyAutoPlayState.PLAYING) {
            pausedPhase = state.playbackPhase
            _uiState.update { it.copy(autoPlayState = VocabularyAutoPlayState.PAUSED) }
        }
    }

    private fun closeSpeakingPracticeIfOpenSilently() {
        if (_speakingState.value.isPracticeOpen) {
            cancelSpeakingIfListening()
            _speakingState.update {
                it.copy(isPracticeOpen = false, phase = SpeakingPracticePhase.IDLE, partialTranscript = "", soundLevel = 0f)
            }
        }
    }

    fun stopPlayback() {
        pauseAutoPlayForManualAction()
        stopPlaybackInternal()
    }

    fun loadTodayWords(target: ToeicTarget? = null) {
        cancelSpeakingIfListening()
        _speakingState.value = ContextualSpeakingUiState()
        _uiState.update { it.copy(isLoading = true, errorMessage = null) }
        viewModelScope.launch {
            val selectedTarget = target ?: repository.getUserTargetLevel()
            val isPremium = entitlementProvider.isPremium
            val policy = com.andy.englishcoach.billing.DailyTargetPolicy.forIsPremium(isPremium)
            val effectiveLimit = if (settingsPreferences == null && !isPremium) {
                5 + (rewardedWordGrantsCount * 5)
            } else {
                val currentTarget = policy.coerceTarget(settingsPreferences?.getDailyTarget() ?: 10)
                if (currentTarget == com.andy.englishcoach.billing.DailyTargetPolicy.UNLIMITED_TARGET) {
                    DailyLearningRepository.UNLIMITED_BATCH_SIZE
                } else {
                    currentTarget + (rewardedWordGrantsCount * 5)
                }
            }

            val isTierActuallyDone = withContext(ioDispatcher) {
                repository.isTierCompleted(selectedTarget)
            }

            var allTodayWords = withContext(ioDispatcher) {
                repository.getTodayWords(selectedTarget, limit = effectiveLimit)
            }

            if (allTodayWords.isEmpty() && !isTierActuallyDone) {
                withContext(ioDispatcher) {
                    repository.clearDailyCache(selectedTarget.rawLevel)
                    allTodayWords = repository.getTodayWords(selectedTarget, limit = effectiveLimit)
                }
            }

            val today = repository.getTodayDateString()
            val practiceDate = preferences?.getDailyPracticeDate()
            val todayCompleted = if (practiceDate == today) (preferences?.getDailyPracticeCount() ?: 0) else 0

            val isAlreadyCompletedToday = repository.isTodayLearningCompleted()
            val hasClaimed = rewardedWordGrantsCount > 0
            val isExtraWordsDone = preferences?.isExtraWordsCompleted(today) ?: false

            val (sessionWords, isExtra) = if (isAlreadyCompletedToday && hasClaimed) {
                if (isExtraWordsDone) {
                    Pair(emptyList<com.andy.englishcoach.data.model.Word>(), false)
                } else {
                    Pair(allTodayWords.takeLast(5), true)
                }
            } else if (todayCompleted > 0 && todayCompleted < allTodayWords.size) {
                Pair(allTodayWords.drop(todayCompleted), false)
            } else if (todayCompleted >= allTodayWords.size && allTodayWords.isNotEmpty()) {
                if (isAlreadyCompletedToday) Pair(emptyList<com.andy.englishcoach.data.model.Word>(), false) else Pair(allTodayWords, false)
            } else {
                Pair(allTodayWords, false)
            }

            val isTierCompleted = isTierActuallyDone
            val isCompleted = sessionWords.isEmpty() && (isAlreadyCompletedToday || isExtraWordsDone)
            val errorMessage = if (sessionWords.isEmpty() && !isTierCompleted && !isCompleted) {
                "今日單字載入失敗，請點擊重試"
            } else {
                null
            }

            _uiState.update {
                it.copy(
                    target = selectedTarget,
                    words = sessionWords,
                    currentIndex = 0,
                    isCardFlipped = false,
                    isLoading = false,
                    isCompleted = isCompleted,
                    isTierCompleted = isTierCompleted,
                    isPremium = isPremium,
                    canClaimRewardedCombo = canClaimRewardedWords(),
                    hasClaimedRewardedCombo = hasClaimed && !isExtraWordsDone,
                    isExtraSession = isExtra,
                    errorMessage = errorMessage
                )
            }

            // Only auto-speak if screen is already active (user is on this screen).
            // This runs on main thread because viewModelScope.launch uses Main dispatcher by default.
            if (sessionWords.isNotEmpty() && isScreenActive) {
                checkAndAutoSpeakWord(0, sessionWords[0])
            } else if (_uiState.value.autoPlayState != VocabularyAutoPlayState.OFF) {
                stopPlaybackInternal()
                _uiState.update { it.copy(autoPlayState = VocabularyAutoPlayState.OFF) }
            }
        }
    }

    fun retryLoad() {
        loadTodayWords()
    }

    fun onCardClicked() {
        pauseAutoPlayForManualAction()
        val willBeFlipped = !_uiState.value.isCardFlipped
        _uiState.update { it.copy(isCardFlipped = willBeFlipped) }
        if (willBeFlipped) {
            _uiState.value.currentWord?.let { checkAndAutoSpeakExample(it) }
        } else {
            // Stop ongoing example TTS when flipping card back to front (iOS parity)
            stopPlaybackInternal()
        }
    }

    fun onFlipToMeaning() {
        pauseAutoPlayForManualAction()
        val word = _uiState.value.currentWord
        _uiState.update { it.copy(isCardFlipped = true) }
        word?.let { checkAndAutoSpeakExample(it) }
    }

    fun onNextCard(onCompleteSession: (() -> Unit)? = null) {
        cancelSpeakingIfListening()
        stopPlaybackInternal()
        val state = _uiState.value
        val currentWord = state.currentWord ?: return
        val todayForWords = repository.getTodayDateString()
        preferences?.recordCompletedWordCard(todayForWords, state.currentIndex + 1)

        // Mark current word as learned in background
        viewModelScope.launch(ioDispatcher) {
            repository.markWordAsLearned(currentWord.word)
        }

        if (state.currentIndex < state.words.size - 1) {
            val nextIndex = state.currentIndex + 1
            hasAutoSpokenExampleForCurrentCard = false
            val nextWord = state.words[nextIndex]
            _uiState.update {
                it.copy(
                    currentIndex = nextIndex,
                    isCardFlipped = false
                )
            }
            resetSpeakingForWord(nextWord, keepOpen = _speakingState.value.isPracticeOpen)
            if (!_speakingState.value.isPracticeOpen) {
                checkAndAutoSpeakWord(nextIndex, nextWord)
            }
        } else {
            // Completed all cards for today or extra session:
            // await completion persistence before updating UI & invoking callback so Quiz never races
            _speakingState.value = ContextualSpeakingUiState()
            pausedPhase = VocabularyPlaybackPhase.IDLE
            _uiState.update {
                it.copy(autoPlayState = VocabularyAutoPlayState.OFF, autoPlayReachedEnd = false, autoPlayMessage = null)
            }
            val today = repository.getTodayDateString()
            viewModelScope.launch {
                if (state.isExtraSession) {
                    preferences?.setExtraWordsCompleted(today, true)
                } else {
                    withContext(ioDispatcher) {
                        repository.markTodayLearningCompleted()
                    }
                }
                _uiState.update {
                    it.copy(
                        isCompleted = true,
                        isCardFlipped = false,
                        canClaimRewardedCombo = canClaimRewardedWords(),
                        hasClaimedRewardedCombo = (rewardedWordGrantsCount > 0) && !state.isExtraSession && !(preferences?.isExtraWordsCompleted(today) ?: false)
                    )
                }
                onCompleteSession?.invoke()
            }
        }
    }

    fun onPreviousCard() {
        cancelSpeakingIfListening()
        stopPlaybackInternal()
        val state = _uiState.value
        if (state.currentIndex > 0) {
            val prevIndex = state.currentIndex - 1
            hasAutoSpokenExampleForCurrentCard = false
            val prevWord = state.words[prevIndex]
            _uiState.update {
                it.copy(
                    currentIndex = prevIndex,
                    isCardFlipped = false
                )
            }
            lastAutoSpokenWordIndex = -1
            resetSpeakingForWord(prevWord, keepOpen = _speakingState.value.isPracticeOpen)
            if (!_speakingState.value.isPracticeOpen) {
                checkAndAutoSpeakWord(prevIndex, prevWord)
            }
        }
    }

    fun speakCurrentWord() {
        // Mutual exclusion: always stop microphone recording before playing TTS
        cancelSpeakingIfListening()
        _uiState.value.currentWord?.let {
            pauseAutoPlayForManualAction()
            ttsManager?.speakManually(it.word)
        }
    }

    fun speakSentence(text: String) {
        // Mutual exclusion: always stop microphone recording before playing TTS
        cancelSpeakingIfListening()
        pauseAutoPlayForManualAction()
        ttsManager?.speakManuallyExample(text)
    }

    // MARK: - Contextual Speaking Practice (Stage M3)

    private fun resolveTargetSentence(word: com.andy.englishcoach.data.model.Word?): String {
        if (word == null) return ""
        return word.example.trim().ifBlank { word.word.trim() }
    }

    private fun resetSpeakingForWord(word: com.andy.englishcoach.data.model.Word?, keepOpen: Boolean) {
        speakingSessionToken.incrementAndGet()
        wordExampleTranslateToken.incrementAndGet()
        activeListeningToken = 0L
        val available = speechService?.isRecognitionAvailable() ?: false
        _speakingState.value = ContextualSpeakingUiState(
            isPracticeOpen = keepOpen,
            phase = SpeakingPracticePhase.IDLE,
            targetSentence = resolveTargetSentence(word),
            isSpeechRecognizerAvailable = available
        )
        _wordExampleState.value = WordExampleContextUiState()
    }

    // MARK: - Word Example & Contextual Translation Sheet (M15 iOS Parity)

    fun openWordExampleSheet() {
        cancelSpeakingIfListening()
        pauseAutoPlayForManualAction()
        stopPlaybackInternal()
        val word = _uiState.value.currentWord ?: return
        wordExampleTranslateToken.incrementAndGet()
        _wordExampleState.value = WordExampleContextUiState(isOpen = true)
        loadWordProgressReadOnly(word.word)
    }

    fun closeWordExampleSheet() {
        wordExampleTranslateToken.incrementAndGet()
        cancelSpeakingIfListening()
        stopPlaybackInternal()
        _wordExampleState.update { it.copy(isOpen = false, isTranslating = false) }
    }

    fun toggleWordExampleDirection() {
        wordExampleTranslateToken.incrementAndGet()
        stopPlaybackInternal()
        _wordExampleState.update {
            val nextDir = if (it.direction == TranslationDirection.ENGLISH_TO_CHINESE) {
                TranslationDirection.CHINESE_TO_ENGLISH
            } else {
                TranslationDirection.ENGLISH_TO_CHINESE
            }
            it.copy(
                direction = nextDir,
                isTranslating = false,
                translatedResult = "",
                translationError = null
            )
        }
    }

    fun toggleSpeakWordExampleSentence() {
        val word = _uiState.value.currentWord ?: return
        val direction = _wordExampleState.value.direction
        val sentence = if (direction == TranslationDirection.ENGLISH_TO_CHINESE) {
            resolveTargetSentence(word)
        } else {
            word.exampleTranslation.trim().ifBlank { word.translation.trim() }
        }
        if (sentence.isBlank()) return

        cancelSpeakingIfListening()
        pauseAutoPlayForManualAction()
        if (ttsManager?.currentlySpeakingText?.value == sentence) {
            ttsManager.stop()
        } else {
            val locale = if (direction == TranslationDirection.ENGLISH_TO_CHINESE) {
                Locale.US
            } else {
                Locale.TAIWAN
            }
            ttsManager?.speakManuallyExample(sentence, locale)
        }
    }

    fun openSpeakingFromWordExample() {
        cancelSpeakingIfListening()
        pauseAutoPlayForManualAction()
        stopPlaybackInternal()
        val word = _uiState.value.currentWord ?: return
        val direction = _wordExampleState.value.direction
        val targetSentence = if (direction == TranslationDirection.ENGLISH_TO_CHINESE) {
            resolveTargetSentence(word)
        } else {
            word.exampleTranslation.trim().ifBlank { word.translation.trim() }
        }
        val available = speechService?.isRecognitionAvailable() ?: false
        val sm2 = _wordExampleState.value
        _speakingState.value = ContextualSpeakingUiState(
            isPracticeOpen = true,
            phase = SpeakingPracticePhase.IDLE,
            direction = direction,
            targetSentence = targetSentence,
            isSpeechRecognizerAvailable = available,
            sm2EasinessFactor = sm2.sm2EasinessFactor,
            sm2IntervalDays = sm2.sm2IntervalDays,
            sm2RepetitionCount = sm2.sm2RepetitionCount,
            sm2NextReviewDate = sm2.sm2NextReviewDate
        )
    }

    fun translateExampleSentence() {
        val word = _uiState.value.currentWord ?: return
        val currentState = _wordExampleState.value
        if (currentState.isTranslating) return

        val direction = currentState.direction
        val sourceText = if (direction == TranslationDirection.ENGLISH_TO_CHINESE) {
            resolveTargetSentence(word)
        } else {
            word.exampleTranslation.trim().ifBlank { word.translation.trim() }
        }
        if (sourceText.isBlank()) {
            _wordExampleState.update {
                it.copy(translationError = "目前沒有可翻譯的例句內容。")
            }
            return
        }

        val service = translationService
        if (service == null) {
            _wordExampleState.update {
                it.copy(
                    isTranslating = false,
                    translationError = "翻譯服務尚未初始化，請稍後再試。"
                )
            }
            return
        }

        val token = wordExampleTranslateToken.incrementAndGet()
        _wordExampleState.update {
            it.copy(
                isTranslating = true,
                translationError = null
            )
        }

        viewModelScope.launch {
            val requestId = "word_example_$token"
            val result = withContext(ioDispatcher) {
                service.translate(
                    text = sourceText,
                    direction = direction,
                    requestId = requestId
                )
            }
            if (wordExampleTranslateToken.get() != token) return@launch
            result.fold(
                onSuccess = { translationResult ->
                    _wordExampleState.update {
                        it.copy(
                            isTranslating = false,
                            translatedResult = translationResult.text,
                            translationError = null
                        )
                    }
                },
                onFailure = { throwable ->
                    _wordExampleState.update {
                        it.copy(
                            isTranslating = false,
                            translationError = throwable.localizedMessage?.takeIf { msg -> msg.isNotBlank() }
                                ?: "翻譯失敗，請檢查網路連線或離線語言模型後重試。"
                        )
                    }
                }
            )
        }
    }

    fun toggleWordExampleReviewDetails() {
        val word = _uiState.value.currentWord
        val nextShow = !_wordExampleState.value.showReviewDetails
        _wordExampleState.update { it.copy(showReviewDetails = nextShow) }
        if (nextShow && word != null) {
            loadWordProgressReadOnly(word.word)
        }
    }

    private fun loadWordProgressReadOnly(wordText: String) {
        viewModelScope.launch {
            val progress = withContext(ioDispatcher) {
                runCatching { repository.getWordProgress(wordText) }.getOrNull()
            }
            _wordExampleState.update {
                if (progress != null) {
                    it.copy(
                        sm2EasinessFactor = progress.easinessFactor,
                        sm2IntervalDays = progress.intervalDays,
                        sm2RepetitionCount = progress.repetitionCount,
                        sm2NextReviewDate = progress.nextReviewDate ?: "",
                        hasSm2Record = true
                    )
                } else {
                    it.copy(
                        sm2EasinessFactor = 2.5,
                        sm2IntervalDays = 0,
                        sm2RepetitionCount = 0,
                        sm2NextReviewDate = "",
                        hasSm2Record = false
                    )
                }
            }
        }
    }

    fun openSpeakingPractice() {
        cancelSpeakingIfListening()
        pauseAutoPlayForManualAction()
        stopPlaybackInternal()
        val word = _uiState.value.currentWord ?: return
        val available = speechService?.isRecognitionAvailable() ?: false
        _speakingState.value = ContextualSpeakingUiState(
            isPracticeOpen = true,
            phase = SpeakingPracticePhase.IDLE,
            targetSentence = resolveTargetSentence(word),
            isSpeechRecognizerAvailable = available
        )
    }

    fun closeSpeakingPractice() {
        cancelSpeakingIfListening()
        stopPlaybackInternal()
        _speakingState.update {
            it.copy(
                isPracticeOpen = false,
                phase = SpeakingPracticePhase.IDLE,
                partialTranscript = "",
                soundLevel = 0f
            )
        }
    }

    fun toggleSpeakingDirection() {
        cancelSpeakingIfListening()
        val word = _uiState.value.currentWord ?: return
        val nextDir = if (_speakingState.value.direction == com.andy.englishcoach.translation.model.TranslationDirection.ENGLISH_TO_CHINESE) {
            com.andy.englishcoach.translation.model.TranslationDirection.CHINESE_TO_ENGLISH
        } else {
            com.andy.englishcoach.translation.model.TranslationDirection.ENGLISH_TO_CHINESE
        }
        val nextTarget = if (nextDir == com.andy.englishcoach.translation.model.TranslationDirection.ENGLISH_TO_CHINESE) {
            resolveTargetSentence(word)
        } else {
            word.exampleTranslation.trim().ifBlank { word.translation.trim() }
        }
        _speakingState.update {
            it.copy(
                direction = nextDir,
                phase = SpeakingPracticePhase.IDLE,
                targetSentence = nextTarget,
                partialTranscript = "",
                recognizedTranscript = "",
                comparisonResult = null,
                errorMessage = null
            )
        }
    }

    fun toggleSpeakingTranslation() {
        _speakingState.update { it.copy(showTranslationReveal = !it.showTranslationReveal) }
    }

    fun toggleSpeakingSm2Details() {
        _speakingState.update { it.copy(showSm2Details = !it.showSm2Details) }
    }

    fun onMicrophonePermissionDenied() {
        cancelSpeakingIfListening()
        _speakingState.update {
            it.copy(
                phase = SpeakingPracticePhase.PERMISSION_DENIED,
                isPermissionDenied = true,
                soundLevel = 0f,
                errorMessage = "尚未取得麥克風權限。請允許「錄音」權限或至系統設定開啟後，再進行英文口說練習。"
            )
        }
    }

    fun onMicrophonePermissionGranted() {
        _speakingState.update {
            it.copy(
                isPermissionDenied = false,
                errorMessage = null
            )
        }
        startSpeakingRecording()
    }

    /**
     * Starts English (en-US) speech recognition for the current contextual sentence.
     * - Guards against duplicate start requests while already listening.
     * - Verifies SpeechRecognizer availability before recording (never fakes success).
     * - Stops shared TTS immediately to prevent audio feedback interference.
     */
    fun startSpeakingRecording() {
        val currentSpeaking = _speakingState.value
        if (currentSpeaking.isRecording) return

        val word = _uiState.value.currentWord ?: return
        val target = currentSpeaking.targetSentence.ifBlank { resolveTargetSentence(word) }
        val service = speechService
        if (service == null || !service.isRecognitionAvailable()) {
            _speakingState.update {
                it.copy(
                    isPracticeOpen = true,
                    targetSentence = target,
                    phase = SpeakingPracticePhase.ERROR,
                    isSpeechRecognizerAvailable = false,
                    soundLevel = 0f,
                    errorMessage = "目前裝置無法使用系統語音辨識服務，請確認已啟用 Google 語音服務後再試。"
                )
            }
            return
        }

        // Mutual exclusion: stop TTS playback before opening microphone
        pauseAutoPlayForManualAction()
        stopPlaybackInternal()

        val token = speakingSessionToken.incrementAndGet()
        activeListeningToken = token
        _speakingState.update {
            it.copy(
                isPracticeOpen = true,
                targetSentence = target,
                phase = SpeakingPracticePhase.LISTENING,
                partialTranscript = "",
                recognizedTranscript = "",
                comparisonResult = null,
                soundLevel = 0f,
                errorMessage = null,
                isPermissionDenied = false,
                isSpeechRecognizerAvailable = true
            )
        }
        val listenLocale = if (currentSpeaking.direction == com.andy.englishcoach.translation.model.TranslationDirection.ENGLISH_TO_CHINESE) {
            Locale.US
        } else {
            Locale.TAIWAN
        }
        service.startListening(listenLocale)
    }

    fun stopSpeakingRecording() {
        val state = _speakingState.value
        if (!state.isRecording) return

        val snapshot = speechService?.stopListening().orEmpty().trim()
        val bestSoFar = snapshot.ifBlank { state.partialTranscript.trim() }
        if (bestSoFar.isNotBlank()) {
            pendingStopGraceToken = 0L
            stopGraceJob?.cancel()
            recordingDropRecoveryJob?.cancel()
            applyRecognizedResult(bestSoFar, state.targetSentence)
        } else {
            // Transition immediately to IDLE with friendly prompt, while keeping a short
            // 1.2s grace token so a slightly delayed onResults() from Android SpeechRecognizer
            // is still evaluated instead of being dropped.
            val graceToken = activeListeningToken
            activeListeningToken = 0L
            pendingStopGraceToken = graceToken
            recordingDropRecoveryJob?.cancel()
            stopGraceJob?.cancel()
            stopGraceJob = viewModelScope.launch {
                kotlinx.coroutines.delay(1200L)
                if (pendingStopGraceToken == graceToken) {
                    pendingStopGraceToken = 0L
                }
            }
            _speakingState.update {
                it.copy(
                    phase = SpeakingPracticePhase.IDLE,
                    partialTranscript = "",
                    soundLevel = 0f,
                    errorMessage = "尚未偵測到語音內容，請點擊麥克風重新朗讀例句。"
                )
            }
        }
    }

    fun retrySpeakingPractice() {
        cancelSpeakingIfListening()
        val target = _speakingState.value.targetSentence.ifBlank {
            resolveTargetSentence(_uiState.value.currentWord)
        }
        val available = speechService?.isRecognitionAvailable() ?: false
        _speakingState.update {
            it.copy(
                targetSentence = target,
                phase = SpeakingPracticePhase.IDLE,
                partialTranscript = "",
                recognizedTranscript = "",
                comparisonResult = null,
                soundLevel = 0f,
                errorMessage = null,
                isPermissionDenied = false,
                isSpeechRecognizerAvailable = available
            )
        }
    }

    private fun applyRecognizedResult(rawTranscript: String, targetSentence: String) {
        activeListeningToken = 0L
        val trimmed = rawTranscript.trim()
        val comparison = SpeakingTextComparisonEngine.compare(
            targetText = targetSentence,
            recognizedText = trimmed
        )
        _speakingState.update {
            it.copy(
                phase = SpeakingPracticePhase.EVALUATED,
                partialTranscript = "",
                recognizedTranscript = trimmed,
                comparisonResult = comparison,
                soundLevel = 0f,
                errorMessage = null
            )
        }
    }

    private fun cancelSpeakingIfListening() {
        val wasListening = _speakingState.value.isRecording || activeListeningToken != 0L
        speakingSessionToken.incrementAndGet()
        activeListeningToken = 0L
        pendingStopGraceToken = 0L
        stopGraceJob?.cancel()
        recordingDropRecoveryJob?.cancel()
        if (wasListening) {
            speechService?.cancelListening()
            _speakingState.update {
                if (it.phase == SpeakingPracticePhase.LISTENING) {
                    it.copy(
                        phase = SpeakingPracticePhase.IDLE,
                        partialTranscript = "",
                        soundLevel = 0f
                    )
                } else {
                    it.copy(soundLevel = 0f)
                }
            }
        }
    }

    /**
     * Called when DailyLearningScreen leaves composition or app enters background.
     * Releases SpeechRecognizer and stops TTS without shutting down shared TtsManager.
     */
    fun onScreenDisposed() {
        speakingSessionToken.incrementAndGet()
        activeListeningToken = 0L
        pauseAutoPlayForManualAction()
        playbackToken++
        ttsManager?.revokeDailyLearning()
        ttsManager?.stop()
        _uiState.update { it.copy(speakingText = null, playbackPhase = VocabularyPlaybackPhase.IDLE) }
        speechService?.cancelListening()
        speechService?.destroy()
        _speakingState.update {
            it.copy(
                phase = if (it.phase == SpeakingPracticePhase.LISTENING) SpeakingPracticePhase.IDLE else it.phase,
                partialTranscript = "",
                soundLevel = 0f
            )
        }
    }

    fun onBackgrounded() {
        onScreenDisposed()
    }

    fun onForegrounded() {
        // Only restores the authorization flag; does NOT auto-speak or alter current progress
        ttsManager?.authorizeDailyLearning()
    }

    override fun onCleared() {
        super.onCleared()
        // Never shut down shared TtsManager; only stop playback and destroy dedicated SpeechRecognizer
        onScreenDisposed()
    }

    class Factory(
        private val repository: DailyLearningRepository,
        private val ttsManager: TtsManager? = null,
        private val settingsPreferences: SettingsPreferences? = null,
        private val entitlementProvider: PremiumEntitlementProvider = DefaultBillingRepository(),
        private val preferences: com.andy.englishcoach.data.preference.DailyLearningPreferences? = null,
        private val speechService: SpeechRecognitionService? = null,
        private val translationService: TranslationService? = null
    ) : ViewModelProvider.Factory {
        @Suppress("UNCHECKED_CAST")
        override fun <T : ViewModel> create(modelClass: Class<T>): T {
            return DailyLearningViewModel(
                repository = repository,
                ttsManager = ttsManager,
                settingsPreferences = settingsPreferences,
                entitlementProvider = entitlementProvider,
                preferences = preferences,
                speechService = speechService,
                translationService = translationService
            ) as T
        }
    }
}