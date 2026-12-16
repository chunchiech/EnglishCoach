package com.andy.englishcoach.ad

import android.app.Activity
import com.andy.englishcoach.billing.FakeBillingRepository
import com.andy.englishcoach.billing.PremiumEntitlement
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class AdConfigurationTest {

    private lateinit var fakeBillingRepo: FakeBillingRepository

    @Before
    fun setUp() {
        fakeBillingRepo = FakeBillingRepository(initialEntitlement = PremiumEntitlement.Free)
    }

    @Test
    fun testDebugConfiguration_usesOfficialGoogleTestIds() {
        val debugConfig = AdConfiguration.forTesting(
            appId = DefaultAdManager.TEST_APP_ID,
            rewardedAdUnitId = DefaultAdManager.TEST_REWARDED_AD_UNIT_ID,
            interstitialAdUnitId = DefaultAdManager.TEST_INTERSTITIAL_AD_UNIT_ID,
            isConfigured = true,
            isTestEnvironment = true
        )

        assertEquals("ca-app-pub-3940256099942544~3347511713", debugConfig.appId)
        assertEquals("ca-app-pub-3940256099942544/5224354917", debugConfig.rewardedAdUnitId)
        assertEquals("ca-app-pub-3940256099942544/1033173712", debugConfig.interstitialAdUnitId)
        assertTrue("Debug configuration must be marked configured", debugConfig.isConfigured)
        assertTrue("Debug configuration must be test environment", debugConfig.isTestEnvironment)
    }

    @Test
    fun testReleaseUnconfigured_marksConfiguredFalseAndBlankIds() {
        val unconfiguredRelease = AdConfiguration(
            appId = "",
            rewardedAdUnitId = "",
            interstitialAdUnitId = "",
            isConfigured = false,
            isTestEnvironment = false
        )

        assertTrue(unconfiguredRelease.appId.isBlank())
        assertTrue(unconfiguredRelease.rewardedAdUnitId.isBlank())
        assertTrue(unconfiguredRelease.interstitialAdUnitId.isBlank())
        assertFalse("Release unconfigured must NOT be marked configured", unconfiguredRelease.isConfigured)
        assertFalse("Release environment must NOT be test environment", unconfiguredRelease.isTestEnvironment)
        assertNotEquals("Release must NEVER fall back to test Rewarded ID", DefaultAdManager.TEST_REWARDED_AD_UNIT_ID, unconfiguredRelease.rewardedAdUnitId)
        assertNotEquals("Release must NEVER fall back to test Interstitial ID", DefaultAdManager.TEST_INTERSTITIAL_AD_UNIT_ID, unconfiguredRelease.interstitialAdUnitId)
    }

    @Test
    fun testReleaseConfigured_usesProductionIds() {
        val prodAppId = "ca-app-pub-1234567890123456~1234567890"
        val prodRewarded = "ca-app-pub-1234567890123456/1111111111"
        val prodInterstitial = "ca-app-pub-1234567890123456/2222222222"

        val configuredRelease = AdConfiguration(
            appId = prodAppId,
            rewardedAdUnitId = prodRewarded,
            interstitialAdUnitId = prodInterstitial,
            isConfigured = true,
            isTestEnvironment = false
        )

        assertEquals(prodAppId, configuredRelease.appId)
        assertEquals(prodRewarded, configuredRelease.rewardedAdUnitId)
        assertEquals(prodInterstitial, configuredRelease.interstitialAdUnitId)
        assertTrue(configuredRelease.isConfigured)
        assertFalse(configuredRelease.isTestEnvironment)
    }

    @Test
    fun testUnconfiguredRelease_adManagerSafelyFailsOpenWithoutReward() {
        val unconfiguredRelease = AdConfiguration(
            appId = "",
            rewardedAdUnitId = "",
            interstitialAdUnitId = "",
            isConfigured = false,
            isTestEnvironment = false
        )

        val adManager = DefaultAdManager(
            entitlementProvider = fakeBillingRepo,
            config = unconfiguredRelease
        )

        val activity = Activity()

        // 1. Ready checks must return false
        assertFalse("Rewarded ad must not be ready when unconfigured", adManager.isRewardedAdReady())
        assertFalse("Interstitial ad must not be ready when unconfigured", adManager.isInterstitialAdReady())

        // 2. Load attempts must safely do nothing
        adManager.loadRewardedAd(activity)
        adManager.loadInterstitialAd(activity)
        assertFalse(adManager.isRewardedAdReady())
        assertFalse(adManager.isInterstitialAdReady())

        // 3. showRewardedAd must fail open (call onAdDismissed) and NEVER grant reward
        var rewardEarned = false
        var dismissed = false
        adManager.showRewardedAd(
            activity = activity,
            onRewardEarned = { rewardEarned = true },
            onAdDismissed = { dismissed = true }
        )
        assertTrue("showRewardedAd must fail open and dismiss", dismissed)
        assertFalse("showRewardedAd must NEVER grant reward when ad is unconfigured/not shown", rewardEarned)

        // 4. showInterstitialAd must fail open (call onAdDismissed)
        var interstitialDismissed = false
        adManager.showInterstitialAd(
            activity = activity,
            onAdDismissed = { interstitialDismissed = true }
        )
        assertTrue("showInterstitialAd must fail open and dismiss", interstitialDismissed)
    }

    @Test
    fun testUnconfiguredRelease_premiumUserStillBypassesGracefully() = kotlinx.coroutines.runBlocking {
        fakeBillingRepo.purchase(com.andy.englishcoach.billing.PremiumProduct.ANNUAL)
        assertTrue(fakeBillingRepo.isPremium)

        val unconfiguredRelease = AdConfiguration(
            appId = "",
            rewardedAdUnitId = "",
            interstitialAdUnitId = "",
            isConfigured = false,
            isTestEnvironment = false
        )

        val adManager = DefaultAdManager(
            entitlementProvider = fakeBillingRepo,
            config = unconfiguredRelease
        )

        val activity = Activity()

        var dismissed = false
        var rewardEarned = false
        adManager.showRewardedAd(
            activity = activity,
            onRewardEarned = { rewardEarned = true },
            onAdDismissed = { dismissed = true }
        )
        assertTrue(dismissed)
        assertFalse(rewardEarned)

        var interstitialDismissed = false
        adManager.showInterstitialAd(
            activity = activity,
            onAdDismissed = { interstitialDismissed = true }
        )
        assertTrue(interstitialDismissed)
    }

    // --- Task A & C: AdMobIdValidator Tests ---

    @Test
    fun testAdMobIdValidator_rejectsMissingOrBlankRequiredIds() {
        // Blank App ID
        val res1 = AdMobIdValidator.validateProductionConfig("", "ca-app-pub-1234567890123456/1111111111", "ca-app-pub-1234567890123456/2222222222")
        assertTrue(res1 is AdMobValidationResult.Invalid)

        // Blank Rewarded ID
        val res2 = AdMobIdValidator.validateProductionConfig("ca-app-pub-1234567890123456~1234567890", "", "ca-app-pub-1234567890123456/2222222222")
        assertTrue(res2 is AdMobValidationResult.Invalid)
    }

    @Test
    fun testAdMobIdValidator_allowsNullOrBlankInterstitialUnitIdWhenUnused() {
        // Null interstitial ID is allowed when only rewarded ads are in use
        val resNull = AdMobIdValidator.validateProductionConfig(
            appId = "ca-app-pub-9011851536297498~4978485116",
            rewardedUnitId = "ca-app-pub-9011851536297498/4914905930",
            interstitialUnitId = null
        )
        assertTrue("Null interstitial unit ID must be valid when unused", resNull is AdMobValidationResult.Valid)

        // Blank string interstitial ID is allowed
        val resBlank = AdMobIdValidator.validateProductionConfig(
            appId = "ca-app-pub-9011851536297498~4978485116",
            rewardedUnitId = "ca-app-pub-9011851536297498/4914905930",
            interstitialUnitId = "   "
        )
        assertTrue("Blank interstitial unit ID must be valid when unused", resBlank is AdMobValidationResult.Valid)

        // But if an interstitial ID IS provided, it must still be valid
        val resInvalidProvided = AdMobIdValidator.validateProductionConfig(
            appId = "ca-app-pub-9011851536297498~4978485116",
            rewardedUnitId = "ca-app-pub-9011851536297498/4914905930",
            interstitialUnitId = "invalid-interstitial-id"
        )
        assertTrue("Malformed interstitial unit ID must still be rejected", resInvalidProvided is AdMobValidationResult.Invalid)
    }

    @Test
    fun testAdMobIdValidator_rejectsGoogleOfficialTestIds() {
        val result = AdMobIdValidator.validateProductionConfig(
            appId = DefaultAdManager.TEST_APP_ID,
            rewardedUnitId = DefaultAdManager.TEST_REWARDED_AD_UNIT_ID,
            interstitialUnitId = DefaultAdManager.TEST_INTERSTITIAL_AD_UNIT_ID
        )
        assertTrue("Official Google test IDs must be rejected for production", result is AdMobValidationResult.Invalid)
        val errors = (result as AdMobValidationResult.Invalid).errors
        assertTrue(errors.any { it.contains("Google official test ID") })
    }

    @Test
    fun testAdMobIdValidator_rejectsAllZeroPlaceholderIds() {
        val result = AdMobIdValidator.validateProductionConfig(
            appId = "ca-app-pub-0000000000000000~0000000000",
            rewardedUnitId = "ca-app-pub-0000000000000000/0000000000",
            interstitialUnitId = "ca-app-pub-0000000000000000/1111111111"
        )
        assertTrue("All-zero dummy placeholder IDs must be rejected", result is AdMobValidationResult.Invalid)
        val errors = (result as AdMobValidationResult.Invalid).errors
        assertTrue(errors.any { it.contains("placeholder") })
    }

    @Test
    fun testAdMobIdValidator_rejectsMalformedAppId() {
        val malformedAppIds = listOf(
            "invalid-string",
            "ca-app-pub-12345~67890", // too few digits
            "ca-app-pub-1234567890123456/1234567890", // slash instead of tilde
            "pub-1234567890123456~1234567890" // missing ca-app- prefix
        )

        for (malformed in malformedAppIds) {
            val res = AdMobIdValidator.validateProductionConfig(
                appId = malformed,
                rewardedUnitId = "ca-app-pub-1234567890123456/1111111111",
                interstitialUnitId = "ca-app-pub-1234567890123456/2222222222"
            )
            assertTrue("Malformed App ID '$malformed' must be rejected", res is AdMobValidationResult.Invalid)
        }
    }

    @Test
    fun testAdMobIdValidator_rejectsMalformedAdUnitIds() {
        val malformedAdUnits = listOf(
            "not-an-ad-unit",
            "ca-app-pub-1234567890123456~1111111111", // tilde instead of slash
            "ca-app-pub-123/456", // too few digits
            "ca-app-pub-1234567890123456/abc" // non-digits
        )

        for (malformed in malformedAdUnits) {
            val res = AdMobIdValidator.validateProductionConfig(
                appId = "ca-app-pub-1234567890123456~1234567890",
                rewardedUnitId = malformed,
                interstitialUnitId = "ca-app-pub-1234567890123456/2222222222"
            )
            assertTrue("Malformed Ad Unit ID '$malformed' must be rejected", res is AdMobValidationResult.Invalid)
        }
    }

    @Test
    fun testAdMobIdValidator_rejectsDuplicateRewardedAndInterstitialIds() {
        val duplicateId = "ca-app-pub-1234567890123456/9999999999"
        val result = AdMobIdValidator.validateProductionConfig(
            appId = "ca-app-pub-1234567890123456~1234567890",
            rewardedUnitId = duplicateId,
            interstitialUnitId = duplicateId
        )
        assertTrue("Duplicate Rewarded and Interstitial IDs must be rejected", result is AdMobValidationResult.Invalid)
        val errors = (result as AdMobValidationResult.Invalid).errors
        assertTrue(errors.any { it.contains("distinct") })
    }

    @Test
    fun testAdMobIdValidator_acceptsValidlyFormattedIds() {
        val result = AdMobIdValidator.validateProductionConfig(
            appId = "ca-app-pub-1234567890123456~1234567890",
            rewardedUnitId = "ca-app-pub-1234567890123456/1111111111",
            interstitialUnitId = "ca-app-pub-1234567890123456/2222222222"
        )
        assertTrue("Properly formatted distinct IDs must pass structural validation", result is AdMobValidationResult.Valid)
    }

    @Test
    fun testAdMobIdValidator_acceptsOfficialAndroidProductionIds() {
        val result = AdMobIdValidator.validateProductionConfig(
            appId = "ca-app-pub-9011851536297498~4978485116",
            rewardedUnitId = "ca-app-pub-9011851536297498/4914905930",
            interstitialUnitId = ""
        )
        assertTrue("Official Android production IDs must be structurally Valid", result is AdMobValidationResult.Valid)
    }

    @Test
    fun testAdMobIdValidator_singleIdHelpers() {
        assertFalse(AdMobIdValidator.isValidProductionAppId(null))
        assertFalse(AdMobIdValidator.isValidProductionAppId(""))
        assertFalse(AdMobIdValidator.isValidProductionAppId(DefaultAdManager.TEST_APP_ID))
        assertFalse(AdMobIdValidator.isValidProductionAppId("ca-app-pub-0000000000000000~0000000000"))
        assertTrue(AdMobIdValidator.isValidProductionAppId("ca-app-pub-9876543210987654~9876543210"))

        assertFalse(AdMobIdValidator.isValidProductionAdUnitId(null))
        assertFalse(AdMobIdValidator.isValidProductionAdUnitId(""))
        assertFalse(AdMobIdValidator.isValidProductionAdUnitId(DefaultAdManager.TEST_REWARDED_AD_UNIT_ID))
        assertFalse(AdMobIdValidator.isValidProductionAdUnitId("ca-app-pub-0000000000000000/0000000000"))
        assertTrue(AdMobIdValidator.isValidProductionAdUnitId("ca-app-pub-9876543210987654/1234567890"))
    }
}
