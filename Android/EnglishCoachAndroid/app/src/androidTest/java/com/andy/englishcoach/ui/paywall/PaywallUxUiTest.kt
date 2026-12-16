package com.andy.englishcoach.ui.paywall

import android.content.Context
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.billing.BillingError
import com.andy.englishcoach.billing.BillingProductCatalog
import com.andy.englishcoach.billing.FakeBillingRepository
import com.andy.englishcoach.billing.PremiumEntitlement
import com.andy.englishcoach.billing.PremiumProduct
import com.andy.englishcoach.billing.PremiumProductInfo
import com.andy.englishcoach.billing.PremiumProductType
import com.andy.englishcoach.data.database.EnglishCoachDatabase
import com.andy.englishcoach.data.preference.InMemoryDailyLearningPreferences
import com.andy.englishcoach.data.preference.InMemorySettingsPreferences
import com.andy.englishcoach.data.repository.DailyLearningRepository
import com.andy.englishcoach.data.repository.QuizRepository
import com.andy.englishcoach.data.repository.ReviewRepository
import com.andy.englishcoach.ui.dashboard.DashboardScreen
import com.andy.englishcoach.ui.dashboard.DashboardViewModel
import com.andy.englishcoach.ui.theme.EnglishCoachAndroidTheme
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test

/**
 * Stage M5 Instrumentation Compose UI Tests for Paywall & Membership UX.
 * Uses deterministic Fake ProductDetails (NOT real Google Play Sandbox purchases).
 */
class PaywallUxUiTest {

    @get:Rule
    val composeRule = createComposeRule()

    private val fakeMonthly = PremiumProductInfo(
        product = PremiumProduct.MONTHLY,
        productId = PremiumProduct.MONTHLY.productId,
        title = "月繳方案",
        displayPrice = "US$2.99",
        billingPeriod = "/ 月",
        type = PremiumProductType.SUBSCRIPTION,
        currencyCode = "USD",
        offerToken = "fake_token_m"
    )

    private val fakeAnnual = PremiumProductInfo(
        product = PremiumProduct.ANNUAL,
        productId = PremiumProduct.ANNUAL.productId,
        title = "年繳方案",
        displayPrice = "US$22.99",
        billingPeriod = "/ 年",
        type = PremiumProductType.SUBSCRIPTION,
        currencyCode = "USD",
        offerToken = "fake_token_a"
    )

    private val fakeLifetime = PremiumProductInfo(
        product = PremiumProduct.LIFETIME,
        productId = PremiumProduct.LIFETIME.productId,
        title = "終身方案",
        displayPrice = "US$49.99",
        billingPeriod = "一次性購買",
        type = PremiumProductType.ONE_TIME,
        currencyCode = "USD",
        offerToken = null
    )

    @Test
    fun dashboard_freeUserSeesProEntryAndRecompositionDoesNotAutoOpenPaywall() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val db = Room.inMemoryDatabaseBuilder(context, EnglishCoachDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        try {
            val prefs = InMemoryDailyLearningPreferences()
            val settingsPrefs = InMemorySettingsPreferences()
            val billing = FakeBillingRepository()
            val learningRepo = DailyLearningRepository(db, prefs)
            val quizRepo = QuizRepository(db, prefs, learningRepo)
            val reviewRepo = ReviewRepository(db, prefs)
            val dashboardViewModel = DashboardViewModel(
                learningRepository = learningRepo,
                quizRepository = quizRepo,
                reviewRepository = reviewRepo,
                preferences = prefs,
                database = db,
                entitlementProvider = billing,
                settingsPreferences = settingsPrefs
            )

            var paywallOpenCount = 0
            var recomposeTrigger by mutableIntStateOf(0)

            composeRule.setContent {
                val ignoredTick = recomposeTrigger
                EnglishCoachAndroidTheme {
                    DashboardScreen(
                        viewModel = dashboardViewModel,
                        onStartLearning = {},
                        onStartQuiz = {},
                        onNavigateToReview = {},
                        onNavigateToPaywall = { paywallOpenCount++ }
                    )
                }
            }

            // Trigger multiple Dashboard recompositions -> Paywall must NEVER auto-open
            composeRule.runOnIdle { recomposeTrigger = 1 }
            composeRule.runOnIdle { recomposeTrigger = 2 }
            assertEquals(0, paywallOpenCount)

            // Free user sees explicit PRO entry card and can click to open Paywall
            composeRule.onNodeWithText("解鎖 Premium 尊榮會員").performScrollTo().assertIsDisplayed().performClick()
            assertEquals(1, paywallOpenCount)
        } finally {
            db.close()
        }
    }

