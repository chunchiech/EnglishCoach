package com.andy.englishcoach.translation.speech

import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharedFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asSharedFlow
import kotlinx.coroutines.flow.asStateFlow
import java.util.Locale

/**
 * Mock speech recognition service for unit testing.
 */
class MockSpeechRecognitionService(
    var simulatedTranscript: String = "Hello, I am a student."
) : SpeechRecognitionService {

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

    override fun startListening(locale: Locale) {
        _isRecording.value = true
        _error.value = null
        _transcript.value = simulatedTranscript
        _soundLevel.value = 0.5f
    }

    override fun stopListening(): String {
        _isRecording.value = false
        _soundLevel.value = 0f
        if (simulatedTranscript.isNotBlank()) {
            _transcript.value = simulatedTranscript
            _finalResult.tryEmit(simulatedTranscript)
        }
        return _transcript.value
    }

    fun emitFinalResult(text: String) {
        _isRecording.value = false
        _soundLevel.value = 0f
        _transcript.value = text
        _finalResult.tryEmit(text)
    }

    override fun cancelListening() {
        _isRecording.value = false
        _soundLevel.value = 0f
    }

    override fun destroy() {
        _isRecording.value = false
    }

    fun simulateError(msg: String) {
        _isRecording.value = false
        _error.value = msg
    }
}
