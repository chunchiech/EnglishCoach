package com.andy.englishcoach.ui

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import com.andy.englishcoach.billing.BillingError
import com.andy.englishcoach.billing.BillingProductCatalog
import com.andy.englishcoach.billing.PremiumEntitlement
import com.andy.englishcoach.billing.PremiumProduct
import com.andy.englishcoach.billing.PremiumProductInfo
import com.andy.englishcoach.billing.PremiumProductType
import com.andy.englishcoach.ui.paywall.PaywallPresentationMapper
import com.andy.englishcoach.ui.paywall.PaywallSheetContent
import com.andy.englishcoach.ui.theme.EnglishCoachAndroidTheme
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test

class M22UpgradeAndFixesUiTest {

    @get:Rule
    val composeRule = createComposeRule()

    private val sampleCatalog = BillingProductCatalog.Available(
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

    @Test
    fun paywallSheetContent_lightMode_rendersUpgradedProValueAndSelectsAnnualAndMonthly() {
        var purchased: PremiumProduct? = null
        var restored = false
        val state = PaywallPresentationMapper.buildState(
            currentEntitlement = PremiumEntitlement.Free,
            catalog = sampleCatalog
        )

        composeRule.setContent {
            EnglishCoachAndroidTheme(darkTheme = false) {
                PaywallSheetContent(
                    presentation = state,
                    onDismissRequest = {},
                    onPurchaseProduct = { purchased = it },
                    onRestorePurchases = { restored = true }
                )
            }
        }

        composeRule.onNodeWithText("EnglishCoach PRO").assertIsDisplayed()
        composeRule.onNodeWithText("持續進化的 PRO 學習內容").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("NT$990").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("年度 PRO・省 45%").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("NT$150").performScrollTo().assertIsDisplayed()

        composeRule.onNodeWithText("NT$990").performScrollTo().performClick()
        composeRule.onNodeWithText("訂閱${PremiumProduct.ANNUAL.title}（NT$990 / 年）").performScrollTo().assertIsDisplayed().performClick()
        assertEquals(PremiumProduct.ANNUAL, purchased)

        composeRule.onNodeWithText("恢復購買").performScrollTo().performClick()
        assertTrue(restored)
    }

    @Test
    fun paywallSheetContent_darkMode_errorCatalogShowsRetryAndNoFakePrices() {
        var retried = false
        val errorState = PaywallPresentationMapper.buildState(
            currentEntitlement = PremiumEntitlement.Free,
            catalog = BillingProductCatalog.Error(BillingError.SERVICE_UNAVAILABLE, "offline")
        )

        composeRule.setContent {
            EnglishCoachAndroidTheme(darkTheme = true) {
                PaywallSheetContent(
                    presentation = errorState,
                    onDismissRequest = {},
                    onPurchaseProduct = {},
                    onRestorePurchases = {},
                    onRetryLoadProducts = { retried = true }
                )
            }
        }

        composeRule.onNodeWithText("無法載入 Google Play 商品價格").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("重新載入方案").performScrollTo().assertIsDisplayed().performClick()
        assertTrue(retried)
        composeRule.onNodeWithText("NT$99").assertDoesNotExist()
        composeRule.onNodeWithText("NT$490").assertDoesNotExist()
    }
}
