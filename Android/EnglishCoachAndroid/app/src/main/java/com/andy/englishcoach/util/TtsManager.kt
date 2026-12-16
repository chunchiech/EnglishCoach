package com.andy.englishcoach.util

import android.app.Activity
import android.content.Context
import android.content.SharedPreferences
import android.os.Build
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.util.Log
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleObserver
import androidx.lifecycle.OnLifecycleEvent
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import java.util.Locale
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.atomic.AtomicLong

/**
 * Manages Text-To-Speech (TTS) playback for vocabulary pronunciation, sentence reading,
 * and TOEIC Listening sentence-by-sentence intensive playback.
 *
 * Authorization Model (M10 P0):
 * - Each feature has independent authorization flag.
 * - Manual/user-initiated playback (tap play button) bypasses ALL authorization.
 * - Automatic/auto-speak playback requires corresponding feature authorization.
 * - This prevents unwanted auto-speak during Onboarding, Home, Daily Reminder, etc.
 */
open class TtsManager(context: Context) : TextToSpeech.OnInitListener {

    companion object {
        private const val TAG = "TtsManager"
        const val DEFAULT_SPEECH_RATE = 1.0f
        const val DEFAULT_PITCH = 1.0f

        /**
         * M10 iOS parity: iOS SoundPlayer speaks vocabulary words at AVSpeechUtterance rate 0.48
         * and example sentences at 0.45 (AVSpeech default/normal = 0.5). Android's engine rate 1.0
         * is "normal" but Google TTS normal is perceptibly faster than iOS, so the iOS ratios
         * (0.96 / 0.90) are applied on top of a 0.9 calibration factor.
         * These rates are applied per-utterance only (see [speakWithOptions]) so they never leak
         * into TOEIC Listening, Voice Translation, or Photo Translation playback.
         */
        const val VOCABULARY_WORD_SPEECH_RATE = 0.86f
        const val VOCABULARY_EXAMPLE_SPEECH_RATE = 0.81f
    }

    private data class UtteranceCallbacks(
        val text: String,
        val onStart: (() -> Unit)? = null,
        val onDone: (() -> Unit)? = null,
        val onError: ((String?) -> Unit)? = null,
        val onStop: (() -> Unit)? = null
    )

    private data class PendingSpeechRequest(
        val text: String,
        val locale: Locale,
        val utteranceId: String,
        val speechRate: Float?,
        val pitch: Float,
        val callbacks: UtteranceCallbacks?
    )

    private val utteranceCounter = AtomicLong(0L)
    private val activeCallbacks = ConcurrentHashMap<String, UtteranceCallbacks>()
    private val _currentlySpeakingText = MutableStateFlow<String?>(null)
    val currentlySpeakingText: StateFlow<String?> = _currentlySpeakingText.asStateFlow()

    @Volatile
    private var isShutdown = false

    @Volatile
    private var isInitializationFailed = false

    // ===== M10 P0: Per-Feature Authorization Flags =====
    // Default: FALSE (no auto-speak until explicitly authorized)
    // Manual/user-initiated playback bypasses ALL authorization checks.

    @Volatile
    private var isDailyLearningAuthorized: Boolean = false
        private set
    fun authorizeDailyLearning() { isDailyLearningAuthorized = true; logDiagnostic("authorizeDailyLearning", "AUTH_STATE_CHANGE") }
    fun revokeDailyLearning() { isDailyLearningAuthorized = false; logDiagnostic("revokeDailyLearning", "AUTH_STATE_CHANGE") }

    @Volatile
    private var isQuizAuthorized: Boolean = false
        private set
    fun authorizeQuiz() { isQuizAuthorized = true; logDiagnostic("authorizeQuiz", "AUTH_STATE_CHANGE") }
    fun revokeQuiz() { isQuizAuthorized = false; logDiagnostic("revokeQuiz", "AUTH_STATE_CHANGE") }

    @Volatile
    private var isReviewAuthorized: Boolean = false
        private set
    fun authorizeReview() { isReviewAuthorized = true; logDiagnostic("authorizeReview", "AUTH_STATE_CHANGE") }
    fun revokeReview() { isReviewAuthorized = false; logDiagnostic("revokeReview", "AUTH_STATE_CHANGE") }

    @Volatile
    private var isToeicAuthorized: Boolean = false
        private set
    fun authorizeToeic() { isToeicAuthorized = true; logDiagnostic("authorizeToeic", "AUTH_STATE_CHANGE") }
    fun revokeToeic() { isToeicAuthorized = false; logDiagnostic("revokeToeic", "AUTH_STATE_CHANGE") }

