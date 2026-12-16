package com.andy.englishcoach.ui.translation

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.andy.englishcoach.billing.PremiumEntitlementProvider
import com.andy.englishcoach.translation.engine.TranslationService
import com.andy.englishcoach.translation.model.TranslationDirection
import com.andy.englishcoach.translation.speech.SpeechRecognitionService
import com.andy.englishcoach.translation.usage.VoiceTranslationUsageManager
import com.andy.englishcoach.util.TtsManager
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import java.util.UUID

/**
 * ViewModel managing bidirectional voice translation state, speech recognition,
 * translation engine execution, race condition isolation, and quota enforcement.
 */
class VoiceTranslationViewModel(
    val speechService: SpeechRecognitionService,
    val translationService: TranslationService,
    val ttsManager: TtsManager,
    val usageManager: VoiceTranslationUsageManager,
    private val entitlementProvider: PremiumEntitlementProvider? = null
) : ViewModel() {

    private val _isPremium = MutableStateFlow(entitlementProvider?.isPremium ?: usageManager.isPremiumUser)
    val isPremium: StateFlow<Boolean> = _isPremium.asStateFlow()

    private val _direction = MutableStateFlow(TranslationDirection.ENGLISH_TO_CHINESE)
    val direction: StateFlow<TranslationDirection> = _direction.asStateFlow()

    private val _recognizedText = MutableStateFlow("")
    val recognizedText: StateFlow<String> = _recognizedText.asStateFlow()

    private val _translatedText = MutableStateFlow("")
    val translatedText: StateFlow<String> = _translatedText.asStateFlow()

    private val _isTranslating = MutableStateFlow(false)
    val isTranslating: StateFlow<Boolean> = _isTranslating.asStateFlow()

    private val _isSpeaking = MutableStateFlow(false)
    val isSpeaking: StateFlow<Boolean> = _isSpeaking.asStateFlow()

    private val _isMockResult = MutableStateFlow(false)
    val isMockResult: StateFlow<Boolean> = _isMockResult.asStateFlow()

    private val _errorMessage = MutableStateFlow<String?>(null)
    val errorMessage: StateFlow<String?> = _errorMessage.asStateFlow()

    private val _statusMessage = MutableStateFlow<String?>(null)
    val statusMessage: StateFlow<String?> = _statusMessage.asStateFlow()

    private val _showPaywall = MutableStateFlow(false)
    val showPaywall: StateFlow<Boolean> = _showPaywall.asStateFlow()

    private val _showQuotaFinishedDialog = MutableStateFlow(false)
    val showQuotaFinishedDialog: StateFlow<Boolean> = _showQuotaFinishedDialog.asStateFlow()

    private val _isAdLoading = MutableStateFlow(false)
    val isAdLoading: StateFlow<Boolean> = _isAdLoading.asStateFlow()

    private val _showRewardedUnlockSuccess = MutableStateFlow(false)
    val showRewardedUnlockSuccess: StateFlow<Boolean> = _showRewardedUnlockSuccess.asStateFlow()

    fun setAdLoading(loading: Boolean) {
        _isAdLoading.value = loading
    }

    fun showRewardedSuccessPrompt() {
        _showRewardedUnlockSuccess.value = true
        _showQuotaFinishedDialog.value = false
    }

    fun dismissRewardedSuccessPrompt() {
        _showRewardedUnlockSuccess.value = false
    }

    fun dismissQuotaFinishedDialog() {
        _showQuotaFinishedDialog.value = false
    }

    fun openPaywallFromQuota() {
        _showQuotaFinishedDialog.value = false
        _showPaywall.value = true
    }

    private val _permissionDenied = MutableStateFlow(false)
    val permissionDenied: StateFlow<Boolean> = _permissionDenied.asStateFlow()

    private val _currentRequestId = MutableStateFlow(UUID.randomUUID().toString())
    val currentRequestId: StateFlow<String> = _currentRequestId.asStateFlow()

    val isRecording: StateFlow<Boolean> = speechService.isRecording
    val soundLevel: StateFlow<Float> = speechService.soundLevel

    private var translationJob: Job? = null
    private var transcriptObserverJob: Job? = null
    private var recordingSessionCounter: Long = 0L
    private var activeRecordingSessionId: Long = 0L
    private var manualStopConsumedSessionId: Long = -1L
    private var currentlySpeakingText: String? = null

    init {
        // Observe speech recognition transcript (real-time display)
        transcriptObserverJob = viewModelScope.launch {
            speechService.transcript.collect { text ->
                if (text.isNotBlank()) {
                    _recognizedText.value = text
                }
            }
        }

        // Observe speech recognition completion -> automatically trigger translation!
        viewModelScope.launch {
            speechService.finalResult.collect { finalTranscript ->
                // P0-8 fix: ignore late duplicate onResults() if manual stop already translated this session
                if (activeRecordingSessionId != 0L && manualStopConsumedSessionId == activeRecordingSessionId) {
                    return@collect
                }
                val trimmed = finalTranscript.trim()
                if (trimmed.isNotBlank()) {
                    _recognizedText.value = trimmed
                    translate(trimmed)
                }
            }
        }

        viewModelScope.launch {
            speechService.error.collect { err ->
                if (err != null) {
                    _errorMessage.value = err
                }
            }
        }

        if (entitlementProvider != null) {
            viewModelScope.launch {
                entitlementProvider.entitlement.collect { ent ->
                    _isPremium.value = ent.isPremium
                    if (ent.isPremium) {
                        _showPaywall.value = false
                    }
                }
            }
        }
    }

    /**
     * Toggles translation direction (EN -> ZH or ZH -> EN).
     * Cancels any in-flight translation or recording, isolates previous request IDs,
     * and swaps texts if both are already present.
     */
    fun toggleDirection() {
        cancelActiveOperations()
        _currentRequestId.value = UUID.randomUUID().toString()

        val oldSource = _recognizedText.value.trim()
        val oldTarget = _translatedText.value.trim()

        if (oldSource.isNotBlank() && oldTarget.isNotBlank()) {
            _recognizedText.value = oldTarget
            _translatedText.value = oldSource
        } else {
            _recognizedText.value = ""
            _translatedText.value = ""
        }

        _direction.value = _direction.value.toggle()
        _errorMessage.value = null
        _statusMessage.value = null
    }

    val canTranslate: Boolean
        get() = (entitlementProvider?.isPremium ?: usageManager.isPremiumUser) || usageManager.canTranslate

    /**
     * Verifies whether the user is allowed to enter and view Instant Voice Translation.
     * Aligned with iOS: users can always view the screen and quota, actions block gracefully.
     */
    fun checkEntryAccess(): Boolean {
        return true
    }

    /**
     * Starts listening via microphone for speech input.
     * Blocks and prompts quota dialog if user has reached daily free limit.
     */
    fun startRecording() {
        if (!canTranslate) {
            _showQuotaFinishedDialog.value = true
            return
        }

        cancelActiveOperations()
        recordingSessionCounter += 1L
        activeRecordingSessionId = recordingSessionCounter
        manualStopConsumedSessionId = -1L
        _currentRequestId.value = UUID.randomUUID().toString()
        _errorMessage.value = null
        _statusMessage.value = null
        _recognizedText.value = ""
        _translatedText.value = ""

        speechService.startListening(_direction.value.sourceLocale)
    }

    /**
     * Stops listening and automatically triggers translation if input text is non-empty.
     * Prevents double-translation and double-quota deduction when late onResults() arrives.
     */
    fun stopRecordingAndTranslate() {
        if (!canTranslate) {
            _showQuotaFinishedDialog.value = true
            return
        }

        // Pre-mark session consumed BEFORE calling stopListening() so a synchronous or
        // asynchronous onResults() emitted by stopListening() never triggers a 2nd translate().
        val sessionIdAtStop = activeRecordingSessionId
        if (sessionIdAtStop != 0L) {
            manualStopConsumedSessionId = sessionIdAtStop
        }

        val captured = speechService.stopListening().trim()
        val textToTranslate = captured.ifBlank { _recognizedText.value.trim() }

        if (textToTranslate.isBlank()) {
            // Allow late onResults() to deliver text if nothing was captured yet
            if (manualStopConsumedSessionId == sessionIdAtStop) {
                manualStopConsumedSessionId = -1L
            }
            _statusMessage.value = "未偵測到有效語音，請靠近麥克風重試。"
            return
        }

        _recognizedText.value = textToTranslate
        translate(textToTranslate)
    }

    /**
     * Translates the specified text.
     * Prompts quota dialog if Free user daily quota is exceeded.
     */
    fun translate(text: String = _recognizedText.value) {
        val trimmed = text.trim()
        if (trimmed.isBlank()) {
            _statusMessage.value = "請先輸入或口說欲翻譯之文字。"
            return
        }

        _recognizedText.value = trimmed

        if (!canTranslate) {
            _showQuotaFinishedDialog.value = true
            return
        }

        val requestId = UUID.randomUUID().toString()
        _currentRequestId.value = requestId

        translationJob?.cancel()
        _isTranslating.value = true
        _errorMessage.value = null
        _statusMessage.value = "正在進行即時翻譯中…"

        translationJob = viewModelScope.launch {
            val availability = translationService.checkAvailability(_direction.value)
            if (availability is com.andy.englishcoach.translation.model.TranslationAvailabilityResult.ModelNotDownloaded) {
                _statusMessage.value = "正在下載語言模型（建議使用 Wi-Fi）…"
                val downloadResult = translationService.downloadModelIfNeeded(_direction.value)
                if (downloadResult.isFailure) {
                    _isTranslating.value = false
                    _statusMessage.value = null
                    _errorMessage.value = "語言模型下載失敗，請檢查網路連線後重試。"
                    return@launch
                }
            }

            _statusMessage.value = "正在進行即時翻譯中…"
            val result = translationService.translate(trimmed, _direction.value, requestId)

            // Guard against stale results if user switched direction or cancelled
            if (_currentRequestId.value != requestId) {
                return@launch
            }

            _isTranslating.value = false
            _statusMessage.value = null

            result.fold(
                onSuccess = { translationResult ->
                    if (translationResult.text.isNotBlank()) {
                        _translatedText.value = translationResult.text
                        _isMockResult.value = translationResult.isMock
                        // Deduct quota if legitimate non-mock translation
                        usageManager.recordSuccessfulTranslation(requestId, translationResult.isMock)
                    } else {
                        _errorMessage.value = "翻譯結果為空白，未扣除額度。"
                    }
                },
                onFailure = { error ->
                    _errorMessage.value = "翻譯失敗：${error.localizedMessage ?: "網路或模型錯誤"}"
                }
            )
        }
    }

    /**
     * Retries translation of the currently recognized text without re-recording.
     */
    fun retryTranslation() {
        if (!canTranslate) {
            _showQuotaFinishedDialog.value = true
            return
        }
        val text = _recognizedText.value.trim()
        if (text.isNotBlank()) {
            _errorMessage.value = null
            _translatedText.value = ""
            translate(text)
        }
    }

    /**
     * Speaks the recognized original text using TTS in the source locale (iOS parity).
     * Strictly mutually exclusive with SpeechRecognizer.
     */
    fun speakOriginal() {
        val text = _recognizedText.value.trim()
        if (text.isBlank()) return
        speakTextWithToggle(text = text, locale = _direction.value.sourceLocale)
    }

    /**
     * Speaks the translated text using TTS in the target locale.
     * Strictly mutually exclusive with SpeechRecognizer and supports play/stop toggle.
     */
    fun speakTranslation() {
        val text = _translatedText.value.trim()
        if (text.isBlank()) return
        speakTextWithToggle(text = text, locale = _direction.value.targetLocale)
    }

    private fun speakTextWithToggle(text: String, locale: java.util.Locale) {
        // Mutual exclusion: always cancel active speech recognition before TTS playback
        speechService.cancelListening()

        if (_isSpeaking.value && currentlySpeakingText == text) {
            ttsManager.stop()
            _isSpeaking.value = false
            currentlySpeakingText = null
            return
        }

        ttsManager.stop()
        _isSpeaking.value = false
        currentlySpeakingText = null

        if (!ttsManager.isLanguageSupported(locale)) {
            val langName = if (locale == java.util.Locale.TAIWAN || locale == java.util.Locale.TRADITIONAL_CHINESE) "繁體中文" else "英文"
            _errorMessage.value = "裝置尚未支援 $langName 語音朗讀，請至系統「文字轉語音」設定中安裝語音套件。"
            return
        }

        currentlySpeakingText = text
        _isSpeaking.value = true
        val utteranceId = ttsManager.speakManuallyWithCallbacks(
            text = text,
            locale = locale,
            onStart = {
                _isSpeaking.value = true
            },
            onDone = {
                if (currentlySpeakingText == text) {
                    _isSpeaking.value = false
                    currentlySpeakingText = null
                }
            },
            onError = {
                if (currentlySpeakingText == text) {
                    _isSpeaking.value = false
                    currentlySpeakingText = null
                }
            }
        )
        if (utteranceId == null) {
            // Fallback for test doubles that override speak() only
            ttsManager.speakManually(text, locale)
            _isSpeaking.value = false
            currentlySpeakingText = null
        }
    }

    /**
     * Speaks an onboarding tutorial sample sentence in English.
     */
    fun speakSampleSentence(sentence: String = "Could I have a glass of water?") {
        speechService.cancelListening()
        ttsManager.stop()
        _isSpeaking.value = false
        currentlySpeakingText = null
        ttsManager.speakManually(sentence, java.util.Locale.US)
    }

    /**
     * Called when the translation screen is disposed/navigated away from.
     * Stops any in-flight recording, TTS playback, and active translation jobs.
     */
    fun onScreenDisposed() {
        cancelActiveOperations()
    }

    /**
     * Clears recognized and translated texts.
     */
    fun clearAll() {
        cancelActiveOperations()
        _recognizedText.value = ""
        _translatedText.value = ""
        _errorMessage.value = null
        _statusMessage.value = null
    }

    fun dismissPaywall() {
        _showPaywall.value = false
    }

    fun setPermissionDenied(denied: Boolean) {
        _permissionDenied.value = denied
        if (denied) {
            _errorMessage.value = "麥克風權限已被拒絕。請至「設定」開啟麥克風權限以使用語音翻譯。"
        }
    }

    private fun cancelActiveOperations() {
        translationJob?.cancel()
        translationJob = null
        speechService.cancelListening()
        ttsManager.stop()
        _isSpeaking.value = false
        currentlySpeakingText = null
        _isTranslating.value = false
    }

    override fun onCleared() {
        super.onCleared()
        cancelActiveOperations()
        speechService.destroy()
        // Never close shared translationService here; MainActivity owns its lifecycle
        // because PhotoTranslationViewModel also shares the same MlKitTranslationService.
        transcriptObserverJob?.cancel()
    }
}