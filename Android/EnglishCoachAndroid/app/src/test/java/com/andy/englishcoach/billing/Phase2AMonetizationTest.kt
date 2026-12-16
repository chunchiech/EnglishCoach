package com.andy.englishcoach.billing

import android.content.Context
import android.os.Looper
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.data.database.EnglishCoachDatabase
import com.andy.englishcoach.data.database.VocabularyDatabaseInitializer
import com.andy.englishcoach.data.preference.InMemoryDailyLearningPreferences
import com.andy.englishcoach.data.preference.InMemorySettingsPreferences
import com.andy.englishcoach.data.repository.DailyLearningRepository
import com.andy.englishcoach.data.repository.QuizRepository
import com.andy.englishcoach.onboarding.data.InMemoryOnboardingPreferences
import com.andy.englishcoach.translation.usage.VoiceTranslationUsageManager
import com.andy.englishcoach.ui.learning.DailyLearningViewModel
import com.andy.englishcoach.ui.quiz.QuizViewModel
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows
import java.io.File
import java.io.FileInputStream
import java.util.Date

@RunWith(RobolectricTestRunner::class)
class Phase2AMonetizationTest {

    private lateinit var learningPrefs: InMemoryDailyLearningPreferences
    private lateinit var fakeBillingRepo: FakeBillingRepository

    @Before
    fun setUp() {
        learningPrefs = InMemoryDailyLearningPreferences()
        fakeBillingRepo = FakeBillingRepository(initialEntitlement = PremiumEntitlement.Free)
    }

    private fun createSeededDatabase(): EnglishCoachDatabase {
        val db = Room.inMemoryDatabaseBuilder(
            ApplicationProvider.getApplicationContext(),
            EnglishCoachDatabase::class.java
        ).allowMainThreadQueries().build()

        val possiblePaths = listOf(
            File("src/main/assets/toeic_3600.csv"),
            File("app/src/main/assets/toeic_3600.csv"),
            File("../app/src/main/assets/toeic_3600.csv")
        )
        val csvFile = possiblePaths.firstOrNull { it.exists() }
            ?: throw IllegalStateException("toeic_3600.csv not found")

        FileInputStream(csvFile).use { stream ->
            VocabularyDatabaseInitializer.populateFromStream(db, stream)
        }
        return db
    }

    @Test
    fun testFreeDailyWords_baseLimitIs5_andRewardedAdExpandsTo10() = runBlocking {
        val db = createSeededDatabase()
        try {
            val learningRepo = DailyLearningRepository(db, learningPrefs)
            val viewModel = DailyLearningViewModel(
                repository = learningRepo,
                preferences = learningPrefs,
                entitlementProvider = fakeBillingRepo,
                ioDispatcher = Dispatchers.Main
            )
            // loadTodayWords() no longer called in init; call explicitly
            viewModel.loadTodayWords()
            Shadows.shadowOf(Looper.getMainLooper()).idle()

            // 1. Initial free state: effective words list size is 5
            val initialState = viewModel.uiState.value
            assertFalse(initialState.isPremium)
            assertEquals(5, initialState.words.size)
            assertTrue(viewModel.canClaimRewardedWords())

            // 2. Grant rewarded words (+5)
            val granted = viewModel.grantRewardedWords()
            assertTrue(granted)
            Shadows.shadowOf(Looper.getMainLooper()).idle()

            // 3. Limit expanded to 10
            val expandedState = viewModel.uiState.value
            assertEquals(10, expandedState.words.size)

            // 4. Cannot grant beyond daily maximum of 1 reward grant
            assertFalse(viewModel.canClaimRewardedWords())
            assertFalse(viewModel.grantRewardedWords())
        } finally {
            db.close()
        }
    }

    @Test
    fun testVoiceTranslation_baseLimitIs10_andRewardedGrantsAdd10PerAdRepeatable() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val prefs = context.getSharedPreferences("test_phase2a_translation", Context.MODE_PRIVATE)
        prefs.edit().clear().commit()

        val usageManager = VoiceTranslationUsageManager(
            preferences = prefs,
            dateProvider = { Date() },
            isPremiumProvider = { fakeBillingRepo.isPremium }
        )

        // 1. Base free translations = 10
        assertEquals(10, usageManager.effectiveDailyFreeLimit)
        assertEquals(10, usageManager.remainingFreeTranslations)
        assertTrue(usageManager.canClaimRewardedTranslations)
        assertFalse(usageManager.hasClaimedRewardedToday)

        // Consume 10 translations
        for (i in 1..10) {
            usageManager.recordSuccessfulTranslation("req-$i", false)
        }
        assertEquals(0, usageManager.remainingFreeTranslations)
        assertFalse(usageManager.canTranslate)

        // 2. Claim rewarded ad (+10 translations, total 20)
        assertTrue(usageManager.canClaimRewardedTranslations)
        assertTrue(usageManager.grantRewardedTranslations())
        assertEquals(20, usageManager.effectiveDailyFreeLimit)
        assertEquals(10, usageManager.remainingFreeTranslations)
        assertTrue(usageManager.canTranslate)
        assertTrue(usageManager.hasClaimedRewardedToday)
        assertFalse("已達到每日上限 20 句，當日不可再次領取", usageManager.canClaimRewardedTranslations)

        // 3. Second claim on same day is rejected
        assertFalse(usageManager.grantRewardedTranslations())
        assertEquals(20, usageManager.effectiveDailyFreeLimit)
    }

    @Test
    fun testOnboardingPaywallPreferences() {
        val onboardingPrefs = InMemoryOnboardingPreferences()
        assertFalse(onboardingPrefs.hasSeenOnboardingPaywall())
        onboardingPrefs.setHasSeenOnboardingPaywall(true)
        assertTrue(onboardingPrefs.hasSeenOnboardingPaywall())
    }

    @Test
    fun testQuiz_completesAll10QuestionsWithoutInterstitialOrPaywallBlock() {
        val db = createSeededDatabase()
        try {
            val learningRepo = DailyLearningRepository(db, learningPrefs)
            val quizRepo = QuizRepository(db, learningPrefs, learningRepo)
            val quizViewModel = QuizViewModel(
                repository = quizRepo,
                preferences = learningPrefs,
                entitlementProvider = fakeBillingRepo,
                ioDispatcher = Dispatchers.Main
            )

            quizViewModel.startQuiz()
            Shadows.shadowOf(Looper.getMainLooper()).idle()

            for (i in 0 until 10) {
                val q = quizViewModel.uiState.value.currentQuestion!!
                quizViewModel.selectOption(q.correctOption)
                quizViewModel.nextQuestion()
                Shadows.shadowOf(Looper.getMainLooper()).idle()
            }

            val state = quizViewModel.uiState.value
            assertTrue(state.isSessionCompleted)
            assertEquals(10, state.answers.size)
            assertFalse(state.showPaywall)
        } finally {
            db.close()
        }
    }
}