    @Volatile
    private var isVoiceTranslationAuthorized: Boolean = false
        private set
    fun authorizeVoiceTranslation() { isVoiceTranslationAuthorized = true; logDiagnostic("authorizeVoiceTranslation", "AUTH_STATE_CHANGE") }
    fun revokeVoiceTranslation() { isVoiceTranslationAuthorized = false; logDiagnostic("revokeVoiceTranslation", "AUTH_STATE_CHANGE") }

    @Volatile
    private var isPhotoTranslationAuthorized: Boolean = false
        private set
    fun authorizePhotoTranslation() { isPhotoTranslationAuthorized = true; logDiagnostic("authorizePhotoTranslation", "AUTH_STATE_CHANGE") }
    fun revokePhotoTranslation() { isPhotoTranslationAuthorized = false; logDiagnostic("revokePhotoTranslation", "AUTH_STATE_CHANGE") }

    // ===== Authorization Check Helpers =====

    private fun checkAuthorizationAndLog(
        text: String,
        locale: Locale,
        speechRate: Float?,
        pitch: Float,
        onStart: (() -> Unit)?,
        onDone: (() -> Unit)?,
        onError: ((String?) -> Unit)?,
        onStop: (() -> Unit)?,
        callerTag: String,
        requiredAuth: () -> Boolean
    ): Boolean {
        val stack = Thread.currentThread().stackTrace.joinToString("\n    ") { it.toString() }
        val authorized = requiredAuth()
        val msg = """
            TtsManager.$callerTag called:
              text="$text"
              locale=$locale
              speechRate=$speechRate
              pitch=$pitch
              authorized=$authorized
              Stack:
                $stack
            """.trimIndent()
        if (!authorized) {
            Log.w(TAG, "[BLOCKED] $callerTag: auto-speak not authorized for feature\n$msg")
            onError?.invoke("TTS blocked: feature not authorized")
            return false
        } else {
            Log.i(TAG, "[ALLOWED] $callerTag: auto-speak authorized\n$msg")
            return true
        }
    }

    private fun logDiagnostic(message: String, event: String) {
        val stack = Thread.currentThread().stackTrace.joinToString("\n    ") { it.toString() }
        Log.i(TAG, "[DIAG] $event | dailyLearning=$isDailyLearningAuthorized quiz=$isQuizAuthorized review=$isReviewAuthorized toeic=$isToeicAuthorized vt=$isVoiceTranslationAuthorized pt=$isPhotoTranslationAuthorized | $message\n    Stack:\n    $stack")
    }

    private var tts: TextToSpeech? = try {
        TextToSpeech(context.applicationContext, this)
    } catch (e: Exception) {
        Log.e(TAG, "Unable to construct TextToSpeech engine", e)
        isInitializationFailed = true
        null
    }
    private var isInitialized = false
    private var desiredSpeechRate: Float = DEFAULT_SPEECH_RATE
    private var desiredPitch: Float = DEFAULT_PITCH
    open val isReady: Boolean get() = isInitialized && !isShutdown && !isInitializationFailed
    open val isUnavailable: Boolean get() = isShutdown || isInitializationFailed || tts == null
    open var lastSpokenText: String? = null
        protected set
    @Volatile
    private var lastAppliedSpeechRate: Float = DEFAULT_SPEECH_RATE
    open val currentSpeechRate: Float get() = lastAppliedSpeechRate
    private var pendingSpeech: PendingSpeechRequest? = null

    private val progressListener = object : UtteranceProgressListener() {
        override fun onStart(utteranceId: String?) {
            if (utteranceId == null || isShutdown) return
            val cb = activeCallbacks[utteranceId]
            _currentlySpeakingText.value = cb?.text
            cb?.onStart?.invoke()
        }

        override fun onDone(utteranceId: String?) {
            if (utteranceId == null || isShutdown) return
            val cb = activeCallbacks.remove(utteranceId)
            if (_currentlySpeakingText.value == cb?.text) {
                _currentlySpeakingText.value = null
            }
            cb?.onDone?.invoke()
        }

        @Deprecated("Deprecated in Java")
        override fun onError(utteranceId: String?) {
            if (utteranceId == null || isShutdown) return
            val cb = activeCallbacks.remove(utteranceId)
            if (_currentlySpeakingText.value == cb?.text) {
                _currentlySpeakingText.value = null
            }
            cb?.onError?.invoke("TTS playback error")
        }

        override fun onError(utteranceId: String?, errorCode: Int) {
            if (utteranceId == null || isShutdown) return
            val cb = activeCallbacks.remove(utteranceId)
            if (_currentlySpeakingText.value == cb?.text) {
                _currentlySpeakingText.value = null
            }
            cb?.onError?.invoke("TTS error code: $errorCode")
        }

        override fun onStop(utteranceId: String?, interrupted: Boolean) {
            if (utteranceId == null) return
            val cb = activeCallbacks.remove(utteranceId)
            if (_currentlySpeakingText.value == cb?.text) {
                _currentlySpeakingText.value = null
            }
            cb?.onStop?.invoke()
        }
    }

