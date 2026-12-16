package com.andy.englishcoach.phototranslation

import android.content.Context
import android.graphics.Bitmap
import android.net.Uri
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.translation.engine.TranslationService
import com.andy.englishcoach.translation.model.TranslationAvailabilityResult
import com.andy.englishcoach.translation.model.TranslationDirection
import com.andy.englishcoach.translation.model.TranslationResult
import kotlinx.coroutines.CompletableDeferred
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.shadows.ShadowLooper

private class FakePhotoImageLoader : PhotoImageLoader {
    var loadCallCount = 0
    var failWith: Throwable? = null
    var pendingByUri = mutableMapOf<String, CompletableDeferred<Result<Bitmap>>>()

    override suspend fun loadNormalizedBitmap(uri: Uri, maxDimensionPx: Int): Result<Bitmap> {
        loadCallCount++
        pendingByUri[uri.toString()]?.let { return it.await() }
        failWith?.let { return Result.failure(it) }
        return Result.success(Bitmap.createBitmap(64, 64, Bitmap.Config.ARGB_8888))
    }
}

private class FakePhotoOcrService : PhotoOcrService {
    var recognizeCallCount = 0
    var closeCallCount = 0
    var nextResult: Result<OcrRecognitionResult> = Result.success(
        OcrRecognitionResult(
            fullText = "Welcome to the conference.",
            blocks = listOf(
                OcrTextBlock(
                    id = "b1",
                    text = "Welcome to the conference.",
                    lines = listOf(OcrLine("Welcome to the conference.")),
                    boundingBox = OcrBoundingBox(0, 0, 200, 30)
                )
            )
        )
    )
    var suspendedDeferred: CompletableDeferred<Result<OcrRecognitionResult>>? = null
    var onRecognize: (suspend (Bitmap) -> Result<OcrRecognitionResult>)? = null

    override suspend fun recognizeFromBitmap(bitmap: Bitmap): Result<OcrRecognitionResult> {
        recognizeCallCount++
        onRecognize?.let { return it(bitmap) }
        suspendedDeferred?.let { return it.await() }
        return nextResult
    }

    override fun close() {
        closeCallCount++
    }
}

private class FakePhotoTranslationService : TranslationService {
    override val isMock: Boolean = true

    var availabilityResult: TranslationAvailabilityResult = TranslationAvailabilityResult.Installed
    var downloadResult: Result<Unit> = Result.success(Unit)
    var downloadCallCount = 0
    var closeCallCount = 0
    val translatedInputs = mutableListOf<String>()
    var failTranslationWith: Throwable? = null
    var translateMapper: (String) -> String = { "繁中：$it" }
    var downloadDeferred: CompletableDeferred<Result<Unit>>? = null
    var translateDeferred: CompletableDeferred<Result<TranslationResult>>? = null

    override suspend fun checkAvailability(direction: TranslationDirection): TranslationAvailabilityResult {
        return availabilityResult
    }

    override suspend fun downloadModelIfNeeded(
        direction: TranslationDirection,
        onProgress: ((Float) -> Unit)?
    ): Result<Unit> {
        downloadCallCount++
        downloadDeferred?.let { return it.await() }
        return downloadResult
    }

    override suspend fun translate(
        text: String,
        direction: TranslationDirection,
        requestId: String
    ): Result<TranslationResult> {
        translatedInputs.add(text)
        translateDeferred?.let { return it.await() }
        failTranslationWith?.let { return Result.failure(it) }
        return Result.success(
            TranslationResult(
                text = translateMapper(text),
                isMock = true,
                sourceLanguage = direction.sourceLanguageTag,
                targetLanguage = direction.targetLanguageTag,
                requestId = requestId
            )
        )
    }

    override fun close() {
        closeCallCount++
    }
}

private class FakePhotoTempFileStore : PhotoTempFileStore {
    var counter = 0
    val createdUris = mutableListOf<Uri>()
    val deletedUris = mutableListOf<Uri>()
    var clearAllCount = 0

    override fun createTempCaptureUri(): Result<Uri> {
        counter++
        val uri = Uri.parse("content://com.andy.englishcoach.fileprovider/photo_translation_cache/cap_$counter.jpg")
        createdUris.add(uri)
        return Result.success(uri)
    }

    override fun deleteTempUri(uri: Uri?) {
        if (uri != null) deletedUris.add(uri)
    }

    override fun clearAllTempFiles() {
        clearAllCount++
    }
}

