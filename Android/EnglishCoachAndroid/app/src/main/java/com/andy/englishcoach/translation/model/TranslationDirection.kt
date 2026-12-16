package com.andy.englishcoach.translation.model

import java.util.Locale

/**
 * Bi-directional translation direction enum for EnglishCoach.
 * Matches iOS TranslationDirection specification.
 */
enum class TranslationDirection(
    val id: String,
    val sourceTitle: String,
    val targetTitle: String,
    val sourceFlag: String,
    val targetFlag: String,
    val sourceLocale: Locale,
    val targetLocale: Locale,
    val sourceLanguageTag: String,
    val targetLanguageTag: String
) {
    ENGLISH_TO_CHINESE(
        id = "en_to_zh",
        sourceTitle = "英文 (US)",
        targetTitle = "繁體中文",
        sourceFlag = "🇺🇸",
        targetFlag = "🇹🇼",
        sourceLocale = Locale.US,
        targetLocale = Locale.TAIWAN,
        sourceLanguageTag = "en",
        targetLanguageTag = "zh"
    ),
    CHINESE_TO_ENGLISH(
        id = "zh_to_en",
        sourceTitle = "繁體中文",
        targetTitle = "英文 (US)",
        sourceFlag = "🇹🇼",
        targetFlag = "🇺🇸",
        sourceLocale = Locale.TAIWAN,
        targetLocale = Locale.US,
        sourceLanguageTag = "zh",
        targetLanguageTag = "en"
    );

    fun toggle(): TranslationDirection = when (this) {
        ENGLISH_TO_CHINESE -> CHINESE_TO_ENGLISH
        CHINESE_TO_ENGLISH -> ENGLISH_TO_CHINESE
    }
}
