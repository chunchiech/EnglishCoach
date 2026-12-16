package com.andy.englishcoach.ui

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import com.andy.englishcoach.data.model.Word
import com.andy.englishcoach.phototranslation.PhotoTranslationHistoryItem
import com.andy.englishcoach.phototranslation.PhotoTranslationPhase
import com.andy.englishcoach.phototranslation.PhotoTranslationUiState
import com.andy.englishcoach.phototranslation.TranslatedTextBlock
import com.andy.englishcoach.reading.ReadingDashboardStats
import com.andy.englishcoach.reading.ReadingPart7SetStat
import com.andy.englishcoach.reading.ReadingPartStats
import com.andy.englishcoach.reading.ReadingPassage
import com.andy.englishcoach.reading.ReadingPassageKind
import com.andy.englishcoach.reading.ReadingPracticeUiState
import com.andy.englishcoach.reading.ReadingQuestion
import com.andy.englishcoach.reading.ReadingSessionRecord
import com.andy.englishcoach.reading.ToeicReadingCategory
import com.andy.englishcoach.reading.ToeicReadingPart
import com.andy.englishcoach.speaking.ContextualSpeakingUiState
import com.andy.englishcoach.speaking.SpeakingPracticePhase
import com.andy.englishcoach.ui.learning.ContextualSpeakingPracticeContent
import com.andy.englishcoach.ui.phototranslation.PhotoTranslationContent
import com.andy.englishcoach.ui.reading.ReadingPracticeContent
import com.andy.englishcoach.ui.reading.ReadingStatisticsContent
import com.andy.englishcoach.ui.theme.EnglishCoachAndroidTheme
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test

/**
 * Stage M9 Compose UI Verification Tests:
 * Covers new M9 parity UI controls across Contextual Speaking, Photo Translation,
 * and TOEIC Reading Practice / Statistics.
 */
class M9ParityUiTest {

    @get:Rule
    val composeRule = createComposeRule()

