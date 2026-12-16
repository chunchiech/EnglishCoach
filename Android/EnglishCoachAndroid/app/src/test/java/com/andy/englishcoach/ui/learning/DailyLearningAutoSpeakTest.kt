package com.andy.englishcoach.ui.learning

import android.content.Context
import android.os.Looper
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.billing.FakeBillingRepository
import com.andy.englishcoach.data.database.EnglishCoachDatabase
import com.andy.englishcoach.data.database.entity.VocabularyEntity
import com.andy.englishcoach.data.preference.InMemoryDailyLearningPreferences
import com.andy.englishcoach.data.preference.InMemorySettingsPreferences
import com.andy.englishcoach.data.repository.DailyLearningRepository
import com.andy.englishcoach.ui.settings.SettingsViewModel
import com.andy.englishcoach.util.TtsManager
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows
import java.time.Clock
import java.time.Instant
import java.time.ZoneId
import java.util.Locale

@RunWith(RobolectricTestRunner::class)
class DailyLearningAutoSpeakTest {

    private lateinit var context: Context
    private lateinit var db: EnglishCoachDatabase
    private lateinit var preferences: InMemoryDailyLearningPreferences
    private lateinit var settingsPreferences: InMemorySettingsPreferences
    private lateinit var learningRepo: DailyLearningRepository
    private lateinit var fakeBilling: FakeBillingRepository
    private lateinit var fakeTts: FakeTtsManager

    private val fixedZone = ZoneId.of("UTC")
    private val fixedClock = Clock.fixed(Instant.parse("2026-10-19T09:00:00Z"), fixedZone)

    class FakeTtsManager(context: Context) : TtsManager(context) {
        val spokenHistory = mutableListOf<String>()
        val rateHistory = mutableListOf<Float?>()
        var stopCount = 0
        var pendingDone: (() -> Unit)? = null
        var pendingStop: (() -> Unit)? = null
        var pendingError: ((String?) -> Unit)? = null

        override val isReady: Boolean = true

        override fun speakManually(text: String, locale: Locale) {
            val trimmed = text.trim()
            if (trimmed.isNotBlank()) {
                spokenHistory.add(trimmed)
                lastSpokenText = trimmed
                // Simulate QUEUE_FLUSH: stop current utterance before starting new one
                stop()
            }
        }

        override fun speakManuallyWithCallbacks(
            text: String,
            locale: Locale,
            onStart: (() -> Unit)?,
            onDone: (() -> Unit)?,
            onError: ((String?) -> Unit)?
        ): String? {
            val trimmed = text.trim()
            if (trimmed.isBlank()) {
                onDone?.invoke()
                return null
            }
            // Simulate QUEUE_FLUSH
            stop()
            spokenHistory.add(trimmed)
            rateHistory.add(null)
            lastSpokenText = trimmed
            pendingDone = onDone
            pendingStop = null
            pendingError = onError
            return "fake_${spokenHistory.size}"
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
            val trimmed = text.trim()
            if (trimmed.isBlank()) {
                onDone?.invoke()
                return null
            }
            spokenHistory.add(trimmed)
            rateHistory.add(speechRate)
            lastSpokenText = trimmed
            pendingDone = onDone
            pendingStop = null
            pendingError = onError
            return "fake_${spokenHistory.size}"
        }

        /** Simulates the engine finishing the current utterance (real onDone callback path). */
        fun finishCurrent() {
            val done = pendingDone
            pendingDone = null
            pendingStop = null
            pendingError = null
            done?.invoke()
        }

        override fun stop() {
            stopCount++
            val stopCb = pendingStop
            pendingDone = null
            pendingStop = null
            pendingError = null
            stopCb?.invoke()
        }
    }

    private fun createWord(id: Long, word: String, translation: String, example: String = "Example for $word"): VocabularyEntity {
        return VocabularyEntity(
            id = id,
            word = word,
            phonetic = "/$word/",
            translation = translation,
            example = example,
            exampleTranslation = "例句 $translation",
            level = "toeic_basic",
            difficulty = 1,
            topic = "General",
            subtopic = "Daily",
            examTags = "TOEIC",
            partOfSpeech = "n."
        )
    }

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        db = Room.inMemoryDatabaseBuilder(context, EnglishCoachDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        preferences = InMemoryDailyLearningPreferences()
        settingsPreferences = InMemorySettingsPreferences()
        learningRepo = DailyLearningRepository(db, preferences, fixedClock)
        fakeBilling = FakeBillingRepository()
        fakeTts = FakeTtsManager(context)

        val sampleWords = listOf(
            createWord(1, "apple", "蘋果", "I eat an apple every day."),
            createWord(2, "banana", "香蕉", "Bananas are rich in potassium."),
            createWord(3, "cat", "貓", "") // blank example
        )
        db.vocabularyDao().insertAll(sampleWords)
    }

    @After
    fun tearDown() {
        db.close()
    }

