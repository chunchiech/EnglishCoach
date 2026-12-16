package com.andy.englishcoach.ui.learning

import android.content.Context
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.billing.FakeBillingRepository
import com.andy.englishcoach.data.database.EnglishCoachDatabase
import com.andy.englishcoach.data.database.entity.VocabularyEntity
import com.andy.englishcoach.data.preference.InMemoryDailyLearningPreferences
import com.andy.englishcoach.data.preference.InMemorySettingsPreferences
import com.andy.englishcoach.data.repository.DailyLearningRepository
import com.andy.englishcoach.speaking.SpeakingPracticePhase
import com.andy.englishcoach.translation.speech.SpeechRecognitionService
import com.andy.englishcoach.util.TtsManager
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharedFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asSharedFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.shadows.ShadowLooper
import java.time.Clock
import java.time.Instant
import java.time.ZoneId
import java.util.Locale

private class FakeSpeakingSpeechService : SpeechRecognitionService {
    private val _isRecording = MutableStateFlow(false)
    override val isRecording: StateFlow<Boolean> = _isRecording.asStateFlow()

    private val _transcript = MutableStateFlow("")
    override val transcript: StateFlow<String> = _transcript.asStateFlow()

    private val _finalResult = MutableSharedFlow<String>(replay = 0, extraBufferCapacity = 4)
    override val finalResult: SharedFlow<String> = _finalResult.asSharedFlow()

    private val _soundLevel = MutableStateFlow(0f)
    override val soundLevel: StateFlow<Float> = _soundLevel.asStateFlow()

    private val _error = MutableStateFlow<String?>(null)
    override val error: StateFlow<String?> = _error.asStateFlow()

    var available: Boolean = true
    var startCallCount = 0
    var stopCallCount = 0
    var cancelCallCount = 0
    var destroyCallCount = 0
    var lastRequestedLocale: Locale? = null
    var stopSnapshotOverride: String? = null

    override fun isRecognitionAvailable(): Boolean = available

    override fun startListening(locale: Locale) {
        startCallCount++
        lastRequestedLocale = locale
        _error.value = null
        _transcript.value = ""
        _isRecording.value = true
    }

    override fun stopListening(): String {
        stopCallCount++
        _isRecording.value = false
        return stopSnapshotOverride ?: _transcript.value
    }

    override fun cancelListening() {
        cancelCallCount++
        _isRecording.value = false
        _soundLevel.value = 0f
    }

    override fun destroy() {
        destroyCallCount++
        _isRecording.value = false
        _soundLevel.value = 0f
    }

    fun emitPartial(text: String) {
        _transcript.value = text
    }

    fun emitFinal(text: String) {
        _isRecording.value = false
        _transcript.value = text
        _finalResult.tryEmit(text)
    }

    fun emitError(message: String) {
        _isRecording.value = false
        _error.value = message
    }
}

private class SpySharedTtsManager(context: Context) : TtsManager(context) {
    val spokenHistory = mutableListOf<String>()
    var stopCount = 0
    var shutdownCount = 0

    override val isReady: Boolean = true

    override fun speakManually(text: String, locale: Locale) {
        spokenHistory.add(text)
        lastSpokenText = text
    }

    override fun speakManuallyWithCallbacks(
        text: String,
        locale: Locale,
        onStart: (() -> Unit)?,
        onDone: (() -> Unit)?,
        onError: ((String?) -> Unit)?
    ): String? {
        spokenHistory.add(text)
        lastSpokenText = text
        return "spy_${spokenHistory.size}"
    }

    override fun speakAutoDaily(
        text: String,
        locale: Locale,
        speechRate: Float?,
        pitch: Float,
        onStart: (() -> Unit)?,
        onDone: (() -> Unit)?,
        onError: ((String?) -> Unit)?,
        onStop: (() -> Unit)?
    ): String? {
        spokenHistory.add(text)
        lastSpokenText = text
        return "spy_${spokenHistory.size}"
    }

    override fun stop() {
        stopCount++
    }

