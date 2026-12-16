package com.andy.englishcoach.ui.learning

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import com.andy.englishcoach.data.model.Word
import com.andy.englishcoach.speaking.ContextualSpeakingUiState
import com.andy.englishcoach.speaking.SpeakingPracticePhase
import com.andy.englishcoach.speaking.SpeakingTextComparisonEngine
import com.andy.englishcoach.ui.theme.EnglishCoachAndroidTheme
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test

class ContextualSpeakingUiTest {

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
    fun wordCardBack_showsStartSpeakingPracticeEntryButton() {
        var enteredSpeaking = false

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                WordCardView(
                    word = sampleWord,
                    isFlipped = true,
                    onCardClick = {},
                    onSpeakWord = {},
                    onSpeakSentence = {},
                    onStartSpeakingPractice = { enteredSpeaking = true }
                )
            }
        }

        composeRule.onNodeWithText("協商；談判").assertIsDisplayed()
        composeRule.onNodeWithText("情境翻譯・口說練習").assertIsDisplayed().performClick()
        assertTrue(enteredSpeaking)
    }

    @Test
    fun contextualSpeaking_displaysRecordingStateAndLiveTranscript() {
        val listeningState = ContextualSpeakingUiState(
            isPracticeOpen = true,
            phase = SpeakingPracticePhase.LISTENING,
            targetSentence = sampleWord.example,
            partialTranscript = "we need to negotiate"
        )

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                ContextualSpeakingPracticeContent(
                    word = sampleWord,
                    speakingState = listeningState,
                    cardIndex = 0,
                    totalWords = 5,
                    isLastCard = false,
                    onSpeakWord = {},
                    onSpeakSentence = {},
                    onStartRecordingClick = {},
                    onStopRecordingClick = {},
                    onRetryPractice = {},
                    onNextWord = {},
                    onBackToCard = {}
                )
            }
        }

        composeRule.onNodeWithText("negotiate").assertIsDisplayed()
        composeRule.onNodeWithText("停止錄音並比對").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("正在錄音辨識中… 請清晰朗讀上方英文例句").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("we need to negotiate").performScrollTo().assertIsDisplayed()
    }

    @Test
    fun contextualSpeaking_displaysSimilarityFeedbackMissedWordsAndRetryAction() {
        val comparison = SpeakingTextComparisonEngine.compare(
            targetText = sampleWord.example,
            recognizedText = "we need to negotiate a contract"
        )
        var state by mutableStateOf(
            ContextualSpeakingUiState(
                isPracticeOpen = true,
                phase = SpeakingPracticePhase.EVALUATED,
                targetSentence = sampleWord.example,
                recognizedTranscript = "we need to negotiate a contract",
                comparisonResult = comparison
            )
        )

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                ContextualSpeakingPracticeContent(
                    word = sampleWord,
                    speakingState = state,
                    cardIndex = 0,
                    totalWords = 5,
                    isLastCard = false,
                    onSpeakWord = {},
                    onSpeakSentence = {},
                    onStartRecordingClick = {},
                    onStopRecordingClick = {},
                    onRetryPractice = {
                        state = state.copy(
                            phase = SpeakingPracticePhase.IDLE,
                            recognizedTranscript = "",
                            comparisonResult = null
                        )
                    },
                    onNextWord = {},
                    onBackToCard = {}
                )
            }
        }

        composeRule.onNodeWithText("語音辨識結果").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("we need to negotiate a contract").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("文字相似度 ${comparison.similarityPercentage}%").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("需要加強的單字").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("better").performScrollTo().assertIsDisplayed()

        // Tap Retry -> clears feedback card cleanly
        composeRule.onNodeWithText("再次練習").performScrollTo().performClick()
        composeRule.onNodeWithText("語音辨識結果").assertDoesNotExist()
        composeRule.onNodeWithText("開始口說").performScrollTo().assertIsDisplayed()
    }

    @Test
    fun contextualSpeaking_displaysFriendlyPermissionDeniedNotice() {
        val deniedState = ContextualSpeakingUiState(
            isPracticeOpen = true,
            phase = SpeakingPracticePhase.PERMISSION_DENIED,
            targetSentence = sampleWord.example,
            isPermissionDenied = true,
            errorMessage = "尚未取得麥克風權限。請允許「錄音」權限或至系統設定開啟後，再進行英文口說練習。"
        )

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                ContextualSpeakingPracticeContent(
                    word = sampleWord,
                    speakingState = deniedState,
                    cardIndex = 0,
                    totalWords = 5,
                    isLastCard = false,
                    onSpeakWord = {},
                    onSpeakSentence = {},
                    onStartRecordingClick = {},
                    onStopRecordingClick = {},
                    onRetryPractice = {},
                    onNextWord = {},
                    onBackToCard = {}
                )
            }
        }

        composeRule.onNodeWithText("麥克風權限未開啟").performScrollTo().assertIsDisplayed()
        composeRule.onNodeWithText("尚未取得麥克風權限。請允許「錄音」權限或至系統設定開啟後，再進行英文口說練習。")
            .performScrollTo()
            .assertIsDisplayed()
    }
}