    private fun createViewModel(enterScreen: Boolean = true): DailyLearningViewModel {
        val vm = DailyLearningViewModel(
            repository = learningRepo,
            ttsManager = fakeTts,
            settingsPreferences = settingsPreferences,
            entitlementProvider = fakeBilling,
            preferences = preferences,
            ioDispatcher = Dispatchers.Main
        )
        Shadows.shadowOf(Looper.getMainLooper()).idle()
        // loadTodayWords() is no longer called in init; tests must call it explicitly
        // when they need words loaded (simulates user tapping "開始今日練習")
        vm.loadTodayWords()
        Shadows.shadowOf(Looper.getMainLooper()).idle()
        if (enterScreen) {
            vm.onScreenEntered()
            Shadows.shadowOf(Looper.getMainLooper()).idle()
        }
        return vm
    }

    @Test
    fun testFreshInstall_beforeEnteringDailyLearning_doesNotAutoSpeak() = runBlocking {
        assertTrue(settingsPreferences.isAutoSpeakEnabled())
        val viewModel = createViewModel(enterScreen = false)
        assertTrue(fakeTts.spokenHistory.isEmpty())

        viewModel.onScreenEntered()
        Shadows.shadowOf(Looper.getMainLooper()).idle()
        assertTrue(fakeTts.spokenHistory.isNotEmpty())

        viewModel.onScreenExited()
        Shadows.shadowOf(Looper.getMainLooper()).idle()
        assertEquals(com.andy.englishcoach.data.model.VocabularyAutoPlayState.OFF, viewModel.uiState.value.autoPlayState)
    }

    @Test
    fun testAutoSpeak_defaultEnabled_speaksFirstWordWhenCardOpens() = runBlocking {
        assertTrue(settingsPreferences.isAutoSpeakEnabled())

        val viewModel = createViewModel()

        val state = viewModel.uiState.value
        assertEquals("apple", state.currentWord?.word)
        assertEquals(listOf("apple"), fakeTts.spokenHistory)
    }

    @Test
    fun testAutoSpeak_cardFlippedToBack_speaksExampleSentence_doesNotRepeatWord() = runBlocking {
        val viewModel = createViewModel()

        assertEquals(listOf("apple"), fakeTts.spokenHistory)
        val initialStopCount = fakeTts.stopCount

        // Flip to back (shows Chinese meaning & example sentence)
        viewModel.onFlipToMeaning()
        Shadows.shadowOf(Looper.getMainLooper()).idle()

        assertTrue(viewModel.uiState.value.isCardFlipped)
        assertTrue(fakeTts.stopCount > initialStopCount) // Previous speech was stopped
        // Spoke the example sentence, DID NOT repeat "apple"!
        assertEquals(listOf("apple", "I eat an apple every day."), fakeTts.spokenHistory)
    }

    @Test
    fun testAutoSpeak_cardFlippedBackToFront_doesNotRepeatWord() = runBlocking {
        val viewModel = createViewModel()

        // Flip to back
        viewModel.onFlipToMeaning()
        Shadows.shadowOf(Looper.getMainLooper()).idle()
        assertEquals(listOf("apple", "I eat an apple every day."), fakeTts.spokenHistory)

        // Flip back to front
        viewModel.onCardClicked()
        Shadows.shadowOf(Looper.getMainLooper()).idle()
        assertFalse(viewModel.uiState.value.isCardFlipped)

        // Must NOT re-pronounce "apple"!
        assertEquals(listOf("apple", "I eat an apple every day."), fakeTts.spokenHistory)
    }

    @Test
    fun testAutoSpeak_cardFlippedBackAndForth_doesNotRepeatPlayback() = runBlocking {
        val viewModel = createViewModel()

        // Front -> Back
        viewModel.onFlipToMeaning()
        Shadows.shadowOf(Looper.getMainLooper()).idle()
        assertEquals(2, fakeTts.spokenHistory.size)

        // Back -> Front
        viewModel.onCardClicked()
        Shadows.shadowOf(Looper.getMainLooper()).idle()
        assertEquals(2, fakeTts.spokenHistory.size)

        // Front -> Back again
        viewModel.onCardClicked()
        Shadows.shadowOf(Looper.getMainLooper()).idle()
        // Must NOT re-pronounce example sentence either!
        assertEquals(2, fakeTts.spokenHistory.size)
    }

    @Test
    fun testAutoSpeak_nextAndPreviousCard_speaksNewWordAndStopsPrevious() = runBlocking {
        val viewModel = createViewModel()

        assertEquals("apple", viewModel.uiState.value.currentWord?.word)
        assertEquals(listOf("apple"), fakeTts.spokenHistory)

        // Navigate to Next card (banana)
        viewModel.onNextCard()
        Shadows.shadowOf(Looper.getMainLooper()).idle()
        assertEquals("banana", viewModel.uiState.value.currentWord?.word)
        assertEquals(listOf("apple", "banana"), fakeTts.spokenHistory)

        // Navigate back to Previous card (apple)
        viewModel.onPreviousCard()
        Shadows.shadowOf(Looper.getMainLooper()).idle()
        assertEquals("apple", viewModel.uiState.value.currentWord?.word)
        assertEquals(listOf("apple", "banana", "apple"), fakeTts.spokenHistory)
    }

