package com.andy.englishcoach.ad

import android.app.Activity
import android.content.Context
import com.andy.englishcoach.billing.DefaultBillingRepository
import com.andy.englishcoach.billing.FakeBillingRepository
import com.andy.englishcoach.billing.PremiumEntitlement
import com.andy.englishcoach.billing.PremiumEntitlementProvider
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Fake AdManager for unit testing AdMob monetization behaviors.
 */
class FakeAdManager(
    var entitlementProvider: PremiumEntitlementProvider = DefaultBillingRepository(),
    var isRewardedReady: Boolean = false,
    var isInterstitialReady: Boolean = false,
    var shouldUserEarnReward: Boolean = true
) : AdManager {

    var showRewardedCallCount = 0
    var showInterstitialCallCount = 0
    var loadRewardedCallCount = 0
    var loadInterstitialCallCount = 0

    override fun initialize(context: Context) {}

    override fun loadRewardedAd(context: Context) {
        if (entitlementProvider.isPremium) return
        loadRewardedCallCount++
        isRewardedReady = true
    }

    override fun isRewardedAdReady(): Boolean {
        if (entitlementProvider.isPremium) return false
        return isRewardedReady
    }

    override fun showRewardedAd(
        activity: Activity,
        onRewardEarned: () -> Unit,
        onAdDismissed: () -> Unit
    ) {
        showRewardedCallCount++
        if (entitlementProvider.isPremium) {
            onAdDismissed()
            return
        }

        if (!isRewardedReady) {
            // Fail-open
            onAdDismissed()
            return
        }

        val rewardOnce = AtomicBoolean(false)
        if (shouldUserEarnReward) {
            if (rewardOnce.compareAndSet(false, true)) {
                onRewardEarned()
            }
        }
        isRewardedReady = false
        onAdDismissed()
    }

    override fun loadInterstitialAd(context: Context) {
        if (entitlementProvider.isPremium) return
        loadInterstitialCallCount++
        isInterstitialReady = true
    }

    override fun isInterstitialAdReady(): Boolean {
        if (entitlementProvider.isPremium) return false
        return isInterstitialReady
    }

    override fun showInterstitialAd(activity: Activity, onAdDismissed: () -> Unit) {
        showInterstitialCallCount++
        if (entitlementProvider.isPremium) {
            onAdDismissed()
            return
        }

        if (!isInterstitialReady) {
            // Fail-open
            onAdDismissed()
            return
        }

        isInterstitialReady = false
        onAdDismissed()
    }
}

@RunWith(RobolectricTestRunner::class)
class Phase2BAdIntegrationTest {

    private lateinit var fakeBillingRepo: FakeBillingRepository
    private lateinit var fakeAdManager: FakeAdManager

    @Before
    fun setUp() {
        fakeBillingRepo = FakeBillingRepository(initialEntitlement = PremiumEntitlement.Free)
        fakeAdManager = FakeAdManager(entitlementProvider = fakeBillingRepo)
    }

    @Test
    fun testAdManager_officialGoogleTestIdsConfigured() {
        assertEquals("ca-app-pub-3940256099942544~3347511713", DefaultAdManager.TEST_APP_ID)
        assertEquals("ca-app-pub-3940256099942544/5224354917", DefaultAdManager.TEST_REWARDED_AD_UNIT_ID)
        assertEquals("ca-app-pub-3940256099942544/1033173712", DefaultAdManager.TEST_INTERSTITIAL_AD_UNIT_ID)
    }

    @Test
    fun testRewardedAd_failOpenWhenNotReady() {
        val dummyActivity = Activity()
        fakeAdManager.isRewardedReady = false

        var rewardGranted = false
        var dismissed = false

        fakeAdManager.showRewardedAd(
            activity = dummyActivity,
            onRewardEarned = { rewardGranted = true },
            onAdDismissed = { dismissed = true }
        )

        assertEquals(1, fakeAdManager.showRewardedCallCount)
        assertFalse("Reward must NOT be granted when ad fails or is not ready", rewardGranted)
        assertTrue("Dismiss callback must be called to fail open", dismissed)
    }

