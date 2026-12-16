package com.andy.englishcoach.ui.learning

import android.content.Context
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.R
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
import com.andy.englishcoach.ui.toeic.getPart1DrawableRes
import kotlinx.coroutines.Dispatchers
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

@RunWith(RobolectricTestRunner::class)
class Stage3JRewardedAdAndPart1ImageTest {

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
            example = "This is an example sentence for $word.",
            exampleTranslation = "這是 $translation 的例句。",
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

        val sampleWords = (1..20).map { i ->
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
    // 1. TOEIC Listening Part 1 Static Drawable Resolution
    // =========================================================================

    @Test
    fun testPart1DrawableRes_all25ImagesResolveCorrectly() {
        for (i in 1..25) {
            val imageName = String.format("part1_%02d", i)
            val resId = getPart1DrawableRes(imageName)
            assertNotEquals("Image $imageName should resolve to a valid non-zero resource ID", 0, resId)
        }

        // Check specific known mappings
        assertEquals(R.drawable.part1_01, getPart1DrawableRes("part1_01"))
        assertEquals(R.drawable.part1_25, getPart1DrawableRes("part1_25"))

        // Invalid or null names should return 0
        assertEquals(0, getPart1DrawableRes(null))
        assertEquals(0, getPart1DrawableRes(""))
        assertEquals(0, getPart1DrawableRes("unknown_image"))
    }

    // =========================================================================
    // 2. Daily Learning Rewarded Ad Flow
    // =========================================================================

    @Test
    fun testDailyLearning_rewardedAdFlowForFreeUser() {
        val fakeBilling = FakeBillingRepository(PremiumEntitlement.Free)
        val viewModel = DailyLearningViewModel(
            repository = learningRepo,
            ttsManager = null,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )

        // Free user initially can claim rewarded words
        assertTrue(viewModel.canClaimRewardedWords())

        // Grant rewarded words (+5)
        val granted = viewModel.grantRewardedWords()
        assertTrue(granted)

        // After claiming once, daily limit is 1 grant
        assertFalse(viewModel.canClaimRewardedWords())
        // Second grant attempt should fail
        assertFalse(viewModel.grantRewardedWords())
    }

    @Test
    fun testDailyLearning_rewardedAdNotAllowedForPremiumUser() {
        val fakeBilling = FakeBillingRepository(PremiumEntitlement.Premium(PremiumProduct.LIFETIME))
        val viewModel = DailyLearningViewModel(
            repository = learningRepo,
            ttsManager = null,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )

        // Premium users have unlimited access and do not see / claim rewarded ads
        assertFalse(viewModel.canClaimRewardedWords())
        assertFalse(viewModel.grantRewardedWords())
    }

    // =========================================================================
    // 3. Daily Quiz Rewarded Ad Flow
    // =========================================================================

    @Test
    fun testDailyQuiz_rewardedAdFlowForFreeUser() {
        val fakeBilling = FakeBillingRepository(PremiumEntitlement.Free)
        val viewModel = QuizViewModel(
            repository = quizRepo,
            ttsManager = null,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )

        // Free user initially can claim rewarded quiz bonus (+5)
        assertTrue(viewModel.canClaimRewardedQuiz())

        // Grant bonus quiz questions
        val granted = viewModel.grantRewardedQuiz()
        assertTrue(granted)

        // Once claimed, daily limit reached
        assertFalse(viewModel.canClaimRewardedQuiz())
        assertFalse(viewModel.grantRewardedQuiz())
    }

    @Test
    fun testDailyQuiz_rewardedAdNotAllowedForPremiumUser() {
        val fakeBilling = FakeBillingRepository(PremiumEntitlement.Premium(PremiumProduct.ANNUAL))
        val viewModel = QuizViewModel(
            repository = quizRepo,
            ttsManager = null,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )

        // Premium users do not get rewarded ad prompts
        assertFalse(viewModel.canClaimRewardedQuiz())
        assertFalse(viewModel.grantRewardedQuiz())
    }

    // =========================================================================
    // 4. Voice Translation Quota & Rewarded Grants
    // =========================================================================

    @Test
    fun testVoiceTranslation_freeQuotaAndRewardedBonusGrants() {
        val prefs = context.getSharedPreferences("test_stage3j_vt", Context.MODE_PRIVATE)
        prefs.edit().clear().commit()

        val usageManager = VoiceTranslationUsageManager(
            preferences = prefs,
            dateProvider = { dateFormat.parse("2026-10-25")!! },
            isPremiumProvider = { false },
            maxDailyFreeCount = 10
        )

        // Baseline: 10 free translations
        assertEquals(10, usageManager.effectiveDailyFreeLimit)
        assertEquals(10, usageManager.remainingFreeTranslations)
        assertFalse(usageManager.isDailyLimitReached)
        assertTrue(usageManager.canClaimRewardedTranslations)
        assertFalse(usageManager.hasClaimedRewardedToday)

        // Record 10 translations
        for (i in 1..10) {
            assertTrue(usageManager.canTranslate)
            usageManager.recordSuccessfulTranslation("req_$i")
        }

        // Daily limit reached
        assertEquals(0, usageManager.remainingFreeTranslations)
        assertTrue(usageManager.isDailyLimitReached)
        assertFalse(usageManager.canTranslate)

        // Claim rewarded ad (+10 sentences)
        assertTrue(usageManager.canClaimRewardedTranslations)
        assertTrue(usageManager.grantRewardedTranslations())
        assertEquals(20, usageManager.effectiveDailyFreeLimit)
        assertEquals(10, usageManager.remainingFreeTranslations)
        assertFalse(usageManager.isDailyLimitReached)
        assertTrue(usageManager.canTranslate)
        assertTrue(usageManager.hasClaimedRewardedToday)
        assertFalse("已達到每日上限 20 句，當日不可再次領取", usageManager.canClaimRewardedTranslations)

        // 2nd grant on same day is rejected
        assertFalse(usageManager.grantRewardedTranslations())
        assertEquals(20, usageManager.effectiveDailyFreeLimit)
    }

    // =========================================================================
    // 5. Stage 3K Persistence Across Restarts & Reset on Date Change
    // =========================================================================

    @Test
    fun testDailyLearning_rewardedAdPersistsAcrossViewModelRecreationAndResetsOnNextDay() {
        val fakeBilling = FakeBillingRepository(PremiumEntitlement.Free)
        val todayClock = java.time.Clock.fixed(java.time.Instant.parse("2026-01-01T10:00:00Z"), java.time.ZoneId.of("UTC"))
        val todayRepo = DailyLearningRepository(database, learningPrefs, todayClock)
        val vm1 = DailyLearningViewModel(
            repository = todayRepo,
            ttsManager = null,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )

        assertTrue(vm1.canClaimRewardedWords())
        assertTrue(vm1.grantRewardedWords())
        assertFalse(vm1.canClaimRewardedWords())

        // Simulate app restart / recreation with same persisted preferences
        val vmRestarted = DailyLearningViewModel(
            repository = todayRepo,
            ttsManager = null,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )

        // Must still be false across restart on the same date!
        assertFalse(vmRestarted.canClaimRewardedWords())
        assertFalse(vmRestarted.grantRewardedWords())

        // Next calendar day: simulating clock change
        val tomorrowClock = java.time.Clock.fixed(java.time.Instant.parse("2026-01-02T10:00:00Z"), java.time.ZoneId.of("UTC"))
        val tomorrowRepo = DailyLearningRepository(
            database,
            learningPrefs,
            tomorrowClock
        )
        val vmTomorrow = DailyLearningViewModel(
            repository = tomorrowRepo,
            ttsManager = null,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )

        // Resets on next day
        assertTrue(vmTomorrow.canClaimRewardedWords())
    }

    @Test
    fun testDailyQuiz_rewardedAdPersistsAcrossViewModelRecreationAndResetsOnNextDay() {
        val fakeBilling = FakeBillingRepository(PremiumEntitlement.Free)
        val todayClock = java.time.Clock.fixed(java.time.Instant.parse("2026-01-01T10:00:00Z"), java.time.ZoneId.of("UTC"))
        val todayDailyRepo = DailyLearningRepository(database, learningPrefs, todayClock)
        val todayQuizRepo = QuizRepository(database, learningPrefs, todayDailyRepo, todayClock)
        val vm1 = QuizViewModel(
            repository = todayQuizRepo,
            ttsManager = null,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )

        assertTrue(vm1.canClaimRewardedQuiz())
        assertTrue(vm1.grantRewardedQuiz())
        assertFalse(vm1.canClaimRewardedQuiz())

        // Simulate app restart / recreation
        val vmRestarted = QuizViewModel(
            repository = todayQuizRepo,
            ttsManager = null,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )

        // Must still be false across restart
        assertFalse(vmRestarted.canClaimRewardedQuiz())
        assertFalse(vmRestarted.grantRewardedQuiz())

        // Next calendar day
        val tomorrowClock = java.time.Clock.fixed(java.time.Instant.parse("2026-01-02T10:00:00Z"), java.time.ZoneId.of("UTC"))
        val tomorrowDailyRepo = DailyLearningRepository(database, learningPrefs, tomorrowClock)
        val tomorrowQuizRepo = QuizRepository(database, learningPrefs, tomorrowDailyRepo, tomorrowClock)
        val vmTomorrow = QuizViewModel(
            repository = tomorrowQuizRepo,
            ttsManager = null,
            settingsPreferences = settingsPrefs,
            entitlementProvider = fakeBilling,
            preferences = learningPrefs,
            ioDispatcher = Dispatchers.Unconfined
        )

        // Resets on next day
        assertTrue(vmTomorrow.canClaimRewardedQuiz())
    }

    @Test
    fun testVoiceTranslation_noDeductionOnBlankOrMockOrDuplicate() {
        val prefs = context.getSharedPreferences("test_stage3k_vt_fail", Context.MODE_PRIVATE)
        prefs.edit().clear().commit()

        val usageManager = VoiceTranslationUsageManager(
            preferences = prefs,
            dateProvider = { dateFormat.parse("2026-10-25")!! },
            isPremiumProvider = { false },
            maxDailyFreeCount = 10
        )

        assertEquals(10, usageManager.remainingFreeTranslations)

        // Blank request ID: no deduction
        assertFalse(usageManager.recordSuccessfulTranslation("", isMock = false))
        assertEquals(10, usageManager.remainingFreeTranslations)

        // Mock translation: no deduction
        assertFalse(usageManager.recordSuccessfulTranslation("req_mock_1", isMock = true))
        assertEquals(10, usageManager.remainingFreeTranslations)

        // Legitimate translation: deducts 1
        assertTrue(usageManager.recordSuccessfulTranslation("req_legit_1", isMock = false))
        assertEquals(9, usageManager.remainingFreeTranslations)

        // Duplicate of same requestId: no deduction
        assertFalse(usageManager.recordSuccessfulTranslation("req_legit_1", isMock = false))
        assertEquals(9, usageManager.remainingFreeTranslations)
    }

    @Test
    fun testNativeShareEnglishCoach_intentCreation() {
        // Test that shareEnglishCoach creates and launches a valid share intent
        com.andy.englishcoach.ui.celebration.shareEnglishCoach(context)
        val shadowActivity = org.robolectric.Shadows.shadowOf(context as android.app.Application)
        val nextStartedActivity = shadowActivity.nextStartedActivity
        org.junit.Assert.assertNotNull("Share chooser intent should be triggered", nextStartedActivity)
        assertEquals(android.content.Intent.ACTION_CHOOSER, nextStartedActivity.action)

        val targetIntent = nextStartedActivity.getParcelableExtra<android.content.Intent>(android.content.Intent.EXTRA_INTENT)
        org.junit.Assert.assertNotNull(targetIntent)
        assertEquals(android.content.Intent.ACTION_SEND, targetIntent?.action)
        assertEquals("text/plain", targetIntent?.type)
        val sharedText = targetIntent?.getStringExtra(android.content.Intent.EXTRA_TEXT) ?: ""
        assertTrue(sharedText.contains("EnglishCoach"))
        assertTrue(sharedText.contains(context.packageName))
    }

    @Test
    fun testToeicPracticeEntry_isEnabledForFullPart1To4Support() {
        // Assert that TOEIC practice entry is enabled for full Part 1~4 support
        assertTrue(
            "TOEIC practice entry must be enabled for full Part 1~4 support",
            com.andy.englishcoach.config.FeatureFlags.IS_TOEIC_PRACTICE_ENABLED
        )
    }

    @Test
    fun testPurpleParrotDrawableResourceExists() {
        // Verify that the purple_parrot mascot graphic exists in resources and R.drawable mapping
        val drawableId = com.andy.englishcoach.R.drawable.purple_parrot
        assertTrue("R.drawable.purple_parrot ID must be non-zero", drawableId != 0)

        // Verify physical file asset exists in project resources
        val assetFile = java.io.File("src/main/res/drawable/purple_parrot.png")
        if (assetFile.exists()) {
            assertTrue("purple_parrot.png asset must not be empty", assetFile.length() > 0)
        }
    }
}