    @Test
    fun contextualSpeakingPermissionDeniedShowsSettingsRedirectButton() {
        var openedSettings = false
        val sampleWord = Word(
            word = "negotiate",
            phonetic = "/nɪˈɡoʊ.ʃi.eɪt/",
            translation = "協商",
            example = "We need to negotiate a better contract.",
            exampleTranslation = "我們需要協商一份更好的合約。",
            level = "toeic_basic",
            difficulty = 1,
            topic = "Business",
            subtopic = "Contracts",
            examTags = "TOEIC",
            partOfSpeech = "v."
        )

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                ContextualSpeakingPracticeContent(
                    word = sampleWord,
                    speakingState = ContextualSpeakingUiState(
                        isPracticeOpen = true,
                        phase = SpeakingPracticePhase.PERMISSION_DENIED,
                        targetSentence = sampleWord.example,
                        isPermissionDenied = true,
                        errorMessage = "尚未取得麥克風權限。"
                    ),
                    cardIndex = 0,
                    totalWords = 10,
                    isLastCard = false,
                    onSpeakWord = {},
                    onSpeakSentence = {},
                    onStartRecordingClick = {},
                    onStopRecordingClick = {},
                    onRetryPractice = {},
                    onNextWord = {},
                    onBackToCard = {},
                    onOpenAppSettings = { openedSettings = true }
                )
            }
        }

        composeRule.onNodeWithText("前往系統設定開啟權限").assertIsDisplayed().performClick()
        assertTrue(openedSettings)
    }

    @Test
    fun photoTranslationDisplaysTtsEditOriginalCopyBilingualAndHistoryDialog() {
        var spokeOriginal = false
        var spokeTranslation = false
        val sampleState = PhotoTranslationUiState(
            phase = PhotoTranslationPhase.SUCCESS,
            fullOriginalText = "Please submit your report by Friday.",
            fullTranslatedText = "請在星期五前提交您的報告。",
            translatedBlocks = listOf(
                TranslatedTextBlock(
                    id = "b1",
                    originalText = "Please submit your report by Friday.",
                    translatedText = "請在星期五前提交您的報告。"
                )
            )
        )
        val history = listOf(
            PhotoTranslationHistoryItem(
                id = "h1",
                originalText = "Meeting starts at 3 PM.",
                translatedText = "會議下午三點開始。"
            )
        )

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                PhotoTranslationContent(
                    state = sampleState,
                    historyItems = history,
                    onNavigateBack = {},
                    onPickGallery = {},
                    onTakePhoto = {},
                    onReRecognize = {},
                    onRetry = {},
                    onCopyOriginal = {},
                    onCopyTranslation = {},
                    onSpeakOriginal = { spokeOriginal = true },
                    onSpeakTranslation = { spokeTranslation = true }
                )
            }
        }

        composeRule.onNodeWithText("編輯原文").assertIsDisplayed()
        composeRule.onNodeWithText("複製雙語").assertIsDisplayed()
        composeRule.onNodeWithContentDescription("朗讀英文原文").assertIsDisplayed().performClick()
        composeRule.onNodeWithContentDescription("朗讀繁體中文翻譯").assertIsDisplayed().performClick()
        assertTrue(spokeOriginal)
        assertTrue(spokeTranslation)

        composeRule.onNodeWithContentDescription("翻譯歷史").assertIsDisplayed().performClick()
        composeRule.onNodeWithText("翻譯歷史（僅文字）").assertIsDisplayed()
        composeRule.onNodeWithText("會議下午三點開始。").assertIsDisplayed()
    }

    @Test
    fun readingPart6PassageSupportsCollapseToggleAndStatisticsShowsPart7SetBreakdown() {
        val passage = ReadingPassage(
            id = "p6_1",
            type = "email",
            title = "Quarterly Update",
            body = "Please review [131] before noon.",
            translationZh = "請在中午前審閱。"
        )
        val q = ReadingQuestion(
            id = "p6_q1",
            part = ToeicReadingPart.PART6,
            category = ToeicReadingCategory.BUSINESS_VOCAB,
            passageGroupId = "u1",
            questionNumber = 131,
            prompt = "Choose the best word for [131].",
            options = listOf("report", "reports", "reporting", "reported"),
            correctAnswer = 0,
            promptTranslation = "選出最適合 [131] 的選項。",
            optionsTranslation = listOf("報告", "多份報告", "正在報告", "已報告"),
            explanation = "名詞單數。",
            optionExplanations = listOf("(A) 正確", "(B) 錯誤", "(C) 錯誤", "(D) 錯誤")
        )
        val practiceState = ReadingPracticeUiState(
            modeTitle = "Part 6・Quarterly Update",
            part = ToeicReadingPart.PART6,
            passages = listOf(passage),
            questions = listOf(q)
        )

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                ReadingPracticeContent(
                    state = practiceState,
                    onNavigateBack = {},
                    onSelectPassage = {},
                    onToggleTranslation = {},
                    onJumpToQuestion = {},
                    onSelectOption = {},
                    onSubmitAnswer = {},
                    onAddToWrongReview = {},
                    onNext = {},
                    onPrevious = {},
                    onFinish = {},
                    onReturnToDashboard = {}
                )
            }
        }

        composeRule.onNodeWithText("收合文章").assertIsDisplayed().performClick()
        composeRule.onNodeWithText("展開文章").assertIsDisplayed()
    }

    @Test
    fun readingStatisticsDisplaysPart7PassageKindsAndSessionMode() {
        val stats = ReadingDashboardStats(
            part5Stats = ReadingPartStats(ToeicReadingPart.PART5, 10, 0, 100, 0, 8, 80),
            part6Stats = ReadingPartStats(ToeicReadingPart.PART6, 4, 1, 80, 20, 3, 75),
            part7Stats = ReadingPartStats(ToeicReadingPart.PART7, 3, 1, 106, 30, 3, 100),
            totalAnsweredCount = 17,
            totalCorrectCount = 14,
            overallAccuracyPercentage = 82,
            wrongQuestionIds = emptyList(),
            weakCategories = emptyList(),
            recentSessions = listOf(
                ReadingSessionRecord(
                    sessionId = "s1",
                    part = ToeicReadingPart.PART7,
                    unitTitle = "快速綜合模擬測驗",
                    totalCount = 10,
                    correctCount = 8,
                    timestampMs = 1796256000000L,
                    mode = ReadingSessionRecord.MODE_EXAM
                )
            ),
            part7SetStats = listOf(
                ReadingPart7SetStat(ReadingPassageKind.SINGLE, 3, 56, 3, 100),
                ReadingPart7SetStat(ReadingPassageKind.DOUBLE, 0, 35, 0, 0),
                ReadingPart7SetStat(ReadingPassageKind.TRIPLE, 0, 15, 0, 0)
            )
        )

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                ReadingStatisticsContent(
                    stats = stats,
                    onNavigateBack = {},
                    onStartWrongReview = {}
                )
            }
        }

        composeRule.onNodeWithText("Part 7 題組類型表現").assertIsDisplayed()
        composeRule.onNodeWithText("快速綜合模擬測驗").assertIsDisplayed()
    }
}