    @Test
    fun testRewardedAd_userEarnsReward_strictlyGrantedOnce() {
        val dummyActivity = Activity()
        fakeAdManager.isRewardedReady = true
        fakeAdManager.shouldUserEarnReward = true

        var rewardGrantedCount = 0
        var dismissed = false

        fakeAdManager.showRewardedAd(
            activity = dummyActivity,
            onRewardEarned = { rewardGrantedCount++ },
            onAdDismissed = { dismissed = true }
        )

        assertEquals(1, fakeAdManager.showRewardedCallCount)
        assertEquals(1, rewardGrantedCount)
        assertTrue(dismissed)
    }

    @Test
    fun testRewardedAd_userClosesEarlyWithoutEarningReward() {
        val dummyActivity = Activity()
        fakeAdManager.isRewardedReady = true
        fakeAdManager.shouldUserEarnReward = false

        var rewardGranted = false
        var dismissed = false

        fakeAdManager.showRewardedAd(
            activity = dummyActivity,
            onRewardEarned = { rewardGranted = true },
            onAdDismissed = { dismissed = true }
        )

        assertEquals(1, fakeAdManager.showRewardedCallCount)
        assertFalse("Reward must NOT be granted if user closes ad early", rewardGranted)
        assertTrue("Dismiss must be called", dismissed)
    }

    @Test
    fun testInterstitialAd_failOpenWhenNotReady() {
        val dummyActivity = Activity()
        fakeAdManager.isInterstitialReady = false

        var dismissed = false
        fakeAdManager.showInterstitialAd(
            activity = dummyActivity,
            onAdDismissed = { dismissed = true }
        )

        assertEquals(1, fakeAdManager.showInterstitialCallCount)
        assertTrue("Must fail open when interstitial is not ready", dismissed)
    }

    @Test
    fun testInterstitialAd_showsAndDismisses() {
        val dummyActivity = Activity()
        fakeAdManager.isInterstitialReady = true

        var dismissed = false
        fakeAdManager.showInterstitialAd(
            activity = dummyActivity,
            onAdDismissed = { dismissed = true }
        )

        assertEquals(1, fakeAdManager.showInterstitialCallCount)
        assertTrue(dismissed)
        assertFalse(fakeAdManager.isInterstitialReady)
    }

    @Test
    fun testPremiumUser_neverShowsAds() = kotlinx.coroutines.runBlocking {
        fakeBillingRepo.purchase(com.andy.englishcoach.billing.PremiumProduct.ANNUAL)
        assertTrue(fakeBillingRepo.isPremium)

        val dummyActivity = Activity()
        fakeAdManager.isRewardedReady = true
        fakeAdManager.isInterstitialReady = true

        // 1. Ready checks return false for Premium
        assertFalse(fakeAdManager.isRewardedAdReady())
        assertFalse(fakeAdManager.isInterstitialAdReady())

        // 2. Load requests are ignored
        fakeAdManager.loadRewardedAd(dummyActivity)
        fakeAdManager.loadInterstitialAd(dummyActivity)
        assertEquals(0, fakeAdManager.loadRewardedCallCount)
        assertEquals(0, fakeAdManager.loadInterstitialCallCount)

        // 3. Show calls immediately bypass without showing ads
        var rewardedDismissed = false
        var rewardEarned = false
        fakeAdManager.showRewardedAd(
            activity = dummyActivity,
            onRewardEarned = { rewardEarned = true },
            onAdDismissed = { rewardedDismissed = true }
        )
        assertTrue(rewardedDismissed)
        assertFalse(rewardEarned)

        var interstitialDismissed = false
        fakeAdManager.showInterstitialAd(
            activity = dummyActivity,
            onAdDismissed = { interstitialDismissed = true }
        )
        assertTrue(interstitialDismissed)
    }
}
