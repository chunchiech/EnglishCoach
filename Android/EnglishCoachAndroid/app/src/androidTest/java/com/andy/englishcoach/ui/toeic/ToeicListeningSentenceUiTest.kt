package com.andy.englishcoach.ui.toeic

import android.content.Context
import androidx.compose.ui.test.assertCountEquals
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithContentDescription
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.audio.ToeicAudioPlaybackState
import com.andy.englishcoach.audio.ToeicAudioPlayer
import com.andy.englishcoach.audio.ToeicPlaybackStatus
import com.andy.englishcoach.audio.ToeicScriptSentenceParser
import com.andy.englishcoach.billing.FakeBillingRepository
import com.andy.englishcoach.data.database.EnglishCoachDatabase
import com.andy.englishcoach.data.database.entity.ToeicAudioMaterialEntity
import com.andy.englishcoach.data.database.entity.ToeicQuestionEntity
import com.andy.englishcoach.data.model.toeic.ToeicPart
import com.andy.englishcoach.data.repository.ToeicListeningRepository
import com.andy.englishcoach.toeic.usage.ToeicUsageManager
import com.andy.englishcoach.ui.theme.EnglishCoachAndroidTheme
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test

/**
 * Deterministic [ToeicAudioPlayer] double for instrumentation Compose UI testing
 * without depending on emulator TTS synthesis timing.
 */
private class UiTestToeicAudioPlayer : ToeicAudioPlayer {
    private val _playbackState = MutableStateFlow(ToeicAudioPlaybackState())
    override val playbackState: StateFlow<ToeicAudioPlaybackState> = _playbackState.asStateFlow()

    var playSentenceCount = 0
    var stopCount = 0

    override fun playQuestion(question: ToeicQuestionEntity, onCompletion: (() -> Unit)?) {
        val parsed = ToeicScriptSentenceParser.parse(question.audioScript)
        playSentences(parsed.map { it.spokenText }, id = question.id, startIndex = 0, singleSentenceOnly = false)
    }

    override fun playMaterial(material: ToeicAudioMaterialEntity, onCompletion: (() -> Unit)?) {
        val parsed = ToeicScriptSentenceParser.parse(material.audioScript)
        playSentences(parsed.map { it.spokenText }, id = material.id, startIndex = 0, singleSentenceOnly = false)
    }

    override fun playScript(script: String, id: String?, onCompletion: (() -> Unit)?) {
        val parsed = ToeicScriptSentenceParser.parse(script)
        playSentences(parsed.map { it.spokenText }, id = id, startIndex = 0, singleSentenceOnly = false)
    }

    override fun playSentences(
        sentences: List<String>,
        id: String?,
        startIndex: Int,
        singleSentenceOnly: Boolean,
        onCompletion: (() -> Unit)?
    ) {
        playSentenceCount++
        _playbackState.value = _playbackState.value.copy(
            status = ToeicPlaybackStatus.PLAYING,
            currentPlayingId = id,
            currentSentenceIndex = startIndex,
            totalSentences = sentences.size,
            isSingleSentenceMode = singleSentenceOnly,
            errorMessage = null
        )
    }

    override fun pause() {
        if (_playbackState.value.status == ToeicPlaybackStatus.PLAYING) {
            _playbackState.value = _playbackState.value.copy(status = ToeicPlaybackStatus.PAUSED)
        }
    }

    override fun resume() {
        if (_playbackState.value.status == ToeicPlaybackStatus.PAUSED) {
            _playbackState.value = _playbackState.value.copy(status = ToeicPlaybackStatus.PLAYING)
        }
    }

    override fun stop() {
        stopCount++
        _playbackState.value = _playbackState.value.copy(
            status = ToeicPlaybackStatus.IDLE,
            currentPlayingId = null,
            currentSentenceIndex = null,
            isSingleSentenceMode = false,
            errorMessage = null
        )
    }

    override fun setPlaybackSpeed(speed: Float) {
        _playbackState.value = _playbackState.value.copy(speed = speed.coerceIn(0.5f, 2.0f))
    }

    override fun release() {
        stop()
    }

    fun simulateCompletion() {
        _playbackState.value = _playbackState.value.copy(
            status = ToeicPlaybackStatus.COMPLETED,
            currentPlayingId = null,
            currentSentenceIndex = null,
            isSingleSentenceMode = false
        )
    }
}

class ToeicListeningSentenceUiTest {

    @get:Rule
    val composeRule = createComposeRule()

    private lateinit var context: Context
    private lateinit var db: EnglishCoachDatabase
    private lateinit var repository: ToeicListeningRepository
    private lateinit var usageManager: ToeicUsageManager
    private lateinit var fakeBilling: FakeBillingRepository
    private lateinit var audioPlayer: UiTestToeicAudioPlayer
    private lateinit var viewModel: ToeicPracticeViewModel

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        db = Room.inMemoryDatabaseBuilder(context, EnglishCoachDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        fakeBilling = FakeBillingRepository()
        val prefs = context.getSharedPreferences("ui_test_toeic_m2_prefs", Context.MODE_PRIVATE)
        prefs.edit().clear().commit()
        usageManager = ToeicUsageManager(prefs, db, fakeBilling)
        audioPlayer = UiTestToeicAudioPlayer()
        repository = ToeicListeningRepository(context, db, Dispatchers.Unconfined)
        runBlocking {
            repository.ensureQuestionBankLoaded()
        }
        viewModel = ToeicPracticeViewModel(
            repository = repository,
            usageManager = usageManager,
            entitlementProvider = fakeBilling,
            audioPlayer = audioPlayer
        )
        viewModel.loadPart(ToeicPart.PART3)
    }

