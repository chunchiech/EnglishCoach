package com.andy.englishcoach.ui

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsEnabled
import androidx.compose.ui.test.assertIsNotEnabled
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTextInput
import com.andy.englishcoach.christmas.ChristmasShareUnlockDialog
import com.andy.englishcoach.christmas.ChristmasThemeManager
import com.andy.englishcoach.ui.settings.SettingsFeedbackBottomSheet
import com.andy.englishcoach.ui.theme.EnglishCoachAndroidTheme
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test

class M19UiCleanupAndFeedbackTest {

    @get:Rule
    val composeRule = createComposeRule()

    @Test
    fun settingsFeedbackBottomSheet_displaysCategoriesAndValidatesInput() {
        composeRule.setContent {
            EnglishCoachAndroidTheme {
                SettingsFeedbackBottomSheet(onDismiss = {})
            }
        }

        composeRule.onNodeWithText("提供改善建議").assertIsDisplayed()
        composeRule.onNodeWithText("功能許願").assertIsDisplayed()
        composeRule.onNodeWithText("題目建議").assertIsDisplayed()
        composeRule.onNodeWithText("學習體驗").assertIsDisplayed()
        composeRule.onNodeWithText("其他回饋").assertIsDisplayed()

        composeRule.onNodeWithText("送出改善建議").assertIsNotEnabled()
        composeRule.onNodeWithText("題目建議").performClick()
        composeRule.onNodeWithText("請輸入具體的建議、希望新增的功能或遇到的問題...").performTextInput("希望增加聽力速度調整")
        composeRule.onNodeWithText("送出改善建議").assertIsEnabled()

        composeRule.onNodeWithText("回饋已成功送達").assertDoesNotExist()
    }

    @Test
    fun christmasShareUnlockDialog_displaysPassTitleAndCta() {
        composeRule.setContent {
            EnglishCoachAndroidTheme {
                ChristmasShareUnlockDialog(
                    onUnlockSuccess = {},
                    onOpenPaywall = {},
                    onDismiss = {}
                )
            }
        }

        composeRule.onNodeWithText(ChristmasThemeManager.PASS_TITLE).assertIsDisplayed()
        composeRule.onNodeWithText(ChristmasThemeManager.PASS_CTA).assertIsDisplayed()
    }

    @Test
    fun christmasShareMessage_matchesExactFiveLineSpec() {
        val expected = listOf(
            "🎄 聖誕快樂！🎄",
            "我最近在使用 EnglishCoach 學習多益，想邀請你一起學英文！",
            "如果你也想提升多益單字與英文口說能力，歡迎到 App Store 或 Google Play 搜尋：",
            "🔍 EnglishCoach TOEIC 多益單字口說",
            "年底一起努力，祝你多益考出好成績！"
        ).joinToString("\n")

        assertEquals(expected, ChristmasThemeManager.CHRISTMAS_SHARE_MESSAGE)
    }
}