    override fun shutdown() {
        shutdownCount++
    }
}

@RunWith(RobolectricTestRunner::class)
class ContextualSpeakingViewModelTest {

    private lateinit var context: Context
    private lateinit var db: EnglishCoachDatabase
    private lateinit var preferences: InMemoryDailyLearningPreferences
    private lateinit var settingsPreferences: InMemorySettingsPreferences
    private lateinit var repository: DailyLearningRepository
    private lateinit var fakeBilling: FakeBillingRepository
    private lateinit var spyTts: SpySharedTtsManager
    private lateinit var fakeSpeech: FakeSpeakingSpeechService
    private lateinit var viewModel: DailyLearningViewModel

    private val fixedClock = Clock.fixed(Instant.parse("2026-10-24T09:00:00Z"), ZoneId.of("UTC"))

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        db = Room.inMemoryDatabaseBuilder(context, EnglishCoachDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        preferences = InMemoryDailyLearningPreferences()
        settingsPreferences = InMemorySettingsPreferences().apply {
            setAutoSpeakEnabled(false)
        }
        fakeBilling = FakeBillingRepository()
        spyTts = SpySharedTtsManager(context)
        fakeSpeech = FakeSpeakingSpeechService()

        runBlocking {
            db.vocabularyDao().insertAll(
                listOf(
                    VocabularyEntity(
                        id = 1L,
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
                    ),
                    VocabularyEntity(
                        id = 2L,
                        word = "schedule",
                        phonetic = "/ˈskedʒ.uːl/",
                        translation = "行程表；排程",
                        example = "Please check the meeting schedule today.",
                        exampleTranslation = "請確認今天的會議行程表。",
                        level = "toeic_basic",
                        difficulty = 1,
                        topic = "Office",
                        subtopic = "Meetings",
                        examTags = "TOEIC",
                        partOfSpeech = "n."
                    )
                )
            )
        }

        repository = DailyLearningRepository(db, preferences, fixedClock)
        viewModel = DailyLearningViewModel(
            repository = repository,
            ttsManager = spyTts,
            settingsPreferences = settingsPreferences,
            entitlementProvider = fakeBilling,
            preferences = preferences,
            ioDispatcher = Dispatchers.Unconfined,
            speechService = fakeSpeech
        )
        // loadTodayWords() no longer called in init; call explicitly
        viewModel.loadTodayWords()
        ShadowLooper.idleMainLooper()
    }

    @After
    fun tearDown() {
        db.close()
    }

    @Test
    fun startRecordingUsesEnUsAndEvaluatesFinalResult() {
        viewModel.openSpeakingPractice()
        assertTrue(viewModel.speakingState.value.isPracticeOpen)
        assertEquals("We need to negotiate a better contract.", viewModel.speakingState.value.targetSentence)

        viewModel.startSpeakingRecording()
        ShadowLooper.idleMainLooper()

        assertEquals(1, fakeSpeech.startCallCount)
        assertEquals(Locale.US, fakeSpeech.lastRequestedLocale)
        assertEquals(SpeakingPracticePhase.LISTENING, viewModel.speakingState.value.phase)

        fakeSpeech.emitFinal("we need to negotiate a better contract")
        ShadowLooper.idleMainLooper()

        val state = viewModel.speakingState.value
        assertEquals(SpeakingPracticePhase.EVALUATED, state.phase)
        assertNotNull(state.comparisonResult)
        assertEquals(100, state.comparisonResult!!.similarityPercentage)
        assertTrue(state.comparisonResult!!.missedWords.isEmpty())
    }

    @Test
    fun speechRecognitionFailureTransitionsToErrorWithoutFakingResult() {
        viewModel.openSpeakingPractice()
        viewModel.startSpeakingRecording()
        ShadowLooper.idleMainLooper()

        fakeSpeech.emitError("語音辨識網路連線逾時，請檢查連線狀態。")
        ShadowLooper.idleMainLooper()

        val state = viewModel.speakingState.value
        assertEquals(SpeakingPracticePhase.ERROR, state.phase)
        assertEquals("語音辨識網路連線逾時，請檢查連線狀態。", state.errorMessage)
        assertNull(state.comparisonResult)
    }

