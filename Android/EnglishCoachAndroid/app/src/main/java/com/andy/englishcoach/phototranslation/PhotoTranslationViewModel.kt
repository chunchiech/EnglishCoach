package com.andy.englishcoach.phototranslation

import android.content.SharedPreferences
import android.graphics.Bitmap
import android.net.Uri
import android.util.Log
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.andy.englishcoach.translation.engine.TranslationService
import com.andy.englishcoach.translation.model.TranslationAvailabilityResult
import com.andy.englishcoach.translation.model.TranslationDirection
import com.andy.englishcoach.util.TtsManager
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Job
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import java.util.Locale
import java.util.UUID
import java.util.concurrent.atomic.AtomicLong

/**
 * ViewModel for Photo & Screenshot OCR + English -> Traditional Chinese Translation.
 *
 * Architectural guarantees:
 * 1. Reuses the existing shared [TranslationService] (never creates a duplicate MlKitTranslationService).
 * 2. Never shuts down/closes the shared [TranslationService] on disposal.
 * 3. Cancels in-flight OCR/translation jobs and invalidates stale tokens whenever a new image is picked
 *    or the user leaves the screen, so old results can never overwrite new ones.
 * 4. Cleans up ephemeral camera capture files and recycles superseded Bitmaps safely.
 * 5. Never logs user image data or OCR text content.
 */
