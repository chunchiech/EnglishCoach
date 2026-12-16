package com.andy.englishcoach.ui.paywall

import com.andy.englishcoach.billing.BillingError
import com.andy.englishcoach.billing.BillingProductCatalog
import com.andy.englishcoach.billing.BillingResult
import com.andy.englishcoach.billing.DailyTargetPolicy
import com.andy.englishcoach.billing.FakeBillingRepository
import com.andy.englishcoach.billing.PremiumEntitlement
import com.andy.englishcoach.billing.PremiumProduct
import com.andy.englishcoach.billing.PremiumProductInfo
import com.andy.englishcoach.billing.PremiumProductType
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Stage M5 Unit Tests for Paywall Presentation, Pricing Fidelity, Membership UX,
 * and Entitlement Consistency (using Fake ProductDetails / FakeBillingRepository —
 * NOT a real Google Play Sandbox purchase verification).
 */
class PaywallPresentationAndUxTest {

    private fun sampleMonthlyInfo(price: String = "US$2.99", trialDays: Int = 0) = PremiumProductInfo(
        product = PremiumProduct.MONTHLY,
        productId = PremiumProduct.MONTHLY.productId,
        title = "月繳方案",
        displayPrice = price,
        billingPeriod = "/ 月",
        type = PremiumProductType.SUBSCRIPTION,
        hasFreeTrial = trialDays > 0,
        freeTrialDays = trialDays,
        description = "Google Play Monthly",
        currencyCode = "USD",
        offerToken = "fake_monthly_token"
    )

    private fun sampleAnnualInfo(price: String = "US$22.99", trialDays: Int = 0) = PremiumProductInfo(
        product = PremiumProduct.ANNUAL,
        productId = PremiumProduct.ANNUAL.productId,
        title = "年繳方案",
        displayPrice = price,
        billingPeriod = "/ 年",
        type = PremiumProductType.SUBSCRIPTION,
        hasFreeTrial = trialDays > 0,
        freeTrialDays = trialDays,
        description = "Google Play Annual",
        currencyCode = "USD",
        offerToken = "fake_annual_token"
    )

    private fun sampleLifetimeInfo(price: String = "US$49.99") = PremiumProductInfo(
        product = PremiumProduct.LIFETIME,
        productId = PremiumProduct.LIFETIME.productId,
        title = "終身方案",
        displayPrice = price,
        billingPeriod = "一次性購買",
        type = PremiumProductType.ONE_TIME,
        hasFreeTrial = false,
        freeTrialDays = 0,
        description = "Google Play Lifetime INAPP",
        currencyCode = "USD",
        offerToken = null
    )

    @Test
    fun freeUserSeesUpgradeHeaderAndTruthfulComparisonRows() {
        val state = PaywallPresentationMapper.buildState(
            currentEntitlement = PremiumEntitlement.Free,
            catalog = BillingProductCatalog.Available(listOf(sampleMonthlyInfo(), sampleAnnualInfo()))
        )

        assertFalse(state.isPremiumUser)
        assertNull(state.currentProduct)
        assertEquals("升級 EnglishCoach PRO", state.headerTitle)
        assertTrue(state.comparisonRows.isNotEmpty())
        assertTrue(state.freeBenefits.isNotEmpty())
        assertTrue(state.proBenefits.isNotEmpty())
    }

    @Test
    fun proUserSeesMembershipStatusAndNotFreeSalesPitch() {
        val monthlyPro = PaywallPresentationMapper.buildState(
            currentEntitlement = PremiumEntitlement.Premium(PremiumProduct.MONTHLY),
            catalog = BillingProductCatalog.Available(listOf(sampleMonthlyInfo(), sampleAnnualInfo()))
        )
        assertTrue(monthlyPro.isPremiumUser)
        assertEquals("PRO 會員與訂閱管理", monthlyPro.headerTitle)
        assertEquals("月訂閱生效中", monthlyPro.membershipStatusBadge)
        assertTrue(monthlyPro.canManageGooglePlaySubscription)

        val annualPro = PaywallPresentationMapper.buildState(
            currentEntitlement = PremiumEntitlement.Premium(PremiumProduct.ANNUAL),
            catalog = BillingProductCatalog.Available(listOf(sampleMonthlyInfo(), sampleAnnualInfo()))
        )
        assertEquals("年訂閱生效中", annualPro.membershipStatusBadge)
        assertTrue(annualPro.canManageGooglePlaySubscription)

        val lifetimePro = PaywallPresentationMapper.buildState(
            currentEntitlement = PremiumEntitlement.Premium(PremiumProduct.LIFETIME),
            catalog = BillingProductCatalog.Available(listOf(sampleMonthlyInfo(), sampleAnnualInfo()))
        )
        assertEquals("終身會員（一次性購買）", lifetimePro.membershipStatusBadge)
        assertFalse(lifetimePro.canManageGooglePlaySubscription)
        assertTrue(lifetimePro.membershipBillingNote!!.contains("非自動續訂"))
    }