    @Test
    fun permissionDeniedSetsFriendlyErrorWithoutStartingRecognizer() {
        viewModel.openSpeakingPractice()
        viewModel.onMicrophonePermissionDenied()

        val state = viewModel.speakingState.value
        assertEquals(SpeakingPracticePhase.PERMISSION_DENIED, state.phase)
        assertTrue(state.isPermissionDenied)
        assertEquals(0, fakeSpeech.startCallCount)
        assertTrue(!state.errorMessage.isNullOrBlank())
    }

    @Test
    fun duplicateStartRecordingWhileListeningIsIgnored() {
        viewModel.openSpeakingPractice()
        viewModel.startSpeakingRecording()
        viewModel.startSpeakingRecording()
        viewModel.startSpeakingRecording()
        ShadowLooper.idleMainLooper()

        assertEquals(1, fakeSpeech.startCallCount)
        assertEquals(SpeakingPracticePhase.LISTENING, viewModel.speakingState.value.phase)
    }

    @Test
    fun stopRecordingEvaluatesCapturedPartialOrShowsFriendlyEmptyPrompt() {
        // Case 1: Stop with captured partial text -> evaluates cleanly
        viewModel.openSpeakingPractice()
        viewModel.startSpeakingRecording()
        ShadowLooper.idleMainLooper()
        fakeSpeech.emitPartial("we need a contract")
        ShadowLooper.idleMainLooper()

        viewModel.stopSpeakingRecording()
        assertEquals(1, fakeSpeech.stopCallCount)
        assertEquals(SpeakingPracticePhase.EVALUATED, viewModel.speakingState.value.phase)
        assertEquals(listOf("to", "negotiate", "better"), viewModel.speakingState.value.comparisonResult?.missedWords)

        // Case 2: Retry then stop with empty transcript -> IDLE with friendly prompt, no fake score
        viewModel.retrySpeakingPractice()
        assertEquals(SpeakingPracticePhase.IDLE, viewModel.speakingState.value.phase)
        assertNull(viewModel.speakingState.value.comparisonResult)

        viewModel.startSpeakingRecording()
        ShadowLooper.idleMainLooper()
        fakeSpeech.stopSnapshotOverride = ""
        viewModel.stopSpeakingRecording()
        assertEquals(SpeakingPracticePhase.IDLE, viewModel.speakingState.value.phase)
        assertNull(viewModel.speakingState.value.comparisonResult)
        assertTrue(!viewModel.speakingState.value.errorMessage.isNullOrBlank())
    }

    @Test
    fun screenDisposalReleasesSpeechRecognizerWithoutShuttingDownSharedTts() {
        viewModel.openSpeakingPractice()
        viewModel.startSpeakingRecording()
        ShadowLooper.idleMainLooper()

        val ttsStopsBeforeDispose = spyTts.stopCount
        viewModel.onScreenDisposed()

        assertTrue(fakeSpeech.cancelCallCount >= 1)
        assertEquals(1, fakeSpeech.destroyCallCount)
        assertTrue(spyTts.stopCount > ttsStopsBeforeDispose)
        assertEquals(0, spyTts.shutdownCount)
        assertEquals(SpeakingPracticePhase.IDLE, viewModel.speakingState.value.phase)
    }

