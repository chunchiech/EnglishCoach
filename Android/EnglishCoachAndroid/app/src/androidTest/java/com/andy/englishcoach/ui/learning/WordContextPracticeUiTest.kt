package com.andy.englishcoach.ui.learning

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import com.andy.englishcoach.data.model.Word
import com.andy.englishcoach.speaking.WordExampleContextUiState
import com.andy.englishcoach.translation.model.TranslationDirection
import com.andy.englishcoach.ui.theme.EnglishCoachAndroidTheme
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test

class WordContextPracticeUiTest {

    @get:Rule
    val composeRule = createComposeRule()

    private val sampleWord = Word(
        word = "negotiate",
        phonetic = "/nɪˈɡoʊ.ʃi.eɪt/",
        translation = "協商；談判",
        example = "We need to negotiate a better contract.",
        exampleTranslation = "我們需要協商一份更好的合約。",
        level = "toeic_basic",
        difficulty = 1,
        topic = "Business",
        subtopic = "Contracts",
        examTags = "TOEIC",
        partOfSpeech = "v."
    )

    @Test
    fun wordExampleScreen_rendersRealWordHeaderSentenceAndFourActions() {
        var doneClicked = false
        var wordSpoken = false
        var listenClicked = false
        var speakingClicked = false
        var translateClicked = false
        var reviewClicked = false
        var state by mutableStateOf(WordExampleContextUiState(isOpen = true))

        composeRule.setContent {
            EnglishCoachAndroidTheme(darkTheme = false) {
                WordContextPracticeScreen(
                    word = sampleWord,
                    state = state,
                    currentlySpeakingText = null,
                    onDone = { doneClicked = true },
                    onSpeakWord = { wordSpoken = true },
                    onToggleDirection = {
                        state = state.copy(
                            direction = if (state.direction == TranslationDirection.ENGLISH_TO_CHINESE) {
                                TranslationDirection.CHINESE_TO_ENGLISH
                            } else {
                                TranslationDirection.ENGLISH_TO_CHINESE
                            }
                        )
                    },
                    onListenExample = { listenClicked = true },
                    onStartSpeakingPractice = { speakingClicked = true },
                    onTranslateSentence = { translateClicked = true },
                    onToggleReviewWord = { reviewClicked = true }
                )
            }
        }

        composeRule.onNodeWithText("單字例句・情境翻譯").assertIsDisplayed()
        composeRule.onNodeWithText("完成").assertIsDisplayed()
        composeRule.onNodeWithText("negotiate").assertIsDisplayed()
        composeRule.onNodeWithText("/nɪˈɡoʊ.ʃi.eɪt/").assertIsDisplayed()
        composeRule.onNodeWithText("v.").assertIsDisplayed()
        composeRule.onNodeWithText("協商；談判").assertIsDisplayed()
        composeRule.onNodeWithText("🇺🇸 英文例句").assertIsDisplayed()
        composeRule.onNodeWithText("英 ➔ 中").assertIsDisplayed()
        composeRule.onNodeWithText("We need to negotiate a better contract.").assertIsDisplayed()
        composeRule.onNodeWithText("🇹🇼 繁中翻譯").assertIsDisplayed()
        composeRule.onNodeWithText("我們需要協商一份更好的合約。").assertIsDisplayed()

        composeRule.onNodeWithTag("word_example_word_speaker_button").performClick()
        assertTrue(wordSpoken)

        composeRule.onNodeWithTag("word_example_direction_toggle").performClick()
        composeRule.onNodeWithText("🇹🇼 中文句意").assertIsDisplayed()
        composeRule.onNodeWithText("中 ➔ 英").assertIsDisplayed()
        composeRule.onNodeWithText("🇺🇸 英文譯文").assertIsDisplayed()

        composeRule.onNodeWithTag("word_example_listen_button").performClick()
        assertTrue(listenClicked)

        composeRule.onNodeWithTag("word_example_speaking_button").performClick()
        assertTrue(speakingClicked)

        composeRule.onNodeWithTag("word_example_translate_button").performClick()
        assertTrue(translateClicked)

        composeRule.onNodeWithTag("word_example_review_button").performClick()
        assertTrue(reviewClicked)

        composeRule.onNodeWithTag("word_example_done_button").performClick()
        assertTrue(doneClicked)
    }

    @Test
    fun wordExampleScreen_darkMode_rendersSm2AndTranslationResultCards() {
        val state = WordExampleContextUiState(
            isOpen = true,
            translatedResult = "我們需要協商一份更好的合約。",
            showReviewDetails = true,
            sm2EasinessFactor = 2.6,
            sm2IntervalDays = 6,
            sm2RepetitionCount = 3,
            sm2NextReviewDate = "2026-12-10",
            hasSm2Record = true
        )

        composeRule.setContent {
            EnglishCoachAndroidTheme(darkTheme = true) {
                WordContextPracticeScreen(
                    word = sampleWord,
                    state = state,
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

        composeRule.onNodeWithTag("word_example_sm2_card").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("SM-2 智慧記憶追蹤").assertIsDisplayed()
        composeRule.onNodeWithText("2.60").assertIsDisplayed()
        composeRule.onNodeWithText("6 天").assertIsDisplayed()
        composeRule.onNodeWithTag("word_example_translation_result_card").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("對照與練習成果").assertIsDisplayed()
    }
}
