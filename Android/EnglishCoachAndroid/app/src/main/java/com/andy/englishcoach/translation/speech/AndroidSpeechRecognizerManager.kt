package com.andy.englishcoach.translation.speech

import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.util.Log
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharedFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asSharedFlow
import kotlinx.coroutines.flow.asStateFlow
import java.util.Locale
import java.util.concurrent.atomic.AtomicLong

/**
 * Android native SpeechRecognizer implementation.
 * Wraps SpeechRecognizer with thread safety, main looper confinement, session generation guards,
 * and StateFlows.
 */
class AndroidSpeechRecognizerManager(
    private val context: Context
) : SpeechRecognitionService {

    companion object {
        private const val TAG = "AndroidSpeechRecognizer"
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private val sessionGeneration = AtomicLong(0L)
    @Volatile
    private var activeSessionGeneration: Long = 0L

    private val _isRecording = MutableStateFlow(false)
    override val isRecording: StateFlow<Boolean> = _isRecording.asStateFlow()

    private val _transcript = MutableStateFlow("")
    override val transcript: StateFlow<String> = _transcript.asStateFlow()

    private val _finalResult = MutableSharedFlow<String>(replay = 0, extraBufferCapacity = 1)
    override val finalResult: SharedFlow<String> = _finalResult.asSharedFlow()

    private val _soundLevel = MutableStateFlow(0f)
    override val soundLevel: StateFlow<Float> = _soundLevel.asStateFlow()

    private val _error = MutableStateFlow<String?>(null)
    override val error: StateFlow<String?> = _error.asStateFlow()

    private var speechRecognizer: SpeechRecognizer? = null

    private val listener = object : RecognitionListener {
        override fun onReadyForSpeech(params: Bundle?) {
            if (activeSessionGeneration == 0L) return
            Log.d(TAG, "SpeechRecognizer onReadyForSpeech")
            _isRecording.value = true
            _error.value = null
        }

        override fun onBeginningOfSpeech() {
            if (activeSessionGeneration == 0L) return
            Log.d(TAG, "SpeechRecognizer onBeginningOfSpeech")
            _isRecording.value = true
        }

        override fun onRmsChanged(rmsdB: Float) {
            if (activeSessionGeneration == 0L) return
            // Normalize RMS dB typically in range [-2, 10] to [0, 1]
            val normalized = ((rmsdB + 2f) / 12f).coerceIn(0f, 1f)
            _soundLevel.value = normalized
        }

        override fun onBufferReceived(buffer: ByteArray?) {}

        override fun onEndOfSpeech() {
            if (activeSessionGeneration == 0L) return
            Log.d(TAG, "SpeechRecognizer onEndOfSpeech")
            // Sound level returns to 0 as user stopped speaking.
            // Keep isRecording true while recognition service completes transcription to onResults/onError.
            _soundLevel.value = 0f
        }

        override fun onError(errorCode: Int) {
            if (activeSessionGeneration == 0L) {
                Log.d(TAG, "Ignoring stale SpeechRecognizer error $errorCode from cancelled session")
                return
            }
            activeSessionGeneration = 0L
            _isRecording.value = false
            _soundLevel.value = 0f

            // If user spoke and partial results were captured, treat end-of-speech silence as final transcript
            val currentTranscript = _transcript.value.trim()
            if ((errorCode == SpeechRecognizer.ERROR_NO_MATCH || errorCode == SpeechRecognizer.ERROR_SPEECH_TIMEOUT)
                && currentTranscript.isNotBlank()
            ) {
                Log.d(TAG, "Speech completed with partial text on error $errorCode: $currentTranscript")
                _finalResult.tryEmit(currentTranscript)
                return
            }

            val errorMsg = when (errorCode) {
                SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS ->
                    "麥克風權限已被拒絕，請至「設定」開啟麥克風權限。"
                SpeechRecognizer.ERROR_NO_MATCH ->
                    "未偵測到清晰語音，請靠近麥克風再試一次。"
                SpeechRecognizer.ERROR_SPEECH_TIMEOUT ->
                    "語音輸入逾時，請再次點擊麥克風發話。"
                SpeechRecognizer.ERROR_NETWORK, SpeechRecognizer.ERROR_NETWORK_TIMEOUT ->
                    "語音辨識網路連線逾時，請檢查連線狀態。"
                SpeechRecognizer.ERROR_RECOGNIZER_BUSY ->
                    "語音辨識服務忙碌中，請稍候重試。"
                SpeechRecognizer.ERROR_AUDIO ->
                    "音訊錄製錯誤，請檢查麥克風是否正常。"
                SpeechRecognizer.ERROR_CLIENT ->
                    "用戶端取消或停止辨識。"
                else ->
                    "語音辨識發生錯誤 (代碼: $errorCode)"
            }

            // Suppress error display only if user stopped normally or client cancelled
            if (errorCode != SpeechRecognizer.ERROR_CLIENT) {
                _error.value = errorMsg
            }
            Log.w(TAG, "SpeechRecognizer error: $errorCode -> $errorMsg")
        }

        override fun onResults(results: Bundle?) {
            if (activeSessionGeneration == 0L) {
                Log.d(TAG, "Ignoring stale SpeechRecognizer onResults from cancelled session")
                return
            }
            activeSessionGeneration = 0L
            _isRecording.value = false
            _soundLevel.value = 0f
            val matches = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
            Log.d(TAG, "SpeechRecognizer onResults: $matches")
            val best = matches?.firstOrNull()?.trim().orEmpty()
            if (best.isNotBlank()) {
                _transcript.value = best
                _finalResult.tryEmit(best)
            } else {
                val fallback = _transcript.value.trim()
                if (fallback.isNotBlank()) {
                    Log.d(TAG, "SpeechRecognizer onResults blank, using fallback: $fallback")
                    _finalResult.tryEmit(fallback)
                } else {
                    _error.value = "未偵測到清晰語音，請靠近麥克風再試一次。"
                }
            }
        }

        override fun onPartialResults(partialResults: Bundle?) {
            if (activeSessionGeneration == 0L) return
            val matches = partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
            Log.d(TAG, "SpeechRecognizer onPartialResults: $matches")
            if (!matches.isNullOrEmpty()) {
                val partial = matches[0].trim()
                if (partial.isNotBlank()) {
                    _transcript.value = partial
                }
            }
        }

        override fun onEvent(eventType: Int, params: Bundle?) {}
    }

    override fun isRecognitionAvailable(): Boolean {
        return try {
            SpeechRecognizer.isRecognitionAvailable(context)
        } catch (e: Exception) {
            Log.w(TAG, "Failed to query SpeechRecognizer availability", e)
            false
        }
    }

    override fun startListening(locale: Locale) {
        val gen = sessionGeneration.incrementAndGet()
        mainHandler.post {
            try {
                if (_isRecording.value) {
                    Log.w(TAG, "SpeechRecognizer is already listening, ignoring duplicate start request.")
                    return@post
                }

                if (!SpeechRecognizer.isRecognitionAvailable(context)) {
                    activeSessionGeneration = 0L
                    _error.value = "目前裝置未提供語音辨識服務，請確認已安裝 Google 語音服務。"
                    return@post
                }

                if (speechRecognizer == null) {
                    speechRecognizer = SpeechRecognizer.createSpeechRecognizer(context).apply {
                        setRecognitionListener(listener)
                    }
                }

                activeSessionGeneration = gen
                _transcript.value = ""
                _error.value = null
                _soundLevel.value = 0f

                val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE, locale.toLanguageTag())
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE_PREFERENCE, locale.toLanguageTag())
                    putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                    putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 3)
                    putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS, 3000L)
                    putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_POSSIBLY_COMPLETE_SILENCE_LENGTH_MILLIS, 2000L)
                }

                speechRecognizer?.startListening(intent)
                _isRecording.value = true
            } catch (e: Exception) {
                Log.e(TAG, "Failed to start listening", e)
                activeSessionGeneration = 0L
                _isRecording.value = false
                _error.value = "啟動語音辨識失敗：${e.localizedMessage}"
            }
        }
    }

    override fun stopListening(): String {
        mainHandler.post {
            try {
                speechRecognizer?.stopListening()
            } catch (e: Exception) {
                Log.w(TAG, "stopListening exception", e)
            } finally {
                _isRecording.value = false
                _soundLevel.value = 0f
            }
        }
        return _transcript.value
    }

    override fun cancelListening() {
        sessionGeneration.incrementAndGet()
        activeSessionGeneration = 0L
        mainHandler.post {
            try {
                speechRecognizer?.cancel()
            } catch (e: Exception) {
                Log.w(TAG, "cancelListening exception", e)
            } finally {
                _isRecording.value = false
                _soundLevel.value = 0f
            }
        }
    }

    override fun destroy() {
        sessionGeneration.incrementAndGet()
        activeSessionGeneration = 0L
        mainHandler.post {
            try {
                speechRecognizer?.destroy()
                speechRecognizer = null
            } catch (e: Exception) {
                Log.w(TAG, "destroy exception", e)
            } finally {
                _isRecording.value = false
                _soundLevel.value = 0f
            }
        }
    }
}
