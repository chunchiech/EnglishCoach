package com.andy.englishcoach.ui.learning

import android.content.Context
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.billing.FakeBillingRepository
import com.andy.englishcoach.data.database.EnglishCoachDatabase
import com.andy.englishcoach.data.database.entity.VocabularyEntity
import com.andy.englishcoach.data.database.entity.WordProgressEntity
import com.andy.englishcoach.data.preference.InMemoryDailyLearningPreferences
import com.andy.englishcoach.data.preference.InMemorySettingsPreferences
import com.andy.englishcoach.data.repository.DailyLearningRepository
import com.andy.englishcoach.translation.engine.TranslationService
import com.andy.englishcoach.translation.model.TranslationAvailabilityResult
import com.andy.englishcoach.translation.model.TranslationDirection
import com.andy.englishcoach.translation.model.TranslationResult
import com.andy.englishcoach.util.TtsManager
import kotlinx.coroutines.Dispatchers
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

private class RecordingTtsManager(context: Context) : TtsManager(context) {
    val spokenExamples = mutableListOf<Pair<String, Locale>>()
    var stopCount = 0

    override fun speakManuallyExample(text: String, locale: Locale) {
        spokenExamples.add(text to locale)
    }

    override fun stop() {
        stopCount++
        super.stop()
    }
}

private class FakeWordExampleTranslationService : TranslationService {
    override val isMock: Boolean = false
    var nextResult: Result<TranslationResult>? = null
    val recordedCalls = mutableListOf<Pair<String, TranslationDirection>>()

    override suspend fun checkAvailability(direction: TranslationDirection): TranslationAvailabilityResult =
        TranslationAvailabilityResult.Installed

    override suspend fun downloadModelIfNeeded(
        direction: TranslationDirection,
        onProgress: ((Float) -> Unit)?
    ): Result<Unit> = Result.success(Unit)

    override suspend fun translate(
        text: String,
        direction: TranslationDirection,
        requestId: String
    ): Result<TranslationResult> {
        recordedCalls.add(text to direction)
        return nextResult ?: Result.success(
            TranslationResult(
                text = if (direction == TranslationDirection.ENGLISH_TO_CHINESE) {
                    "我們需要協商一份更好的合約。"
                } else {
                    "We need to negotiate a better contract."
                },
                isMock = false,
                sourceLanguage = direction.sourceLanguageTag,
                targetLanguage = direction.targetLanguageTag,
                requestId = requestId
            )
        )
    }
}

@RunWith(RobolectricTestRunner::class)
class WordExampleContextViewModelTest {

    private lateinit var database: EnglishCoachDatabase
    private lateinit var repository: DailyLearningRepository
    private lateinit var ttsManager: RecordingTtsManager
    private lateinit var translationService: FakeWordExampleTranslationService
    private lateinit var viewModel: DailyLearningViewModel

    @Before
    fun setup() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        database = Room.inMemoryDatabaseBuilder(context, EnglishCoachDatabase::class.java)
            .allowMainThreadQueries()
            .build()

        database.vocabularyDao().insertAll(
            listOf(
                VocabularyEntity(
                    id = 1,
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
                    id = 2,
                    word = "allocate",
                    phonetic = "/ˈæl.ə.keɪt/",
                    translation = "分配；撥出",
                    example = "The manager will allocate funds for the new project.",
                    exampleTranslation = "經理將為新專案撥出資金。",
                    level = "toeic_basic",
                    difficulty = 2,
                    topic = "Finance",
                    subtopic = "Budget",
                    examTags = "TOEIC",
                    partOfSpeech = "v."
                )
            )
        )

        database.wordProgressDao().insertOrUpdate(
            WordProgressEntity(
                word = "negotiate",
                learned = true,
                learnedDate = "2026-12-01",
                nextReviewDate = "2026-12-08",
                intervalDays = 6,
                repetitionCount = 3,
                correctCount = 3,
                wrongCount = 0,
                easinessFactor = 2.6
            )
        )

        val clock = Clock.fixed(Instant.parse("2026-12-08T08:00:00Z"), ZoneId.of("UTC"))
        val prefs = InMemoryDailyLearningPreferences().apply { setUserLevel("toeic_basic") }
        repository = DailyLearningRepository(database, prefs, clock)
        ttsManager = RecordingTtsManager(context)
        translationService = FakeWordExampleTranslationService()