    @Test
    fun ttsAndSpeechRecognizerAreStrictlyMutuallyExclusive() {
        viewModel.openSpeakingPractice()

        // 1. Starting recording must stop TTS first
        val stopsBeforeRec = spyTts.stopCount
        viewModel.startSpeakingRecording()
        ShadowLooper.idleMainLooper()
        assertTrue(spyTts.stopCount > stopsBeforeRec)
        assertEquals(SpeakingPracticePhase.LISTENING, viewModel.speakingState.value.phase)

        // 2. Playing example sentence TTS while recording must cancel SpeechRecognizer first
        val cancelsBeforeTts = fakeSpeech.cancelCallCount
        viewModel.speakSentence("We need to negotiate a better contract.")
        assertTrue(fakeSpeech.cancelCallCount > cancelsBeforeTts)
        assertEquals(SpeakingPracticePhase.IDLE, viewModel.speakingState.value.phase)
        assertEquals("We need to negotiate a better contract.", spyTts.spokenHistory.last())

        // 3. Playing word TTS while recording must also cancel SpeechRecognizer first
        viewModel.startSpeakingRecording()
        ShadowLooper.idleMainLooper()
        val cancelsBeforeWordTts = fakeSpeech.cancelCallCount
        viewModel.speakCurrentWord()
        assertTrue(fakeSpeech.cancelCallCount > cancelsBeforeWordTts)
        assertEquals(SpeakingPracticePhase.IDLE, viewModel.speakingState.value.phase)
        assertEquals("negotiate", spyTts.spokenHistory.last())
    }

    @Test
    fun unavailableSpeechRecognizerShowsErrorAndNeverFakesSuccess() {
        fakeSpeech.available = false
        viewModel.openSpeakingPractice()
        viewModel.startSpeakingRecording()

        val state = viewModel.speakingState.value
        assertEquals(SpeakingPracticePhase.ERROR, state.phase)
        assertFalse(state.isSpeechRecognizerAvailable)
        assertEquals(0, fakeSpeech.startCallCount)
        assertNull(state.comparisonResult)
        assertTrue(!state.errorMessage.isNullOrBlank())
    }

    @Test
    fun movingToNextWordCancelsRecordingAndUpdatesTargetSentence() {
        viewModel.openSpeakingPractice()
        viewModel.startSpeakingRecording()
        ShadowLooper.idleMainLooper()

        val cancelsBeforeNext = fakeSpeech.cancelCallCount
        viewModel.onNextCard()
        ShadowLooper.idleMainLooper()

        assertTrue(fakeSpeech.cancelCallCount > cancelsBeforeNext)
        assertEquals(1, viewModel.uiState.value.currentIndex)
        assertEquals("Please check the meeting schedule today.", viewModel.speakingState.value.targetSentence)
        assertEquals(SpeakingPracticePhase.IDLE, viewModel.speakingState.value.phase)
        assertNull(viewModel.speakingState.value.comparisonResult)
    }

    @Test
    fun delayedFinalResultAfterStopSpeakingIsStillEvaluated() {
        viewModel.openSpeakingPractice()
        viewModel.startSpeakingRecording()
        ShadowLooper.idleMainLooper()

        fakeSpeech.stopSnapshotOverride = ""
        viewModel.stopSpeakingRecording()
        assertEquals(SpeakingPracticePhase.IDLE, viewModel.speakingState.value.phase)

        // Late onResults() arrives within grace window
        fakeSpeech.emitFinal("We need to negotiate a better contract")
        ShadowLooper.idleMainLooper()

        assertEquals(SpeakingPracticePhase.EVALUATED, viewModel.speakingState.value.phase)
        assertEquals(100, viewModel.speakingState.value.comparisonResult?.similarityPercentage)
    }

    @Test
    fun openSpeakingAndFlipBackStopSharedTts() {
        val stopsBeforeOpen = spyTts.stopCount
        viewModel.openSpeakingPractice()
        assertTrue("Opening speaking practice must stop card TTS", spyTts.stopCount > stopsBeforeOpen)

        val stopsBeforeClose = spyTts.stopCount
        viewModel.closeSpeakingPractice()
        assertTrue("Closing speaking practice must stop TTS", spyTts.stopCount > stopsBeforeClose)

        // Flip to back, then flip back to front -> stops TTS
        viewModel.onCardClicked()
        val stopsBeforeFlipBack = spyTts.stopCount
        viewModel.onCardClicked()
        assertTrue("Flipping card back to front must stop TTS", spyTts.stopCount > stopsBeforeFlipBack)
    }
}
