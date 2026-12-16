package com.andy.englishcoach.phototranslation

import android.graphics.Bitmap
import android.net.Uri

/**
 * Bounding rectangle in upright image pixel coordinates for reading-order sorting.
 */
data class OcrBoundingBox(
    val left: Int,
    val top: Int,
    val right: Int,
    val bottom: Int
) {
    val height: Int get() = (bottom - top).coerceAtLeast(1)
    val centerY: Int get() = (top + bottom) / 2
}

/**
 * Preserves ML Kit Text Recognition Element structure.
 */
data class OcrElement(
    val text: String,
    val boundingBox: OcrBoundingBox? = null
)

/**
 * Preserves ML Kit Text Recognition Line structure.
 */
data class OcrLine(
    val text: String,
    val elements: List<OcrElement> = emptyList(),
    val boundingBox: OcrBoundingBox? = null
)

/**
 * Preserves ML Kit Text Recognition TextBlock structure.
 */
data class OcrTextBlock(
    val id: String,
    val text: String,
    val lines: List<OcrLine> = emptyList(),
    val boundingBox: OcrBoundingBox? = null
)

/**
 * Structured output of on-device OCR recognition.
 */
data class OcrRecognitionResult(
    val fullText: String,
    val blocks: List<OcrTextBlock>
)

/**
 * Paired original English text block and Traditional Chinese translation.
 * Keeps unrelated text blocks separate without dropping source text.
 */
data class TranslatedTextBlock(
    val id: String,
    val originalText: String,
    val translatedText: String,
    val lineCount: Int = 1
)

/**
 * Lifecycle state for Photo & Screenshot OCR + Translation.
 */
enum class PhotoTranslationPhase {
    EMPTY,
    LOADING_IMAGE,
    OCR_RUNNING,
    OCR_EMPTY,
    MODEL_CHECKING,
    MODEL_DOWNLOADING,
    TRANSLATING,
    SUCCESS,
    ERROR
}

/**
 * Immutable UI state for Photo & Screenshot Translation screen.
 * Images and OCR results are kept strictly in memory and never persisted to Room.
 */
data class PhotoTranslationUiState(
    val phase: PhotoTranslationPhase = PhotoTranslationPhase.EMPTY,
    val direction: com.andy.englishcoach.translation.model.TranslationDirection =
        com.andy.englishcoach.translation.model.TranslationDirection.ENGLISH_TO_CHINESE,
    val showFullTextMode: Boolean = false,
    val selectedImageUri: Uri? = null,
    val previewBitmap: Bitmap? = null,
    val ocrBlocks: List<OcrTextBlock> = emptyList(),
    val fullOriginalText: String = "",
    val translatedBlocks: List<TranslatedTextBlock> = emptyList(),
    val fullTranslatedText: String = "",
    val detectedEnglishWords: List<String> = emptyList(),
    val isModelDownloaded: Boolean? = null,
    val statusMessage: String? = null,
    val errorMessage: String? = null,
    val canRetry: Boolean = false,
    val remainingQuota: Int = Int.MAX_VALUE,
    val freeRemainingCount: Int = PhotoTranslationUsageManager.DAILY_FREE_LIMIT,
    val bonusQuota: Int = 0,
    val isAutoDetectLanguage: Boolean = true,
    val isQuotaExhausted: Boolean = false
) {
    val isBusy: Boolean
        get() = phase == PhotoTranslationPhase.LOADING_IMAGE ||
            phase == PhotoTranslationPhase.OCR_RUNNING ||
            phase == PhotoTranslationPhase.MODEL_CHECKING ||
            phase == PhotoTranslationPhase.MODEL_DOWNLOADING ||
            phase == PhotoTranslationPhase.TRANSLATING

    val hasImage: Boolean
        get() = selectedImageUri != null

    val hasOcrText: Boolean
        get() = fullOriginalText.isNotBlank() && ocrBlocks.isNotEmpty()

    val hasTranslationResult: Boolean
        get() = phase == PhotoTranslationPhase.SUCCESS && translatedBlocks.isNotEmpty()
}
