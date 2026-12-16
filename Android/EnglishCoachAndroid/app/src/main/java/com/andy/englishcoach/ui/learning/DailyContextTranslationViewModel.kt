package com.andy.englishcoach.ui.learning

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.andy.englishcoach.data.database.dao.VocabularyDao
import com.andy.englishcoach.data.database.dao.WordProgressDao
import com.andy.englishcoach.data.model.Word
import com.andy.englishcoach.speaking.WordExampleContextUiState
import com.andy.englishcoach.translation.DailyContextTranslationPreferences
import com.andy.englishcoach.translation.engine.TranslationService
import com.andy.englishcoach.translation.model.TranslationAvailabilityResult
import com.andy.englishcoach.translation.model.TranslationDirection
import com.andy.englishcoach.translation.speech.SpeechRecognitionService
import com.andy.englishcoach.translation.usage.TranslationPrivacyManager
import com.andy.englishcoach.util.TtsManager
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.UUID
import java.util.concurrent.atomic.AtomicLong

/**
 * ViewModel for the standalone "單字例句・情境翻譯" daily screen (M20 iOS parity).
 *
 * Guarantees:
 * - Draws/reuses exactly ONE word + example sentence per Asia/Taipei calendar day.
 * - Reads SM-2 progress strictly READ-ONLY (never mutates WordProgressEntity).
 */
