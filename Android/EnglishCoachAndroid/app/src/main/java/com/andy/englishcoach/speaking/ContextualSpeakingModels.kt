package com.andy.englishcoach.speaking

/**
 * Lifecycle state for Vocabulary Contextual Speaking Practice.
 */
enum class SpeakingPracticePhase {
    IDLE,
    LISTENING,
    EVALUATED,
    PERMISSION_DENIED,
    ERROR
}

/**
 * In-memory UI state for contextual speaking practice on a vocabulary word card.
 * Keeps practice results in memory without modifying Room database schema.
 */
data class ContextualSpeakingUiState(
    val isPracticeOpen: Boolean = false,
    val phase: SpeakingPracticePhase = SpeakingPracticePhase.IDLE,
    val direction: com.andy.englishcoach.translation.model.TranslationDirection =
        com.andy.englishcoach.translation.model.TranslationDirection.ENGLISH_TO_CHINESE,
    val targetSentence: String = "",
    val partialTranscript: String = "",
    val recognizedTranscript: String = "",
    val comparisonResult: SpeakingComparisonResult? = null,
    val soundLevel: Float = 0f,
    val errorMessage: String? = null,
    val isPermissionDenied: Boolean = false,
    val isSpeechRecognizerAvailable: Boolean = true,
    val showTranslationReveal: Boolean = false,
    val showSm2Details: Boolean = false,
    val sm2EasinessFactor: Double = 2.5,
    val sm2IntervalDays: Int = 0,
    val sm2RepetitionCount: Int = 0,
    val sm2NextReviewDate: String = ""
) {
    val isRecording: Boolean
        get() = phase == SpeakingPracticePhase.LISTENING
}

/**
 * UI state for the iOS-parity Word Example & Contextual Translation screen ("單字例句・情境翻譯").
 */
data class WordExampleContextUiState(
    val isOpen: Boolean = false,
    val direction: com.andy.englishcoach.translation.model.TranslationDirection =
        com.andy.englishcoach.translation.model.TranslationDirection.ENGLISH_TO_CHINESE,
    val isTranslating: Boolean = false,
    val translatedResult: String = "",
    val translationError: String? = null,
    val showReviewDetails: Boolean = false,
    val sm2EasinessFactor: Double = 2.5,
    val sm2IntervalDays: Int = 0,
    val sm2RepetitionCount: Int = 0,
    val sm2NextReviewDate: String = "",
    val hasSm2Record: Boolean = false,
    val isRecording: Boolean = false,
    val liveTranscript: String = "",
    val spokenText: String = "",
    val soundLevel: Float = 0f,
    val speakingError: String? = null,
    val translationStatusMessage: String? = null,
    val translationRetryCount: Int = 0
)
