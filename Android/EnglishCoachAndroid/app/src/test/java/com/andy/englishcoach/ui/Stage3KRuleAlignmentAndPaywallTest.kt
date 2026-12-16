package com.andy.englishcoach.ui

import android.content.Context
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.android.billingclient.api.BillingClient
import com.andy.englishcoach.billing.BillingProductCatalog
import com.andy.englishcoach.billing.FakeBillingRepository
import com.andy.englishcoach.billing.GooglePlayPricingPhaseData
import com.andy.englishcoach.billing.GooglePlayProductData
import com.andy.englishcoach.billing.GooglePlayProductDetailsMapper
import com.andy.englishcoach.billing.GooglePlaySubscriptionOfferData
import com.andy.englishcoach.billing.PremiumEntitlement
import com.andy.englishcoach.billing.PremiumProduct
import com.andy.englishcoach.billing.PremiumProductType
import com.andy.englishcoach.billing.ReviewQuizGatingPolicy
import com.andy.englishcoach.config.FeatureFlags
import com.andy.englishcoach.data.database.EnglishCoachDatabase
import com.andy.englishcoach.data.database.entity.VocabularyEntity
import com.andy.englishcoach.data.database.entity.WordProgressEntity
import com.andy.englishcoach.data.model.ToeicTarget
import com.andy.englishcoach.data.preference.InMemoryDailyLearningPreferences
import com.andy.englishcoach.data.preference.InMemorySettingsPreferences
import com.andy.englishcoach.data.repository.DailyLearningRepository
import com.andy.englishcoach.data.repository.QuizRepository
import com.andy.englishcoach.data.repository.ReviewRepository
import com.andy.englishcoach.translation.usage.VoiceTranslationUsageManager
import com.andy.englishcoach.ui.dashboard.DashboardViewModel
import com.andy.englishcoach.ui.review.ReviewViewModel
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.time.Clock
import java.time.Instant
import java.time.ZoneId

@RunWith(RobolectricTestRunner::class)
class Stage3KRuleAlignmentAndPaywallTest {

    private lateinit var context: Context
    private lateinit var db: EnglishCoachDatabase
    private lateinit var preferences: InMemoryDailyLearningPreferences
    private lateinit var settingsPreferences: InMemorySettingsPreferences
    private lateinit var learningRepo: DailyLearningRepository
    private lateinit var quizRepo: QuizRepository
    private lateinit var reviewRepo: ReviewRepository
    private lateinit var fakeBillingRepo: FakeBillingRepository

    private val fixedZone = ZoneId.of("UTC")
    private val fixedClock = Clock.fixed(Instant.parse("2026-09-21T09:00:00Z"), fixedZone)

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        db = Room.inMemoryDatabaseBuilder(context, EnglishCoachDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        preferences = InMemoryDailyLearningPreferences()
        settingsPreferences = InMemorySettingsPreferences()
        learningRepo = DailyLearningRepository(db, preferences, fixedClock)
        quizRepo = QuizRepository(db, preferences, learningRepo, fixedClock)
        reviewRepo = ReviewRepository(db, preferences, fixedClock)
        fakeBillingRepo = FakeBillingRepository(initialEntitlement = PremiumEntitlement.Free)

        val words = listOf(
            VocabularyEntity(
                id = 1L,
                word = "acquire",
                phonetic = "/əˈkwaɪ.ɚ/",
                translation = "獲得，收購",
                example = "The company aims to acquire new assets.",
                exampleTranslation = "該公司致力於收購新資產。",
                level = "toeic_basic",
                difficulty = 1,
                topic = "Business",
                subtopic = "Corporate",
                examTags = "TOEIC",
                partOfSpeech = "v."
            ),
            VocabularyEntity(
                id = 2L,
                word = "dividend",
                phonetic = "/ˈdɪv.ə.dend/",
                translation = "股息，紅利",
                example = "Shareholders received a quarterly dividend.",
                exampleTranslation = "股東領取了季度股息。",
                level = "toeic_basic",
                difficulty = 1,
                topic = "Finance",
                subtopic = "Investment",
                examTags = "TOEIC",
                partOfSpeech = "n."
            )
        )
        db.vocabularyDao().insertAll(words)
    }

