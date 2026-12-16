package com.andy.englishcoach.ui.learning

import android.content.Context
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.billing.FakeBillingRepository
import com.andy.englishcoach.billing.PremiumEntitlement
import com.andy.englishcoach.data.database.EnglishCoachDatabase
import com.andy.englishcoach.data.database.VocabularyDatabaseInitializer
import com.andy.englishcoach.data.database.entity.VocabularyEntity
import com.andy.englishcoach.data.database.entity.WordProgressEntity
import com.andy.englishcoach.data.model.ToeicTarget
import com.andy.englishcoach.data.preference.InMemoryDailyLearningPreferences
import com.andy.englishcoach.data.preference.InMemorySettingsPreferences
import com.andy.englishcoach.data.repository.DailyLearningRepository
import com.andy.englishcoach.data.repository.QuizRepository
import com.andy.englishcoach.data.repository.ReviewRepository
import com.andy.englishcoach.onboarding.data.InMemoryOnboardingPreferences
import com.andy.englishcoach.ui.dashboard.DashboardCtaAction
import com.andy.englishcoach.ui.dashboard.DashboardViewModel
import com.andy.englishcoach.ui.onboarding.OnboardingViewModel
import kotlinx.coroutines.Dispatchers
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.time.Clock
import java.time.Instant
import java.time.ZoneId

@RunWith(RobolectricTestRunner::class)
class TierCompletionGuardTest {

    private lateinit var context: Context
    private lateinit var database: EnglishCoachDatabase
    private lateinit var learningPrefs: InMemoryDailyLearningPreferences
    private lateinit var settingsPrefs: InMemorySettingsPreferences
    private lateinit var onboardingPrefs: InMemoryOnboardingPreferences
    private lateinit var learningRepository: DailyLearningRepository
    private lateinit var quizRepository: QuizRepository
    private lateinit var reviewRepository: ReviewRepository
    private lateinit var fakeBilling: FakeBillingRepository

    private val fixedClock = Clock.fixed(Instant.parse("2026-10-26T10:00:00Z"), ZoneId.of("Asia/Taipei"))

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        database = Room.inMemoryDatabaseBuilder(context, EnglishCoachDatabase::class.java)
            .allowMainThreadQueries()
            .build()

        learningPrefs = InMemoryDailyLearningPreferences()
        settingsPrefs = InMemorySettingsPreferences()
        onboardingPrefs = InMemoryOnboardingPreferences()
        fakeBilling = FakeBillingRepository(PremiumEntitlement.Free)