class DailyContextTranslationViewModel(
    private val vocabularyDao: VocabularyDao,
    private val wordProgressDao: WordProgressDao,
    private val preferences: DailyContextTranslationPreferences,
    private val ttsManager: TtsManager? = null,
    private val translationService: TranslationService? = null,
    private val speechService: SpeechRecognitionService? = null,
    private val privacyManager: TranslationPrivacyManager? = null
) : ViewModel() {

    private val _dailyWord = MutableStateFlow<Word?>(null)
    val dailyWord: StateFlow<Word?> = _dailyWord.asStateFlow()

    private val _uiState = MutableStateFlow(WordExampleContextUiState(isOpen = true, showReviewDetails = true))
    val uiState: StateFlow<WordExampleContextUiState> = _uiState.asStateFlow()

    private val _isLoading = MutableStateFlow(false)
    val isLoading: StateFlow<Boolean> = _isLoading.asStateFlow()

    private val _showPrivacyConsentDialog = MutableStateFlow(false)
    val showPrivacyConsentDialog: StateFlow<Boolean> = _showPrivacyConsentDialog.asStateFlow()

    val currentlySpeakingText: StateFlow<String?> =
        ttsManager?.currentlySpeakingText ?: MutableStateFlow(null).asStateFlow()

    private val translateToken = AtomicLong(0L)
    private var translationJob: Job? = null
    private var pendingStartAfterConsent = false

    companion object {
        const val MAX_TRANSLATE_RETRIES = 2
    }

    init {
        observeSpeechService()
    }

    private fun observeSpeechService() {
        val service = speechService ?: return
        viewModelScope.launch {
            service.isRecording.collect { recording ->
                _uiState.update { state ->
                    val resolvedSpoken = if (!recording && state.isRecording && state.liveTranscript.isNotBlank() && state.spokenText.isBlank()) {
                        state.liveTranscript
                    } else {
                        state.spokenText
                    }
                    state.copy(
                        isRecording = recording,
                        spokenText = resolvedSpoken
                    )
                }
            }
        }
        viewModelScope.launch {
            service.transcript.collect { text ->
                _uiState.update { it.copy(liveTranscript = text) }
            }
        }
        viewModelScope.launch {
            service.finalResult.collect { text ->
                val trimmed = text.trim()
                if (trimmed.isNotBlank()) {
                    _uiState.update {
                        it.copy(
                            isRecording = false,
                            spokenText = trimmed,
                            liveTranscript = "",
                            speakingError = null
                        )
                    }
                } else {
                    _uiState.update {
                        it.copy(
                            isRecording = false,
                            liveTranscript = "",
                            speakingError = "未偵測到清晰語音，請再試一次。"
                        )
                    }
                }
            }
        }
        viewModelScope.launch {
            service.soundLevel.collect { level ->
                _uiState.update { it.copy(soundLevel = level) }
            }
        }
        viewModelScope.launch {
            service.error.collect { err ->
                if (!err.isNullOrBlank()) {
                    _uiState.update {
                        it.copy(
                            isRecording = false,
                            speakingError = err
                        )
                    }
                }
            }
        }
    }

    fun loadDailyWord() {
        viewModelScope.launch {
            _isLoading.value = true
            try {
                val allWords = withContext(Dispatchers.IO) {
                    vocabularyDao.getAllWords().map { it.toWord() }
                }
                val selected = preferences.selectOrReuseDailyWord(allWords)
                val previousWord = _dailyWord.value?.word

                if (selected != null) {
                    val progress = withContext(Dispatchers.IO) {
                        wordProgressDao.getProgress(selected.word)
                    }
                    val dateStr = progress?.nextReviewDate?.takeIf { it.isNotBlank() } ?: "尚未排程"
                    val wordChanged = previousWord != selected.word
                    _dailyWord.value = selected
                    _uiState.update { current ->
                        val base = if (wordChanged) {
                            WordExampleContextUiState(isOpen = true, showReviewDetails = true)
                        } else {
                            current.copy(isOpen = true, showReviewDetails = true)
                        }
                        base.copy(
                            sm2EasinessFactor = progress?.easinessFactor ?: 2.5,
                            sm2IntervalDays = progress?.intervalDays ?: 0,
                            sm2RepetitionCount = progress?.repetitionCount ?: 0,
                            sm2NextReviewDate = dateStr,
                            hasSm2Record = progress != null
                        )
                    }
                } else {
                    _dailyWord.value = null
                }
            } finally {
                _isLoading.value = false
            }
        }
    }

    fun speakWord() {
        val word = _dailyWord.value ?: return
        if (word.word.isBlank()) return
        ttsManager?.speakManually(word.word, Locale.US)
    }

    fun toggleSpeakExample() {
        val word = _dailyWord.value ?: return
        val direction = _uiState.value.direction
        val sentence = if (direction == TranslationDirection.ENGLISH_TO_CHINESE) {
            word.example.trim().ifBlank { word.word.trim() }
        } else {
            word.exampleTranslation.trim().ifBlank { word.translation.trim() }
        }
        if (sentence.isBlank()) return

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

    fun toggleDirection() {
        translateToken.incrementAndGet()
        ttsManager?.stop()
        speechService?.cancelListening()
        _uiState.update {
            val nextDir = if (it.direction == TranslationDirection.ENGLISH_TO_CHINESE) {
                TranslationDirection.CHINESE_TO_ENGLISH
            } else {
                TranslationDirection.ENGLISH_TO_CHINESE
            }
            it.copy(
                direction = nextDir,
                isTranslating = false,
                translatedResult = "",
                translationError = null,
                isRecording = false,
                liveTranscript = "",
                spokenText = "",
                speakingError = null
            )
        }
    }

    fun translateSentence() {
        val word = _dailyWord.value ?: return
        val currentState = _uiState.value
        if (currentState.isTranslating) return

        val direction = currentState.direction
        val sourceText = if (direction == TranslationDirection.ENGLISH_TO_CHINESE) {
            word.example.trim().ifBlank { word.word.trim() }
        } else {
            word.exampleTranslation.trim().ifBlank { word.translation.trim() }
        }
        if (sourceText.isBlank()) return

        val service = translationService
        if (service == null) {
            _uiState.update {
                it.copy(
                    isTranslating = false,
                    translationStatusMessage = null,
                    translationError = "翻譯服務目前無法使用"
                )
            }
            return
        }

        val currentRetries = currentState.translationRetryCount
        if (currentState.translationError != null && currentRetries >= MAX_TRANSLATE_RETRIES) {
            _uiState.update {
                it.copy(
                    isTranslating = false,
                    translationStatusMessage = null,
                    translationError = "已達重試上限（$MAX_TRANSLATE_RETRIES 次），請檢查網路連線後再試。"
                )
            }
            return
        }

        translationJob?.cancel()
        val token = translateToken.incrementAndGet()
        val nextRetryCount = if (currentState.translationError != null) currentRetries + 1 else 0
        _uiState.update {
            it.copy(
                isTranslating = true,
                translationStatusMessage = "正在檢查離線翻譯模型...",
                translationError = null,
                translationRetryCount = nextRetryCount
            )
        }

        translationJob = viewModelScope.launch {
            try {
                when (val availability = service.checkAvailability(direction)) {
                    is TranslationAvailabilityResult.Installed -> {
                        if (translateToken.get() != token) return@launch
                        _uiState.update { it.copy(translationStatusMessage = "正在翻譯中...") }
                    }
                    is TranslationAvailabilityResult.ModelNotDownloaded,
                    is TranslationAvailabilityResult.Downloading -> {
                        if (translateToken.get() != token) return@launch
                        _uiState.update { it.copy(translationStatusMessage = "正在下載離線翻譯模型...") }
                        val downloadRes = service.downloadModelIfNeeded(direction)
                        if (downloadRes.isFailure) {
                            if (translateToken.get() != token) return@launch
                            _uiState.update {
                                it.copy(
                                    isTranslating = false,
                                    translationStatusMessage = null,
                                    translationError = downloadRes.exceptionOrNull()?.message
                                        ?: "無法下載離線翻譯模型，請確認網路連線後手動重試。"
                                )
                            }
                            return@launch
                        }
                        if (translateToken.get() != token) return@launch
                        _uiState.update { it.copy(translationStatusMessage = "正在翻譯中...") }
                    }
                    is TranslationAvailabilityResult.NetworkError,
                    is TranslationAvailabilityResult.UnsupportedLanguage,
                    is TranslationAvailabilityResult.Error -> {
                        if (translateToken.get() != token) return@launch
                        _uiState.update {
                            it.copy(
                                isTranslating = false,
                                translationStatusMessage = null,
                                translationError = availability.userFriendlyMessage
                            )
                        }
                        return@launch
                    }
                }

                val result = service.translate(
                    text = sourceText,
                    direction = direction,
                    requestId = UUID.randomUUID().toString()
                )
                if (translateToken.get() != token) return@launch

                result.fold(
                    onSuccess = { translated ->
                        _uiState.update {
                            it.copy(
                                isTranslating = false,
                                translationStatusMessage = null,
                                translatedResult = translated.text,
                                translationError = null,
                                translationRetryCount = 0
                            )
                        }
                    },
                    onFailure = { error ->
                        _uiState.update {
                            it.copy(
                                isTranslating = false,
                                translationStatusMessage = null,
                                translationError = error.message ?: "翻譯失敗，請稍後再試。"
                            )
                        }
                    }
                )
            } catch (e: CancellationException) {
                if (translateToken.get() == token) {
                    _uiState.update {
                        it.copy(
                            isTranslating = false,
                            translationStatusMessage = null
                        )
                    }
                }
                throw e
            } catch (e: Exception) {
                if (translateToken.get() != token) return@launch
                _uiState.update {
                    it.copy(
                        isTranslating = false,
                        translationStatusMessage = null,
                        translationError = e.message ?: "翻譯失敗，請稍後再試。"
                    )
                }
            }
        }
    }

    fun cancelTranslation() {
        translateToken.incrementAndGet()
        translationJob?.cancel()
        translationJob = null
        translationService?.cancel()
        _uiState.update {
            it.copy(
                isTranslating = false,
                translationStatusMessage = null,
                translationError = "已取消翻譯"
            )
        }
    }

    fun resetTranslationRetries() {
        _uiState.update { it.copy(translationRetryCount = 0, translationError = null) }
    }

    fun handleSpeakingPracticeTap(
        hasMicPermission: Boolean,
        onRequestMicPermission: () -> Unit
    ) {
        val service = speechService
        if (service == null) {
            _uiState.update { it.copy(speakingError = "語音辨識服務目前無法使用") }
            return
        }

        if (_uiState.value.isRecording || service.isRecording.value) {
            val stopped = service.stopListening()
            val recognized = stopped.trim().ifBlank { _uiState.value.liveTranscript.trim() }
            if (recognized.isNotBlank()) {
                _uiState.update {
                    it.copy(
                        isRecording = false,
                        spokenText = recognized,
                        liveTranscript = "",
                        speakingError = null
                    )
                }
            } else {
                _uiState.update {
                    it.copy(
                        isRecording = false,
                        liveTranscript = "",
                        speakingError = "未偵測到清晰語音，請再試一次。"
                    )
                }
            }
            return
        }

        if (privacyManager != null && !privacyManager.isConsentGranted) {
            pendingStartAfterConsent = true
            _showPrivacyConsentDialog.value = true
            return
        }

        if (!hasMicPermission) {
            pendingStartAfterConsent = true
            onRequestMicPermission()
            return
        }

        startListeningInternal()
    }

    fun onPrivacyConsentGranted(
        hasMicPermission: Boolean,
        onRequestMicPermission: () -> Unit
    ) {
        privacyManager?.grantConsent()
        _showPrivacyConsentDialog.value = false
        if (pendingStartAfterConsent) {
            pendingStartAfterConsent = false
            if (!hasMicPermission) {
                onRequestMicPermission()
            } else {
                startListeningInternal()
            }
        }
    }

    fun onPrivacyConsentDeclined() {
        pendingStartAfterConsent = false
        _showPrivacyConsentDialog.value = false
        _uiState.update {
            it.copy(speakingError = "您已取消或未同意語音隱私說明，無法啟動口說練習。")
        }
    }

    fun onMicPermissionResult(granted: Boolean) {
        if (granted) {
            startListeningInternal()
        } else {
            _uiState.update {
                it.copy(speakingError = "需要麥克風權限才能進行口說練習，請至系統設定開啟。")
            }
        }
    }

    private fun startListeningInternal() {
        val service = speechService ?: return
        if (!service.isRecognitionAvailable()) {
            _uiState.update {
                it.copy(speakingError = "此裝置目前不支援語音辨識服務。")
            }
            return
        }
        ttsManager?.stop()
        _uiState.update {
            it.copy(
                isRecording = true,
                liveTranscript = "",
                speakingError = null
            )
        }
        val locale = if (_uiState.value.direction == TranslationDirection.ENGLISH_TO_CHINESE) {
            Locale.US
        } else {
            Locale.TAIWAN
        }
        service.startListening(locale)
    }

    fun clearSpeakingError() {
        _uiState.update { it.copy(speakingError = null) }
    }

    fun onScreenDisposed() {
        translateToken.incrementAndGet()
        translationJob?.cancel()
        translationJob = null
        translationService?.cancel()
        ttsManager?.stop()
        speechService?.cancelListening()
        _uiState.update {
            it.copy(
                isRecording = false,
                isTranslating = false,
                translationStatusMessage = null
            )
        }
    }

    override fun onCleared() {
        super.onCleared()
        onScreenDisposed()
    }
}