    @After
    fun tearDown() {
        db.close()
    }

    // 1. Annual Plan has NO free trial, Monthly has NO free trial, Lifetime is not purchasable
    @Test
    fun testAnnualAndMonthly_noFreeTrialConfigured() {
        assertFalse("Annual must not have free trial", PremiumProduct.ANNUAL.hasFreeTrial)
        assertEquals("Annual free trial days must be 0", 0, PremiumProduct.ANNUAL.freeTrialDays)

        assertFalse("Monthly must not have free trial", PremiumProduct.MONTHLY.hasFreeTrial)
        assertEquals("Monthly free trial days must be 0", 0, PremiumProduct.MONTHLY.freeTrialDays)

        // Purchasable schemes contain only Monthly and Annual
        assertEquals(listOf(PremiumProduct.MONTHLY, PremiumProduct.ANNUAL), PremiumProduct.purchasableProducts)
        assertTrue(PremiumProduct.MONTHLY.isPurchasable)
        assertTrue(PremiumProduct.ANNUAL.isPurchasable)
        assertFalse(PremiumProduct.LIFETIME.isPurchasable)

        // Product IDs must remain intact
        assertEquals("com.andy.englishcoach.premium.annual", PremiumProduct.ANNUAL.productId)
        assertEquals("com.andy.englishcoach.premium.monthly", PremiumProduct.MONTHLY.productId)
        assertEquals("com.andy.englishcoach.premium.lifetime", PremiumProduct.LIFETIME.productId)
    }

    // 2. GooglePlayProductDetailsMapper filters out free trial phase and selects standard recurring
    @Test
    fun testProductDetailsMapper_selectsRecurringBaseOfferWithoutTrial() {
        val annualWithTrialData = GooglePlayProductData(
            productId = PremiumProduct.ANNUAL.productId,
            productType = BillingClient.ProductType.SUBS,
            title = "EnglishCoach Annual",
            subscriptionOffers = listOf(
                GooglePlaySubscriptionOfferData(
                    basePlanId = "annual-plan",
                    offerId = "free-trial-offer",
                    offerToken = "token_trial_offer",
                    pricingPhases = listOf(
                        GooglePlayPricingPhaseData(
                            formattedPrice = "Free",
                            priceCurrencyCode = "TWD",
                            priceAmountMicros = 0L,
                            billingPeriod = "P7D",
                            recurrenceMode = 2
                        ),
                        GooglePlayPricingPhaseData(
                            formattedPrice = "NT$690",
                            priceCurrencyCode = "TWD",
                            priceAmountMicros = 690_000_000L,
                            billingPeriod = "P1Y",
                            recurrenceMode = 1
                        )
                    )
                ),
                GooglePlaySubscriptionOfferData(
                    basePlanId = "annual-plan",
                    offerId = null,
                    offerToken = "token_base_offer",
                    pricingPhases = listOf(
                        GooglePlayPricingPhaseData(
                            formattedPrice = "NT$690",
                            priceCurrencyCode = "TWD",
                            priceAmountMicros = 690_000_000L,
                            billingPeriod = "P1Y",
                            recurrenceMode = 1
                        )
                    )
                )
            )
        )

        val mapped = GooglePlayProductDetailsMapper.mapProductData(annualWithTrialData)
        assertNotNull(mapped)
        assertEquals(PremiumProduct.ANNUAL, mapped?.product)
        assertFalse(mapped!!.hasFreeTrial)
        assertEquals(0, mapped.freeTrialDays)
        assertEquals("token_base_offer", mapped.offerToken)
        assertEquals("NT$690", mapped.displayPrice)
    }