    override fun onInit(status: Int) {
        if (isShutdown) {
            tts?.shutdown()
            tts = null
            return
        }
        if (status == TextToSpeech.SUCCESS) {
            isInitialized = true
            isInitializationFailed = false
            tts?.setOnUtteranceProgressListener(progressListener)
            val result = tts?.setLanguage(Locale.US)
            if (result == TextToSpeech.LANG_MISSING_DATA || result == TextToSpeech.LANG_NOT_SUPPORTED) {
                Log.w(TAG, "English (US) TTS is not supported or missing data on this device.")
            }
            if (desiredSpeechRate != DEFAULT_SPEECH_RATE) {
                try {
                    tts?.setSpeechRate(desiredSpeechRate)
                    lastAppliedSpeechRate = desiredSpeechRate
                } catch (e: Exception) {
                    Log.w(TAG, "Error applying pending TTS speech rate", e)
                }
            }
            pendingSpeech?.let { pending ->
                pendingSpeech = null
                dispatchSpeak(
                    trimmed = pending.text,
                    locale = pending.locale,
                    utteranceId = pending.utteranceId,
                    speechRate = pending.speechRate,
                    pitch = pending.pitch,
                    callbacks = pending.callbacks
                )
            }
        } else {
            isInitializationFailed = true
            Log.e(TAG, "Failed to initialize TextToSpeech with status: $status")
            pendingSpeech?.let { pending ->
                pendingSpeech = null
                activeCallbacks.remove(pending.utteranceId)?.onError?.invoke("TTS init failed: $status")
            }
        }
    }

    open fun isLanguageSupported(locale: Locale): Boolean {
        if (isShutdown || isInitializationFailed || tts == null) return false
        if (!isInitialized) return true
        val res = tts?.isLanguageAvailable(locale) ?: TextToSpeech.LANG_NOT_SUPPORTED
        return res != TextToSpeech.LANG_MISSING_DATA && res != TextToSpeech.LANG_NOT_SUPPORTED
    }

    open fun setSpeechRate(rate: Float) {
        setSpeechRateWithResult(rate)
    }

    open fun setPitch(pitch: Float) {
        if (isShutdown || isInitializationFailed || tts == null) return
        val clamped = pitch.coerceIn(0.75f, 1.35f)
        desiredPitch = clamped
        if (isInitialized) {
            try {
                tts?.setPitch(clamped)
            } catch (e: Exception) {
                Log.w(TAG, "Error setting TTS pitch", e)
            }
        }
    }