    @Test
    fun monthlyPlanUsesExactGooglePlayLocalizedPriceNotHardcodedFallback() {
        val state = PaywallPresentationMapper.buildState(
            currentEntitlement = PremiumEntitlement.Free,
            catalog = BillingProductCatalog.Available(listOf(sampleMonthlyInfo(price = "¥450")))
        )

        assertEquals(PaywallCatalogLoadState.LOADED, state.catalogLoadState)
        assertNotNull(state.monthlyPlan)
        assertEquals("¥450", state.monthlyPlan!!.localizedPrice)
        assertEquals("/ 月", state.monthlyPlan!!.billingPeriodSuffix)
        assertEquals("按月自動續訂", state.monthlyPlan!!.billingCycleLabel)
        assertTrue(state.monthlyPlan!!.isSubscription)
        assertFalse(state.monthlyPlan!!.isOneTimePurchase)
    }

    @Test
    fun annualPlanUsesExactGooglePlayLocalizedPriceAndAnnualPeriodNotMonthly() {
        val state = PaywallPresentationMapper.buildState(
            currentEntitlement = PremiumEntitlement.Free,
            catalog = BillingProductCatalog.Available(listOf(sampleAnnualInfo(price = "€19.99")))
        )

        assertNotNull(state.annualPlan)
        assertEquals("€19.99", state.annualPlan!!.localizedPrice)
        assertEquals("/ 年", state.annualPlan!!.billingPeriodSuffix)
        assertFalse(state.annualPlan!!.billingPeriodSuffix.contains("月"))
        assertEquals("按年自動續訂", state.annualPlan!!.billingCycleLabel)
    }

    @Test
    fun lifetimeInAppPlanDisplaysLocalizedPriceAsOneTimeNonRecurring() {
        val state = PaywallPresentationMapper.buildState(
            currentEntitlement = PremiumEntitlement.Free,
            catalog = BillingProductCatalog.Available(
                listOf(sampleMonthlyInfo(), sampleAnnualInfo(), sampleLifetimeInfo(price = "NT$1,490"))
            )
        )

        assertNotNull(state.lifetimePlan)
        assertEquals("NT$1,490", state.lifetimePlan!!.localizedPrice)
        assertEquals("一次性購買", state.lifetimePlan!!.billingPeriodSuffix)
        assertEquals("一次性購買（非自動續訂）", state.lifetimePlan!!.billingCycleLabel)
        assertTrue(state.lifetimePlan!!.isOneTimePurchase)
        assertFalse(state.lifetimePlan!!.isSubscription)
    }

    @Test
    fun loadingCatalogHidesPlansAndNeverShowsZeroOrHardcodedPrice() {
        val state = PaywallPresentationMapper.buildState(
            currentEntitlement = PremiumEntitlement.Free,
            catalog = BillingProductCatalog.Loading
        )

        assertEquals(PaywallCatalogLoadState.LOADING, state.catalogLoadState)
        assertNull(state.monthlyPlan)
        assertNull(state.annualPlan)
        assertNull(state.lifetimePlan)
        assertFalse(state.hasAnyPurchasablePlan)
    }

    @Test
    fun errorCatalogClearsOldPricesAndExposesRetryableError() {
        val state = PaywallPresentationMapper.buildState(
            currentEntitlement = PremiumEntitlement.Free,
            catalog = BillingProductCatalog.Error(BillingError.SERVICE_UNAVAILABLE, "Play Store offline")
        )

        assertEquals(PaywallCatalogLoadState.ERROR, state.catalogLoadState)
        assertNull(state.monthlyPlan)
        assertNull(state.annualPlan)
        assertNull(state.lifetimePlan)
        assertNotNull(state.catalogErrorMessage)
        assertTrue(state.catalogErrorMessage!!.contains("重試"))
    }

    @Test
    fun retryingCatalogAfterErrorReplacesErrorWithFreshLocalizedPrices() {
        val errorState = PaywallPresentationMapper.buildState(
            currentEntitlement = PremiumEntitlement.Free,
            catalog = BillingProductCatalog.Error(BillingError.NETWORK_ERROR, "offline")
        )
        assertEquals(PaywallCatalogLoadState.ERROR, errorState.catalogLoadState)

        val retriedState = PaywallPresentationMapper.buildState(
            currentEntitlement = PremiumEntitlement.Free,
            catalog = BillingProductCatalog.Available(
                listOf(sampleMonthlyInfo(price = "NT$110"), sampleAnnualInfo(price = "NT$790"))
            )
        )
        assertEquals(PaywallCatalogLoadState.LOADED, retriedState.catalogLoadState)
        assertEquals("NT$110", retriedState.monthlyPlan?.localizedPrice)
        assertEquals("NT$790", retriedState.annualPlan?.localizedPrice)
        assertNull(retriedState.catalogErrorMessage)
    }