@RunWith(RobolectricTestRunner::class)
class PhotoTranslationViewModelTest {

    private lateinit var context: Context
    private lateinit var imageLoader: FakePhotoImageLoader
    private lateinit var ocrService: FakePhotoOcrService
    private lateinit var translationService: FakePhotoTranslationService
    private lateinit var tempStore: FakePhotoTempFileStore
    private lateinit var viewModel: PhotoTranslationViewModel

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        imageLoader = FakePhotoImageLoader()
        ocrService = FakePhotoOcrService()
        translationService = FakePhotoTranslationService()
        tempStore = FakePhotoTempFileStore()
        viewModel = PhotoTranslationViewModel(
            ocrService = ocrService,
            translationService = translationService,
            imageLoader = imageLoader,
            tempFileStore = tempStore
        )
    }

    @Test
    fun ocrAndTranslationSuccessPopulatesOrderedBlocksAndFullTranslation() {
        ocrService.nextResult = Result.success(
            OcrRecognitionResult(
                fullText = "Second block\nFirst block",
                blocks = listOf(
                    OcrTextBlock("b2", "Bottom paragraph.", boundingBox = OcrBoundingBox(10, 140, 300, 180)),
                    OcrTextBlock("b1", "Top headline.", boundingBox = OcrBoundingBox(10, 20, 300, 60))
                )
            )
        )

        viewModel.onGalleryImageSelected(Uri.parse("content://media/picker/1"))
        ShadowLooper.idleMainLooper()

        val state = viewModel.uiState.value
        assertEquals(PhotoTranslationPhase.SUCCESS, state.phase)
        assertEquals(2, state.translatedBlocks.size)
        assertEquals("Top headline.", state.translatedBlocks[0].originalText)
        assertEquals("繁中：Top headline.", state.translatedBlocks[0].translatedText)
        assertEquals("Bottom paragraph.", state.translatedBlocks[1].originalText)
        assertEquals("繁中：Bottom paragraph.", state.translatedBlocks[1].translatedText)
        assertEquals(listOf("Top headline.", "Bottom paragraph."), translationService.translatedInputs)
        assertEquals("Top headline.\n\nBottom paragraph.", state.fullOriginalText)
        assertEquals("繁中：Top headline.\n\n繁中：Bottom paragraph.", state.fullTranslatedText)
    }

    @Test
    fun ocrBlockOrderingSortsTopToBottomThenLeftToRightWithoutMerging() {
        val blocks = listOf(
            OcrTextBlock("r2_right", "Row 2 Right", boundingBox = OcrBoundingBox(220, 120, 400, 160)),
            OcrTextBlock("r1_right", "Row 1 Right", boundingBox = OcrBoundingBox(210, 22, 390, 58)),
            OcrTextBlock("r2_left", "Row 2 Left", boundingBox = OcrBoundingBox(20, 125, 180, 162)),
            OcrTextBlock("r1_left", "Row 1 Left", boundingBox = OcrBoundingBox(15, 20, 180, 55)),
            OcrTextBlock("blank", "   ", boundingBox = OcrBoundingBox(0, 0, 10, 10))
        )

        val sorted = OcrBlockOrdering.sortBlocks(blocks)
        assertEquals(
            listOf("Row 1 Left", "Row 1 Right", "Row 2 Left", "Row 2 Right"),
            sorted.map { it.text }
        )
    }

    @Test
    fun ocrEmptyBlocksTransitionsToOcrEmptyFriendlyState() {
        ocrService.nextResult = Result.success(OcrRecognitionResult(fullText = "", blocks = emptyList()))

        viewModel.onGalleryImageSelected(Uri.parse("content://media/picker/empty"))
        ShadowLooper.idleMainLooper()

        val state = viewModel.uiState.value
        assertEquals(PhotoTranslationPhase.OCR_EMPTY, state.phase)
        assertTrue(state.translatedBlocks.isEmpty())
        assertTrue(translationService.translatedInputs.isEmpty())
    }

    @Test
    fun blankWhitespaceOnlyOcrTextIsTreatedAsOcrEmpty() {
        ocrService.nextResult = Result.success(
            OcrRecognitionResult(
                fullText = "   \n  ",
                blocks = listOf(OcrTextBlock("b1", "   \t  "))
            )
        )

        viewModel.onGalleryImageSelected(Uri.parse("content://media/picker/blank"))
        ShadowLooper.idleMainLooper()

        assertEquals(PhotoTranslationPhase.OCR_EMPTY, viewModel.uiState.value.phase)
        assertTrue(translationService.translatedInputs.isEmpty())
    }

    @Test
    fun ocrFailureTransitionsToErrorWithRetry() {
        ocrService.nextResult = Result.failure(RuntimeException("OCR engine failure"))

        viewModel.onGalleryImageSelected(Uri.parse("content://media/picker/fail_ocr"))
        ShadowLooper.idleMainLooper()

        val state = viewModel.uiState.value
        assertEquals(PhotoTranslationPhase.ERROR, state.phase)
        assertTrue(state.canRetry)
        assertTrue(state.errorMessage!!.contains("文字辨識失敗"))
        assertTrue(translationService.translatedInputs.isEmpty())
    }

    @Test
    fun invalidOrEmptyUriShowsFriendlyErrorWithoutCallingOcr() {
        viewModel.onGalleryImageSelected(Uri.EMPTY)
        ShadowLooper.idleMainLooper()

        val state = viewModel.uiState.value
        assertEquals(PhotoTranslationPhase.ERROR, state.phase)
        assertFalse(state.canRetry)
        assertEquals(0, imageLoader.loadCallCount)
        assertEquals(0, ocrService.recognizeCallCount)
    }

    @Test
    fun imageLoaderFailureShowsErrorAndDoesNotRunOcr() {
        imageLoader.failWith = IllegalArgumentException("不支援的圖片格式或圖片已損毀")

        viewModel.onGalleryImageSelected(Uri.parse("content://media/picker/corrupt"))
        ShadowLooper.idleMainLooper()

        val state = viewModel.uiState.value
        assertEquals(PhotoTranslationPhase.ERROR, state.phase)
        assertEquals("不支援的圖片格式或圖片已損毀", state.errorMessage)
        assertEquals(0, ocrService.recognizeCallCount)
    }

    @Test
    fun modelNotDownloadedEntersDownloadingStateAndThenTranslates() {
        val downloadGate = CompletableDeferred<Result<Unit>>()
        translationService.availabilityResult = TranslationAvailabilityResult.ModelNotDownloaded
        translationService.downloadDeferred = downloadGate

        viewModel.onGalleryImageSelected(Uri.parse("content://media/picker/model_dl"))
        ShadowLooper.idleMainLooper()

        assertEquals(PhotoTranslationPhase.MODEL_DOWNLOADING, viewModel.uiState.value.phase)
        assertEquals(false, viewModel.uiState.value.isModelDownloaded)
        assertEquals(1, translationService.downloadCallCount)

        downloadGate.complete(Result.success(Unit))
        ShadowLooper.idleMainLooper()

        val finalState = viewModel.uiState.value
        assertEquals(PhotoTranslationPhase.SUCCESS, finalState.phase)
        assertEquals(true, finalState.isModelDownloaded)
        assertEquals(1, finalState.translatedBlocks.size)
    }

    @Test
    fun modelDownloadFailureStopsBeforeTranslationAndNeverFakesResult() {
        translationService.availabilityResult = TranslationAvailabilityResult.ModelNotDownloaded
        translationService.downloadResult = Result.failure(RuntimeException("Offline network"))

        viewModel.onGalleryImageSelected(Uri.parse("content://media/picker/dl_fail"))
        ShadowLooper.idleMainLooper()

        val state = viewModel.uiState.value
        assertEquals(PhotoTranslationPhase.ERROR, state.phase)
        assertTrue(state.canRetry)
        assertEquals(false, state.isModelDownloaded)
        assertTrue(state.errorMessage!!.contains("翻譯模型下載失敗"))
        assertTrue(translationService.translatedInputs.isEmpty())
    }

    @Test
    fun translationFailureTransitionsToErrorWithoutFakingTranslation() {
        translationService.failTranslationWith = RuntimeException("Translator unavailable")

        viewModel.onGalleryImageSelected(Uri.parse("content://media/picker/tr_fail"))
        ShadowLooper.idleMainLooper()

        val state = viewModel.uiState.value
        assertEquals(PhotoTranslationPhase.ERROR, state.phase)
        assertTrue(state.canRetry)
        assertTrue(state.errorMessage!!.contains("翻譯失敗"))
        assertTrue(state.translatedBlocks.isEmpty())
    }

    @Test
    fun rapidImageSwitchCancelsOldJobAndPreventsStaleOverwrite() {
        val firstOcrDeferred = CompletableDeferred<Result<OcrRecognitionResult>>()
        val secondOcrDeferred = CompletableDeferred<Result<OcrRecognitionResult>>()
        var callIndex = 0
        ocrService.onRecognize = {
            callIndex++
            if (callIndex == 1) firstOcrDeferred.await() else secondOcrDeferred.await()
        }

        val uri1 = Uri.parse("content://media/picker/img_1")
        val uri2 = Uri.parse("content://media/picker/img_2")

        viewModel.onGalleryImageSelected(uri1)
        ShadowLooper.idleMainLooper()
        assertEquals(PhotoTranslationPhase.OCR_RUNNING, viewModel.uiState.value.phase)

        // Rapidly switch to second image before first OCR completes
        viewModel.onGalleryImageSelected(uri2)
        ShadowLooper.idleMainLooper()

        // Complete the NEW image first
        secondOcrDeferred.complete(
            Result.success(
                OcrRecognitionResult("New image text", listOf(OcrTextBlock("new", "New image text")))
            )
        )
        ShadowLooper.idleMainLooper()
        assertEquals(PhotoTranslationPhase.SUCCESS, viewModel.uiState.value.phase)
        assertEquals("New image text", viewModel.uiState.value.fullOriginalText)

        // Even if old deferred resolves late, it MUST NOT overwrite the newer image's result
        firstOcrDeferred.complete(
            Result.success(
                OcrRecognitionResult("Stale old text", listOf(OcrTextBlock("old", "Stale old text")))
            )
        )
        ShadowLooper.idleMainLooper()
        assertEquals(uri2, viewModel.uiState.value.selectedImageUri)
        assertEquals("New image text", viewModel.uiState.value.fullOriginalText)
        assertEquals("繁中：New image text", viewModel.uiState.value.fullTranslatedText)
    }

    @Test
    fun duplicateReRecognizeClickWhileBusyIsIgnored() {
        val ocrGate = CompletableDeferred<Result<OcrRecognitionResult>>()
        ocrService.suspendedDeferred = ocrGate

        viewModel.onGalleryImageSelected(Uri.parse("content://media/picker/busy"))
        ShadowLooper.idleMainLooper()
        assertTrue(viewModel.uiState.value.isBusy)

        // Rapid duplicate re-recognize taps while busy must be ignored
        viewModel.reRecognizeCurrentImage()
        viewModel.reRecognizeCurrentImage()
        ShadowLooper.idleMainLooper()
        assertEquals(1, ocrService.recognizeCallCount)

        ocrGate.complete(
            Result.success(OcrRecognitionResult("Ready", listOf(OcrTextBlock("b1", "Ready"))))
        )
        ShadowLooper.idleMainLooper()
        assertEquals(PhotoTranslationPhase.SUCCESS, viewModel.uiState.value.phase)

        // Once idle, re-recognize runs normally
        ocrService.suspendedDeferred = null
        viewModel.reRecognizeCurrentImage()
        ShadowLooper.idleMainLooper()
        assertEquals(2, ocrService.recognizeCallCount)
    }

    @Test
    fun cancelGalleryAndCameraCleansUpTempFileWithoutCorruptingState() {
        // 1. Gallery cancel in EMPTY state keeps EMPTY state
        viewModel.onGalleryImageSelected(null)
        assertEquals(PhotoTranslationPhase.EMPTY, viewModel.uiState.value.phase)

        // 2. Camera capture cancelled deletes pending temp file and never fakes success
        val tempUri = viewModel.prepareCameraCaptureUri()
        assertNotNull(tempUri)
        viewModel.onCameraCaptureResult(false)
        assertEquals(listOf(tempUri), tempStore.deletedUris)
        assertEquals(PhotoTranslationPhase.EMPTY, viewModel.uiState.value.phase)
        assertEquals(0, ocrService.recognizeCallCount)
    }

    @Test
    fun screenDisposalCancelsActiveWorkClearsTempFilesAndPreservesSharedTranslation() {
        val ocrGate = CompletableDeferred<Result<OcrRecognitionResult>>()
        ocrService.suspendedDeferred = ocrGate

        val camUri = viewModel.prepareCameraCaptureUri()
        assertNotNull(camUri)
        viewModel.onCameraCaptureResult(true)
        ShadowLooper.idleMainLooper()
        assertEquals(PhotoTranslationPhase.OCR_RUNNING, viewModel.uiState.value.phase)

        // Leave screen mid-OCR
        viewModel.onScreenDisposed()
        ShadowLooper.idleMainLooper()

        assertEquals(PhotoTranslationPhase.EMPTY, viewModel.uiState.value.phase)
        assertNull(viewModel.uiState.value.previewBitmap)
        assertTrue(tempStore.clearAllCount >= 1)
        // Shared TranslationService must NEVER be closed on screen disposal
        assertEquals(0, translationService.closeCallCount)

        // Late OCR completion after screen exit must NOT trigger translation or mutate state
        ocrGate.complete(
            Result.success(OcrRecognitionResult("Should ignore", listOf(OcrTextBlock("b1", "Should ignore"))))
        )
        ShadowLooper.idleMainLooper()
        assertEquals(PhotoTranslationPhase.EMPTY, viewModel.uiState.value.phase)
        assertTrue(translationService.translatedInputs.isEmpty())
    }

    @Test
    fun safeImageLoaderComputesPowerOfTwoDownsamplingToPreventOom() {
        val loader = SafePhotoImageLoader(context)
        assertEquals(1, loader.calculateInSampleSize(1200, 900, 1600))
        assertEquals(2, loader.calculateInSampleSize(4032, 3024, 1600))
        assertEquals(4, loader.calculateInSampleSize(8000, 6000, 1600))
    }

    @Test
    fun clearSelectionAndDisposeNeverSynchronouslyRecycleUiExposedBitmap() {
        viewModel.onGalleryImageSelected(Uri.parse("content://media/external/images/media/77"))
        ShadowLooper.idleMainLooper()
        val exposedBitmap = viewModel.uiState.value.previewBitmap
        assertNotNull(exposedBitmap)

        // Clearing selection must detach bitmap from UI state WITHOUT calling bitmap.recycle() synchronously
        viewModel.clearSelection()
        assertNull(viewModel.uiState.value.previewBitmap)
        assertFalse("UI-exposed bitmap must not be synchronously recycled while Compose may render it", exposedBitmap!!.isRecycled)
    }

    @Test
    fun photoTranslationSavesHistoryAndSupportsEditRetranslateAndPendingCameraPersistence() {
        val historyStore = InMemoryPhotoTranslationHistoryStore()
        val camPrefs = context.getSharedPreferences("test_photo_cam_prefs", Context.MODE_PRIVATE)
        camPrefs.edit().clear().commit()

        val vmWithHistory = PhotoTranslationViewModel(
            ocrService = ocrService,
            translationService = translationService,
            imageLoader = imageLoader,
            tempFileStore = tempStore,
            historyStore = historyStore,
            pendingCameraPrefs = camPrefs
        )

        // 1. Successful photo translation saves text-only history
        vmWithHistory.onGalleryImageSelected(Uri.parse("content://media/external/images/media/88"))
        ShadowLooper.idleMainLooper()
        assertEquals(PhotoTranslationPhase.SUCCESS, vmWithHistory.uiState.value.phase)
        assertEquals(1, vmWithHistory.historyItems.value.size)

        // 2. Edit original text and re-translate
        vmWithHistory.applyEditedTextAndRetranslate("Updated business sentence.")
        ShadowLooper.idleMainLooper()
        assertEquals(PhotoTranslationPhase.SUCCESS, vmWithHistory.uiState.value.phase)
        assertEquals("Updated business sentence.", vmWithHistory.uiState.value.fullOriginalText)
        assertEquals("繁中：Updated business sentence.", vmWithHistory.uiState.value.fullTranslatedText)
        assertEquals(2, vmWithHistory.historyItems.value.size)

        // 3. Delete single and clear history
        val firstId = vmWithHistory.historyItems.value.first().id
        vmWithHistory.deleteHistoryItem(firstId)
        assertEquals(1, vmWithHistory.historyItems.value.size)
        vmWithHistory.clearHistory()
        assertTrue(vmWithHistory.historyItems.value.isEmpty())

        // 4. Pending camera URI survives ViewModel recreation
        val preparedUri = vmWithHistory.prepareCameraCaptureUri()
        assertNotNull(preparedUri)
        val recreatedVm = PhotoTranslationViewModel(
            ocrService = ocrService,
            translationService = translationService,
            imageLoader = imageLoader,
            tempFileStore = tempStore,
            historyStore = historyStore,
            pendingCameraPrefs = camPrefs
        )
        recreatedVm.onCameraCaptureResult(true)
        ShadowLooper.idleMainLooper()
        assertEquals(PhotoTranslationPhase.SUCCESS, recreatedVm.uiState.value.phase)
        assertEquals(preparedUri, recreatedVm.uiState.value.selectedImageUri)
    }
}
