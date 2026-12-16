package com.andy.englishcoach.ui

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import com.andy.englishcoach.billing.BillingProductCatalog
import com.andy.englishcoach.billing.PremiumEntitlement
import com.andy.englishcoach.billing.PremiumProduct
import com.andy.englishcoach.billing.PremiumProductInfo
import com.andy.englishcoach.billing.PremiumProductType
import com.andy.englishcoach.christmas.ChristmasShareUnlockDialog
import com.andy.englishcoach.data.model.Word
import com.andy.englishcoach.speaking.WordExampleContextUiState
import com.andy.englishcoach.ui.celebration.ChristmasGiftUnlockConstants
import com.andy.englishcoach.ui.celebration.ChristmasGiftUnlockSuccessScreen
import com.andy.englishcoach.ui.learning.WordContextPracticeScreen
import com.andy.englishcoach.ui.paywall.PaywallBottomSheet
import com.andy.englishcoach.ui.theme.EnglishCoachAndroidTheme
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test

class M21ReleaseUiTest {

    @get:Rule
    val composeRule = createComposeRule()

    private val sampleWord = Word(
        word = "negotiate",
        phonetic = "/nɪˈɡoʊ.ʃi.eɪt/",
        translation = "協商；談判",
        example = "We need to negotiate a better contract with the supplier.",
        exampleTranslation = "我們需要與供應商協商一份更好的合約。",
        level = "toeic_basic",
        difficulty = 1,
        topic = "Business",
        subtopic = "Contracts",
        examTags = "TOEIC",
        partOfSpeech = "v."
    )

    @Test
    fun christmasShareUnlockDialog_laterButtonDismissesCleanly() {
        var dismissed = false
        composeRule.setContent {
            EnglishCoachAndroidTheme {
                ChristmasShareUnlockDialog(
                    onDismiss = { dismissed = true },
                    onUnlockSuccess = {},
                    onOpenPaywall = {}
                )
            }
        }

        composeRule.onNodeWithText("稍後再說").assertIsDisplayed().performClick()
        assertTrue(dismissed)
    }

    @Test
    fun christmasGiftSuccessScreen_darkMode_reviewAndFeedbackButtonsWork() {
        var reviewLaunched = false
        composeRule.setContent {
            EnglishCoachAndroidTheme(darkTheme = true) {
                ChristmasGiftUnlockSuccessScreen(
                    onContinuePractice = {},
                    onDismiss = {},
                    onLaunchStoreReview = { reviewLaunched = true }
                )
            }
        }

        composeRule.onNodeWithText(ChristmasGiftUnlockConstants.STORE_REVIEW_BUTTON)
            .assertIsDisplayed()
            .performClick()
        assertTrue(reviewLaunched)

        composeRule.onNodeWithText(ChristmasGiftUnlockConstants.FEEDBACK_BUTTON)
            .assertIsDisplayed()
            .performClick()

        // Opens shared real mailto feedback sheet
        composeRule.onAllNodesWithText("提供改善建議")[1].assertIsDisplayed()
        composeRule.onNodeWithText("功能許願").assertIsDisplayed()
        composeRule.onNodeWithText("送出改善建議").assertIsDisplayed()
    }

    @Test
    fun wordContextPracticeScreen_translatingAndResults_lightMode() {
        var cancelled = false
        composeRule.setContent {
            EnglishCoachAndroidTheme(darkTheme = false) {
                WordContextPracticeScreen(
                    word = sampleWord,
                    state = WordExampleContextUiState(
                        isOpen = true,
                        isTranslating = true,
                        translationStatusMessage = "正在下載離線翻譯模型...",
                        spokenText = "We need to negotiate a better contract.",
                        translatedResult = "我們需要與供應商協商一份更好的合約。"
                    ),
                    currentlySpeakingText = null,
                    onDone = {},
                    onSpeakWord = {},
                    onToggleDirection = {},
                    onListenExample = {},
                    onStartSpeakingPractice = {},
                    onTranslateSentence = {},
                    onToggleReviewWord = {},
                    onCancelTranslation = { cancelled = true }
                )
            }
        }

        composeRule.onNodeWithText("正在下載離線翻譯模型...").assertIsDisplayed()
        composeRule.onNodeWithText("取消").assertIsDisplayed().performClick()
        assertTrue(cancelled)

        composeRule.onNodeWithText("使用者口說辨識結果：").assertIsDisplayed()
        composeRule.onNodeWithText("We need to negotiate a better contract.").assertIsDisplayed()
        composeRule.onNodeWithText("翻譯成果：").assertIsDisplayed()
        composeRule.onNodeWithText("複製").assertIsDisplayed()
    }

    @Test
    fun paywallBottomSheet_rendersMonthlyAndAnnualLocalizedPrices() {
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
                    offerToken = "annual-token"
                )
            )
        )

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                PaywallBottomSheet(
                    onDismissRequest = {},
                    onPurchaseProduct = {},
                    onRestorePurchases = {},
                    currentEntitlement = PremiumEntitlement.Free,
                    catalog = catalog
                )
            }
        }

        composeRule.onNodeWithText("NT$150").assertIsDisplayed()
        composeRule.onNodeWithText("NT$990").assertIsDisplayed()
    }
}
