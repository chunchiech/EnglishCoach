package com.andy.englishcoach.translation.engine

import android.content.Context
import android.util.Log
import com.andy.englishcoach.translation.converter.ChineseConverter
import com.andy.englishcoach.translation.model.TranslationAvailabilityResult
import com.andy.englishcoach.translation.model.TranslationDirection
import com.andy.englishcoach.translation.model.TranslationResult
import com.google.android.gms.tasks.Task
import com.google.mlkit.common.MlKitException
import com.google.mlkit.common.model.DownloadConditions
import com.google.mlkit.common.model.RemoteModelManager
import com.google.mlkit.common.sdkinternal.MlKitContext
import com.google.mlkit.nl.translate.TranslateLanguage
import com.google.mlkit.nl.translate.TranslateRemoteModel
import com.google.mlkit.nl.translate.Translation
import com.google.mlkit.nl.translate.Translator
import com.google.mlkit.nl.translate.TranslatorOptions
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.TimeoutCancellationException
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeout
import java.util.concurrent.ConcurrentHashMap
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException

/**
 * On-device Translation Service powered by Google ML Kit.
 * Handles English <-> Chinese translation with authentic Traditional Chinese (zh-TW) conversion.
 */
class MlKitTranslationService(
    private val context: Context? = null
) : TranslationService {

    companion object {
        private const val TAG = "MlKitTranslationService"
        private const val MODEL_DOWNLOAD_TIMEOUT_MS = 30_000L
        private const val TRANSLATE_TIMEOUT_MS = 15_000L
    }

    override val isMock: Boolean = false

    private val translators = ConcurrentHashMap<TranslationDirection, Translator>()
    private val modelManager by lazy {
        context?.let { runCatching { MlKitContext.initializeIfNeeded(it.applicationContext) } }
        RemoteModelManager.getInstance()
    }

    private fun getOrCreateTranslator(direction: TranslationDirection): Translator {
        context?.let { runCatching { MlKitContext.initializeIfNeeded(it.applicationContext) } }
        return translators.getOrPut(direction) {
            val (source, target) = when (direction) {
                TranslationDirection.ENGLISH_TO_CHINESE ->
                    TranslateLanguage.ENGLISH to TranslateLanguage.CHINESE
                TranslationDirection.CHINESE_TO_ENGLISH ->
                    TranslateLanguage.CHINESE to TranslateLanguage.ENGLISH
            }
            val options = TranslatorOptions.Builder()
                .setSourceLanguage(source)
                .setTargetLanguage(target)
                .build()
            Translation.getClient(options)
        }
    }

    override suspend fun checkAvailability(direction: TranslationDirection): TranslationAvailabilityResult =
        withContext(Dispatchers.IO) {
            try {
                val (sourceCode, targetCode) = when (direction) {
                    TranslationDirection.ENGLISH_TO_CHINESE ->
                        TranslateLanguage.ENGLISH to TranslateLanguage.CHINESE
                    TranslationDirection.CHINESE_TO_ENGLISH ->
                        TranslateLanguage.CHINESE to TranslateLanguage.ENGLISH
                }
                val sourceModel = TranslateRemoteModel.Builder(sourceCode).build()
                val targetModel = TranslateRemoteModel.Builder(targetCode).build()

                val sourceDownloaded = modelManager.isModelDownloaded(sourceModel).awaitTask()
                val targetDownloaded = modelManager.isModelDownloaded(targetModel).awaitTask()

                if (sourceDownloaded && targetDownloaded) {
                    TranslationAvailabilityResult.Installed
                } else {
                    TranslationAvailabilityResult.ModelNotDownloaded
                }
            } catch (e: Exception) {
                Log.w(TAG, "checkAvailability failed: ${e.message}")
                TranslationAvailabilityResult.Error(e.localizedMessage ?: "未知錯誤")
            }
        }

    override suspend fun downloadModelIfNeeded(
        direction: TranslationDirection,
        onProgress: ((Float) -> Unit)?
    ): Result<Unit> = withContext(Dispatchers.IO) {
        try {
            val translator = getOrCreateTranslator(direction)
            // Use unconstrained DownloadConditions with a finite timeout so cellular (4G/5G) users
            // never hang indefinitely waiting for Wi-Fi in Android DownloadManager.
            val conditions = DownloadConditions.Builder().build()
            withTimeout(MODEL_DOWNLOAD_TIMEOUT_MS) {
                translator.downloadModelIfNeeded(conditions).awaitTask()
            }
            onProgress?.invoke(1f)
            Result.success(Unit)
        } catch (e: TimeoutCancellationException) {
            Log.e(TAG, "downloadModelIfNeeded timed out", e)
            Result.failure(Exception("離線翻譯模型下載逾時，請確認網路連線後手動重試。"))
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            Log.e(TAG, "downloadModelIfNeeded error", e)
            Result.failure(e)
        }
    }

    override suspend fun translate(
        text: String,
        direction: TranslationDirection,
        requestId: String
    ): Result<TranslationResult> = withContext(Dispatchers.IO) {
        if (text.isBlank()) {
            return@withContext Result.failure(IllegalArgumentException("翻譯原文不可為空白"))
        }

        try {
            val translator = getOrCreateTranslator(direction)

            // Auto download model if not yet downloaded (bounded by timeout)
            val conditions = DownloadConditions.Builder().build()
            withTimeout(MODEL_DOWNLOAD_TIMEOUT_MS) {
                translator.downloadModelIfNeeded(conditions).awaitTask()
            }

            val rawResult: String
            val finalOutput: String

            when (direction) {
                TranslationDirection.ENGLISH_TO_CHINESE -> {
                    rawResult = withTimeout(TRANSLATE_TIMEOUT_MS) {
                        translator.translate(text).awaitTask()
                    }
                    // Convert ML Kit's generic Chinese output to authentic Traditional Chinese
                    finalOutput = ChineseConverter.toTraditional(rawResult)
                }
                TranslationDirection.CHINESE_TO_ENGLISH -> {
                    // Normalize Traditional Chinese to Simplified Chinese for ML Kit model compatibility
                    val normalizedInput = ChineseConverter.toSimplified(text)
                    rawResult = withTimeout(TRANSLATE_TIMEOUT_MS) {
                        translator.translate(normalizedInput).awaitTask()
                    }
                    finalOutput = rawResult.trim()
                }
            }

            Result.success(
                TranslationResult(
                    text = finalOutput,
                    isMock = false,
                    sourceLanguage = direction.sourceLanguageTag,
                    targetLanguage = direction.targetLanguageTag,
                    requestId = requestId
                )
            )
        } catch (e: TimeoutCancellationException) {
            Log.e(TAG, "ML Kit translation timed out", e)
            Result.failure(Exception("翻譯逾時，請確認網路連線或稍後手動重試。"))
        } catch (e: CancellationException) {
            throw e
        } catch (e: MlKitException) {
            Log.e(TAG, "ML Kit translation failed: code=${e.errorCode}, msg=${e.message}", e)
            Result.failure(e)
        } catch (e: Exception) {
            Log.e(TAG, "Translation error", e)
            Result.failure(e)
        }
    }

    override fun cancel() {
        // ML Kit tasks execute cancellation via Coroutine cancellation
    }

    override fun close() {
        translators.values.forEach {
            try {
                it.close()
            } catch (_: Exception) {}
        }
        translators.clear()
    }
}

/**
 * Await extension for Google Play Services Tasks with cancellation support.
 */
private suspend fun <T> Task<T>.awaitTask(): T = suspendCancellableCoroutine { cont ->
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