    @Test
    fun cancelledPurchaseDoesNotModifyEntitlementState() = runBlocking {
        val fakeBilling = FakeBillingRepository().apply {
            simulateCancellation = true
        }
        assertEquals(PremiumEntitlement.Free, fakeBilling.entitlement.value)

        val result = fakeBilling.purchase(PremiumProduct.ANNUAL)
        assertTrue(result is BillingResult.Cancelled)
        assertEquals(PremiumEntitlement.Free, fakeBilling.entitlement.value)
        assertFalse(fakeBilling.isPremium)
    }

    @Test
    fun restorePurchasesEntryRestoresExistingEntitlement() = runBlocking {
        val fakeBilling = FakeBillingRepository(
            initialEntitlement = PremiumEntitlement.Premium(PremiumProduct.LIFETIME)
        )
        val result = fakeBilling.restorePurchases()
        assertTrue(result is BillingResult.Success)
        assertTrue(fakeBilling.isPremium)
        assertEquals(PremiumEntitlement.Premium(PremiumProduct.LIFETIME), fakeBilling.entitlement.value)
    }

    @Test
    fun subscriptionManagementUrlTargetsSpecificSkuForActiveSubscribers() {
        val monthlyUrl = PaywallPresentationMapper.googlePlaySubscriptionManagementUrl(
            packageName = "com.andy.englishcoach",
            activeProduct = PremiumProduct.MONTHLY
        )
        assertTrue(monthlyUrl.contains("sku=com.andy.englishcoach.premium.monthly"))
        assertTrue(monthlyUrl.contains("package=com.andy.englishcoach"))

        val genericUrl = PaywallPresentationMapper.googlePlaySubscriptionManagementUrl(
            packageName = "com.andy.englishcoach",
            activeProduct = null
        )
        assertEquals(PaywallPresentationMapper.GOOGLE_PLAY_SUBSCRIPTIONS_BASE_URL, genericUrl)
    }

    @Test
    fun membershipBenefitsMatchActualImplementedGatesAndExcludeUnreleasedReading() {
        val state = PaywallPresentationMapper.buildState(
            currentEntitlement = PremiumEntitlement.Free,
            catalog = BillingProductCatalog.Available(listOf(sampleMonthlyInfo(), sampleAnnualInfo()))
        )

        val allCopy = (state.freeBenefits + state.proBenefits + state.comparisonRows.flatMap {
            listOf(it.featureName, it.freeValue, it.proValue)
        }).joinToString(" ")

        // Must reflect real DailyTargetPolicy targets (Free=10, PRO=5..100)
        assertTrue(allCopy.contains("${DailyTargetPolicy.Free.defaultTarget}"))
        assertTrue(allCopy.contains("100"))
        // TOEIC Reading Part 5-7 is now implemented and reflected truthfully
        assertTrue(allCopy.contains("Part 5"))
        assertTrue(allCopy.contains("TOEIC 閱讀"))
        // Must NOT contain hardcoded prices or fabricated discounts
        assertFalse(allCopy.contains("NT$"))
        assertFalse(allCopy.contains("省 58%"))
    }

    @Test
    fun offerNoticeShownOnlyWhenRealGooglePlayOfferIncludesFreeTrial() {
        val noTrialState = PaywallPresentationMapper.buildState(
            currentEntitlement = PremiumEntitlement.Free,
            catalog = BillingProductCatalog.Available(listOf(sampleAnnualInfo(trialDays = 0)))
        )
        assertNull(noTrialState.annualPlan?.offerNotice)

        val withTrialState = PaywallPresentationMapper.buildState(
            currentEntitlement = PremiumEntitlement.Free,
            catalog = BillingProductCatalog.Available(listOf(sampleAnnualInfo(trialDays = 7)))
        )
        assertNotNull(withTrialState.annualPlan?.offerNotice)
        assertTrue(withTrialState.annualPlan!!.offerNotice!!.contains("7 天"))
    }

    @Test
    fun emptyCatalogIsHandledWithoutFakeFreePrice() {
        val state = PaywallPresentationMapper.buildState(
            currentEntitlement = PremiumEntitlement.Free,
            catalog = BillingProductCatalog.Empty
        )
        assertEquals(PaywallCatalogLoadState.EMPTY, state.catalogLoadState)
        assertNull(state.monthlyPlan)
        assertNull(state.annualPlan)
        assertNotNull(state.catalogErrorMessage)
        assertFalse(state.catalogErrorMessage!!.contains("NT$0"))
        assertFalse(state.catalogErrorMessage!!.contains("免費"))
    }
}
