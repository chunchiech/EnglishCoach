package com.andy.englishcoach.ui.reading

import android.content.Context
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithContentDescription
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
import com.andy.englishcoach.reading.AssetToeicReadingRepository
import com.andy.englishcoach.reading.InMemoryToeicReadingRecordStore
import com.andy.englishcoach.reading.ReadingHubUiState
import com.andy.englishcoach.reading.ReadingPassageKind
import com.andy.englishcoach.reading.ToeicReadingViewModel
import com.andy.englishcoach.ui.dashboard.DashboardScreen
import com.andy.englishcoach.ui.dashboard.DashboardViewModel
import com.andy.englishcoach.ui.theme.EnglishCoachAndroidTheme
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test

class ToeicReadingUiTest {

    @get:Rule
    val composeRule = createComposeRule()

    private lateinit var context: Context
    private lateinit var repository: AssetToeicReadingRepository
    private lateinit var recordStore: InMemoryToeicReadingRecordStore
    private lateinit var viewModel: ToeicReadingViewModel

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        repository = AssetToeicReadingRepository(context)
        recordStore = InMemoryToeicReadingRecordStore()
        viewModel = ToeicReadingViewModel(repository, recordStore)
    }

    @Test
    fun dashboard_displaysToeicReadingEntryAndTriggersNavigation() {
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
            val dashboardVm = DashboardViewModel(
                learningRepository = learningRepo,
                quizRepository = quizRepo,
                reviewRepository = reviewRepo,
                preferences = prefs,
                database = db,
                entitlementProvider = billing,
                settingsPreferences = settingsPrefs
            )

            var openedReading = false
            composeRule.setContent {
                EnglishCoachAndroidTheme {
                    DashboardScreen(
                        viewModel = dashboardVm,
                        onStartLearning = {},
                        onStartQuiz = {},
                        onNavigateToReview = {},
                        onNavigateToReading = { openedReading = true }
                    )
                }
            }

            composeRule.onNodeWithText("TOEIC 閱讀訓練").performScrollTo().assertIsDisplayed().performClick()
            assertTrue(openedReading)
        } finally {
            db.close()
        }
    }

    @Test
    fun readingDashboard_displaysAllPartsAndPart7Filters() {
        composeRule.setContent {
            EnglishCoachAndroidTheme {
                ToeicReadingFlowScreen(
                    viewModel = viewModel,
                    onNavigateBackToMain = {}
                )
            }
        }

        composeRule.onNodeWithText("英文閱讀測驗").assertIsDisplayed()
        composeRule.onNodeWithText("Part 5 句子填空").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("Part 6 段落填空（20 篇・共 80 題）").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("Part 7 閱讀理解（30 組・共 106 題）").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("單篇 (20)").performScrollTo().performClick()
        composeRule.onNodeWithText("雙篇 (7)").performScrollTo().performClick()
        composeRule.onNodeWithText("三篇 (3)").performScrollTo().performClick()
    }

    @Test
    fun part5Practice_answerSubmissionDisplaysExplanationAndPersistsAcrossBack() {
        composeRule.setContent {
            EnglishCoachAndroidTheme {
                ToeicReadingFlowScreen(
                    viewModel = viewModel,
                    onNavigateBackToMain = {}
                )
            }
        }

        composeRule.onNodeWithText("開始 Part 5").performScrollTo().performClick()
        val firstQ = viewModel.practiceState.value.currentQuestion!!
        val correctText = firstQ.options[firstQ.correctAnswer]

        composeRule.onNodeWithText(correctText).performScrollTo().performClick()
        composeRule.onNodeWithText("確認送出答案").performClick()

        composeRule.onNodeWithText("💡 解題關鍵策略：").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("選項逐項剖析：").performScrollTo().assertIsDisplayed()

        // Navigate back to Reading Dashboard -> persisted practiced count remains visible
        composeRule.onNodeWithContentDescription("返回").performClick()
        composeRule.onAllNodesWithText("1 題")[0].performScrollTo().assertIsDisplayed()
    }

    @Test
    fun part6Practice_displaysPassageBlanksAndCompletesWithScore() {
        val firstUnit = repository.getPart6Units().first()
        viewModel.startPart6Unit(firstUnit.id)

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                ToeicReadingFlowScreen(
                    viewModel = viewModel,
                    onNavigateBackToMain = {}
                )
            }
        }

        composeRule.onNodeWithText(firstUnit.passages.first().title).performScrollTo().assertIsDisplayed()

        // Answer all 4 questions of the passage
        firstUnit.questions.forEachIndexed { idx, q ->
            composeRule.onNodeWithText(q.options[q.correctAnswer]).performScrollTo().performClick()
            composeRule.onNodeWithText("確認送出答案").performClick()
            val actionLabel = if (idx < firstUnit.questions.lastIndex) "下一題" else "查看本次成績"
            composeRule.onNodeWithText(actionLabel).performClick()
        }

        composeRule.onNodeWithText("完成本次閱讀練習！").assertIsDisplayed()
        composeRule.onNodeWithText("答對 4 / 4 題（100%）").assertIsDisplayed()
    }

    @Test
    fun part7SingleDoubleAndTriplePassagesSupportTabSwitchingWithoutLosingSelection() {
        // 1. Single passage
        val single = repository.getPart7Units().first { it.passageKind == ReadingPassageKind.SINGLE }
        viewModel.startPart7Unit(single.id)

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                ToeicReadingFlowScreen(
                    viewModel = viewModel,
                    onNavigateBackToMain = {}
                )
            }
        }
        composeRule.onNodeWithText(single.passages.first().title).performScrollTo().assertIsDisplayed()

        // 2. Double passage (including M7 Purchase Order + Invoice unit): select option then switch passage tab -> selection preserved
        val doubleUnit = repository.getPart7Units().first { it.id == "p7_unit_29" }
        composeRule.runOnIdle { viewModel.startPart7Unit(doubleUnit.id) }
        val q0 = doubleUnit.questions.first()
        composeRule.onNodeWithText(q0.options[1]).performScrollTo().performClick()
        composeRule.onNodeWithText("文章 2・${doubleUnit.passages[1].typeDisplayName}").performScrollTo().performClick()
        assertEquals(1, viewModel.practiceState.value.activePassageIndex)
        assertEquals(1, viewModel.practiceState.value.currentSelectedOption)

        // 3. Triple passage: all 3 tabs available
        val tripleUnit = repository.getPart7Units().first { it.passageKind == ReadingPassageKind.TRIPLE }
        composeRule.runOnIdle { viewModel.startPart7Unit(tripleUnit.id) }
        composeRule.onNodeWithText("文章 3・${tripleUnit.passages[2].typeDisplayName}").performScrollTo().performClick()
        assertEquals(2, viewModel.practiceState.value.activePassageIndex)
    }

    @Test
    fun wrongAnswerReviewAndStatisticsScreenDisplayAccurateData() {
        val q = repository.getPart5Questions().first()
        recordStore.recordQuestionAttempt(q, (q.correctAnswer + 1) % 4)
        viewModel.refreshDashboard()
        viewModel.openStatistics()

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                ToeicReadingFlowScreen(
                    viewModel = viewModel,
                    onNavigateBackToMain = {}
                )
            }
        }

        composeRule.onNodeWithText("閱讀學習統計").assertIsDisplayed()
        composeRule.onNodeWithText("常錯考點分析").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("立即複習 1 題待加強錯題").performScrollTo().performClick()
        composeRule.onNodeWithText("錯題複習（1 題）").assertIsDisplayed()
    }

    @Test
    fun readingDashboard_loadingEmptyAndErrorStatesRenderCleanly() {
        composeRule.setContent {
            EnglishCoachAndroidTheme {
                ReadingDashboardContent(
                    state = ReadingHubUiState(isLoading = false, isEmpty = false, errorMessage = "題庫讀取失敗"),
                    onNavigateBack = {},
                    onRetryLoad = {},
                    onStartPart5 = {},
                    onStartPart6Unit = {},
                    onStartPart7Unit = {},
                    onSelectPart7Filter = {},
                    onOpenWrongReview = {},
                    onOpenStatistics = {}
                )
            }
        }

        composeRule.onNodeWithText("閱讀題庫載入失敗").assertIsDisplayed()
        composeRule.onNodeWithText("重新載入").assertIsDisplayed()
    }

    @Test
    fun readingDashboard_loadingStateDisplaysSpinner() {
        composeRule.setContent {
            EnglishCoachAndroidTheme {
                ReadingDashboardContent(
                    state = ReadingHubUiState(isLoading = true),
                    onNavigateBack = {},
                    onRetryLoad = {},
                    onStartPart5 = {},
                    onStartPart6Unit = {},
                    onStartPart7Unit = {},
                    onSelectPart7Filter = {},
                    onOpenWrongReview = {},
                    onOpenStatistics = {}
                )
            }
        }
        composeRule.onNodeWithText("載入閱讀題庫中…").assertIsDisplayed()
    }

    @Test
    fun readingDashboard_emptyStateDisplaysFriendlyNotice() {
        composeRule.setContent {
            EnglishCoachAndroidTheme {
                ReadingDashboardContent(
                    state = ReadingHubUiState(isLoading = false, isEmpty = true),
                    onNavigateBack = {},
                    onRetryLoad = {},
                    onStartPart5 = {},
                    onStartPart6Unit = {},
                    onStartPart7Unit = {},
                    onSelectPart7Filter = {},
                    onOpenWrongReview = {},
                    onOpenStatistics = {}
                )
            }
        }
        composeRule.onNodeWithText("目前尚無可用的閱讀題庫").assertIsDisplayed()
    }

    @Test
    fun timedExamMode_hidesAnswersDuringExamAndShowsResultAndReviewAfterSubmit() {
        composeRule.setContent {
            EnglishCoachAndroidTheme {
                ToeicReadingFlowScreen(
                    viewModel = viewModel,
                    onNavigateBackToMain = {}
                )
            }
        }

        // Switch to Timed Exam mode on Reading Dashboard
        composeRule.onNodeWithText("限時測驗").performScrollTo().performClick()
        composeRule.onNodeWithText("開始綜合限時模擬測驗（Part 5–7・15 分鐘）").performScrollTo().performClick()

        // Verify Exam Mode active & answers/explanations are NOT leaked during active exam
        composeRule.onNodeWithText("限時測驗模式").assertIsDisplayed()
        composeRule.onNodeWithText("💡 詳細解析").assertDoesNotExist()

        // Select option on Question 1
        val q0 = viewModel.examState.value!!.questions.first()
        composeRule.onNodeWithText(q0.options[q0.correctAnswer]).performScrollTo().performClick()
        // Still no explanation revealed before submitting
        composeRule.onNodeWithText("💡 詳細解析").assertDoesNotExist()

        // Tap Submit -> Confirmation Dialog -> Confirm Submit
        composeRule.onNodeWithText("交卷").performClick()
        composeRule.onNodeWithText("確認交卷？").assertIsDisplayed()
        composeRule.onNodeWithText("確定交卷").performClick()

        // Exam Result screen shows breakdown and Detailed Review button
        composeRule.onNodeWithText("限時測驗成績").assertIsDisplayed()
        composeRule.onNodeWithText("各題型作答表現").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("檢視全部詳解與逐選項解析").performScrollTo().performClick()

        // Detailed Review unlocks explanation
        composeRule.onNodeWithText("測驗詳解檢視").assertIsDisplayed()
        composeRule.onNodeWithText("💡 詳細解析").performScrollTo().assertIsDisplayed()
    }

    @Test
    fun timedExamMode_preservesDoublePassageTabsWithoutLeakingTranslation() {
        viewModel.startUnitTimedExam("p7_unit_29", durationSeconds = 300)

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                ToeicReadingFlowScreen(
                    viewModel = viewModel,
                    onNavigateBackToMain = {}
                )
            }
        }

        // During active exam, translation toggle must NOT be displayed
        composeRule.onNodeWithText("顯示全文翻譯").assertDoesNotExist()
        // Switch from Passage 1 (Purchase Order) to Passage 2 (Invoice)
        composeRule.onNodeWithText("文章 2・發票／單據").performScrollTo().performClick()
        assertEquals(1, viewModel.examState.value!!.activePassageIndex)

        // Submit and verify translation toggle unlocks in Detailed Review
        composeRule.runOnIdle {
            viewModel.submitExam(autoSubmitted = true)
            viewModel.openExamDetailedReview(0)
        }
        composeRule.onNodeWithText("顯示全文翻譯").performScrollTo().assertIsDisplayed()
    }
}
