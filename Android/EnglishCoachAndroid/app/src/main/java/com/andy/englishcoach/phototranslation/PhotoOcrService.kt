package com.andy.englishcoach.phototranslation

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Rect
import com.andy.englishcoach.translation.converter.ChineseConverter
import com.andy.englishcoach.translation.model.TranslationDirection
import com.google.android.gms.tasks.Task
import com.google.mlkit.common.sdkinternal.MlKitContext
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.Text
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.TextRecognizer
import com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException

/**
 * Abstraction for on-device image OCR recognition.
 * Enables deterministic unit and Compose UI testing with Fake implementations.
 */
interface PhotoOcrService {
    suspend fun recognizeFromBitmap(bitmap: Bitmap): Result<OcrRecognitionResult>
    suspend fun recognizeFromBitmap(
        bitmap: Bitmap,
        direction: TranslationDirection
    ): Result<OcrRecognitionResult> = recognizeFromBitmap(bitmap)
    fun close() {}
}

/**
 * On-device ML Kit Text Recognition v2 (Latin + Chinese Bundled Model) implementation.
 * - Executes strictly on device (never uploads images, works 100% offline).
 * - Preserves full TextBlock -> Line -> Element hierarchy and reading-order sorting.
 * - Never logs user OCR text or image content.
 */
class MlKitPhotoOcrService(
    private val context: Context? = null
) : PhotoOcrService {

    private val lock = Any()
    private var latinRecognizer: TextRecognizer? = null
    private var chineseRecognizer: TextRecognizer? = null
    @Volatile
    private var isClosed = false

    private fun getOrCreateRecognizer(direction: TranslationDirection): TextRecognizer {
        synchronized(lock) {
            check(!isClosed) { "OCR recognizer has already been closed" }
            context?.let { runCatching { MlKitContext.initializeIfNeeded(it.applicationContext) } }
            return when (direction) {
                TranslationDirection.ENGLISH_TO_CHINESE -> {
                    latinRecognizer ?: TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS).also {
                        latinRecognizer = it
                    }
                }
                TranslationDirection.CHINESE_TO_ENGLISH -> {
                    chineseRecognizer ?: TextRecognition.getClient(ChineseTextRecognizerOptions.Builder().build()).also {
                        chineseRecognizer = it
                    }
                }
            }
        }
    }

    override suspend fun recognizeFromBitmap(bitmap: Bitmap): Result<OcrRecognitionResult> =
        recognizeFromBitmap(bitmap, TranslationDirection.ENGLISH_TO_CHINESE)

    override suspend fun recognizeFromBitmap(
        bitmap: Bitmap,
        direction: TranslationDirection
    ): Result<OcrRecognitionResult> =
        withContext(Dispatchers.Default) {
            if (bitmap.isRecycled) {
                return@withContext Result.failure(IllegalStateException("圖片資源已釋放，請重新選取圖片。"))
            }
            try {
                val client = getOrCreateRecognizer(direction)
                val inputImage = InputImage.fromBitmap(bitmap, 0)
                val visionText = client.process(inputImage).awaitOcrTask()
                val mapped = mapVisionText(visionText, normalizeTraditionalChinese = (direction == TranslationDirection.CHINESE_TO_ENGLISH))
                Result.success(mapped)
            } catch (e: Exception) {
                Result.failure(e)
            }
        }

    override fun close() {
        synchronized(lock) {
            if (isClosed) return
            isClosed = true
            try {
                latinRecognizer?.close()
            } catch (_: Exception) {
            } finally {
                latinRecognizer = null
            }
            try {
                chineseRecognizer?.close()
            } catch (_: Exception) {
            } finally {
                chineseRecognizer = null
            }
        }
    }

    private fun mapVisionText(
        visionText: Text,
        normalizeTraditionalChinese: Boolean
    ): OcrRecognitionResult {
        val rawBlocks = visionText.textBlocks.mapIndexedNotNull { idx, block ->
            val rawText = block.text.trim()
            val blockText = if (normalizeTraditionalChinese) ChineseConverter.toTraditional(rawText) else rawText
            if (blockText.isEmpty()) return@mapIndexedNotNull null
            val lines = block.lines.mapNotNull { line ->
                val rawLine = line.text.trim()
                val lineText = if (normalizeTraditionalChinese) ChineseConverter.toTraditional(rawLine) else rawLine
                if (lineText.isEmpty()) return@mapNotNull null
                val elements = line.elements.map { el ->
                    OcrElement(
                        text = el.text,
                        boundingBox = el.boundingBox?.toOcrBox()
                    )
                }
                OcrLine(
                    text = lineText,
                    elements = elements,
                    boundingBox = line.boundingBox?.toOcrBox()
                )
            }
            OcrTextBlock(
                id = "block_${idx + 1}",
                text = blockText,
                lines = lines,
                boundingBox = block.boundingBox?.toOcrBox()
            )
        }

        val orderedBlocks = OcrBlockOrdering.sortBlocks(rawBlocks)
        val combinedText = orderedBlocks.joinToString("\n\n") { it.text }.trim()
        return OcrRecognitionResult(
            fullText = combinedText,
            blocks = orderedBlocks
        )
    }

    private fun Rect.toOcrBox(): OcrBoundingBox {
        return OcrBoundingBox(left = left, top = top, right = right, bottom = bottom)
    }
}

private suspend fun <T> Task<T>.awaitOcrTask(): T = suspendCancellableCoroutine { cont ->
    addOnSuccessListener { result ->
        if (cont.isActive) cont.resume(result)
    }
    addOnFailureListener { error ->
        if (cont.isActive) cont.resumeWithException(error)
    }
    addOnCanceledListener {
        if (cont.isActive) cont.cancel()
    }
}
