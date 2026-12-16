package com.andy.englishcoach.translation.speech

import kotlinx.coroutines.flow.SharedFlow
import kotlinx.coroutines.flow.StateFlow
import java.util.Locale

/**
 * Interface abstraction for speech-to-text recognition services.
 */
interface SpeechRecognitionService {
    val isRecording: StateFlow<Boolean>
    val transcript: StateFlow<String>
    val finalResult: SharedFlow<String>
    val soundLevel: StateFlow<Float>
    val error: StateFlow<String?>

    fun isRecognitionAvailable(): Boolean = true
    fun startListening(locale: Locale)
    fun stopListening(): String
    fun cancelListening()
    fun destroy()
}
