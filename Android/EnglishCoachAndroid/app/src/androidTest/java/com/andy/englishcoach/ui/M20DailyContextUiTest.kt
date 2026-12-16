package com.andy.englishcoach.ui

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import com.andy.englishcoach.data.model.Word
import com.andy.englishcoach.speaking.WordExampleContextUiState
import com.andy.englishcoach.ui.learning.WordContextPracticeScreen
import com.andy.englishcoach.ui.theme.EnglishCoachAndroidTheme
import org.junit.Rule
import org.junit.Test

class M20DailyContextUiTest {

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
    fun wordContextPracticeScreen_initialState_rendersAllCardsAndNoFakeResults() {
        composeRule.setContent {
            EnglishCoachAndroidTheme {
                WordContextPracticeScreen(
                    word = sampleWord,
                    state = WordExampleContextUiState(
                        isOpen = true,
                        showReviewDetails = true,
                        sm2EasinessFactor = 2.50,
                        sm2IntervalDays = 1,
                        sm2RepetitionCount = 1,
                        sm2NextReviewDate = "12/10",
                        hasSm2Record = true
                    ),
                    currentlySpeakingText = null,
                    onDone = {},
                    onSpeakWord = {},
                    onToggleDirection = {},
                    onListenExample = {},
                    onStartSpeakingPractice = {},
                    onTranslateSentence = {},
                    onToggleReviewWord = {}
                )
            }
        }

        composeRule.onNodeWithText("單字例句・情境翻譯").assertIsDisplayed()
        composeRule.onNodeWithText("negotiate").assertIsDisplayed()
        composeRule.onNodeWithText("/nɪˈɡoʊ.ʃi.eɪt/").assertIsDisplayed()
        composeRule.onNodeWithText("v.").assertIsDisplayed()
        composeRule.onNodeWithText("協商；談判").assertIsDisplayed()

        composeRule.onNodeWithText("聆聽例句").assertIsDisplayed()
        composeRule.onNodeWithText("開始口說練習").assertIsDisplayed()
        composeRule.onNodeWithText("翻譯這句").assertIsDisplayed()
        composeRule.onNodeWithText("複習這個單字").assertIsDisplayed()

        composeRule.onNodeWithText("SM-2 智慧記憶追蹤").assertIsDisplayed()
        composeRule.onNodeWithText("2.50").assertIsDisplayed()
        composeRule.onNodeWithText("1 天").assertIsDisplayed()
        composeRule.onNodeWithText("1 次").assertIsDisplayed()
        composeRule.onNodeWithText("12/10").assertIsDisplayed()

        // No fake results before user speaks or translates
        composeRule.onNodeWithTag("word_example_translation_result_card").assertDoesNotExist()
    }

    @Test
    fun wordContextPracticeScreen_darkMode_rendersSpokenAndTranslatedComparison() {
        composeRule.setContent {
            EnglishCoachAndroidTheme(darkTheme = true) {
                WordContextPracticeScreen(
                    word = sampleWord,
                    state = WordExampleContextUiState(
                        isOpen = true,
                        showReviewDetails = true,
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
                    onToggleReviewWord = {}
                )
            }
        }

        composeRule.onNodeWithText("重新口說練習").assertIsDisplayed()
        composeRule.onNodeWithText("對照與練習成果").assertIsDisplayed()
        composeRule.onNodeWithText("使用者口說辨識結果：").assertIsDisplayed()
        composeRule.onNodeWithText("We need to negotiate a better contract.").assertIsDisplayed()
        composeRule.onNodeWithText("翻譯成果：").assertIsDisplayed()
        composeRule.onNodeWithText("複製").assertIsDisplayed()
    }
}