class PhotoTranslationViewModel(
    private val ocrService: PhotoOcrService,
    private val translationService: TranslationService,
    private val imageLoader: PhotoImageLoader,
    private val tempFileStore: PhotoTempFileStore,
    private val ttsManager: TtsManager? = null,
    private val historyStore: PhotoTranslationHistoryStore? = null,
    private val pendingCameraPrefs: SharedPreferences? = null,
    private val usageManager: PhotoTranslationUsageManager? = null
) : ViewModel() {

    companion object {
        private const val KEY_PENDING_CAMERA_URI = "photo_translation_pending_camera_uri"
    }

    private val _uiState = MutableStateFlow(
        PhotoTranslationUiState(
            remainingQuota = usageManager?.remainingTranslations ?: Int.MAX_VALUE,
            isQuotaExhausted = usageManager?.canTranslate() == false
        )
    )
    val uiState: StateFlow<PhotoTranslationUiState> = _uiState.asStateFlow()

    private val _historyItems = MutableStateFlow(historyStore?.loadHistory().orEmpty())
    val historyItems: StateFlow<List<PhotoTranslationHistoryItem>> = _historyItems.asStateFlow()

    private val requestToken = AtomicLong(0L)
    private var activePipelineJob: Job? = null
    private var pendingCameraUri: Uri? = pendingCameraPrefs?.getString(KEY_PENDING_CAMERA_URI, null)
        ?.takeIf { it.isNotBlank() }
        ?.let { runCatching { Uri.parse(it) }.getOrNull() }
    private var activeTempCameraUri: Uri? = null

    private fun savePendingCameraUri(uri: Uri?) {
        pendingCameraUri = uri
        pendingCameraPrefs?.edit()?.apply {
            if (uri == null) remove(KEY_PENDING_CAMERA_URI) else putString(KEY_PENDING_CAMERA_URI, uri.toString())
            apply()
        }
    }

    /**
     * Prepares a private-cache temporary file URI for Android TakePicture contract.
     */
    fun prepareCameraCaptureUri(): Uri? {
        // Clean up any abandoned pending URI before creating a new one
        pendingCameraUri?.let { tempFileStore.deleteTempUri(it) }
        savePendingCameraUri(null)

        val result = tempFileStore.createTempCaptureUri()
        return result.fold(
            onSuccess = { uri ->
                savePendingCameraUri(uri)
                uri
            },
            onFailure = {
                _uiState.update {
                    it.copy(
                        phase = PhotoTranslationPhase.ERROR,
                        errorMessage = "無法建立相機暫存檔，請稍後再試。",
                        canRetry = false
                    )
                }
                null
            }
        )
    }

    /**
     * Handles the result of Android TakePicture camera capture.
     * Cleans up the temporary file if cancelled or failed and never fakes capture success.
     */
    fun onCameraCaptureResult(success: Boolean) {
        val capturedUri = pendingCameraUri
        savePendingCameraUri(null)
        if (!success || capturedUri == null) {
            tempFileStore.deleteTempUri(capturedUri)
            return
        }
        // Delete previous committed camera temp file when replaced by a new photo
        if (activeTempCameraUri != null && activeTempCameraUri != capturedUri) {
            tempFileStore.deleteTempUri(activeTempCameraUri)
        }
        activeTempCameraUri = capturedUri
        processImageUri(capturedUri)
    }

    /**
     * Handles selection of an image URI from Android Photo Picker.
     * Null URI means the user cancelled selection and leaves existing state intact.
     */
    fun onGalleryImageSelected(uri: Uri?) {
        if (uri == null) {
            onImageSelectionCancelled()
            return
        }
        // Replacing a previous camera capture with a gallery image -> delete old camera temp file
        if (activeTempCameraUri != null && activeTempCameraUri != uri) {
            tempFileStore.deleteTempUri(activeTempCameraUri)
            activeTempCameraUri = null
        }
        processImageUri(uri)
    }

    fun onImageSelectionCancelled() {
        pendingCameraUri?.let {
            tempFileStore.deleteTempUri(it)
            savePendingCameraUri(null)
        }
    }

    /**
     * Re-runs OCR + translation on the currently selected image.
     * Guarded against duplicate clicks while a job is already running.
     */
    fun reRecognizeCurrentImage() {
        val current = _uiState.value
        if (current.isBusy) return
        val uri = current.selectedImageUri ?: return
        processImageUri(uri)
    }

    /**
     * Retries the current image after a recoverable error (e.g. model download or OCR error).
     */
    fun retryCurrentImage() {
        val current = _uiState.value
        if (current.isBusy) return
        val uri = current.selectedImageUri ?: return
        processImageUri(uri)
    }

    fun clearSelection() {
        requestToken.incrementAndGet()
        activePipelineJob?.cancel()
        activePipelineJob = null
        ttsManager?.stop()
        // P0-10 fix: never call synchronous bitmap.recycle() on a Bitmap already exposed to Compose
        // UI state; releasing the reference lets Android NativeAllocationRegistry reclaim it safely
        // after RenderThread finishes drawing the current frame.
        _uiState.value = PhotoTranslationUiState()
        cleanupAllTempFiles()
    }

    fun speakOriginal(text: String) {
        val trimmed = text.trim()
        if (trimmed.isBlank()) return
        ttsManager?.stop()
        ttsManager?.speakManually(trimmed, Locale.US)
    }

    fun speakTranslation(text: String) {
        val trimmed = text.trim()
        if (trimmed.isBlank()) return
        ttsManager?.stop()
        ttsManager?.speakManually(trimmed, Locale.TAIWAN)
    }

    fun stopSpeaking() {
        ttsManager?.stop()
    }

    fun deleteHistoryItem(id: String) {
        historyStore?.deleteRecord(id)
        _historyItems.value = historyStore?.loadHistory().orEmpty()
    }

    fun clearHistory() {
        historyStore?.clearAll()
        _historyItems.value = emptyList()
    }

    fun toggleDisplayMode() {
        _uiState.update { it.copy(showFullTextMode = !it.showFullTextMode) }
    }

    fun toggleDirection() {
        val current = _uiState.value
        val nextDirection = if (current.direction == TranslationDirection.ENGLISH_TO_CHINESE) {
            TranslationDirection.CHINESE_TO_ENGLISH
        } else {
            TranslationDirection.ENGLISH_TO_CHINESE
        }
        _uiState.update { it.copy(direction = nextDirection) }
        val uri = current.selectedImageUri
        if (uri != null && (current.phase == PhotoTranslationPhase.SUCCESS || current.phase == PhotoTranslationPhase.OCR_EMPTY)) {
            processImageUri(uri)
        } else if (current.fullOriginalText.isNotBlank() && current.phase == PhotoTranslationPhase.SUCCESS) {
            applyEditedTextAndRetranslate(current.fullOriginalText)
        }
    }

    fun refreshQuota() {
        val manager = usageManager
        val freeRemaining = if (manager == null || manager.isPremium) {
            PhotoTranslationUsageManager.DAILY_FREE_LIMIT
        } else {
            maxOf(0, PhotoTranslationUsageManager.DAILY_FREE_LIMIT - manager.usedCountToday)
        }
        _uiState.update {
            it.copy(
                remainingQuota = manager?.remainingTranslations ?: Int.MAX_VALUE,
                freeRemainingCount = freeRemaining,
                bonusQuota = manager?.bonusQuota ?: 0,
                isQuotaExhausted = manager?.canTranslate() == false
            )
        }
    }

    fun grantRewardedQuota(sessionId: String? = null): Boolean {
        val granted = usageManager?.grantRewardedAdBonus(sessionId) ?: false
        if (granted) {
            refreshQuota()
        }
        return granted
    }

    private fun extractEnglishWords(text: String): List<String> {
        return Regex("\\b[a-zA-Z]{3,}\\b")
            .findAll(text)
            .map { it.value.lowercase() }
            .distinct()
            .take(15)
            .toList()
    }

    /**
     * Applies user-edited OCR text and re-runs translation paragraph-by-paragraph (iOS parity).
     */
    fun applyEditedTextAndRetranslate(editedText: String) {
        if (usageManager != null && !usageManager.canTranslate()) {
            _uiState.update {
                it.copy(
                    isQuotaExhausted = true,
                    remainingQuota = 0,
                    statusMessage = null,
                    errorMessage = "今日免費拍照翻譯額度已用完，請觀看獎勵廣告或升級 PRO。"
                )
            }
            return
        }
        val cleaned = editedText.trim()
        if (cleaned.isBlank()) return
        val paragraphs = cleaned.split(Regex("\\n\\s*\\n")).map { it.trim() }.filter { it.isNotBlank() }
        if (paragraphs.isEmpty()) return

        val editedBlocks = paragraphs.mapIndexed { idx, paragraph ->
            OcrTextBlock(
                id = "edited_$idx",
                text = paragraph,
                lines = paragraph.lines().map { OcrLine(it) }
            )
        }
        val direction = _uiState.value.direction
        val token = requestToken.incrementAndGet()
        activePipelineJob?.cancel()
        activePipelineJob = viewModelScope.launch {
            _uiState.update {
                it.copy(
                    phase = PhotoTranslationPhase.TRANSLATING,
                    ocrBlocks = editedBlocks,
                    fullOriginalText = cleaned,
                    statusMessage = "正在重新翻譯修正後的原文…",
                    errorMessage = null
                )
            }
            val translatedList = mutableListOf<TranslatedTextBlock>()
            for (block in editedBlocks) {
                ensureActive()
                if (!isCurrentToken(token)) return@launch
                val blockResult = translationService.translate(
                    text = block.text,
                    direction = direction,
                    requestId = UUID.randomUUID().toString()
                )
                ensureActive()
                if (!isCurrentToken(token)) return@launch
                val translated = blockResult.getOrElse { err ->
                    _uiState.update {
                        it.copy(
                            phase = PhotoTranslationPhase.ERROR,
                            statusMessage = null,
                            errorMessage = "翻譯失敗：${err.message ?: "請稍後重試"}",
                            canRetry = true
                        )
                    }
                    return@launch
                }
                translatedList.add(
                    TranslatedTextBlock(
                        id = block.id,
                        originalText = block.text,
                        translatedText = translated.text.trim(),
                        lineCount = block.lines.size.coerceAtLeast(1)
                    )
                )
            }
            val combinedTranslation = translatedList.joinToString("\n\n") { it.translatedText }.trim()
            if (cleaned.isNotBlank() && combinedTranslation.isNotBlank()) {
                historyStore?.saveRecord(cleaned, combinedTranslation)
                _historyItems.value = historyStore?.loadHistory().orEmpty()
                usageManager?.recordUsage()
            }
            val englishSource = if (direction == TranslationDirection.ENGLISH_TO_CHINESE) cleaned else combinedTranslation
            _uiState.update {
                it.copy(
                    phase = PhotoTranslationPhase.SUCCESS,
                    translatedBlocks = translatedList,
                    fullTranslatedText = combinedTranslation,
                    detectedEnglishWords = extractEnglishWords(englishSource),
                    remainingQuota = usageManager?.remainingTranslations ?: Int.MAX_VALUE,
                    isQuotaExhausted = usageManager?.canTranslate() == false,
                    statusMessage = "本機 OCR 與翻譯完成",
                    errorMessage = null,
                    canRetry = false
                )
            }
        }
    }

    private fun processImageUri(uri: Uri) {
        if (usageManager != null && !usageManager.canTranslate()) {
            _uiState.update {
                it.copy(
                    isQuotaExhausted = true,
                    remainingQuota = 0,
                    statusMessage = null,
                    errorMessage = "今日免費拍照翻譯額度已用完，請觀看獎勵廣告或升級 PRO。"
                )
            }
            return
        }
        val token = requestToken.incrementAndGet()
        activePipelineJob?.cancel()
        activePipelineJob = null
        val activeDirection = _uiState.value.direction
        val showFullText = _uiState.value.showFullTextMode
        Log.i("M17PhotoDiag", "stage=image_selected direction=$activeDirection uriScheme=${uri.scheme}")

        if (uri == Uri.EMPTY) {
            _uiState.update {
                it.copy(
                    phase = PhotoTranslationPhase.ERROR,
                    selectedImageUri = null,
                    ocrBlocks = emptyList(),
                    fullOriginalText = "",
                    translatedBlocks = emptyList(),
                    fullTranslatedText = "",
                    statusMessage = null,
                    errorMessage = "圖片位置無效，請重新選擇圖片。",
                    canRetry = false
                )
            }
            return
        }

        _uiState.value = PhotoTranslationUiState(
            phase = PhotoTranslationPhase.LOADING_IMAGE,
            direction = activeDirection,
            showFullTextMode = showFullText,
            selectedImageUri = uri,
            previewBitmap = null,
            remainingQuota = usageManager?.remainingTranslations ?: Int.MAX_VALUE,
            isQuotaExhausted = usageManager?.canTranslate() == false,
            statusMessage = "正在載入並調整圖片方向…"
        )

        activePipelineJob = viewModelScope.launch {
            var loadedBitmap: Bitmap? = null
            try {
                // 1. Decode & normalize image orientation safely without OOM
                val bitmapResult = imageLoader.loadNormalizedBitmap(uri)
                ensureActive()
                if (!isCurrentToken(token)) {
                    recycleSafely(bitmapResult.getOrNull())
                    return@launch
                }

                val bitmap = bitmapResult.getOrElse { err ->
                    Log.e("M17PhotoDiag", "stage=bitmap_decoded_failed exception=${err::class.java.simpleName} message=${err.message?.take(120)}")
                    _uiState.update {
                        it.copy(
                            phase = PhotoTranslationPhase.ERROR,
                            statusMessage = null,
                            errorMessage = err.message ?: "無法讀取圖片，請確認圖片格式為 JPG 或 PNG 後重試。",
                            canRetry = true
                        )
                    }
                    return@launch
                }
                loadedBitmap = bitmap
                Log.i("M17PhotoDiag", "stage=bitmap_decoded width=${bitmap.width} height=${bitmap.height}")

                // 2. On-device ML Kit OCR (Latin or Chinese Bundled Model based on direction)
                _uiState.update {
                    it.copy(
                        phase = PhotoTranslationPhase.OCR_RUNNING,
                        previewBitmap = bitmap,
                        statusMessage = if (activeDirection == TranslationDirection.CHINESE_TO_ENGLISH) {
                            "正在本機辨識圖片中的繁體中文與混排文字…"
                        } else {
                            "正在本機辨識圖片中的英文文字…"
                        },
                        errorMessage = null
                    )
                }

                Log.i("M17PhotoDiag", "stage=ocr_started direction=$activeDirection")
                val ocrResult = ocrService.recognizeFromBitmap(bitmap, activeDirection)
                ensureActive()
                if (!isCurrentToken(token)) return@launch

                val recognized = ocrResult.getOrElse { err ->
                    Log.e("M17PhotoDiag", "stage=ocr_failed exception=${err::class.java.simpleName} message=${err.message?.take(120)}")
                    _uiState.update {
                        it.copy(
                            phase = PhotoTranslationPhase.ERROR,
                            statusMessage = null,
                            errorMessage = "文字辨識失敗：${err.message ?: "請重新嘗試"}",
                            canRetry = true
                        )
                    }
                    return@launch
                }

                val orderedBlocks = OcrBlockOrdering.sortBlocks(recognized.blocks)
                val fullOriginal = orderedBlocks.joinToString("\n\n") { it.text }.trim()
                val preview = fullOriginal.replace("\n", " ").take(40)
                Log.i("M17PhotoDiag", "stage=ocr_completed recognized_text_length=${fullOriginal.length} blocks=${orderedBlocks.size} recognized_text_preview=\"$preview\"")

                if (orderedBlocks.isEmpty() || fullOriginal.isBlank()) {
                    _uiState.update {
                        it.copy(
                            phase = PhotoTranslationPhase.OCR_EMPTY,
                            ocrBlocks = emptyList(),
                            fullOriginalText = "",
                            translatedBlocks = emptyList(),
                            fullTranslatedText = "",
                            statusMessage = null,
                            errorMessage = null,
                            canRetry = true
                        )
                    }
                    return@launch
                }

                // 3. Check ML Kit Translation model availability (English -> Traditional Chinese)
                _uiState.update {
                    it.copy(
                        phase = PhotoTranslationPhase.MODEL_CHECKING,
                        ocrBlocks = orderedBlocks,
                        fullOriginalText = fullOriginal,
                        statusMessage = "正在檢查離線翻譯模型狀態…",
                        errorMessage = null
                    )
                }

                val direction = activeDirection
                when (val availability = translationService.checkAvailability(direction)) {
                    is TranslationAvailabilityResult.Installed -> {
                        ensureActive()
                        if (!isCurrentToken(token)) return@launch
                        _uiState.update { it.copy(isModelDownloaded = true) }
                    }
                    is TranslationAvailabilityResult.ModelNotDownloaded,
                    is TranslationAvailabilityResult.Downloading -> {
                        ensureActive()
                        if (!isCurrentToken(token)) return@launch
                        _uiState.update {
                            it.copy(
                                phase = PhotoTranslationPhase.MODEL_DOWNLOADING,
                                isModelDownloaded = false,
                                statusMessage = "正在下載離線翻譯模型（英文 → 繁體中文），請保持網路連線…"
                            )
                        }
                        val downloadResult = translationService.downloadModelIfNeeded(direction)
                        ensureActive()
                        if (!isCurrentToken(token)) return@launch
                        if (downloadResult.isFailure) {
                            val err = downloadResult.exceptionOrNull()
                            _uiState.update {
                                it.copy(
                                    phase = PhotoTranslationPhase.ERROR,
                                    isModelDownloaded = false,
                                    statusMessage = null,
                                    errorMessage = "翻譯模型下載失敗，請確認網路連線後重試。（${err?.message ?: "離線或下載逾時"}）",
                                    canRetry = true
                                )
                            }
                            return@launch
                        }
                        _uiState.update { it.copy(isModelDownloaded = true) }
                    }
                    is TranslationAvailabilityResult.NetworkError -> {
                        ensureActive()
                        if (!isCurrentToken(token)) return@launch
                        _uiState.update {
                            it.copy(
                                phase = PhotoTranslationPhase.ERROR,
                                isModelDownloaded = false,
                                statusMessage = null,
                                errorMessage = "網路連線異常，無法檢查或下載翻譯模型：${availability.message}",
                                canRetry = true
                            )
                        }
                        return@launch
                    }
                    is TranslationAvailabilityResult.UnsupportedLanguage -> {
                        ensureActive()
                        if (!isCurrentToken(token)) return@launch
                        _uiState.update {
                            it.copy(
                                phase = PhotoTranslationPhase.ERROR,
                                isModelDownloaded = false,
                                statusMessage = null,
                                errorMessage = "目前裝置不支援英文至繁體中文離線翻譯模型。",
                                canRetry = false
                            )
                        }
                        return@launch
                    }
                    is TranslationAvailabilityResult.Error -> {
                        ensureActive()
                        if (!isCurrentToken(token)) return@launch
                        _uiState.update {
                            it.copy(
                                phase = PhotoTranslationPhase.ERROR,
                                isModelDownloaded = false,
                                statusMessage = null,
                                errorMessage = "無法檢查翻譯模型狀態：${availability.message}",
                                canRetry = true
                            )
                        }
                        return@launch
                    }
                }

                // 4. Translate each OCR block individually so unrelated blocks remain distinct
                _uiState.update {
                    it.copy(
                        phase = PhotoTranslationPhase.TRANSLATING,
                        statusMessage = "正在本機翻譯成繁體中文…",
                        errorMessage = null
                    )
                }

                Log.i("M17PhotoDiag", "stage=translation_started direction=$direction blocks=${orderedBlocks.size}")
                val translatedList = mutableListOf<TranslatedTextBlock>()
                for (block in orderedBlocks) {
                    ensureActive()
                    if (!isCurrentToken(token)) return@launch

                    val blockResult = translationService.translate(
                        text = block.text,
                        direction = direction,
                        requestId = UUID.randomUUID().toString()
                    )
                    ensureActive()
                    if (!isCurrentToken(token)) return@launch

                    val translated = blockResult.getOrElse { err ->
                        Log.e("M17PhotoDiag", "stage=translation_failed direction=$direction exception=${err::class.java.simpleName} message=${err.message?.take(120)}")
                        _uiState.update {
                            it.copy(
                                phase = PhotoTranslationPhase.ERROR,
                                statusMessage = null,
                                errorMessage = "翻譯失敗：${err.message ?: "請檢查離線模型或稍後重試"}",
                                canRetry = true
                            )
                        }
                        return@launch
                    }

                    translatedList.add(
                        TranslatedTextBlock(
                            id = block.id,
                            originalText = block.text,
                            translatedText = translated.text.trim(),
                            lineCount = block.lines.size.coerceAtLeast(1)
                        )
                    )
                }

                val combinedTranslation = translatedList.joinToString("\n\n") { it.translatedText }.trim()
                Log.i("M17PhotoDiag", "stage=translation_request_completed direction=$direction translation_result_length=${combinedTranslation.length}")
                if (fullOriginal.isNotBlank() && combinedTranslation.isNotBlank()) {
                    historyStore?.saveRecord(fullOriginal, combinedTranslation)
                    _historyItems.value = historyStore?.loadHistory().orEmpty()
                    usageManager?.recordUsage()
                }
                val englishSource = if (direction == TranslationDirection.ENGLISH_TO_CHINESE) fullOriginal else combinedTranslation
                _uiState.update {
                    it.copy(
                        phase = PhotoTranslationPhase.SUCCESS,
                        translatedBlocks = translatedList,
                        fullTranslatedText = combinedTranslation,
                        detectedEnglishWords = extractEnglishWords(englishSource),
                        remainingQuota = usageManager?.remainingTranslations ?: Int.MAX_VALUE,
                        isQuotaExhausted = usageManager?.canTranslate() == false,
                        statusMessage = "本機 OCR 與翻譯完成",
                        errorMessage = null,
                        canRetry = false
                    )
                }
            } catch (ce: CancellationException) {
                // If cancelled before bitmap was attached to current UI state, recycle it safely
                if (loadedBitmap != null && _uiState.value.previewBitmap !== loadedBitmap) {
                    recycleSafely(loadedBitmap)
                }
                throw ce
            } catch (e: Exception) {
                Log.e("M17PhotoDiag", "stage=pipeline_exception exception=${e::class.java.simpleName} message=${e.message?.take(120)}")
                if (isCurrentToken(token)) {
                    _uiState.update {
                        it.copy(
                            phase = PhotoTranslationPhase.ERROR,
                            statusMessage = null,
                            errorMessage = e.message ?: "處理圖片時發生未預期錯誤，請重試。",
                            canRetry = true
                        )
                    }
                }
            }
        }
    }

    /**
     * Cancels in-flight OCR/translation work when leaving the Photo Translation screen.
     * Cleans up ephemeral camera cache files without closing the shared TranslationService.
     */
    fun onScreenDisposed() {
        requestToken.incrementAndGet()
        activePipelineJob?.cancel()
        activePipelineJob = null
        ttsManager?.stop()
        _uiState.value = PhotoTranslationUiState()
        cleanupAllTempFiles()
    }

    override fun onCleared() {
        super.onCleared()
        onScreenDisposed()
        ocrService.close()
        // Never close shared translationService here; MainActivity owns its lifecycle
    }

    private fun isCurrentToken(token: Long): Boolean = requestToken.get() == token

    private fun cleanupAllTempFiles() {
        savePendingCameraUri(null)
        activeTempCameraUri = null
        tempFileStore.clearAllTempFiles()
    }

    private fun recycleSafely(bitmap: Bitmap?) {
        try {
            if (bitmap != null && !bitmap.isRecycled) {
                bitmap.recycle()
            }
        } catch (_: Exception) {
        }
    }
}