    @Test
    fun paywall_loadedCatalogDisplaysLocalizedPricesAndRequiresExplicitSelection() {
        var purchasedProduct: PremiumProduct? = null
        val presentation = PaywallPresentationMapper.buildState(
            currentEntitlement = PremiumEntitlement.Free,
            catalog = BillingProductCatalog.Available(listOf(fakeMonthly, fakeAnnual))
        )

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                PaywallSheetContent(
                    presentation = presentation,
                    onDismissRequest = {},
                    onPurchaseProduct = { purchasedProduct = it },
                    onRestorePurchases = {}
                )
            }
        }

        // Exact localized prices displayed (not hardcoded NT$)
        composeRule.onNodeWithText("US$22.99").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("US$2.99").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("恢復購買").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("使用條款").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("隱私權政策").performScrollTo().assertIsDisplayed()

        // No plan pre-selected initially
        composeRule.onNodeWithText("請先選擇方案").performScrollTo().assertIsDisplayed()

        // User explicitly selects Annual plan -> CTA enables and passes ANNUAL
        composeRule.onNodeWithText("年繳方案").performScrollTo().performClick()
        composeRule.onNodeWithText("訂閱年繳方案（US$22.99 / 年）").performScrollTo().performClick()
        assertEquals(PremiumProduct.ANNUAL, purchasedProduct)
    }

    @Test
    fun paywall_loadingStateShowsProgressWithoutFakePrice() {
        val presentation = PaywallPresentationMapper.buildState(
            currentEntitlement = PremiumEntitlement.Free,
            catalog = BillingProductCatalog.Loading
        )

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                PaywallSheetContent(
                    presentation = presentation,
                    onDismissRequest = {},
                    onPurchaseProduct = {},
                    onRestorePurchases = {}
                )
            }
        }

        composeRule.onNodeWithText("正在向 Google Play 載入即時方案價格…").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("正在載入 Google Play 方案…").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("NT$90").assertDoesNotExist()
        composeRule.onNodeWithText("NT$690").assertDoesNotExist()
    }

    @Test
    fun paywall_errorStateShowsMessageAndInvokesRetry() {
        var retried = false
        val presentation = PaywallPresentationMapper.buildState(
            currentEntitlement = PremiumEntitlement.Free,
            catalog = BillingProductCatalog.Error(BillingError.SERVICE_UNAVAILABLE, "offline")
        )

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                PaywallSheetContent(
                    presentation = presentation,
                    onDismissRequest = {},
                    onPurchaseProduct = {},
                    onRestorePurchases = {},
                    onRetryLoadProducts = { retried = true }
                )
            }
        }

        composeRule.onNodeWithText("無法載入 Google Play 商品價格").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("重新載入方案").performScrollTo().performClick()
        assertTrue(retried)
    }

    @Test
    fun paywall_closeXButtonDismissesSheetAndDoesNotImmediatelyReopen() {
        var showSheet by mutableStateOf(true)
        val presentation = PaywallPresentationMapper.buildState(
            currentEntitlement = PremiumEntitlement.Free,
            catalog = BillingProductCatalog.Available(listOf(fakeMonthly, fakeAnnual))
        )

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                if (showSheet) {
                    PaywallSheetContent(
                        presentation = presentation,
                        onDismissRequest = { showSheet = false },
                        onPurchaseProduct = {},
                        onRestorePurchases = {}
                    )
                }
            }
        }

        composeRule.onNodeWithText("升級 EnglishCoach PRO").assertIsDisplayed()
        composeRule.onNodeWithContentDescription("關閉").performClick()
        composeRule.waitForIdle()

        assertFalse(showSheet)
        composeRule.onNodeWithText("升級 EnglishCoach PRO").assertDoesNotExist()
    }

    @Test
    fun paywall_proSubscriberDisplaysMembershipManagementAndRestorePurchases() {
        var manageClicked = false
        var restoreClicked = false
        val presentation = PaywallPresentationMapper.buildState(
            currentEntitlement = PremiumEntitlement.Premium(PremiumProduct.ANNUAL),
            catalog = BillingProductCatalog.Available(listOf(fakeMonthly, fakeAnnual))
        )

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                PaywallSheetContent(
                    presentation = presentation,
                    onDismissRequest = {},
                    onPurchaseProduct = {},
                    onRestorePurchases = { restoreClicked = true },
                    onManageSubscriptions = { manageClicked = true }
                )
            }
        }

        composeRule.onNodeWithText("PRO 會員與訂閱管理").assertIsDisplayed()
        composeRule.onNodeWithText("年訂閱生效中").assertIsDisplayed()
        composeRule.onNodeWithText("升級 EnglishCoach PRO").assertDoesNotExist()
        composeRule.onNodeWithText("前往 Google Play 管理訂閱").performScrollTo().performClick()
        composeRule.onNodeWithText("恢復購買").performScrollTo().performClick()
        assertTrue(manageClicked)
        assertTrue(restoreClicked)
    }

    @Test
    fun paywall_lifetimeInAppPlanClearlyDistinguishedFromRecurringSubscriptions() {
        val presentation = PaywallPresentationMapper.buildState(
            currentEntitlement = PremiumEntitlement.Free,
            catalog = BillingProductCatalog.Available(listOf(fakeMonthly, fakeAnnual, fakeLifetime))
        )

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                PaywallSheetContent(
                    presentation = presentation,
                    onDismissRequest = {},
                    onPurchaseProduct = {},
                    onRestorePurchases = {}
                )
            }
        }

        composeRule.onNodeWithText("終身方案（一次性購買・非自動續訂）").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("US$49.99").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("一次性購買（非自動續訂）").performScrollTo().assertIsDisplayed()
    }
}
