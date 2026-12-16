package com.andy.englishcoach.ui.phototranslation

import android.content.Context
import android.graphics.Bitmap
import android.net.Uri
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.billing.FakeBillingRepository
import com.andy.englishcoach.data.database.EnglishCoachDatabase
import com.andy.englishcoach.data.preference.InMemoryDailyLearningPreferences
import com.andy.englishcoach.data.preference.InMemorySettingsPreferences
import com.andy.englishcoach.data.repository.DailyLearningRepository
import com.andy.englishcoach.data.repository.QuizRepository
import com.andy.englishcoach.data.repository.ReviewRepository
import com.andy.englishcoach.phototranslation.OcrTextBlock
import com.andy.englishcoach.phototranslation.PhotoTranslationPhase
import com.andy.englishcoach.phototranslation.PhotoTranslationUiState
import com.andy.englishcoach.phototranslation.TranslatedTextBlock
import com.andy.englishcoach.ui.dashboard.DashboardScreen
import com.andy.englishcoach.ui.dashboard.DashboardViewModel
import com.andy.englishcoach.ui.theme.EnglishCoachAndroidTheme
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test

/**
 * Instrumentation Compose UI tests for Stage M4 Photo & Screenshot Translation.
 * Uses deterministic in-memory states / fakes (not real on-device ML Kit network/camera tests).
 */
class PhotoTranslationUiTest {

    @get:Rule
    val composeRule = createComposeRule()

    @Test
    fun dashboard_displaysPhotoTranslationEntryAndTriggersNavigation() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val db = Room.inMemoryDatabaseBuilder(context, EnglishCoachDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        try {
            val prefs = InMemoryDailyLearningPreferences()
            val settingsPrefs = InMemorySettingsPreferences()
            val billing = FakeBillingRepository()
            val learningRepo = DailyLearningRepository(db, prefs)
            val quizRepo = QuizRepository(db, prefs, learningRepo)
            val reviewRepo = ReviewRepository(db, prefs)
            val dashboardViewModel = DashboardViewModel(
                learningRepository = learningRepo,
                quizRepository = quizRepo,
                reviewRepository = reviewRepo,
                preferences = prefs,
                database = db,
                entitlementProvider = billing,
                settingsPreferences = settingsPrefs
            )

            var navigatedToPhotoTranslation = false
            composeRule.setContent {
                EnglishCoachAndroidTheme {
                    DashboardScreen(
                        viewModel = dashboardViewModel,
                        onStartLearning = {},
                        onStartQuiz = {},
                        onNavigateToReview = {},
                        onNavigateToPhotoTranslation = { navigatedToPhotoTranslation = true }
                    )
                }
            }

            composeRule.onNodeWithText("英文翻譯工具").performScrollTo().assertIsDisplayed()
            composeRule.onNodeWithText("口說・截圖・例句").assertIsDisplayed()
            composeRule.onNodeWithText("雙向語音即時翻譯").performScrollTo().assertIsDisplayed()
            composeRule.onNodeWithText("單字例句情境翻譯").performScrollTo().assertIsDisplayed()
            composeRule.onNodeWithText("照片截圖即時翻譯").performScrollTo().assertIsDisplayed().performClick()
            assertTrue(navigatedToPhotoTranslation)
        } finally {
            db.close()
        }
    }

