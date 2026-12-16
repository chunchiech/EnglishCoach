package com.andy.englishcoach.translation.model

/**
 * State of translation model availability on the device.
 */
sealed class TranslationAvailabilityResult {
    data object Installed : TranslationAvailabilityResult()
    data class Downloading(val progressFraction: Float) : TranslationAvailabilityResult()
    data object ModelNotDownloaded : TranslationAvailabilityResult()
    data class NetworkError(val message: String) : TranslationAvailabilityResult()
    data object UnsupportedLanguage : TranslationAvailabilityResult()
    data class Error(val message: String) : TranslationAvailabilityResult()

    val userFriendlyMessage: String
        get() = when (this) {
            is Installed -> "語言模型已就緒，可支援本機即時翻譯。"
            is Downloading -> "正在下載離線語言模型 (${(progressFraction * 100).toInt()}%)..."
            is ModelNotDownloaded -> "語言模型尚未下載，請先連線網路以自動下載。"
            is NetworkError -> "網路連線異常，無法下載語言模型：$message"
            is UnsupportedLanguage -> "目前系統不支援此語言翻譯配對。"
            is Error -> "模型檢查失敗：$message"
        }
}
