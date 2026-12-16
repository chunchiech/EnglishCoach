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

@RunWith(RobolectricTestRunner::class)
class DailyRewardedComboAdTest {

    private lateinit var context: Context
    private lateinit var database: EnglishCoachDatabase
    private lateinit var learningPrefs: InMemoryDailyLearningPreferences
    private lateinit var settingsPrefs: InMemorySettingsPreferences
    private lateinit var learningRepo: DailyLearningRepository
    private lateinit var quizRepo: QuizRepository

    private fun createWord(id: Long, word: String, translation: String): VocabularyEntity {
        return VocabularyEntity(
            id = id,
            word = word,
            phonetic = "/$word/",
            translation = translation,
            example = "This is an example for $word.",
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

    @Test
    fun testFreeUser_basicQuotaIs10WordsAnd10Questions() {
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
        val quizVm = QuizViewModel(
            repository = quizRepo,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )
        // startQuiz() no longer called in init; call explicitly
        quizVm.startQuiz()

        assertEquals(10, learningVm.uiState.value.words.size)
        assertEquals(10, quizVm.uiState.value.questions.size)
        assertTrue(learningVm.canClaimRewardedWords())
        assertTrue(quizVm.canClaimRewardedQuiz())
    }

    @Test
    fun testRewardedCombo_grantedInLearning_unlocks5ExtraWordsAnd5QuizQuestions() {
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
        val quizVm = QuizViewModel(
            repository = quizRepo,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )

        // Initial check: 10 words
        assertEquals(10, learningVm.uiState.value.words.size)
        assertTrue(learningVm.canClaimRewardedWords())

        // Grant combo reward (+5 words and +5 quiz questions)
        val granted = learningVm.grantRewardedWords()
        assertTrue(granted)

        // After claiming, total effective words is 15
        val allWords = learningRepo.getTodayWords(limit = 15)
        assertEquals(15, allWords.size)
        assertEquals(1, learningVm.rewardedWordGrantsCount)
        assertFalse(learningVm.canClaimRewardedWords())

        // Quiz VM also reflects the claimed combo reward
        assertEquals(1, quizVm.rewardedQuizGrantsCount)
        assertFalse(quizVm.canClaimRewardedQuiz())

        // Start quiz after grant yields 15 questions
        quizVm.startQuiz()
        assertEquals(15, quizVm.uiState.value.questions.size)
    }

    @Test
    fun testRewardedCombo_grantedInQuiz_unlocks5ExtraWordsAnd5QuizQuestions() {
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
        val quizVm = QuizViewModel(
            repository = quizRepo,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )

        assertTrue(quizVm.canClaimRewardedQuiz())

        // Grant from Quiz
        val granted = quizVm.grantRewardedQuiz()
        assertTrue(granted)

        // Both VM states are updated
        assertFalse(quizVm.canClaimRewardedQuiz())
        assertFalse(learningVm.canClaimRewardedWords())
        assertEquals(1, quizVm.rewardedQuizGrantsCount)
        assertEquals(1, learningVm.rewardedWordGrantsCount)

        // Reload learning words yields 15
        learningVm.loadTodayWords()
        assertEquals(15, learningVm.uiState.value.words.size)
    }

    @Test
    fun testRewardedCombo_cannotClaimTwiceOnSameDay() {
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

        assertTrue(learningVm.grantRewardedWords())
        // Second attempt on same day must fail
        assertFalse(learningVm.grantRewardedWords())
        assertEquals(1, learningVm.rewardedWordGrantsCount)
    }

    @Test
    fun testRewardedCombo_crossDayReset_allowsNewClaimNextDay() {
        val today = "2026-10-25"
        val tomorrow = "2026-10-26"

        learningPrefs.recordRewardedComboGrant(today)
        assertEquals(1, learningPrefs.getDailyRewardedComboGrants(today))
        assertEquals(0, learningPrefs.getDailyRewardedComboGrants(tomorrow))

        // On tomorrow, grants are 0 so user can claim again
        assertEquals(0, learningPrefs.getDailyRewardedWordGrants(tomorrow))
        assertEquals(0, learningPrefs.getDailyRewardedQuizGrants(tomorrow))
    }

    @Test
    fun testRewardedCombo_premiumUser_cannotClaimAndNeverPrompted() {
        val fakeBilling = FakeBillingRepository(PremiumEntitlement.Premium(PremiumProduct.MONTHLY))
        val learningVm = DailyLearningViewModel(
            repository = learningRepo,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )
        // loadTodayWords() no longer called in init; call explicitly
        learningVm.loadTodayWords()
        val quizVm = QuizViewModel(
            repository = quizRepo,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )

        assertFalse(learningVm.canClaimRewardedWords())
        assertFalse(learningVm.grantRewardedWords())
        assertFalse(quizVm.canClaimRewardedQuiz())
        assertFalse(quizVm.grantRewardedQuiz())
    }

    @Test
    fun testDailyLearning_onNextCardCompletes10thCard_invokesOnCompleteSessionForAutoQuizTransition() {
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

        var completedSessionTriggered = false
        // Flip and complete first 9 cards
        for (i in 0 until 9) {
            learningVm.onCardClicked()
            learningVm.onNextCard(onCompleteSession = { completedSessionTriggered = true })
            assertFalse(completedSessionTriggered)
            assertFalse(learningVm.uiState.value.isCompleted)
        }

        // Complete 10th card (last card)
        learningVm.onCardClicked()
        learningVm.onNextCard(onCompleteSession = { completedSessionTriggered = true })

        assertTrue("Auto transition callback must be invoked when 10th card is finished", completedSessionTriggered)
        assertTrue(learningVm.uiState.value.isCompleted)
    }

    @Test
    fun testDailyLearning_afterBonusUnlocked_completes15thCard_invokesOnCompleteSession() {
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

        // Mark 10 basic cards completed and record practice
        val today = learningRepo.getTodayDateString()
        for (i in 0 until 10) {
            learningVm.onCardClicked()
            learningVm.onNextCard()
        }
        learningPrefs.recordPracticeQuestions(today, 10)
        assertTrue(learningVm.uiState.value.isCompleted)

        // Unlock rewarded bonus
        assertTrue(learningVm.grantRewardedWords())
        learningVm.loadTodayWords()

        // Total words is now 15; user is learning extra 5 cards
        assertEquals(5, learningVm.uiState.value.words.size)
        assertFalse(learningVm.uiState.value.isCompleted)

        var bonusSessionCompleted = false
        for (i in 0 until 5) {
            learningVm.onCardClicked()
            learningVm.onNextCard(onCompleteSession = { bonusSessionCompleted = true })
        }

        assertTrue("Bonus session must trigger completion callback on last card", bonusSessionCompleted)
        assertTrue(learningVm.uiState.value.isCompleted)
    }
}