    @Test
    fun photoTranslation_emptyStateShowsGalleryCameraAndPrivacyNotice() {
        var galleryClicked = false
        var cameraClicked = false

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                PhotoTranslationContent(
                    state = PhotoTranslationUiState(phase = PhotoTranslationPhase.EMPTY),
                    onNavigateBack = {},
                    onPickGallery = { galleryClicked = true },
                    onTakePhoto = { cameraClicked = true },
                    onReRecognize = {},
                    onRetry = {},
                    onCopyOriginal = {},
                    onCopyTranslation = {}
                )
            }
        }

        composeRule.onNodeWithText("關閉").assertIsDisplayed()
        composeRule.onNodeWithText("目前方向：英文 → 繁體中文").assertIsDisplayed()
        composeRule.onNodeWithText("自動偵測中").assertIsDisplayed()
        composeRule.onNodeWithText("今日免費翻譯：10 / 10").assertIsDisplayed()
        composeRule.onNodeWithText("選取或拍攝照片以開始翻譯").assertIsDisplayed()
        composeRule.onNodeWithText("相簿選取").performScrollTo().assertIsDisplayed().performClick()
        composeRule.onNodeWithText("相機拍攝").performScrollTo().assertIsDisplayed().performClick()
        assertTrue(galleryClicked)
        assertTrue(cameraClicked)
    }

    @Test
    fun photoTranslation_ocrLoadingStateDisplaysProgressCard() {
        val sampleBitmap = Bitmap.createBitmap(64, 64, Bitmap.Config.ARGB_8888)
        composeRule.setContent {
            EnglishCoachAndroidTheme {
                PhotoTranslationContent(
                    state = PhotoTranslationUiState(
                        phase = PhotoTranslationPhase.OCR_RUNNING,
                        selectedImageUri = Uri.parse("content://test/photo.jpg"),
                        previewBitmap = sampleBitmap,
                        statusMessage = "正在本機辨識圖片中的英文文字…"
                    ),
                    onNavigateBack = {},
                    onPickGallery = {},
                    onTakePhoto = {},
                    onReRecognize = {},
                    onRetry = {},
                    onCopyOriginal = {},
                    onCopyTranslation = {}
                )
            }
        }

        composeRule.onNodeWithText("正在進行 OCR 文字辨識").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("正在本機辨識圖片中的英文文字…").performScrollTo().assertIsDisplayed()
    }

    @Test
    fun photoTranslation_translatingStateShowsOcrPreviewAndTranslationLoading() {
        val sampleBitmap = Bitmap.createBitmap(64, 64, Bitmap.Config.ARGB_8888)
        composeRule.setContent {
            EnglishCoachAndroidTheme {
                PhotoTranslationContent(
                    state = PhotoTranslationUiState(
                        phase = PhotoTranslationPhase.TRANSLATING,
                        selectedImageUri = Uri.parse("content://test/photo.jpg"),
                        previewBitmap = sampleBitmap,
                        ocrBlocks = listOf(OcrTextBlock("b1", "Quarterly sales increased by 15%.")),
                        fullOriginalText = "Quarterly sales increased by 15%.",
                        statusMessage = "正在本機翻譯成繁體中文…"
                    ),
                    onNavigateBack = {},
                    onPickGallery = {},
                    onTakePhoto = {},
                    onReRecognize = {},
                    onRetry = {},
                    onCopyOriginal = {},
                    onCopyTranslation = {}
                )
            }
        }

        composeRule.onNodeWithText("正在翻譯為繁體中文").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("Quarterly sales increased by 15%.").performScrollTo().assertIsDisplayed()
    }

    @Test
    fun photoTranslation_successStateDisplaysMultipleBlocksAndCopyActions() {
        val sampleBitmap = Bitmap.createBitmap(64, 64, Bitmap.Config.ARGB_8888)
        var copiedOriginal = false
        var copiedTranslation = false

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                PhotoTranslationContent(
                    state = PhotoTranslationUiState(
                        phase = PhotoTranslationPhase.SUCCESS,
                        selectedImageUri = Uri.parse("content://test/photo.jpg"),
                        previewBitmap = sampleBitmap,
                        ocrBlocks = listOf(
                            OcrTextBlock("b1", "Departure Gate B12"),
                            OcrTextBlock("b2", "Boarding starts at 10:30 AM.")
                        ),
                        fullOriginalText = "Departure Gate B12\n\nBoarding starts at 10:30 AM.",
                        translatedBlocks = listOf(
                            TranslatedTextBlock("b1", "Departure Gate B12", "登機門 B12"),
                            TranslatedTextBlock("b2", "Boarding starts at 10:30 AM.", "上午 10:30 開始登機。")
                        ),
                        fullTranslatedText = "登機門 B12\n\n上午 10:30 開始登機。"
                    ),
                    onNavigateBack = {},
                    onPickGallery = {},
                    onTakePhoto = {},
                    onReRecognize = {},
                    onRetry = {},
                    onCopyOriginal = { copiedOriginal = true },
                    onCopyTranslation = { copiedTranslation = true }
                )
            }
        }

        composeRule.onNodeWithText("翻譯結果（2 個區塊）").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("Departure Gate B12").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("登機門 B12").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("Boarding starts at 10:30 AM.").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("上午 10:30 開始登機。").performScrollTo().assertIsDisplayed()

        composeRule.onNodeWithText("複製原文").performScrollTo().performClick()
        composeRule.onNodeWithText("複製翻譯").performScrollTo().performClick()
        assertTrue(copiedOriginal)
        assertTrue(copiedTranslation)
    }

    @Test
    fun photoTranslation_errorStateShowsMessageAndInvokesRetry() {
        var retried = false
        val sampleBitmap = Bitmap.createBitmap(64, 64, Bitmap.Config.ARGB_8888)

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                PhotoTranslationContent(
                    state = PhotoTranslationUiState(
                        phase = PhotoTranslationPhase.ERROR,
                        selectedImageUri = Uri.parse("content://test/photo.jpg"),
                        previewBitmap = sampleBitmap,
                        errorMessage = "翻譯模型下載失敗，請確認網路連線後重試。",
                        canRetry = true
                    ),
                    onNavigateBack = {},
                    onPickGallery = {},
                    onTakePhoto = {},
                    onReRecognize = {},
                    onRetry = { retried = true },
                    onCopyOriginal = {},
                    onCopyTranslation = {}
                )
            }
        }

        composeRule.onNodeWithText("處理未完成").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("翻譯模型下載失敗，請確認網路連線後重試。").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("重試").performScrollTo().performClick()
        assertTrue(retried)
    }
}
