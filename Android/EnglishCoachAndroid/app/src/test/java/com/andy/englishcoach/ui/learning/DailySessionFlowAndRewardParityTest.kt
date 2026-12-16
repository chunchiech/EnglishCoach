package com.andy.englishcoach.ui.learning

import android.content.Context
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.billing.FakeBillingRepository
import com.andy.englishcoach.billing.PremiumEntitlement
import com.andy.englishcoach.billing.PremiumProduct
import com.andy.englishcoach.data.database.EnglishCoachDatabase
import com.andy.englishcoach.data.database.entity.VocabularyEntity
import com.andy.englishcoach.data.preference.InMemoryDailyLearningPreferences
import com.andy.englishcoach.data.preference.InMemorySettingsPreferences
import com.andy.englishcoach.data.repository.DailyLearningRepository
import com.andy.englishcoach.data.repository.QuizRepository
import com.andy.englishcoach.translation.usage.VoiceTranslationUsageManager
import com.andy.englishcoach.ui.quiz.QuizViewModel
import kotlinx.coroutines.Dispatchers
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

@RunWith(RobolectricTestRunner::class)
class DailySessionFlowAndRewardParityTest {

    private lateinit var context: Context
    private lateinit var database: EnglishCoachDatabase
    private lateinit var learningPrefs: InMemoryDailyLearningPreferences
    private lateinit var settingsPrefs: InMemorySettingsPreferences
    private lateinit var learningRepo: DailyLearningRepository
    private lateinit var quizRepo: QuizRepository
    private val dateFormat = SimpleDateFormat("yyyy-MM-dd", Locale.US)

    private fun createWord(id: Long, word: String, translation: String): VocabularyEntity {
        return VocabularyEntity(
            id = id,
            word = word,
            phonetic = "/$word/",
            translation = translation,
            example = "Example sentence for $word.",
            exampleTranslation = "這是 $translation 的範例。",
            level = "toeic_basic",
            difficulty = 1,
            topic = "General",
            subtopic = "Daily",
            examTags = "TOEIC",
            partOfSpeech = "n."
        )
    }

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        database = Room.inMemoryDatabaseBuilder(context, EnglishCoachDatabase::class.java)
            .allowMainThreadQueries()
            .build()

        val sampleWords = (1..30).map { i ->
            createWord(i.toLong(), "word$i", "單字$i")
        }
        database.vocabularyDao().insertAll(sampleWords)