        learningRepository = DailyLearningRepository(database, learningPrefs, fixedClock)
        quizRepository = QuizRepository(database, learningPrefs, learningRepository)
        reviewRepository = ReviewRepository(database, learningPrefs, fixedClock)
    }

    @After
    fun tearDown() {
        database.close()
    }

    private fun insertWord(
        word: String,
        level: String = "toeic_basic",
        learned: Boolean = false,
        nextReviewDate: String? = null
    ) {
        val entity = VocabularyEntity(
            word = word,
            phonetic = "/$word/",
            translation = "翻譯 $word",
            example = "This is an example for $word.",
            exampleTranslation = "這是 $word 的例句。",
            level = level,
            difficulty = 1,
            topic = "business",
            subtopic = "meetings",
            examTags = "TOEIC",
            partOfSpeech = "n."
        )
        database.vocabularyDao().insertAll(listOf(entity))

        if (learned) {
            database.wordProgressDao().insertOrUpdate(
                WordProgressEntity(
                    word = word,
                    learned = true,
                    learnedDate = "2026-10-25",
                    correctCount = 1,
                    wrongCount = 0,
                    easinessFactor = 2.5,
                    intervalDays = 1,
                    repetitionCount = 1,
                    nextReviewDate = nextReviewDate ?: "2026-10-27"
                )
            )
        }
    }

    // =========================================================================
    // A. 未學完且清單為空：資料庫仍有未學單字時，即使今日待學清單回傳空，也不得進入 Completed 狀態
    // =========================================================================
    @Test
    fun testScenarioA_unlearnedWordsExist_emptyTodayWords_doesNotEnterCompletedState() {
        insertWord("schedule", level = "toeic_basic", learned = false)
        insertWord("meeting", level = "toeic_basic", learned = false)

        val vm = DailyLearningViewModel(
            repository = learningRepository,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )

        // Corrupt cache by writing an empty list into cache
        learningPrefs.setTodayWordsDate("toeic_basic", learningRepository.getTodayDateString())
        learningPrefs.setTodayWordIds("toeic_basic", emptyList())

        vm.loadTodayWords(ToeicTarget.BASIC)

        val state = vm.uiState.value
        assertFalse("存在未學單字時，絕對不得判定 isTierCompleted 為 true", state.isTierCompleted)
        assertFalse("未學單字存在且未完成當日學習時，isCompleted 應為 false", state.isCompleted)
        assertTrue("快取空清單應自動自我修復並重新查詢出未學單字", state.words.isNotEmpty())
    }

    // =========================================================================
    // B. 未初始化 Loading：在單字庫尚未初始化前，首頁與學習頁均不可顯示「全部學完」
    // =========================================================================
    @Test
    fun testScenarioB_uninitializedDatabase_doesNotShowTierCompleted() {
        // Database is completely empty (0 words)
        assertEquals(0, database.vocabularyDao().countWords())
        assertFalse(VocabularyDatabaseInitializer.isDatabaseReady(database))

        assertFalse(
            "未初始化資料庫時，isTierCompleted 必須為 false",
            learningRepository.isTierCompleted(ToeicTarget.BASIC)
        )

        val dashboardVm = DashboardViewModel(
            learningRepository = learningRepository,
            quizRepository = quizRepository,
            reviewRepository = reviewRepository,
            preferences = learningPrefs,
            database = database,
            clock = fixedClock,
            entitlementProvider = fakeBilling,
            settingsPreferences = settingsPrefs
        )

        val dashboardState = dashboardVm.calculateDashboardState()
        assertEquals(
            "單字庫未初始化時，CTA 絕不得顯示「🎉 本目標單字已全部學完」",
            DashboardCtaAction.START_LEARNING,
            dashboardState.ctaAction
        )
        assertEquals("開始今日練習", dashboardState.ctaTitle)

        val learningVm = DailyLearningViewModel(
            repository = learningRepository,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )

        learningVm.loadTodayWords(ToeicTarget.BASIC)

        val learningState = learningVm.uiState.value
        assertFalse("單字庫未初始化時，學習頁 isTierCompleted 必須為 false", learningState.isTierCompleted)
        assertFalse("單字庫未初始化時，isCompleted 必須為 false", learningState.isCompleted)
        assertNotNull("單字庫未初始化且無單字時，應提供錯誤訊息或可重試狀態", learningState.errorMessage)
    }

    // =========================================================================
    // C. 初始化失敗 Retry：若清單產生異常，畫面應提供重試按鈕，點擊後能重新查詢
    // =========================================================================
    @Test
    fun testScenarioC_retryLoad_recoversWhenWordsBecomeAvailable() {
        // Initially empty
        val learningVm = DailyLearningViewModel(
            repository = learningRepository,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )

        learningVm.loadTodayWords(ToeicTarget.BASIC)

        assertTrue(learningVm.uiState.value.words.isEmpty())
        assertNotNull(learningVm.uiState.value.errorMessage)

        // Now words are populated (e.g. background initializer completes)
        insertWord("presentation", level = "toeic_basic", learned = false)
        insertWord("contract", level = "toeic_basic", learned = false)

        // Call retryLoad()
        learningVm.retryLoad()

        val stateAfterRetry = learningVm.uiState.value
        assertFalse(stateAfterRetry.isLoading)
        assertNull("重試成功後錯誤訊息應清空", stateAfterRetry.errorMessage)
        assertEquals("重試成功後應載入新單字", 2, stateAfterRetry.words.size)
        assertFalse(stateAfterRetry.isTierCompleted)
    }

    // =========================================================================
    // D. 目標全部學完才 Completed：只有當目標等級的 totalWords > 0 且 unlearnedWords == 0 時，才允許展示完成畫面
    // =========================================================================
    @Test
    fun testScenarioD_tierOnlyCompleted_whenTotalGreaterThanZeroAndUnlearnedIsZero() {
        // Condition 1: 0 total words -> false
        assertFalse(learningRepository.isTierCompleted(ToeicTarget.BASIC))

        // Condition 2: 2 total words, 1 unlearned -> false
        insertWord("w1", level = "toeic_basic", learned = true)
        insertWord("w2", level = "toeic_basic", learned = false)
        assertFalse(learningRepository.isTierCompleted(ToeicTarget.BASIC))

        // Condition 3: 2 total words, 0 unlearned -> TRUE
        learningRepository.markWordAsLearned("w2")
        assertTrue(
            "只有 totalWords > 0 且 unlearnedWords == 0 時，才判定目標學完",
            learningRepository.isTierCompleted(ToeicTarget.BASIC)
        )
    }

    // =========================================================================
    // E. Onboarding 結束後首頁狀態：Onboarding 完成後返回首頁，首頁必須立即可點擊「開始今日練習」或顯示今日目標，不得顯示已學完
    // =========================================================================
    @Test
    fun testScenarioE_onboardingComplete_dashboardShowsStartLearning_notTierCompleted() {
        insertWord("budget", level = "toeic_basic", learned = false)
        insertWord("finance", level = "toeic_basic", learned = false)

        val onboardingVm = OnboardingViewModel(
            onboardingPreferences = onboardingPrefs,
            learningRepository = learningRepository
        )

        var finished = false
        onboardingVm.completeOnboarding {
            finished = true
        }

        assertTrue(finished)
        assertTrue(onboardingPrefs.isOnboardingCompleted())

        val dashboardVm = DashboardViewModel(
            learningRepository = learningRepository,
            quizRepository = quizRepository,
            reviewRepository = reviewRepository,
            preferences = learningPrefs,
            database = database,
            clock = fixedClock,
            entitlementProvider = fakeBilling,
            settingsPreferences = settingsPrefs
        )

        val dashboardState = dashboardVm.calculateDashboardState()
        assertEquals(DashboardCtaAction.START_LEARNING, dashboardState.ctaAction)
        assertEquals("開始今日練習", dashboardState.ctaTitle)
    }

    // =========================================================================
    // F. Onboarding 切換等級：在 Onboarding 選擇不同等級（如 750+、860+）後，首頁與待學單字必須立即切換為該目標等級，且不得誤判為完成
    // =========================================================================
    @Test
    fun testScenarioF_onboardingSwitchLevel_updatesTargetImmediately_notCompleted() {
        insertWord("negotiate", level = "toeic_advanced", learned = false)
        insertWord("subsidiary", level = "toeic_gold", learned = false)

        val onboardingVm = OnboardingViewModel(
            onboardingPreferences = onboardingPrefs,
            learningRepository = learningRepository
        )

        // Select 860+ Gold
        onboardingVm.selectTarget(ToeicTarget.GOLD)
        onboardingVm.completeOnboarding {}

        assertEquals(ToeicTarget.GOLD, learningRepository.getUserTargetLevel())

        val dashboardVm = DashboardViewModel(
            learningRepository = learningRepository,
            quizRepository = quizRepository,
            reviewRepository = reviewRepository,
            preferences = learningPrefs,
            database = database,
            clock = fixedClock,
            entitlementProvider = fakeBilling,
            settingsPreferences = settingsPrefs
        )

        val dashboardState = dashboardVm.calculateDashboardState()
        assertEquals(ToeicTarget.GOLD, dashboardState.targetLevel)
        assertEquals("開始今日練習", dashboardState.ctaTitle)
        assertFalse(learningRepository.isTierCompleted(ToeicTarget.GOLD))
    }

    // =========================================================================
    // G. 舊學習資料與 SM-2 保留：驗證既有的 SM-2 複習紀錄與已學單字數量不受本次修復影響
    // =========================================================================
    @Test
    fun testScenarioG_sm2ReviewRecordsAndLearnedCount_preserved() {
        insertWord("due_today", level = "toeic_basic", learned = true, nextReviewDate = "2026-10-26")
        insertWord("due_future", level = "toeic_basic", learned = true, nextReviewDate = "2026-10-30")
        insertWord("unlearned", level = "toeic_basic", learned = false)

        assertEquals(3, database.vocabularyDao().countWordsByLevel("toeic_basic"))
        assertEquals(1, database.vocabularyDao().countUnlearnedWordsByLevel("toeic_basic"))

        // Due reviews count
        val dueWords = database.vocabularyDao().getDueReviewWords("2026-10-26", "toeic_basic")
        assertEquals(1, dueWords.size)
        assertEquals("due_today", dueWords[0].word)

        // Clearing daily cache must never touch SQLite word_progress
        learningRepository.clearDailyCache("toeic_basic")

        val dueWordsAfterCacheClear = database.vocabularyDao().getDueReviewWords("2026-10-26", "toeic_basic")
        assertEquals(1, dueWordsAfterCacheClear.size)
        assertEquals("due_today", dueWordsAfterCacheClear[0].word)
    }

    // =========================================================================
    // H. 額度與付費規則不變：驗證免費額度、PRO 權益與既有廣告邏輯未受破壞
    // =========================================================================
    @Test
    fun testScenarioH_quotaAndMonetizationRules_unbroken() {
        for (i in 1..10) {
            insertWord("word_$i", level = "toeic_basic", learned = false)
        }

        val vm = DailyLearningViewModel(
            repository = learningRepository,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling, // Free user
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )

        vm.loadTodayWords(ToeicTarget.BASIC)

        val state = vm.uiState.value
        assertEquals("免費使用者預設每日單字上限為 10", 10, state.words.size)
        assertFalse(state.isPremium)
        assertTrue("免費使用者完成前可領取 Combo 獎勵", state.canClaimRewardedCombo)
    }
}
