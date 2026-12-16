package com.andy.englishcoach.audio

import android.content.Context
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.billing.FakeBillingRepository
import com.andy.englishcoach.data.database.EnglishCoachDatabase
import com.andy.englishcoach.data.database.ToeicQuestionBankImporter
import com.andy.englishcoach.data.model.toeic.ToeicPart
import com.andy.englishcoach.data.repository.ToeicListeningRepository
import com.andy.englishcoach.toeic.usage.ToeicUsageManager
import com.andy.englishcoach.ui.toeic.ToeicPracticeViewModel
import com.andy.englishcoach.util.TtsManager
import kotlinx.coroutines.Dispatchers
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.shadows.ShadowLooper
import java.io.File
import java.io.FileInputStream
import java.time.Clock
import java.time.Instant
import java.time.ZoneId
import java.util.Locale

/**
 * Controllable [TtsManager] test double that records speech invocations and lets unit tests
 * deterministically trigger utterance start/done/error callbacks without real Android TTS latency.
 */
private class FakeCallbackTtsManager(context: Context) : TtsManager(context) {
    data class UtteranceRequest(
        val text: String,
        val locale: Locale,
        val onStart: (() -> Unit)?,
        val onDone: (() -> Unit)?,
        val onError: ((String?) -> Unit)?
    )

    val spokenRequests = mutableListOf<UtteranceRequest>()
    val appliedSpeechRates = mutableListOf<Float>()
    var stopCount = 0
    var shutdownCount = 0
    var supportSpeedControl = true
    var failSpeakWithError: String? = null

    override fun speakManually(text: String, locale: Locale) {
        speakManuallyWithCallbacks(text, locale, null, null, null)
    }

    override fun speakManuallyWithCallbacks(
        text: String,
        locale: Locale,
        onStart: (() -> Unit)?,
        onDone: (() -> Unit)?,
        onError: ((String?) -> Unit)?
    ): String? {
        val error = failSpeakWithError
        if (error != null) {
            onError?.invoke(error)
            return null
        }
        val req = UtteranceRequest(text, locale, onStart, onDone, onError)
        spokenRequests.add(req)
        onStart?.invoke()
        return "fake_utterance_${spokenRequests.size}"
    }

    override fun speakAutoToeic(
        text: String,
        locale: Locale,
        onStart: (() -> Unit)?,
        onDone: (() -> Unit)?,
        onError: ((String?) -> Unit)?,
        onStop: (() -> Unit)?
    ): String? {
        val error = failSpeakWithError
        if (error != null) {
            onError?.invoke(error)
            return null
        }
        val req = UtteranceRequest(text, locale, onStart, onDone, onError)
        spokenRequests.add(req)
        onStart?.invoke()
        return "fake_utterance_${spokenRequests.size}"
    }

    override fun setSpeechRate(rate: Float) {
        setSpeechRateWithResult(rate)
    }

    override fun setSpeechRateWithResult(rate: Float): Boolean {
        if (!supportSpeedControl) return false
        appliedSpeechRates.add(rate)
        return true
    }

    override fun stop() {
        stopCount++
    }

    override fun shutdown() {
        shutdownCount++
    }

    fun completeLatest() {
        spokenRequests.lastOrNull()?.onDone?.invoke()
    }

    fun completeAt(requestIndex: Int) {
        spokenRequests.getOrNull(requestIndex)?.onDone?.invoke()
    }
}

@RunWith(RobolectricTestRunner::class)
class ToeicAudioPlayerLifecycleTest {