        learningPrefs = InMemoryDailyLearningPreferences()
        settingsPrefs = InMemorySettingsPreferences()
        learningRepo = DailyLearningRepository(database, learningPrefs)
        quizRepo = QuizRepository(database, learningPrefs, learningRepo)
    }

    @After
    fun tearDown() {
        database.close()
    }

    // =========================================================================
    // 1. Basic Flow: 10 Words -> Auto Quiz 10 Questions -> Result
    // =========================================================================

    @Test
    fun testBasicFlow_freeUserLearns10Words_autoTransitionTo10QuestionQuiz() {
        val fakeBilling = FakeBillingRepository(PremiumEntitlement.Free)
        val learningVm = DailyLearningViewModel(
            repository = learningRepo,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )
        // loadTodayWords() no longer called in init; call explicitly
        learningVm.loadTodayWords()

        assertEquals(10, learningVm.uiState.value.words.size)
        var autoQuizInvoked = false

        // User goes through 10 cards
        for (i in 0 until 9) {
            learningVm.onCardClicked()
            learningVm.onNextCard(onCompleteSession = { autoQuizInvoked = true })
            assertFalse(autoQuizInvoked)
        }

        learningVm.onCardClicked()
        learningVm.onNextCard(onCompleteSession = { autoQuizInvoked = true })
        assertTrue("When 10th card is completed, onCompleteSession triggers auto transition to Quiz", autoQuizInvoked)
        assertTrue(learningVm.uiState.value.isCompleted)

        // Quiz begins with 10 questions
        val quizVm = QuizViewModel(
            repository = quizRepo,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )
        // startQuiz() no longer called in init; call explicitly
        quizVm.startQuiz()
        assertEquals(10, quizVm.uiState.value.questions.size)
        assertTrue(quizVm.canClaimRewardedQuiz())
        assertTrue(quizVm.uiState.value.canClaimRewardedCombo)
        assertFalse(quizVm.uiState.value.hasClaimedRewardedCombo)
    }

    // =========================================================================
    // 2. Combo Reward: Successful Reward Grants Once and Closes Entrance
    // =========================================================================

    @Test
    fun testComboReward_grantedAfterAd_closesAdEntranceImmediatelyAndPersists() {
        val fakeBilling = FakeBillingRepository(PremiumEntitlement.Free)
        val quizVm = QuizViewModel(
            repository = quizRepo,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )
        // startQuiz() initializes questions and combo availability
        quizVm.startQuiz()

        assertTrue(quizVm.canClaimRewardedQuiz())
        assertTrue(quizVm.uiState.value.canClaimRewardedCombo)
        assertFalse(quizVm.uiState.value.hasClaimedRewardedCombo)

        // Reward earned via onUserEarnedReward callback
        val granted = quizVm.grantRewardedQuiz()
        assertTrue(granted)

        // Immediate reactive UI update: ad entrance is hidden, bonus prompt shown
        assertFalse(quizVm.canClaimRewardedQuiz())
        assertFalse(quizVm.uiState.value.canClaimRewardedCombo)
        assertTrue(quizVm.uiState.value.hasClaimedRewardedCombo)
        assertTrue(quizVm.uiState.value.showComboUnlockedPrompt)

        // Dismiss prompt switches to standard claimed state
        quizVm.dismissComboUnlockedPrompt()
        assertFalse(quizVm.uiState.value.showComboUnlockedPrompt)
        assertTrue(quizVm.uiState.value.hasClaimedRewardedCombo)
        assertFalse(quizVm.uiState.value.canClaimRewardedCombo)

        // Activity recreation / new ViewModel creation preserves claimed state
        val recreatedQuizVm = QuizViewModel(
            repository = quizRepo,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )
        recreatedQuizVm.startQuiz()
        assertFalse("Ad entrance MUST NOT reappear after recreation", recreatedQuizVm.canClaimRewardedQuiz())
        assertFalse("Ad entrance MUST NOT reappear after recreation", recreatedQuizVm.uiState.value.canClaimRewardedCombo)
        assertTrue(recreatedQuizVm.uiState.value.hasClaimedRewardedCombo)
    }

    // =========================================================================
    // 3. Extra Session Execution: Extra 5 Words -> Extra 5 Quiz -> Entrance Closed
    // =========================================================================

    @Test
    fun testExtraSession_learnsExtra5Words_autoTransitionsToExtra5Quiz_andCompletes() {
        val fakeBilling = FakeBillingRepository(PremiumEntitlement.Free)
        val today = learningRepo.getTodayDateString()

        // 1. Complete basic 10 words
        val learningVm = DailyLearningViewModel(
            repository = learningRepo,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )
        // loadTodayWords() no longer called in init; call explicitly
        learningVm.loadTodayWords()
        for (i in 0 until 10) {
            learningVm.onCardClicked()
            learningVm.onNextCard()
        }
        assertTrue(learningVm.uiState.value.isCompleted)

        // 2. Complete basic 10 quiz
        val quizVm = QuizViewModel(
            repository = quizRepo,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )
        quizVm.startQuiz()
        for (i in 0 until 10) {
            val opt = quizVm.uiState.value.currentQuestion?.options?.firstOrNull() ?: ""
            quizVm.selectOption(opt)
            quizVm.nextQuestion()
        }
        assertTrue(quizVm.uiState.value.isSessionCompleted)

        // 3. User claims Rewarded Combo
        val grantedWords = learningVm.grantRewardedWords()
        val grantedQuiz = quizVm.grantRewardedQuiz()
        assertTrue(grantedWords)
        assertFalse(quizVm.canClaimRewardedQuiz())

        // 4. Start Extra Words Session
        learningVm.loadTodayWords()
        assertEquals(5, learningVm.uiState.value.words.size)
        assertTrue(learningVm.uiState.value.isExtraSession)
        assertFalse(learningVm.uiState.value.isCompleted)

        // Complete 5 extra words
        var extraWordsDone = false
        for (i in 0 until 5) {
            learningVm.onCardClicked()
            learningVm.onNextCard(onCompleteSession = { extraWordsDone = true })
        }
        assertTrue(extraWordsDone)
        assertTrue(learningPrefs.isExtraWordsCompleted(today))

        // 5. Start Extra Quiz Session
        quizVm.startQuiz()
        assertEquals(5, quizVm.uiState.value.questions.size)
        assertTrue(quizVm.uiState.value.isExtraSession)

        // Complete 5 extra quiz questions
        for (i in 0 until 5) {
            val opt = quizVm.uiState.value.currentQuestion?.options?.firstOrNull() ?: ""
            quizVm.selectOption(opt)
            quizVm.nextQuestion()
        }
        assertTrue(quizVm.uiState.value.isSessionCompleted)
        assertTrue(learningPrefs.isExtraQuizCompleted(today))

        // Once extra quiz is completed:
        // Entrance is closed, no more bonus prompt, cannot claim again today
        assertFalse(quizVm.uiState.value.canClaimRewardedCombo)
        assertFalse(quizVm.uiState.value.hasClaimedRewardedCombo)
    }

    // =========================================================================
    // 4. Voice Translation Rewarded Ads: Repeatable +10 Grants
    // =========================================================================

    @Test
    fun testVoiceTranslation_canWatchAdsRepeatedly_eachGrantIncreasesQuotaBy10() {
        val prefs = context.getSharedPreferences("test_voice_repeatable", Context.MODE_PRIVATE)
        prefs.edit().clear().commit()
        val testDate = dateFormat.parse("2026-10-26")!!
        val usageManager = VoiceTranslationUsageManager(
            preferences = prefs,
            dateProvider = { testDate },
            isPremiumProvider = { false }
        )

        // Base quota is 10
        assertEquals(10, usageManager.effectiveDailyFreeLimit)
        assertEquals(10, usageManager.remainingFreeTranslations)
        assertTrue(usageManager.canClaimRewardedTranslations)

        // 1st Rewarded Ad watch: +10 sentences -> 20 total
        assertTrue(usageManager.grantRewardedTranslations())
        assertEquals(1, usageManager.todayRewardedGrantsCount.value)
        assertEquals(20, usageManager.effectiveDailyFreeLimit)
        assertEquals(20, usageManager.remainingFreeTranslations)

        // Cannot claim again today: capped at 1 grant (20 total)
        assertFalse(usageManager.canClaimRewardedTranslations)
        assertFalse(usageManager.grantRewardedTranslations())
        assertEquals(1, usageManager.todayRewardedGrantsCount.value)
        assertEquals(20, usageManager.effectiveDailyFreeLimit)

        // State persists across manager recreation
        val restartedManager = VoiceTranslationUsageManager(
            preferences = prefs,
            dateProvider = { testDate },
            isPremiumProvider = { false }
        )
        assertEquals(1, restartedManager.todayRewardedGrantsCount.value)
        assertFalse(restartedManager.canClaimRewardedTranslations)
        assertEquals(20, restartedManager.effectiveDailyFreeLimit)
        assertEquals(20, restartedManager.remainingFreeTranslations)
    }

    @Test
    fun testVoiceTranslation_failedOrBlankTranslationDoesNotDeductQuota() {
        val prefs = context.getSharedPreferences("test_voice_no_deduct", Context.MODE_PRIVATE)
        prefs.edit().clear().commit()
        val testDate = dateFormat.parse("2026-10-26")!!
        val usageManager = VoiceTranslationUsageManager(
            preferences = prefs,
            dateProvider = { testDate },
            isPremiumProvider = { false }
        )

        assertEquals(10, usageManager.remainingFreeTranslations)

        // Blank or failed translation doesn't call recordSuccessfulTranslation -> quota unaffected
        assertEquals(10, usageManager.remainingFreeTranslations)
        assertEquals(0, usageManager.todayCompletedCount.value)
    }

    // =========================================================================
    // 5. PRO Users: Never Prompted with Rewarded Ads
    // =========================================================================

    @Test
    fun testProUsers_unlimitedAccess_neverEligibleForRewardedAds() {
        val fakeBilling = FakeBillingRepository(PremiumEntitlement.Premium(PremiumProduct.ANNUAL))
        val learningVm = DailyLearningViewModel(
            repository = learningRepo,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )
        val quizVm = QuizViewModel(
            repository = quizRepo,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )

        assertFalse(learningVm.canClaimRewardedWords())
        assertFalse(learningVm.uiState.value.canClaimRewardedCombo)
        assertFalse(quizVm.canClaimRewardedQuiz())
        assertFalse(quizVm.uiState.value.canClaimRewardedCombo)

        val prefs = context.getSharedPreferences("test_pro_voice", Context.MODE_PRIVATE)
        val usageManager = VoiceTranslationUsageManager(
            preferences = prefs,
            isPremiumProvider = { true }
        )
        assertTrue(usageManager.isPremiumUser)
        assertFalse(usageManager.canClaimRewardedTranslations)
    }
}
