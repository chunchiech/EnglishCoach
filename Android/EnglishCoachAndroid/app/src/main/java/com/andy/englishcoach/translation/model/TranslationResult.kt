package com.andy.englishcoach.translation.model

/**
 * Result model representing a completed translation.
 */
data class TranslationResult(
    val text: String,
    val isMock: Boolean = false,
    val sourceLanguage: String,
    val targetLanguage: String,
    val requestId: String
)