    @After
    fun tearDown() {
        db.close()
    }

    private fun waitForSentencesLoaded(): List<String> {
        composeRule.waitUntil(timeoutMillis = 5_000) {
            !viewModel.uiState.value.isLoading && viewModel.currentSentences().size >= 2
        }
        return viewModel.currentSentences().map { it.displayText }
    }

    @Test
    fun part3SentenceList_highlightsOnlyActiveSentenceAndSwitchesCleanly() {
        composeRule.setContent {
            EnglishCoachAndroidTheme {
                ToeicPracticeScreen(
                    viewModel = viewModel,
                    onNavigateBack = {},
                    onOpenPaywall = {}
                )
            }
        }

        val sentences = waitForSentencesLoaded()
        assertTrue(sentences.size >= 2)

        composeRule.onNodeWithText("🎧 逐句精聽").assertIsDisplayed()
        composeRule.onNodeWithText(sentences[0]).performScrollTo().performClick()

        // Only one sentence active & highlighted
        composeRule.onAllNodesWithContentDescription("重播此句").assertCountEquals(1)
        composeRule.onNodeWithText("單句精聽・第 1 / ${sentences.size} 句").performScrollTo().assertIsDisplayed()

        // Switching to sentence 2 clears old highlight and highlights only sentence 2
        composeRule.onNodeWithText(sentences[1]).performScrollTo().performClick()
        composeRule.onAllNodesWithContentDescription("重播此句").assertCountEquals(1)
        composeRule.onNodeWithText("單句精聽・第 2 / ${sentences.size} 句").performScrollTo().assertIsDisplayed()
        assertEquals(1, audioPlayer.playbackState.value.currentSentenceIndex)
    }

    @Test
    fun part3SentenceList_pauseResumeReplayAndCompletionClearHighlight() {
        composeRule.setContent {
            EnglishCoachAndroidTheme {
                ToeicPracticeScreen(
                    viewModel = viewModel,
                    onNavigateBack = {},
                    onOpenPaywall = {}
                )
            }
        }

        val sentences = waitForSentencesLoaded()
        val sentence0Text = sentences[0]

        composeRule.onNodeWithText(sentence0Text).performScrollTo().performClick()
        composeRule.onNodeWithText("暫停播放").performScrollTo().assertIsDisplayed()

        // Tap active sentence -> pauses
        composeRule.onNodeWithText(sentence0Text).performScrollTo().performClick()
        composeRule.onNodeWithText("繼續播放").performScrollTo().assertIsDisplayed()

        // Tap replay icon -> restarts sentence cleanly
        val countBeforeReplay = audioPlayer.playSentenceCount
        composeRule.onNodeWithContentDescription("重播此句").performScrollTo().performClick()
        assertEquals(countBeforeReplay + 1, audioPlayer.playSentenceCount)
        composeRule.onNodeWithText("暫停播放").performScrollTo().assertIsDisplayed()

        // Playback completion clears highlight and replay control
        composeRule.runOnIdle {
            audioPlayer.simulateCompletion()
        }
        composeRule.onAllNodesWithContentDescription("重播此句").assertCountEquals(0)
        composeRule.onNodeWithText("播放聽力").performScrollTo().assertIsDisplayed()
    }

    @Test
    fun audioPlayerBar_speedSelectionUpdatesDisplayedSpeed() {
        composeRule.setContent {
            EnglishCoachAndroidTheme {
                ToeicPracticeScreen(
                    viewModel = viewModel,
                    onNavigateBack = {},
                    onOpenPaywall = {}
                )
            }
        }

        waitForSentencesLoaded()

        composeRule.onNodeWithText("1.0x 語速").performScrollTo().performClick()
        composeRule.onNodeWithText("1.25x 稍快").performClick()
        composeRule.onNodeWithText("1.25x 語速").performScrollTo().assertIsDisplayed()
        assertEquals(1.25f, audioPlayer.playbackState.value.speed, 0.001f)

        composeRule.onNodeWithText("1.25x 語速").performScrollTo().performClick()
        composeRule.onNodeWithText("0.75x 慢速").performClick()
        composeRule.onNodeWithText("0.75x 語速").performScrollTo().assertIsDisplayed()
        assertEquals(0.75f, audioPlayer.playbackState.value.speed, 0.001f)
    }

    @Test
    fun switchingQuestionClearsActiveSentenceHighlight() {
        composeRule.setContent {
            EnglishCoachAndroidTheme {
                ToeicPracticeScreen(
                    viewModel = viewModel,
                    onNavigateBack = {},
                    onOpenPaywall = {}
                )
            }
        }

        val sentences = waitForSentencesLoaded()
        composeRule.onNodeWithText(sentences[0]).performScrollTo().performClick()
        composeRule.onAllNodesWithContentDescription("重播此句").assertCountEquals(1)

        composeRule.runOnIdle {
            viewModel.nextQuestion()
        }
        composeRule.onAllNodesWithContentDescription("重播此句").assertCountEquals(0)
        assertNull(audioPlayer.playbackState.value.currentSentenceIndex)
        assertEquals(ToeicPlaybackStatus.IDLE, audioPlayer.playbackState.value.status)
    }
}
