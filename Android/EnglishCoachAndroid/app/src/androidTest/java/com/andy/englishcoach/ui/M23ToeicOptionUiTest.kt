package com.andy.englishcoach.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.ui.Modifier
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.unit.dp
import com.andy.englishcoach.ui.components.ToeicOptionCard
import com.andy.englishcoach.ui.theme.EnglishCoachAndroidTheme
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test

class M23ToeicOptionUiTest {

    @get:Rule
    val composeRule = createComposeRule()

    @Test
    fun toeicOptionCard_lightMode_rendersAllFourStatesCleanly() {
        var clickedIndex = -1
        composeRule.setContent {
            EnglishCoachAndroidTheme(darkTheme = false) {
                Column(
                    modifier = Modifier.padding(16.dp),
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    // Unselected
                    ToeicOptionCard(
                        index = 0,
                        text = "(A) He is presenting data on a whiteboard.",
                        isSelected = false,
                        isCorrect = false,
                        isSubmitted = false,
                        onClick = { clickedIndex = 0 }
                    )
                    // Selected (unsubmitted)
                    ToeicOptionCard(
                        index = 1,
                        text = "(B) He is typing on a laptop computer.",
                        isSelected = true,
                        isCorrect = false,
                        isSubmitted = false,
                        onClick = { clickedIndex = 1 }
                    )
                    // Submitted & Correct
                    ToeicOptionCard(
                        index = 2,
                        text = "(C) He is pouring a cup of coffee.",
                        translation = "他正在倒一杯咖啡。",
                        isSelected = true,
                        isCorrect = true,
                        isSubmitted = true,
                        onClick = {}
                    )
                    // Submitted & Wrong
                    ToeicOptionCard(
                        index = 3,
                        text = "(D) He is walking out of the conference room.",
                        translation = "他正走出會議室。",
                        isSelected = true,
                        isCorrect = false,
                        isSubmitted = true,
                        onClick = {}
                    )
                }
            }
        }

        composeRule.onNodeWithText("A").assertIsDisplayed()
        composeRule.onNodeWithText("He is presenting data on a whiteboard.").assertIsDisplayed().performClick()
        assertEquals(0, clickedIndex)

        composeRule.onNodeWithText("B").assertIsDisplayed()
        composeRule.onNodeWithText("He is typing on a laptop computer.").assertIsDisplayed()
        composeRule.onNodeWithText("He is pouring a cup of coffee.").assertIsDisplayed()
        composeRule.onNodeWithText("他正在倒一杯咖啡。").assertIsDisplayed()
        composeRule.onNodeWithText("He is walking out of the conference room.").assertIsDisplayed()
        composeRule.onNodeWithText("他正走出會議室。").assertIsDisplayed()
    }

    @Test
    fun toeicOptionCard_darkMode_rendersAllFourStatesCleanly() {
        composeRule.setContent {
            EnglishCoachAndroidTheme(darkTheme = true) {
                Column(
                    modifier = Modifier.padding(16.dp),
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    ToeicOptionCard(0, "Option A unselected", isSelected = false, isCorrect = false, isSubmitted = false, onClick = {})
                    ToeicOptionCard(1, "Option B selected", isSelected = true, isCorrect = false, isSubmitted = false, onClick = {})
                    ToeicOptionCard(2, "Option C correct", isSelected = true, isCorrect = true, isSubmitted = true, onClick = {}, translation = "選項 C 正確")
                    ToeicOptionCard(3, "Option D wrong", isSelected = true, isCorrect = false, isSubmitted = true, onClick = {}, translation = "選項 D 錯誤")
                }
            }
        }

        composeRule.onNodeWithText("Option A unselected").assertIsDisplayed()
        composeRule.onNodeWithText("Option B selected").assertIsDisplayed()
        composeRule.onNodeWithText("Option C correct").assertIsDisplayed()
        composeRule.onNodeWithText("選項 C 正確").assertIsDisplayed()
        composeRule.onNodeWithText("Option D wrong").assertIsDisplayed()
        composeRule.onNodeWithText("選項 D 錯誤").assertIsDisplayed()
    }
}
