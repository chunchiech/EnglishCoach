package com.andy.englishcoach.translation.engine

import com.andy.englishcoach.translation.model.TranslationAvailabilityResult
import com.andy.englishcoach.translation.model.TranslationDirection
import com.andy.englishcoach.translation.model.TranslationResult
import kotlinx.coroutines.delay

/**
 * Mock translation service for unit testing, previews, and offline development.
 * Flags isMock = true so the quota manager knows not to deduct official quota.
 */
class MockTranslationService(
    var simulatedDelayMs: Long = 0L,
    var shouldSimulateError: Boolean = false,
    var errorMessage: String = "模擬翻譯服務錯誤",
    var isModelInstalled: Boolean = true,
    private val customDictionary: Map<String, String> = emptyMap()
) : TranslationService {

    override val isMock: Boolean = true

    override suspend fun checkAvailability(direction: TranslationDirection): TranslationAvailabilityResult {
        return if (isModelInstalled) {
            TranslationAvailabilityResult.Installed
        } else {
            TranslationAvailabilityResult.ModelNotDownloaded
        }
    }

    override suspend fun downloadModelIfNeeded(
        direction: TranslationDirection,
        onProgress: ((Float) -> Unit)?
    ): Result<Unit> {
        if (shouldSimulateError) {
            return Result.failure(IllegalStateException(errorMessage))
        }
        isModelInstalled = true
        return Result.success(Unit)
    }

    override suspend fun translate(
        text: String,
        direction: TranslationDirection,
        requestId: String
    ): Result<TranslationResult> {
        if (simulatedDelayMs > 0) {
            delay(simulatedDelayMs)
        }

        if (shouldSimulateError) {
            return Result.failure(IllegalStateException(errorMessage))
        }

        if (!isModelInstalled) {
            return Result.failure(IllegalStateException("模擬語言模型尚未安裝"))
        }

        val translated = customDictionary[text.trim()] ?: when (direction) {
            TranslationDirection.ENGLISH_TO_CHINESE -> {
                when {
                    text.contains("hello", ignoreCase = true) -> "你好，很高興認識你。"
                    text.contains("student", ignoreCase = true) -> "你好，我是學生。"
                    text.contains("weather", ignoreCase = true) -> "今天天氣真好。"
                    text.contains("coach", ignoreCase = true) -> "歡迎使用英語教練。"
                    else -> "【模擬繁中翻譯】$text"
                }
            }
            TranslationDirection.CHINESE_TO_ENGLISH -> {
                when {
                    text.contains("你好") -> "Hello, nice to meet you."
                    text.contains("學生") || text.contains("学生") -> "Hello, I am a student."
                    text.contains("天氣") || text.contains("天气") -> "The weather is very nice today."
                    text.contains("教練") || text.contains("教练") -> "Welcome to English Coach."
                    else -> "[Mock English Translation] $text"
                }
            }
        }

        return Result.success(
            TranslationResult(
                text = translated,
                isMock = true,
                sourceLanguage = direction.sourceLanguageTag,
                targetLanguage = direction.targetLanguageTag,
                requestId = requestId
            )
        )
    }

    override fun cancel() {}
    override fun close() {}
}
