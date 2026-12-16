package com.andy.englishcoach.ui.learning

import android.content.Context
import android.os.Looper
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.billing.FakeBillingRepository
import com.andy.englishcoach.data.database.EnglishCoachDatabase
import com.andy.englishcoach.data.database.entity.VocabularyEntity
import com.andy.englishcoach.data.model.VocabularyAutoPlayState
import com.andy.englishcoach.data.model.VocabularyPlaybackPhase
import com.andy.englishcoach.data.preference.InMemoryDailyLearningPreferences
import com.andy.englishcoach.data.preference.InMemorySettingsPreferences
import com.andy.englishcoach.data.repository.DailyLearningRepository
import com.andy.englishcoach.util.TtsManager
import kotlinx.coroutines.Dispatchers
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows
import java.time.Clock
import java.time.Instant
import java.time.ZoneId

/**
 * M10: TTS speech-rate isolation + callback-driven continuous auto-play for Daily Learning.
 */
@RunWith(RobolectricTestRunner::class)
class VocabularyContinuousAutoPlayTest {

    private lateinit var context: Context
    private lateinit var db: EnglishCoachDatabase
    private lateinit var settings: InMemorySettingsPreferences
    private lateinit var tts: DailyLearningAutoSpeakTest.FakeTtsManager
    private lateinit var repo: DailyLearningRepository

    private val clock = Clock.fixed(Instant.parse("2026-12-03T09:00:00Z"), ZoneId.of("UTC"))