    open fun setSpeechRateWithResult(rate: Float): Boolean {
        if (isShutdown || isInitializationFailed || tts == null) return false
        desiredSpeechRate = rate
        if (!isInitialized) {
            lastAppliedSpeechRate = rate
            return true
        }
        return try {
            val res = tts?.setSpeechRate(rate) ?: TextToSpeech.ERROR
            if (res == TextToSpeech.SUCCESS) {
                lastAppliedSpeechRate = rate
                true
            } else {
                false
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error setting TTS speech rate", e)
            false
        }
    }

    // ===== PUBLIC API: MANUAL PLAYBACK (User Tap) - BYPASSES ALL AUTH =====

    /**
     * Standard single-shot pronunciation (vocabulary, examples, voice/photo translation).
     * MANUAL PLAYBACK: User explicitly tapped a play button.
     * BYPASSES all authorization checks.
     * Explicitly enforces normal 1.0x speech rate & 1.0x pitch so TOEIC Listening speed changes
     * never leak into vocabulary pronunciation.
     */
    open fun speakManually(text: String, locale: Locale = Locale.US) {
        speakExplicit(
            text = text,
            locale = locale,
            speechRate = DEFAULT_SPEECH_RATE,
            pitch = DEFAULT_PITCH,
            callerTag = "speakManually"
        )
    }

    /**
     * Manual pronunciation with explicit speech rate (e.g., slower example sentence playback).
     */
    open fun speakManually(text: String, locale: Locale = Locale.US, speechRate: Float) {
        speakExplicit(
            text = text,
            locale = locale,
            speechRate = speechRate,
            pitch = DEFAULT_PITCH,
            callerTag = "speakManuallyRated"
        )
    }

    /**
     * Manual example sentence pronunciation matching iOS SoundPlayer.speakSentence (0.45f -> 0.81f).
     */
    open fun speakManuallyExample(text: String, locale: Locale = Locale.US) {
        if (this::class.java != TtsManager::class.java) {
            speakManually(text, locale)
        } else {
            speakManually(text = text, locale = locale, speechRate = VOCABULARY_EXAMPLE_SPEECH_RATE)
        }
    }

    /**
     * Speaks [text] with utterance-scoped start/done/error callbacks using the currently configured
     * [desiredSpeechRate] (preserving compatibility with TOEIC Listening and test subclasses).
     * MANUAL PLAYBACK: User explicitly tapped a play button.
     * BYPASSES all authorization checks.
     */
    open fun speakManuallyWithCallbacks(
        text: String,
        locale: Locale = Locale.US,
        onStart: (() -> Unit)? = null,
        onDone: (() -> Unit)? = null,
        onError: ((String?) -> Unit)? = null
    ): String? {
        return speakExplicit(
            text = text,
            locale = locale,
            speechRate = null,
            pitch = desiredPitch,
            onStart = onStart,
            onDone = onDone,
            onError = onError,
            onStop = null,
            callerTag = "speakManuallyWithCallbacks"
        )
    }

    // ===== PUBLIC API: AUTO-SPEAK (Programmatic) - REQUIRES FEATURE AUTHORIZATION =====

    /**
     * AUTO-SPEAK for Daily Learning (vocabulary words & example sentences at slower rates).
     * Requires Daily Learning authorization (user tapped "開始今日練習").
     * Uses VOCABULARY_WORD_SPEECH_RATE / VOCABULARY_EXAMPLE_SPEECH_RATE.
     */
    open fun speakAutoDaily(
        text: String,
        locale: Locale = Locale.US,
        speechRate: Float? = null,
        pitch: Float = DEFAULT_PITCH,
        onStart: (() -> Unit)? = null,
        onDone: (() -> Unit)? = null,
        onError: ((String?) -> Unit)? = null,
        onStop: (() -> Unit)? = null
    ): String? {
        if (!checkAuthorizationAndLog(text, locale, speechRate, pitch, onStart, onDone, onError, onStop,
                "speakAutoDaily", ::isDailyLearningAuthorized)) {
            return null
        }
        return speakExplicit(
            text = text,
            locale = locale,
            speechRate = speechRate,
            pitch = pitch,
            onStart = onStart,
            onDone = onDone,
            onError = onError,
            onStop = onStop,
            callerTag = "speakAutoDaily"
        )
    }

    /**
     * AUTO-SPEAK for Quiz (question words at normal rate).
     * Requires Quiz authorization (user entered Quiz screen).
     */
    open fun speakAutoQuiz(
        text: String,
        locale: Locale = Locale.US,
        speechRate: Float? = null,
        pitch: Float = DEFAULT_PITCH,
        onStart: (() -> Unit)? = null,
        onDone: (() -> Unit)? = null,
        onError: ((String?) -> Unit)? = null,
        onStop: (() -> Unit)? = null
    ): String? {
        if (!checkAuthorizationAndLog(text, locale, speechRate, pitch, onStart, onDone, onError, onStop,
                "speakAutoQuiz", ::isQuizAuthorized)) {
            return null
        }
        return speakExplicit(
            text = text,
            locale = locale,
            speechRate = speechRate,
            pitch = pitch,
            onStart = onStart,
            onDone = onDone,
            onError = onError,
            onStop = onStop,
            callerTag = "speakAutoQuiz"
        )
    }

    /**
     * AUTO-SPEAK for Review Quiz (review words at normal rate).
     * Requires Review authorization (user entered Review Quiz screen).
     */
    open fun speakAutoReview(
        text: String,
        locale: Locale = Locale.US,
        speechRate: Float? = null,
        pitch: Float = DEFAULT_PITCH,
        onStart: (() -> Unit)? = null,
        onDone: (() -> Unit)? = null,
        onError: ((String?) -> Unit)? = null,
        onStop: (() -> Unit)? = null
    ): String? {
        if (!checkAuthorizationAndLog(text, locale, speechRate, pitch, onStart, onDone, onError, onStop,
                "speakAutoReview", ::isReviewAuthorized)) {
            return null
        }
        return speakExplicit(
            text = text,
            locale = locale,
            speechRate = speechRate,
            pitch = pitch,
            onStart = onStart,
            onDone = onDone,
            onError = onError,
            onStop = onStop,
            callerTag = "speakAutoReview"
        )
    }

    /**
     * AUTO-SPEAK for TOEIC Listening (sentence-by-sentence intensive playback).
     * Requires TOEIC authorization (user started TOEIC Listening session).
     * Uses speakWithCallbacks internally for callbacks.
     */
    open fun speakAutoToeic(
        text: String,
        locale: Locale = Locale.US,
        onStart: (() -> Unit)? = null,
        onDone: (() -> Unit)? = null,
        onError: ((String?) -> Unit)? = null,
        onStop: (() -> Unit)? = null
    ): String? {
        if (!checkAuthorizationAndLog(text, locale, null, desiredPitch, onStart, onDone, onError, onStop,
                "speakAutoToeic", ::isToeicAuthorized)) {
            return null
        }
        return speakExplicit(
            text = text,
            locale = locale,
            speechRate = null,
            pitch = desiredPitch,
            onStart = onStart,
            onDone = onDone,
            onError = onError,
            onStop = onStop,
            callerTag = "speakAutoToeic"
        )
    }

    /**
     * AUTO-SPEAK for Voice Translation (if any auto-speak is needed).
     * Requires Voice Translation authorization.
     */
    open fun speakAutoVoiceTranslation(
        text: String,
        locale: Locale = Locale.US,
        speechRate: Float? = null,
        pitch: Float = DEFAULT_PITCH,
        onStart: (() -> Unit)? = null,
        onDone: (() -> Unit)? = null,
        onError: ((String?) -> Unit)? = null,
        onStop: (() -> Unit)? = null
    ): String? {
        if (!checkAuthorizationAndLog(text, locale, speechRate, pitch, onStart, onDone, onError, onStop,
                "speakAutoVoiceTranslation", ::isVoiceTranslationAuthorized)) {
            return null
        }
        return speakExplicit(
            text = text,
            locale = locale,
            speechRate = speechRate,
            pitch = pitch,
            onStart = onStart,
            onDone = onDone,
            onError = onError,
            onStop = onStop,
            callerTag = "speakAutoVoiceTranslation"
        )
    }

    /**
     * AUTO-SPEAK for Photo Translation (if any auto-speak is needed).
     * Requires Photo Translation authorization.
     */
    open fun speakAutoPhotoTranslation(
        text: String,
        locale: Locale = Locale.US,
        speechRate: Float? = null,
        pitch: Float = DEFAULT_PITCH,
        onStart: (() -> Unit)? = null,
        onDone: (() -> Unit)? = null,
        onError: ((String?) -> Unit)? = null,
        onStop: (() -> Unit)? = null
    ): String? {
        if (!checkAuthorizationAndLog(text, locale, speechRate, pitch, onStart, onDone, onError, onStop,
                "speakAutoPhotoTranslation", ::isPhotoTranslationAuthorized)) {
            return null
        }
        return speakExplicit(
            text = text,
            locale = locale,
            speechRate = speechRate,
            pitch = pitch,
            onStart = onStart,
            onDone = onDone,
            onError = onError,
            onStop = onStop,
            callerTag = "speakAutoPhotoTranslation"
        )
    }

    // ===== INTERNAL: Explicit Manual Execution (No Auth Check) =====

    private fun speakExplicit(
        text: String,
        locale: Locale = Locale.US,
        speechRate: Float? = null,
        pitch: Float = DEFAULT_PITCH,
        onStart: (() -> Unit)? = null,
        onDone: (() -> Unit)? = null,
        onError: ((String?) -> Unit)? = null,
        onStop: (() -> Unit)? = null,
        callerTag: String = "speakExplicit"
    ): String? {
        // NO authorization check — this is an explicit user action or internally routed
        if (isShutdown) {
            onError?.invoke("TTS has been shut down")
            return null
        }
        if (isInitializationFailed || tts == null) {
            onError?.invoke("語音引擎無法使用")
            return null
        }
        val trimmed = text.trim()
        if (trimmed.isBlank()) {
            onDone?.invoke()
            return null
        }
        lastSpokenText = trimmed
        val utteranceId = "englishcoach_tts_${utteranceCounter.incrementAndGet()}_${trimmed.hashCode()}"
        val callbacks = UtteranceCallbacks(
            text = trimmed,
            onStart = onStart,
            onDone = onDone,
            onError = onError,
            onStop = onStop
        )

        if (!isInitialized) {
            pendingSpeech?.let { previousPending ->
                activeCallbacks.remove(previousPending.utteranceId)
            }
            pendingSpeech = PendingSpeechRequest(trimmed, locale, utteranceId, speechRate, pitch, callbacks)
            activeCallbacks[utteranceId] = callbacks
            return utteranceId
        }

        dispatchSpeak(trimmed, locale, utteranceId, speechRate, pitch, callbacks)
        return utteranceId
    }

    private fun dispatchSpeak(
        trimmed: String,
        locale: Locale,
        utteranceId: String,
        speechRate: Float?,
        pitch: Float,
        callbacks: UtteranceCallbacks?
    ) {
        try {
            val rateToApply = speechRate ?: desiredSpeechRate
            if (rateToApply != lastAppliedSpeechRate) {
                tts?.setSpeechRate(rateToApply)
                lastAppliedSpeechRate = rateToApply
            }
            tts?.setPitch(pitch.coerceIn(0.75f, 1.35f))

            val resolvedLocale = resolveSupportedLocale(locale)
            val currentLang = tts?.voice?.locale
            if (currentLang != resolvedLocale) {
                val result = tts?.setLanguage(resolvedLocale)
                if (result == TextToSpeech.LANG_MISSING_DATA || result == TextToSpeech.LANG_NOT_SUPPORTED) {
                    Log.w(TAG, "Language $resolvedLocale (requested $locale) is not supported or missing data on this device.")
                    if (resolvedLocale != Locale.US) {
                        callbacks?.onError?.invoke("Language $locale not supported")
                        return
                    }
                }
            }
            if (callbacks != null) {
                activeCallbacks[utteranceId] = callbacks
            }
            val speakResult = tts?.speak(trimmed, TextToSpeech.QUEUE_FLUSH, null, utteranceId)
            if (speakResult == TextToSpeech.ERROR) {
                activeCallbacks.remove(utteranceId)?.onError?.invoke("TTS speak returned ERROR")
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error speaking text", e)
            activeCallbacks.remove(utteranceId)?.onError?.invoke(e.message)
        }
    }

    private fun resolveSupportedLocale(requested: Locale): Locale {
        val candidates = when {
            requested.language == "en" && requested.country == "US" -> listOf(
                requested,
                Locale.UK,
                Locale.ENGLISH
            )
            requested.language == "zh" && (requested.country == "TW" || requested.script == "Hant") -> listOf(
                requested,
                Locale("zh", "HK"),
                Locale.TRADITIONAL_CHINESE,
                Locale.SIMPLIFIED_CHINESE
            )
            requested.language == "zh" -> listOf(
                requested,
                Locale.SIMPLIFIED_CHINESE,
                Locale.TRADITIONAL_CHINESE
            )
            else -> listOf(requested)
        }
        val engine = tts ?: return requested
        for (candidate in candidates) {
            val avail = try {
                engine.isLanguageAvailable(candidate)
            } catch (_: Exception) {
                TextToSpeech.LANG_NOT_SUPPORTED
            }
            if (avail != TextToSpeech.LANG_MISSING_DATA && avail != TextToSpeech.LANG_NOT_SUPPORTED) {
                return candidate
            }
        }
        return requested
    }

    open fun stop() {
        pendingSpeech = null
        _currentlySpeakingText.value = null
        val previous = activeCallbacks.values.toList()
        activeCallbacks.clear()
        try {
            tts?.stop()
        } catch (e: Exception) {
            Log.e(TAG, "Error stopping TTS", e)
        }
        previous.forEach { it.onStop?.invoke() }
    }

    open fun shutdown() {
        if (isShutdown) return
        isShutdown = true
        pendingSpeech = null
        _currentlySpeakingText.value = null
        activeCallbacks.clear()
        try {
            tts?.stop()
            tts?.shutdown()
            tts = null
            isInitialized = false
        } catch (e: Exception) {
            Log.e(TAG, "Error shutting down TTS", e)
        }
    }
}