    // 3. Existing Lifetime purchaser compatibility & purchase rejection
    @Test
    fun testExistingLifetimePurchaser_maintainsProEntitlement() = runBlocking {
        val lifetimeEntitlement = PremiumEntitlement.Premium(PremiumProduct.LIFETIME)
        assertTrue(lifetimeEntitlement.isPremium)
        assertTrue(lifetimeEntitlement.isLifetime)
        assertEquals(PremiumProduct.LIFETIME, lifetimeEntitlement.product)
        assertEquals(PremiumProductType.ONE_TIME, PremiumProduct.LIFETIME.type)

        val repo = FakeBillingRepository(lifetimeEntitlement)
        assertTrue(repo.isPremium)
        assertEquals(lifetimeEntitlement, repo.entitlement.value)

        // Purchasing Lifetime is rejected
        val purchaseResult = repo.purchase(PremiumProduct.LIFETIME)
        assertTrue(purchaseResult is com.andy.englishcoach.billing.BillingResult.Error)
        assertEquals("終身方案已停止販售，請選擇月訂閱或年訂閱方案", (purchaseResult as com.andy.englishcoach.billing.BillingResult.Error).message)

        // Purchasable products exposed to UI contains only Monthly and Annual
        val products = repo.getProducts()
        assertEquals(2, products.size)
        assertEquals(PremiumProduct.MONTHLY, products[0].product)
        assertEquals(PremiumProduct.ANNUAL, products[1].product)
    }

    // 4. Smart Review Center is completely free with no paywall or quota gating
    @Test
    fun testReviewCenter_completelyFreeForAllUsers() {
        val freePolicy = ReviewQuizGatingPolicy.Free
        assertTrue("Free user can start review quiz with due words", freePolicy.canStartReviewQuiz(0, 5))
        assertFalse("Free user should NEVER see paywall for review quiz", freePolicy.shouldShowPaywallOnReviewQuiz(0, 5))

        val premiumPolicy = ReviewQuizGatingPolicy.Premium
        assertTrue(premiumPolicy.canStartReviewQuiz(0, 5))
        assertFalse(premiumPolicy.shouldShowPaywallOnReviewQuiz(0, 5))

        val reviewVm = ReviewViewModel(
            reviewRepository = reviewRepo,
            ttsManager = null,
            entitlementProvider = fakeBillingRepo
        )
        val state = reviewVm.uiState.value
        assertFalse("Review VM isDailyLimitReached must be false", state.isDailyLimitReached)
        assertEquals("Review VM remainingQuota must be unlimited", Int.MAX_VALUE, state.remainingQuota)
    }

    // 5. Dashboard information architecture & voice translation progress
    @Test
    fun testDashboardInformationArchitecture_containsCardsAndVoiceProgress() {
        val usagePrefs = context.getSharedPreferences("test_voice_prefs", Context.MODE_PRIVATE)
        val voiceUsageManager = VoiceTranslationUsageManager(usagePrefs, isPremiumProvider = { false })

        val dashboardVm = DashboardViewModel(
            learningRepository = learningRepo,
            quizRepository = quizRepo,
            reviewRepository = reviewRepo,
            preferences = preferences,
            database = db,
            clock = fixedClock,
            entitlementProvider = fakeBillingRepo,
            settingsPreferences = settingsPreferences,
            voiceTranslationUsageManager = voiceUsageManager
        )

        val state = dashboardVm.uiState.value
        assertEquals(10, state.maxWordsCount)
        assertEquals(10, state.maxQuizCount)
        assertEquals(10, state.maxVoiceTranslations)
        assertEquals(10, state.remainingVoiceTranslations)

        // TOEIC practice feature flag is enabled for full Part 1~4 support
        assertTrue(FeatureFlags.IS_TOEIC_PRACTICE_ENABLED)
    }

    // 6. Voice Translation Tutorial Preference
    @Test
    fun testVoiceTranslationTutorial_defaultsToShownThenPersisted() {
        val prefs = context.getSharedPreferences("voice_translation_prefs_test", Context.MODE_PRIVATE)
        assertFalse(prefs.getBoolean("hasSeenVoiceTutorial", false))

        // Mark as seen
        prefs.edit().putBoolean("hasSeenVoiceTutorial", true).apply()
        assertTrue(prefs.getBoolean("hasSeenVoiceTutorial", false))
    }


}