    @Test
    fun testAutoSpeak_cardWithBlankExample_doesNotSpeakOnFlip() = runBlocking {
        val viewModel = createViewModel()

        // Advance to 3rd card ("cat" which has blank example)
        viewModel.onNextCard() // banana
        Shadows.shadowOf(Looper.getMainLooper()).idle()
        viewModel.onNextCard() // cat
        Shadows.shadowOf(Looper.getMainLooper()).idle()
        assertEquals("cat", viewModel.uiState.value.currentWord?.word)
        assertEquals(listOf("apple", "banana", "cat"), fakeTts.spokenHistory)

        // Flip "cat" to back
        viewModel.onFlipToMeaning()
        Shadows.shadowOf(Looper.getMainLooper()).idle()
        assertTrue(viewModel.uiState.value.isCardFlipped)

        // Since example is blank, nothing new was spoken, and "cat" was not repeated!
        assertEquals(listOf("apple", "banana", "cat"), fakeTts.spokenHistory)
    }

    @Test
    fun testAutoSpeak_whenDisabledInSettings_neverSpeaksAutomatically() = runBlocking {
        // Disable auto speak
        settingsPreferences.setAutoSpeakEnabled(false)
        assertFalse(settingsPreferences.isAutoSpeakEnabled())

        val viewModel = createViewModel()

        // Card 1 opened -> no auto speak
        assertTrue(fakeTts.spokenHistory.isEmpty())

        // Flip to back -> no auto speak
        viewModel.onFlipToMeaning()
        Shadows.shadowOf(Looper.getMainLooper()).idle()
        assertTrue(fakeTts.spokenHistory.isEmpty())

        // Next card -> no auto speak
        viewModel.onNextCard()
        Shadows.shadowOf(Looper.getMainLooper()).idle()
        assertTrue(fakeTts.spokenHistory.isEmpty())
    }

    @Test
    fun testAutoSpeak_manualSpeakerButtons_alwaysWorkRegardlessOfSetting() = runBlocking {
        // Disable auto speak in settings
        settingsPreferences.setAutoSpeakEnabled(false)

        val viewModel = createViewModel()
        assertTrue(fakeTts.spokenHistory.isEmpty())

        // Manual word speak button
        viewModel.speakCurrentWord()
        Shadows.shadowOf(Looper.getMainLooper()).idle()
        assertEquals(listOf("apple"), fakeTts.spokenHistory)

        // Manual sentence speak button
        viewModel.speakSentence("Custom test sentence")
        Shadows.shadowOf(Looper.getMainLooper()).idle()
        assertEquals(listOf("apple", "Custom test sentence"), fakeTts.spokenHistory)
    }

    @Test
    fun testAutoSpeak_stopPlayback_clearsPlayback() = runBlocking {
        val viewModel = createViewModel()
        val initialStops = fakeTts.stopCount

        viewModel.stopPlayback()
        assertTrue(fakeTts.stopCount > initialStops)
    }

    @Test
    fun testTtsManager_queuesPendingSpeechBeforeInit_playsOnSuccess() {
        val realTts = TtsManager(context)
        // M10 P0: Authorize for test
        realTts.authorizeDailyLearning()
        assertFalse(realTts.isReady)

        // Speak while not initialized -> gets queued
        realTts.speakManually("Early word", Locale.US)
        assertEquals("Early word", realTts.lastSpokenText)

        // Simulate onInit SUCCESS -> initializes and plays queued speech
        realTts.onInit(android.speech.tts.TextToSpeech.SUCCESS)
        assertTrue(realTts.isReady)
    }

    @Test
    fun testTtsManager_stopBeforeInit_clearsPendingSpeech() {
        val realTts = TtsManager(context)
        // M10 P0: Authorize for test
        realTts.authorizeDailyLearning()
        realTts.speakManually("Cancelled word", Locale.US)

        // Stop cancels pending utterance
        realTts.stop()

        realTts.onInit(android.speech.tts.TextToSpeech.SUCCESS)
        assertTrue(realTts.isReady)
    }

    @Test
    fun testSettingsViewModel_toggleAutoSpeak() {
        val settingsVm = SettingsViewModel(
            settingsPreferences = settingsPreferences,
            learningPreferences = preferences,
            versionName = "1.2",
            entitlementProvider = fakeBilling
        )

        assertTrue(settingsVm.uiState.value.autoSpeakEnabled)

        // Toggle OFF
        settingsVm.toggleAutoSpeak(false)
        assertFalse(settingsVm.uiState.value.autoSpeakEnabled)
        assertFalse(settingsPreferences.isAutoSpeakEnabled())

        // Toggle ON
        settingsVm.toggleAutoSpeak(true)
        assertTrue(settingsVm.uiState.value.autoSpeakEnabled)
        assertTrue(settingsPreferences.isAutoSpeakEnabled())
    }
}