    private fun entity(id: Long, word: String, example: String) = VocabularyEntity(
        id = id, word = word, phonetic = "/$word/", translation = "中$word", example = example,
        exampleTranslation = "例$word", level = "toeic_basic", difficulty = 1, topic = "General",
        subtopic = "Daily", examTags = "TOEIC", partOfSpeech = "n."
    )

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        db = Room.inMemoryDatabaseBuilder(context, EnglishCoachDatabase::class.java).allowMainThreadQueries().build()
        settings = InMemorySettingsPreferences()
        tts = DailyLearningAutoSpeakTest.FakeTtsManager(context)
        repo = DailyLearningRepository(db, InMemoryDailyLearningPreferences(), clock)
        db.vocabularyDao().insertAll(
            listOf(
                entity(1, "apple", "I eat an apple every day."),
                entity(2, "banana", "Bananas are rich in potassium."),
                entity(3, "cat", "")
            )
        )
    }

    @After
    fun tearDown() = db.close()

    private fun idle() = Shadows.shadowOf(Looper.getMainLooper()).idle()

    private fun vm(): DailyLearningViewModel {
        val vm = DailyLearningViewModel(
            repository = repo,
            ttsManager = tts,
            settingsPreferences = settings,
            entitlementProvider = FakeBillingRepository(),
            preferences = InMemoryDailyLearningPreferences(),
            ioDispatcher = Dispatchers.Main
        )
        idle()
        // loadTodayWords() is no longer called in init; must call explicitly
        // to simulate user tapping "開始今日練習"
        vm.loadTodayWords()
        idle()
        vm.onScreenEntered()
        idle()
        return vm
    }

    // region speech rate

    @Test
    fun vocabularyRates_matchIosRatiosAndAreSlowerThanNormal() {
        assertTrue(TtsManager.VOCABULARY_WORD_SPEECH_RATE < TtsManager.DEFAULT_SPEECH_RATE)
        assertTrue(TtsManager.VOCABULARY_EXAMPLE_SPEECH_RATE < TtsManager.VOCABULARY_WORD_SPEECH_RATE)
        assertTrue(TtsManager.VOCABULARY_WORD_SPEECH_RATE in 0.8f..0.95f)
        assertTrue(TtsManager.VOCABULARY_EXAMPLE_SPEECH_RATE in 0.75f..0.9f)
    }

    @Test
    fun autoSpokenWordAndExample_usePerUtteranceVocabularyRates() {
        val vm = vm()
        assertEquals(listOf("apple"), tts.spokenHistory)
        assertEquals(TtsManager.VOCABULARY_WORD_SPEECH_RATE, tts.rateHistory.last())
        vm.onFlipToMeaning(); idle()
        assertEquals("I eat an apple every day.", tts.spokenHistory.last())
        assertEquals(TtsManager.VOCABULARY_EXAMPLE_SPEECH_RATE, tts.rateHistory.last())
    }

    @Test
    fun vocabularyRate_neverMutatesSharedEngineRateForOtherScreens() {
        val realTts = TtsManager(context)
        // M10 P0: Authorize for test
        realTts.authorizeDailyLearning()
        realTts.onInit(android.speech.tts.TextToSpeech.SUCCESS)
        realTts.setSpeechRate(1.25f) // e.g. TOEIC Listening speed preference
        realTts.speakAutoDaily("apple", speechRate = TtsManager.VOCABULARY_WORD_SPEECH_RATE)
        assertEquals(TtsManager.VOCABULARY_WORD_SPEECH_RATE, realTts.currentSpeechRate)
        // TOEIC path (speechRate = null) restores its own desired 1.25x, unaffected by vocabulary
        realTts.speakManuallyWithCallbacks("Listening sentence")
        assertEquals(1.25f, realTts.currentSpeechRate)
        // Translation path explicitly uses normal 1.0x
        realTts.speakManually("翻譯結果", java.util.Locale.TRADITIONAL_CHINESE)
        assertEquals(TtsManager.DEFAULT_SPEECH_RATE, realTts.currentSpeechRate)
    }

    // endregion

    // region continuous auto-play

    @Test
    fun continuousPlay_chainsWordExampleNextCard_onlyOnDoneCallbacks() {
        val vm = vm()
        vm.setAutoPlayEnabled(true); idle()
        var s = vm.uiState.value
        assertEquals(VocabularyAutoPlayState.PLAYING, s.autoPlayState)
        assertEquals(VocabularyPlaybackPhase.WORD, s.playbackPhase)
        assertEquals("apple", tts.spokenHistory.last())
        assertEquals(0, s.currentIndex)

        // Without onDone nothing advances (no fixed delays)
        idle()
        assertEquals(0, vm.uiState.value.currentIndex)
        assertEquals("apple", tts.spokenHistory.last())

        tts.finishCurrent(); idle()
        s = vm.uiState.value
        assertTrue(s.isCardFlipped)
        assertEquals(VocabularyPlaybackPhase.EXAMPLE, s.playbackPhase)
        assertEquals("I eat an apple every day.", tts.spokenHistory.last())

        tts.finishCurrent(); idle()
        s = vm.uiState.value
        assertEquals(1, s.currentIndex)
        assertFalse(s.isCardFlipped)
        assertEquals("banana", tts.spokenHistory.last())
    }

    @Test
    fun continuousPlay_lastCard_pausesWithoutAutoCompletingSession() {
        val vm = vm()
        vm.setAutoPlayEnabled(true); idle()
        repeat(4) { tts.finishCurrent(); idle() } // apple, apple-ex, banana, banana-ex
        assertEquals(2, vm.uiState.value.currentIndex)
        assertEquals("cat", tts.spokenHistory.last())
        tts.finishCurrent(); idle() // cat (blank example -> end)
        val s = vm.uiState.value
        assertEquals(VocabularyAutoPlayState.PAUSED, s.autoPlayState)
        assertTrue(s.autoPlayReachedEnd)
        assertFalse(s.isCompleted)
        assertEquals(2, s.currentIndex)
    }

    @Test
    fun pause_stopsAudio_andStaleDoneCallbackNeverAdvances() {
        val vm = vm()
        vm.setAutoPlayEnabled(true); idle()
        val staleDone = tts.pendingDone
        val stopsBefore = tts.stopCount
        vm.pauseAutoPlay(); idle()
        assertEquals(VocabularyAutoPlayState.PAUSED, vm.uiState.value.autoPlayState)
        assertTrue(tts.stopCount > stopsBefore)
        assertNull(vm.uiState.value.speakingText)

        staleDone?.invoke(); idle()
        assertEquals(0, vm.uiState.value.currentIndex)
        assertFalse(vm.uiState.value.isCardFlipped)
    }

    @Test
    fun resume_continuesFromCurrentCard() {
        val vm = vm()
        vm.setAutoPlayEnabled(true); idle()
        tts.finishCurrent(); idle() // now example phase
        vm.pauseAutoPlay(); idle()
        val count = tts.spokenHistory.size
        vm.resumeAutoPlay(); idle()
        assertEquals(VocabularyAutoPlayState.PLAYING, vm.uiState.value.autoPlayState)
        assertEquals(count + 1, tts.spokenHistory.size)
        assertEquals("I eat an apple every day.", tts.spokenHistory.last())
        tts.finishCurrent(); idle()
        assertEquals(1, vm.uiState.value.currentIndex)
    }

    @Test
    fun toggleAutoPlayPause_cyclesOffPlayingPausedPlaying() {
        val vm = vm()
        vm.toggleAutoPlayPause(); idle()
        assertEquals(VocabularyAutoPlayState.PLAYING, vm.uiState.value.autoPlayState)
        vm.toggleAutoPlayPause(); idle()
        assertEquals(VocabularyAutoPlayState.PAUSED, vm.uiState.value.autoPlayState)
        vm.toggleAutoPlayPause(); idle()
        assertEquals(VocabularyAutoPlayState.PLAYING, vm.uiState.value.autoPlayState)
    }

    @Test
    fun replay_restartsCurrentWordWithoutChangingCard() {
        val vm = vm()
        vm.replayCurrentCard(); idle()
        assertEquals(listOf("apple", "apple"), tts.spokenHistory)
        assertEquals(0, vm.uiState.value.currentIndex)
    }

    @Test
    fun disableAutoPlay_stopsAndIgnoresStaleCallbacks() {
        val vm = vm()
        vm.setAutoPlayEnabled(true); idle()
        val stale = tts.pendingDone
        vm.setAutoPlayEnabled(false); idle()
        assertEquals(VocabularyAutoPlayState.OFF, vm.uiState.value.autoPlayState)
        stale?.invoke(); idle()
        assertEquals(0, vm.uiState.value.currentIndex)
        assertFalse(vm.uiState.value.isCardFlipped)
    }

    @Test
    fun manualSpeakDuringAutoPlay_pausesChain_noOverlapNoAdvance() {
        val vm = vm()
        vm.setAutoPlayEnabled(true); idle()
        val stopsBefore = tts.stopCount
        vm.speakCurrentWord(); idle()
        assertTrue("previous utterance must be stopped first", tts.stopCount > stopsBefore)
        assertEquals(VocabularyAutoPlayState.PAUSED, vm.uiState.value.autoPlayState)
        tts.finishCurrent(); idle()
        assertEquals(0, vm.uiState.value.currentIndex)
    }

    @Test
    fun manualNextDuringAutoPlay_continuesOnNewCard_staleCallbackIgnored() {
        val vm = vm()
        vm.setAutoPlayEnabled(true); idle()
        val staleAppleDone = tts.pendingDone
        vm.onNextCard(); idle()
        assertEquals(1, vm.uiState.value.currentIndex)
        assertEquals("banana", tts.spokenHistory.last())
        assertEquals(VocabularyAutoPlayState.PLAYING, vm.uiState.value.autoPlayState)
        staleAppleDone?.invoke(); idle()
        // stale apple callback must not flip banana / jump to the example
        assertFalse(vm.uiState.value.isCardFlipped)
        assertEquals("banana", tts.spokenHistory.last())
    }

    @Test
    fun leavingScreen_stopsSpeechAndPausesAutoPlay() {
        val vm = vm()
        vm.setAutoPlayEnabled(true); idle()
        val stopsBefore = tts.stopCount
        vm.onScreenDisposed(); idle()
        assertTrue(tts.stopCount > stopsBefore)
        assertEquals(VocabularyAutoPlayState.PAUSED, vm.uiState.value.autoPlayState)
        assertNull(vm.uiState.value.speakingText)
        val count = tts.spokenHistory.size
        tts.finishCurrent(); idle()
        assertEquals(count, tts.spokenHistory.size)
    }

    @Test
    fun everyUtterance_isPrecededByStop_singleUtteranceGuard() {
        val vm = vm()
        vm.setAutoPlayEnabled(true); idle()
        repeat(3) {
            val stops = tts.stopCount
            val spoken = tts.spokenHistory.size
            tts.finishCurrent(); idle()
            assertEquals(spoken + 1, tts.spokenHistory.size)
            assertNotEquals(stops, tts.stopCount)
        }
    }

    @Test
    fun ttsError_pausesAutoPlayWithMessage_neverLoops() {
        val vm = vm()
        vm.setAutoPlayEnabled(true); idle()
        val spoken = tts.spokenHistory.size
        tts.pendingError?.invoke("boom"); idle()
        val s = vm.uiState.value
        assertEquals(VocabularyAutoPlayState.PAUSED, s.autoPlayState)
        assertTrue(s.autoPlayMessage!!.contains("語音播放失敗"))
        assertEquals(spoken, tts.spokenHistory.size)
    }

    @Test
    fun speakingIndicator_tracksCurrentUtterance() {
        val vm = vm()
        assertTrue(vm.uiState.value.isWordSpeaking)
        tts.finishCurrent(); idle()
        assertFalse(vm.uiState.value.isWordSpeaking)
    }

    // endregion
}