        viewModel = DailyLearningViewModel(
            repository = repository,
            ttsManager = ttsManager,
            settingsPreferences = InMemorySettingsPreferences(),
            entitlementProvider = FakeBillingRepository(),
            preferences = prefs,
            ioDispatcher = Dispatchers.Unconfined,
            translationService = translationService
        )

        runBlocking {
            viewModel.loadTodayWords()
        }
        ShadowLooper.idleMainLooper()
    }

    @After
    fun teardown() {
        database.close()
    }

    @Test
    fun openWordExampleSheet_loadsRealWordAndSm2ProgressWithoutMutatingDatabase() {
        viewModel.openWordExampleSheet()
        ShadowLooper.idleMainLooper()

        val currentWord = viewModel.uiState.value.currentWord
        assertNotNull(currentWord)
        assertEquals("negotiate", currentWord?.word)
        assertTrue(viewModel.wordExampleState.value.isOpen)
        assertEquals(2.6, viewModel.wordExampleState.value.sm2EasinessFactor, 0.001)
        assertEquals(6, viewModel.wordExampleState.value.sm2IntervalDays)
        assertEquals(3, viewModel.wordExampleState.value.sm2RepetitionCount)
        assertEquals("2026-12-08", viewModel.wordExampleState.value.sm2NextReviewDate)
        assertNull(database.wordProgressDao().getProgress("allocate"))
    }

    @Test
    fun toggleDirection_updatesDirectionAndUsesCorrectTtsLocale() {
        viewModel.openWordExampleSheet()
        viewModel.toggleSpeakWordExampleSentence()
        assertEquals(1, ttsManager.spokenExamples.size)
        assertEquals("We need to negotiate a better contract.", ttsManager.spokenExamples[0].first)
        assertEquals(Locale.US, ttsManager.spokenExamples[0].second)

        viewModel.toggleWordExampleDirection()
        assertEquals(TranslationDirection.CHINESE_TO_ENGLISH, viewModel.wordExampleState.value.direction)

        viewModel.toggleSpeakWordExampleSentence()
        assertEquals(2, ttsManager.spokenExamples.size)
        assertEquals("我們需要協商一份更好的合約。", ttsManager.spokenExamples[1].first)
        assertEquals(Locale.TAIWAN, ttsManager.spokenExamples[1].second)
    }

    @Test
    fun translateExampleSentence_callsTranslationServiceAndHandlesFailure() {
        viewModel.openWordExampleSheet()
        viewModel.translateExampleSentence()
        ShadowLooper.idleMainLooper()

        assertEquals(1, translationService.recordedCalls.size)
        assertEquals("We need to negotiate a better contract.", translationService.recordedCalls[0].first)
        assertEquals(TranslationDirection.ENGLISH_TO_CHINESE, translationService.recordedCalls[0].second)
        assertEquals("我們需要協商一份更好的合約。", viewModel.wordExampleState.value.translatedResult)
        assertNull(viewModel.wordExampleState.value.translationError)

        translationService.nextResult = Result.failure(IllegalStateException("網路連線失敗"))
        viewModel.toggleWordExampleDirection()
        assertEquals("", viewModel.wordExampleState.value.translatedResult)

        viewModel.translateExampleSentence()
        ShadowLooper.idleMainLooper()
        assertEquals("網路連線失敗", viewModel.wordExampleState.value.translationError)
    }

    @Test
    fun openSpeakingFromWordExample_passesWordDirectionAndTargetSentence() {
        viewModel.openWordExampleSheet()
        viewModel.toggleWordExampleDirection()
        viewModel.openSpeakingFromWordExample()

        val speaking = viewModel.speakingState.value
        assertTrue(speaking.isPracticeOpen)
        assertEquals(TranslationDirection.CHINESE_TO_ENGLISH, speaking.direction)
        assertEquals("我們需要協商一份更好的合約。", speaking.targetSentence)

        viewModel.closeSpeakingPractice()
        assertFalse(viewModel.speakingState.value.isPracticeOpen)
        assertTrue(viewModel.wordExampleState.value.isOpen)

        viewModel.closeWordExampleSheet()
        assertFalse(viewModel.wordExampleState.value.isOpen)
    }
}
