package com.andy.englishcoach

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.billing.BillingError
import com.andy.englishcoach.billing.BillingProductCatalog
import com.andy.englishcoach.billing.PremiumEntitlement
import com.andy.englishcoach.billing.PremiumProduct
import com.andy.englishcoach.billing.PremiumProductInfo
import com.andy.englishcoach.billing.PremiumProductType
import com.andy.englishcoach.ui.paywall.PaywallCatalogLoadState
import com.andy.englishcoach.ui.paywall.PaywallPresentationMapper
import com.andy.englishcoach.util.FeedbackAndShareHelper
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows

@RunWith(RobolectricTestRunner::class)
class M22UpgradeAndFixesUnitTest {

    private lateinit var context: Context

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
    }

    @Test
    fun openPlayStoreListing_prioritizesMarketUriAndFallsBackToHttpsWithoutCrashing() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        Shadows.shadowOf(activity.application).checkActivities(true)
        val pm = activity.packageManager
        val shadowPm = Shadows.shadowOf(pm)

        // Neither market:// nor https:// registered -> returns false without crashing
        assertFalse(FeedbackAndShareHelper.openPlayStoreListing(activity))

        // Register browser handler for https:// fallback
        val webComponent = android.content.ComponentName("com.android.browser", "com.android.browser.BrowserActivity")
        shadowPm.addActivityIfNotPresent(webComponent)
        val httpsFilter = IntentFilter(Intent.ACTION_VIEW).apply {
            addCategory(Intent.CATEGORY_DEFAULT)
            addDataScheme("https")
        }
        shadowPm.addIntentFilterForActivity(webComponent, httpsFilter)

        val openedWeb = FeedbackAndShareHelper.openPlayStoreListing(activity)
        assertTrue(openedWeb)
        val started = Shadows.shadowOf(activity).nextStartedActivity
        assertNotNull(started)
        assertEquals(
            "https://play.google.com/store/apps/details?id=${BuildConfig.APPLICATION_ID}",
            started.dataString
        )

        // Register Play Store handler for market:// priority
        val marketComponent = android.content.ComponentName("com.android.vending", "com.android.vending.AssetBrowserActivity")
        shadowPm.addActivityIfNotPresent(marketComponent)
        val marketFilter = IntentFilter(Intent.ACTION_VIEW).apply {
            addCategory(Intent.CATEGORY_DEFAULT)
            addDataScheme("market")
        }
        shadowPm.addIntentFilterForActivity(marketComponent, marketFilter)

        val openedMarket = FeedbackAndShareHelper.openPlayStoreListing(activity)
        assertTrue(openedMarket)
        val marketStarted = Shadows.shadowOf(activity).nextStartedActivity
        assertEquals(
            "market://details?id=${BuildConfig.APPLICATION_ID}",
            marketStarted.dataString
        )
    }

    @Test
    fun paywallPresentationMapper_computesRealAnnualValueWithoutHardcodedPrices() {
        val catalog = BillingProductCatalog.Available(
            listOf(
                PremiumProductInfo(
                    product = PremiumProduct.MONTHLY,
                    productId = PremiumProduct.MONTHLY.productId,
                    title = PremiumProduct.MONTHLY.title,
                    displayPrice = "NT$150",
                    billingPeriod = PremiumProduct.MONTHLY.billingPeriod,
                    type = PremiumProductType.SUBSCRIPTION,
                    description = PremiumProduct.MONTHLY.description,
                    currencyCode = "TWD",
                    offerToken = "monthly-token"
                ),
                PremiumProductInfo(
                    product = PremiumProduct.ANNUAL,
                    productId = PremiumProduct.ANNUAL.productId,
                    title = PremiumProduct.ANNUAL.title,
                    displayPrice = "NT$990",
                    billingPeriod = PremiumProduct.ANNUAL.billingPeriod,
                    type = PremiumProductType.SUBSCRIPTION,
                    description = PremiumProduct.ANNUAL.description,
                    currencyCode = "TWD",
                    offerToken = "annual-token"
                )
            )
        )

        val state = PaywallPresentationMapper.buildState(
            currentEntitlement = PremiumEntitlement.Free,
            catalog = catalog
        )

        assertEquals(PaywallCatalogLoadState.LOADED, state.catalogLoadState)
        assertTrue(state.hasAnyPurchasablePlan)
        assertEquals("NT$150", state.monthlyPlan?.localizedPrice)
        assertEquals("NT$990", state.annualPlan?.localizedPrice)
        assertTrue(state.annualPlan?.badgeText.orEmpty().contains("省 45%"))
        assertTrue(state.annualPlan?.equivalentMonthlyText.orEmpty().contains("平均每月約"))
        assertTrue(state.annualPlan?.savingsDetailText.orEmpty().contains("現省"))
    }

    @Test
    fun paywallPresentationMapper_errorOrEmptyCatalog_disablesPurchaseAndShowsNoFakePrices() {
        val errorState = PaywallPresentationMapper.buildState(
            currentEntitlement = PremiumEntitlement.Free,
            catalog = BillingProductCatalog.Error(BillingError.SERVICE_UNAVAILABLE, "Play Store unavailable")
        )
        assertEquals(PaywallCatalogLoadState.ERROR, errorState.catalogLoadState)
        assertFalse(errorState.hasAnyPurchasablePlan)
        assertEquals(null, errorState.monthlyPlan)
        assertEquals(null, errorState.annualPlan)
    }
}