    private lateinit var context: Context

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
    }

    @Test
    fun playSpecificSentenceSpeaksExactTextAndClearsStateOnCompletion() {
        val fakeTts = FakeCallbackTtsManager(context)
        val player = DefaultToeicAudioPlayer(context, ttsManager = fakeTts)
        val sentences = listOf(
            "Good morning, everyone.",
            "Please review the quarterly budget report.",
            "The meeting starts at ten o'clock."
        )
        var completionInvoked = false

        player.playSentence(
            sentences = sentences,
            sentenceIndex = 1,
            id = "mat_01",
            onCompletion = { completionInvoked = true }
        )

        val activeState = player.playbackState.value
        assertEquals(ToeicPlaybackStatus.PLAYING, activeState.status)
        assertEquals("mat_01", activeState.currentPlayingId)
        assertEquals(1, activeState.currentSentenceIndex)
        assertEquals(3, activeState.totalSentences)
        assertTrue(activeState.isSingleSentenceMode)
        assertFalse(activeState.isSentenceActive(0))
        assertTrue(activeState.isSentenceActive(1))
        assertTrue(activeState.isSentencePlaying(1))
        assertFalse(activeState.isSentenceActive(2))
        assertEquals(listOf("Please review the quarterly budget report."), fakeTts.spokenRequests.map { it.text })

        // Completing the single sentence must clear highlight and playing state
        fakeTts.completeLatest()

        val doneState = player.playbackState.value
        assertEquals(ToeicPlaybackStatus.COMPLETED, doneState.status)
        assertNull(doneState.currentSentenceIndex)
        assertNull(doneState.currentPlayingId)
        assertFalse(doneState.isSingleSentenceMode)
        assertFalse(doneState.isSentenceActive(1))
        assertTrue(completionInvoked)
    }

    @Test
    fun sequentialPlaybackHighlightsOnlyOneSentenceAtATimeAndClearsOnFinish() {
        val fakeTts = FakeCallbackTtsManager(context)
        val player = DefaultToeicAudioPlayer(context, ttsManager = fakeTts)
        val script = """
            Man: Did you receive the invoice?
            Woman: Yes, I checked it this morning.
            Man: Great, let's approve it today.
        """.trimIndent()
        var completed = false

        player.playScript(script, id = "p3_m01") { completed = true }

        for (expectedIdx in 0..2) {
            val state = player.playbackState.value
            assertEquals(ToeicPlaybackStatus.PLAYING, state.status)
            assertEquals(expectedIdx, state.currentSentenceIndex)
            assertEquals(3, state.totalSentences)
            val activeIndices = (0..2).filter { state.isSentenceActive(it) }
            assertEquals(listOf(expectedIdx), activeIndices)
            fakeTts.completeLatest()
        }

        val finalState = player.playbackState.value
        assertEquals(ToeicPlaybackStatus.COMPLETED, finalState.status)
        assertNull(finalState.currentSentenceIndex)
        assertNull(finalState.currentPlayingId)
        assertTrue((0..2).none { finalState.isSentenceActive(it) })
        assertTrue(completed)
        assertEquals(
            listOf(
                "Did you receive the invoice?",
                "Yes, I checked it this morning.",
                "Great, let's approve it today."
            ),
            fakeTts.spokenRequests.map { it.text }
        )
    }

    @Test
    fun pauseAndResumePreservesSentenceIndexAndIgnoresStaleCallbacks() {
        val fakeTts = FakeCallbackTtsManager(context)
        val player = DefaultToeicAudioPlayer(context, ttsManager = fakeTts)
        val sentences = listOf("First sentence.", "Second sentence.", "Third sentence.")

        player.playSentences(sentences, id = "p4_m01", startIndex = 0, singleSentenceOnly = false)
        assertEquals(0, player.playbackState.value.currentSentenceIndex)

        // Advance to sentence 1
        fakeTts.completeLatest()
        assertEquals(1, player.playbackState.value.currentSentenceIndex)
        val pausedUtteranceRequestIndex = fakeTts.spokenRequests.lastIndex

        // Pause while on sentence 1
        val stopsBeforePause = fakeTts.stopCount
        player.pause()
        val pausedState = player.playbackState.value
        assertEquals(ToeicPlaybackStatus.PAUSED, pausedState.status)
        assertEquals(1, pausedState.currentSentenceIndex)
        assertTrue(pausedState.isSentenceActive(1))
        assertFalse(pausedState.isSentencePlaying(1))
        assertTrue(fakeTts.stopCount > stopsBeforePause)

        // A late/stale onDone from the stopped utterance must NOT advance to sentence 2
        fakeTts.completeAt(pausedUtteranceRequestIndex)
        assertEquals(ToeicPlaybackStatus.PAUSED, player.playbackState.value.status)
        assertEquals(1, player.playbackState.value.currentSentenceIndex)

        // Resume replays from sentence 1 and advances cleanly
        player.resume()
        assertEquals(ToeicPlaybackStatus.PLAYING, player.playbackState.value.status)
        assertEquals(1, player.playbackState.value.currentSentenceIndex)
        assertEquals("Second sentence.", fakeTts.spokenRequests.last().text)

        fakeTts.completeLatest()
        assertEquals(2, player.playbackState.value.currentSentenceIndex)
        fakeTts.completeLatest()
        assertEquals(ToeicPlaybackStatus.COMPLETED, player.playbackState.value.status)
        assertNull(player.playbackState.value.currentSentenceIndex)
    }

    @Test
    fun switchingSentencesStopsPreviousAndInvalidatesStaleCompletion() {
        val fakeTts = FakeCallbackTtsManager(context)
        val player = DefaultToeicAudioPlayer(context, ttsManager = fakeTts)
        val sentences = listOf("Sentence A.", "Sentence B.", "Sentence C.")

        player.playSentence(sentences, sentenceIndex = 0, id = "q1")
        val firstRequestIdx = fakeTts.spokenRequests.lastIndex
        assertEquals(0, player.playbackState.value.currentSentenceIndex)

        // Immediately switch to sentence 2 before sentence 0 completes
        val stopsBeforeSwitch = fakeTts.stopCount
        player.playSentence(sentences, sentenceIndex = 2, id = "q1")

        assertTrue(fakeTts.stopCount > stopsBeforeSwitch)
        val switchedState = player.playbackState.value
        assertEquals(ToeicPlaybackStatus.PLAYING, switchedState.status)
        assertEquals(2, switchedState.currentSentenceIndex)
        assertFalse(switchedState.isSentenceActive(0))
        assertTrue(switchedState.isSentenceActive(2))

        // Late onDone from sentence 0 must NOT disrupt sentence 2
        fakeTts.completeAt(firstRequestIdx)
        assertEquals(ToeicPlaybackStatus.PLAYING, player.playbackState.value.status)
        assertEquals(2, player.playbackState.value.currentSentenceIndex)

        // Completing sentence 2 finishes cleanly
        fakeTts.completeLatest()
        assertEquals(ToeicPlaybackStatus.COMPLETED, player.playbackState.value.status)
        assertNull(player.playbackState.value.currentSentenceIndex)
    }

    @Test
    fun defaultAudioPlayerCreatesOwnedTtsAtMostOnceAcrossMultiplePlays() {
        val createdInstances = mutableListOf<FakeCallbackTtsManager>()
        val player = DefaultToeicAudioPlayer(
            context = context,
            ttsManager = null,
            ttsFactory = { ctx ->
                FakeCallbackTtsManager(ctx).also { createdInstances.add(it) }
            }
        )

        player.playScript("Line one.\nLine two.", id = "id_1")
        player.playScript("Line three.\nLine four.", id = "id_2")
        player.playSentence(listOf("Solo A.", "Solo B."), sentenceIndex = 1, id = "id_3")

        assertEquals(1, createdInstances.size)
        assertEquals(1, player.createdOwnedTtsCount)
    }

    @Test
    fun releaseShutsDownOwnedTtsManagerAndBlocksSubsequentPlayback() {
        val createdInstances = mutableListOf<FakeCallbackTtsManager>()
        val player = DefaultToeicAudioPlayer(
            context = context,
            ttsManager = null,
            ttsFactory = { ctx ->
                FakeCallbackTtsManager(ctx).also { createdInstances.add(it) }
            }
        )

        player.playScript("Hello world.", id = "owned_1")
        assertEquals(1, createdInstances.size)
        val ownedTts = createdInstances.first()

        player.release()
        player.release() // Idempotent second release

        assertEquals(1, ownedTts.shutdownCount)
        assertEquals(ToeicPlaybackStatus.IDLE, player.playbackState.value.status)
        assertNull(player.playbackState.value.currentSentenceIndex)

        // Subsequent playback calls after release are safely ignored
        val requestCountAfterRelease = ownedTts.spokenRequests.size
        player.playScript("Should not play.", id = "owned_2")
        assertEquals(requestCountAfterRelease, ownedTts.spokenRequests.size)
        assertEquals(1, createdInstances.size)
    }

    @Test
    fun releaseDoesNotShutDownInjectedSharedTtsManager() {
        val sharedTts = FakeCallbackTtsManager(context)
        val player = DefaultToeicAudioPlayer(context, ttsManager = sharedTts)

        player.playScript("Shared TTS line.", id = "shared_1")
        assertEquals(ToeicPlaybackStatus.PLAYING, player.playbackState.value.status)

        player.release()

        // Must stop TOEIC playback without shutting down the shared TtsManager used by other screens
        assertTrue(sharedTts.stopCount >= 1)
        assertEquals(0, sharedTts.shutdownCount)
        assertEquals(ToeicPlaybackStatus.IDLE, player.playbackState.value.status)
        assertNull(player.playbackState.value.currentSentenceIndex)
    }

    @Test
    fun setPlaybackSpeedUpdatesStatePropagatesToTtsAndClampsBounds() {
        val fakeTts = FakeCallbackTtsManager(context)
        val player = DefaultToeicAudioPlayer(context, ttsManager = fakeTts)

        val supportedSpeeds = listOf(0.5f, 0.8f, 1.0f, 1.2f, 1.5f)
        supportedSpeeds.forEach { speed ->
            player.setPlaybackSpeed(speed)
            assertEquals(speed, player.playbackState.value.speed, 0.001f)
            assertEquals(speed, fakeTts.appliedSpeechRates.last(), 0.001f)
        }

        // Clamping bounds verification
        player.setPlaybackSpeed(0.1f)
        assertEquals(0.5f, player.playbackState.value.speed, 0.001f)

        player.setPlaybackSpeed(3.5f)
        assertEquals(2.0f, player.playbackState.value.speed, 0.001f)
    }

    @Test
    fun sentenceParserHandlesPart1ToPart4FormatsAndAbbreviations() {
        // Part 1
        val part1 = ToeicScriptSentenceParser.parse(
            "(A) She is typing.\n(B) She is walking.\n(C) She is reading.\n(D) She is calling."
        )
        assertEquals(4, part1.size)
        assertEquals("(A)", part1[0].speakerLabel)
        assertEquals("She is typing.", part1[0].spokenText)

        // Part 2
        val part2 = ToeicScriptSentenceParser.parse(
            "Question: Where is the meeting?\n(A) In Room 204.\n(B) At 3 PM.\n(C) Yes, I did."
        )
        assertEquals(4, part2.size)
        assertEquals("問題", part2[0].speakerLabel)
        assertEquals("Where is the meeting?", part2[0].spokenText)
        assertEquals("(A)", part2[1].speakerLabel)

        // Part 3
        val part3 = ToeicScriptSentenceParser.parse(
            "Man: Could you send the file?\nWoman: Sure, right away."
        )
        assertEquals(2, part3.size)
        assertEquals("男聲", part3[0].speakerLabel)
        assertEquals("Could you send the file?", part3[0].spokenText)
        assertEquals("女聲", part3[1].speakerLabel)
        assertEquals("Sure, right away.", part3[1].spokenText)

        // Part 4 single paragraph with abbreviations
        val part4 = ToeicScriptSentenceParser.parse(
            "Good afternoon everyone. Mr. Tan and Dr. Lin will present the roadmap today! Are you ready?",
            defaultSpeakerLabel = "講者"
        )
        assertEquals(3, part4.size)
        assertEquals("講者", part4[0].speakerLabel)
        assertEquals("Good afternoon everyone.", part4[0].spokenText)
        assertEquals("Mr. Tan and Dr. Lin will present the roadmap today!", part4[1].spokenText)
        assertEquals("Are you ready?", part4[2].spokenText)
    }

    @Test
    fun viewModelSentenceToggleReplayAndQuestionSwitchClearsHighlight() {
        val db = Room.inMemoryDatabaseBuilder(context, EnglishCoachDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        try {
            val possiblePaths = listOf(
                File("src/main/assets/toeic_listening_102.json"),
                File("app/src/main/assets/toeic_listening_102.json"),
                File("../app/src/main/assets/toeic_listening_102.json")
            )
            val jsonFile = possiblePaths.first { it.exists() }
            FileInputStream(jsonFile).use { stream ->
                ToeicQuestionBankImporter.populateFromStream(db, stream)
            }

            val repository = ToeicListeningRepository(context, db, Dispatchers.Unconfined)
            val fakeBilling = FakeBillingRepository()
            val prefs = context.getSharedPreferences("test_m2_vm_prefs", Context.MODE_PRIVATE)
            prefs.edit().clear().commit()
            val clock = Clock.fixed(Instant.parse("2026-10-24T14:00:00Z"), ZoneId.of("Asia/Taipei"))
            val usageManager = ToeicUsageManager(prefs, db, fakeBilling, clock = clock)
            val fakeTts = FakeCallbackTtsManager(context)
            val audioPlayer = DefaultToeicAudioPlayer(context, ttsManager = fakeTts)
            val viewModel = ToeicPracticeViewModel(
                repository = repository,
                usageManager = usageManager,
                entitlementProvider = fakeBilling,
                audioPlayer = audioPlayer
            )

            viewModel.loadPart(ToeicPart.PART3)
            ShadowLooper.idleMainLooper()

            val sentences = viewModel.currentSentences()
            assertTrue(sentences.size >= 2)

            // Play specific sentence 1
            viewModel.toggleSentencePlayback(1)
            ShadowLooper.idleMainLooper()
            assertEquals(ToeicPlaybackStatus.PLAYING, viewModel.uiState.value.playbackState.status)
            assertEquals(1, viewModel.uiState.value.playbackState.currentSentenceIndex)

            // Toggle same sentence -> Pause
            viewModel.toggleSentencePlayback(1)
            ShadowLooper.idleMainLooper()
            assertEquals(ToeicPlaybackStatus.PAUSED, viewModel.uiState.value.playbackState.status)
            assertEquals(1, viewModel.uiState.value.playbackState.currentSentenceIndex)

            // Toggle same sentence -> Resume
            viewModel.toggleSentencePlayback(1)
            ShadowLooper.idleMainLooper()
            assertEquals(ToeicPlaybackStatus.PLAYING, viewModel.uiState.value.playbackState.status)
            assertEquals(1, viewModel.uiState.value.playbackState.currentSentenceIndex)

            // Replay sentence 1 restarts playback cleanly
            val spokenCountBeforeReplay = fakeTts.spokenRequests.size
            viewModel.replaySentence(1)
            ShadowLooper.idleMainLooper()
            assertEquals(spokenCountBeforeReplay + 1, fakeTts.spokenRequests.size)
            assertEquals(1, viewModel.uiState.value.playbackState.currentSentenceIndex)

            // Switch to sentence 0 -> highlight moves cleanly
            viewModel.toggleSentencePlayback(0)
            ShadowLooper.idleMainLooper()
            assertEquals(0, viewModel.uiState.value.playbackState.currentSentenceIndex)
            assertFalse(viewModel.uiState.value.playbackState.isSentenceActive(1))
            assertTrue(viewModel.uiState.value.playbackState.isSentenceActive(0))

            // Switching to next question must stop playback and clear highlight
            viewModel.nextQuestion()
            ShadowLooper.idleMainLooper()
            assertEquals(ToeicPlaybackStatus.IDLE, viewModel.uiState.value.playbackState.status)
            assertNull(viewModel.uiState.value.playbackState.currentSentenceIndex)

            // Play sentence on Q2 then go back to previous question -> clears highlight
            viewModel.toggleSentencePlayback(0)
            ShadowLooper.idleMainLooper()
            assertEquals(0, viewModel.uiState.value.playbackState.currentSentenceIndex)

            viewModel.previousQuestion()
            ShadowLooper.idleMainLooper()
            assertEquals(ToeicPlaybackStatus.IDLE, viewModel.uiState.value.playbackState.status)
            assertNull(viewModel.uiState.value.playbackState.currentSentenceIndex)

            // Loading Part 4 stops any active playback and splits monologue into multiple sentences
            viewModel.toggleSentencePlayback(0)
            ShadowLooper.idleMainLooper()
            assertEquals(0, viewModel.uiState.value.playbackState.currentSentenceIndex)

            viewModel.loadPart(ToeicPart.PART4)
            ShadowLooper.idleMainLooper()
            assertEquals(ToeicPlaybackStatus.IDLE, viewModel.uiState.value.playbackState.status)
            assertNull(viewModel.uiState.value.playbackState.currentSentenceIndex)
            assertTrue(viewModel.currentSentences().size >= 2)
        } finally {
            db.close()
        }
    }

    @Test
    fun part1AndPart2SupportIndependentSentencePlaybackAndHighlight() {
        val db = Room.inMemoryDatabaseBuilder(context, EnglishCoachDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        try {
            val possiblePaths = listOf(
                File("src/main/assets/toeic_listening_102.json"),
                File("app/src/main/assets/toeic_listening_102.json"),
                File("../app/src/main/assets/toeic_listening_102.json")
            )
            val jsonFile = possiblePaths.first { it.exists() }
            FileInputStream(jsonFile).use { stream ->
                ToeicQuestionBankImporter.populateFromStream(db, stream)
            }

            val repository = ToeicListeningRepository(context, db, Dispatchers.Unconfined)
            val fakeBilling = FakeBillingRepository()
            val prefs = context.getSharedPreferences("test_m2_p1p2_prefs", Context.MODE_PRIVATE)
            prefs.edit().clear().commit()
            val clock = Clock.fixed(Instant.parse("2026-10-24T14:00:00Z"), ZoneId.of("Asia/Taipei"))
            val usageManager = ToeicUsageManager(prefs, db, fakeBilling, clock = clock)
            val fakeTts = FakeCallbackTtsManager(context)
            val audioPlayer = DefaultToeicAudioPlayer(context, ttsManager = fakeTts)
            val viewModel = ToeicPracticeViewModel(
                repository = repository,
                usageManager = usageManager,
                entitlementProvider = fakeBilling,
                audioPlayer = audioPlayer
            )

            // Part 1: 4 option sentences (A)-(D)
            viewModel.loadPart(ToeicPart.PART1)
            ShadowLooper.idleMainLooper()
            val p1Sentences = viewModel.currentSentences()
            assertEquals(4, p1Sentences.size)
            viewModel.toggleSentencePlayback(2)
            ShadowLooper.idleMainLooper()
            assertEquals(2, viewModel.uiState.value.playbackState.currentSentenceIndex)
            assertEquals(p1Sentences[2].spokenText, fakeTts.spokenRequests.last().text)
            fakeTts.completeLatest()
            ShadowLooper.idleMainLooper()
            assertEquals(ToeicPlaybackStatus.COMPLETED, viewModel.uiState.value.playbackState.status)
            assertNull(viewModel.uiState.value.playbackState.currentSentenceIndex)

            // Part 2: Question + 3 response sentences (A)-(C)
            viewModel.loadPart(ToeicPart.PART2)
            ShadowLooper.idleMainLooper()
            val p2Sentences = viewModel.currentSentences()
            assertEquals(4, p2Sentences.size)
            viewModel.toggleSentencePlayback(0)
            ShadowLooper.idleMainLooper()
            assertEquals(0, viewModel.uiState.value.playbackState.currentSentenceIndex)
            assertEquals(p2Sentences[0].spokenText, fakeTts.spokenRequests.last().text)
        } finally {
            db.close()
        }
    }

    @Test
    fun viewModelOnClearedStopsAndReleasesAudioPlayerWithoutBreakingSharedTts() {
        val db = Room.inMemoryDatabaseBuilder(context, EnglishCoachDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        try {
            val possiblePaths = listOf(
                File("src/main/assets/toeic_listening_102.json"),
                File("app/src/main/assets/toeic_listening_102.json"),
                File("../app/src/main/assets/toeic_listening_102.json")
            )
            val jsonFile = possiblePaths.first { it.exists() }
            FileInputStream(jsonFile).use { stream ->
                ToeicQuestionBankImporter.populateFromStream(db, stream)
            }

            val repository = ToeicListeningRepository(context, db, Dispatchers.Unconfined)
            val fakeBilling = FakeBillingRepository()
            val prefs = context.getSharedPreferences("test_m2_cleared_prefs", Context.MODE_PRIVATE)
            prefs.edit().clear().commit()
            val clock = Clock.fixed(Instant.parse("2026-10-24T14:00:00Z"), ZoneId.of("Asia/Taipei"))
            val usageManager = ToeicUsageManager(prefs, db, fakeBilling, clock = clock)
            val sharedTts = FakeCallbackTtsManager(context)
            val audioPlayer = DefaultToeicAudioPlayer(context, ttsManager = sharedTts)
            val viewModel = ToeicPracticeViewModel(
                repository = repository,
                usageManager = usageManager,
                entitlementProvider = fakeBilling,
                audioPlayer = audioPlayer
            )

            viewModel.loadPart(ToeicPart.PART3)
            ShadowLooper.idleMainLooper()
            viewModel.toggleSentencePlayback(0)
            ShadowLooper.idleMainLooper()
            assertEquals(ToeicPlaybackStatus.PLAYING, audioPlayer.playbackState.value.status)

            val onClearedMethod = ToeicPracticeViewModel::class.java.getDeclaredMethod("onCleared")
            onClearedMethod.isAccessible = true
            onClearedMethod.invoke(viewModel)

            assertEquals(ToeicPlaybackStatus.IDLE, audioPlayer.playbackState.value.status)
            assertNull(audioPlayer.playbackState.value.currentSentenceIndex)
            assertTrue(sharedTts.stopCount >= 1)
            assertEquals(0, sharedTts.shutdownCount)

            // Player is released, so further playback calls are ignored
            val requestsAfterClear = sharedTts.spokenRequests.size
            audioPlayer.playScript("Ignored after clear.")
            assertEquals(requestsAfterClear, sharedTts.spokenRequests.size)
        } finally {
            db.close()
        }
    }

    @Test
    fun unsupportedSpeedChangeDoesNotFalselyUpdateSpeedAndReportsError() {
        val fakeTts = FakeCallbackTtsManager(context).apply {
            supportSpeedControl = false
        }
        val player = DefaultToeicAudioPlayer(context, ttsManager = fakeTts)

        assertEquals(1.0f, player.playbackState.value.speed, 0.001f)
        player.setPlaybackSpeed(1.5f)

        val state = player.playbackState.value
        assertEquals(1.0f, state.speed, 0.001f)
        assertFalse(state.isSpeedControlSupported)
        assertTrue(!state.errorMessage.isNullOrBlank())
    }

    @Test
    fun setPlaybackSpeedBeforePlayDoesNotEagerlyCreateOwnedTts() {
        var createdCount = 0
        val player = DefaultToeicAudioPlayer(
            context = context,
            ttsManager = null,
            ttsFactory = { ctx ->
                createdCount++
                FakeCallbackTtsManager(ctx)
            }
        )

        player.setPlaybackSpeed(1.2f)
        player.setPlaybackSpeed(0.8f)

        // Switching speed alone must not eagerly instantiate audio engines
        assertEquals(0, createdCount)
        assertEquals(0.8f, player.playbackState.value.speed, 0.001f)

        // When playback actually starts, exactly one owned TTS is created and receives the 0.8f speed
        player.playScript("Check lazy init with speed.")
        assertEquals(1, createdCount)
        assertEquals(1, player.createdOwnedTtsCount)
    }

    @Test
    fun ttsInitFailureTransitionsToErrorAndClearsHighlight() {
        val unavailableTts = FakeCallbackTtsManager(context).apply {
            failSpeakWithError = "語音引擎無法使用"
        }
        val player = DefaultToeicAudioPlayer(context, ttsManager = unavailableTts)

        player.playSentence(listOf("First line.", "Second line."), sentenceIndex = 0, id = "err_1")

        val state = player.playbackState.value
        assertEquals(ToeicPlaybackStatus.ERROR, state.status)
        assertNull(state.currentSentenceIndex)
        assertNull(state.currentPlayingId)
        assertFalse(state.isSentenceActive(0))
        assertEquals("語音引擎無法使用", state.errorMessage)
    }

    @Test
    fun rapidConsecutiveClicksMaintainSingleActiveSentenceAndIgnoreAllStaleCompletions() {
        val fakeTts = FakeCallbackTtsManager(context)
        val player = DefaultToeicAudioPlayer(context, ttsManager = fakeTts)
        val sentences = listOf("One.", "Two.", "Three.", "Four.")

        // Simulate rapid user taps across sentences before any utterance completes
        player.playSentence(sentences, sentenceIndex = 0, id = "rapid")
        player.playSentence(sentences, sentenceIndex = 1, id = "rapid")
        player.playSentence(sentences, sentenceIndex = 2, id = "rapid")
        player.playSentence(sentences, sentenceIndex = 3, id = "rapid")

        val stateAfterRapidTaps = player.playbackState.value
        assertEquals(ToeicPlaybackStatus.PLAYING, stateAfterRapidTaps.status)
        assertEquals(3, stateAfterRapidTaps.currentSentenceIndex)
        assertEquals(listOf(3), (0..3).filter { stateAfterRapidTaps.isSentenceActive(it) })

        // Fire stale onDone callbacks from requests 0, 1, 2 -> none may disturb sentence 3
        fakeTts.completeAt(0)
        fakeTts.completeAt(1)
        fakeTts.completeAt(2)
        assertEquals(ToeicPlaybackStatus.PLAYING, player.playbackState.value.status)
        assertEquals(3, player.playbackState.value.currentSentenceIndex)

        // Completing the latest request (sentence 3) clears everything cleanly
        fakeTts.completeAt(3)
        assertEquals(ToeicPlaybackStatus.COMPLETED, player.playbackState.value.status)
        assertNull(player.playbackState.value.currentSentenceIndex)
    }
}
