package com.andy.englishcoach.util

import android.content.Context
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.audio.DefaultToeicAudioPlayer
import com.andy.englishcoach.billing.FakeBillingRepository
import com.andy.englishcoach.data.database.EnglishCoachDatabase
import com.andy.englishcoach.data.database.entity.VocabularyEntity
import com.andy.englishcoach.data.preference.InMemoryDailyLearningPreferences
import com.andy.englishcoach.data.preference.InMemorySettingsPreferences
import com.andy.englishcoach.data.repository.DailyLearningRepository
import com.andy.englishcoach.data.repository.QuizRepository
import com.andy.englishcoach.data.repository.ReviewRepository
import com.andy.englishcoach.onboarding.data.InMemoryOnboardingPreferences
import com.andy.englishcoach.ui.learning.DailyLearningViewModel
import com.andy.englishcoach.ui.onboarding.OnboardingViewModel
import com.andy.englishcoach.ui.quiz.QuizViewModel
import com.andy.englishcoach.ui.review.ReviewViewModel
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
import java.time.Clock
import java.time.Instant
import java.time.ZoneId
import java.util.Locale

@RunWith(RobolectricTestRunner::class)
class TtsAuthorizationLifecycleTest {

    private lateinit var context: Context
    private lateinit var db: EnglishCoachDatabase
    private lateinit var preferences: InMemoryDailyLearningPreferences
    private lateinit var settingsPreferences: InMemorySettingsPreferences
    private lateinit var learningRepo: DailyLearningRepository
    private lateinit var quizRepo: QuizRepository
    private lateinit var reviewRepo: ReviewRepository
    private lateinit var fakeBilling: FakeBillingRepository
    private lateinit var trackingTts: TrackingTtsManager

    private val fixedZone = ZoneId.of("UTC")
    private val fixedClock = Clock.fixed(Instant.parse("2026-10-19T09:00:00Z"), fixedZone)

    class TrackingTtsManager(context: Context) : TtsManager(context) {
        val spokenManually = mutableListOf<String>()

        override val isReady: Boolean = true

        override fun speakManually(text: String, locale: Locale) {
            val trimmed = text.trim()
            if (trimmed.isNotBlank()) {
                spokenManually.add(trimmed)
            }
            super.speakManually(text, locale)
        }
    }

    private fun insertWord(id: Long, word: String, translation: String) {
        db.vocabularyDao().insertAll(
            listOf(
                VocabularyEntity(
                    id = id,
                    word = word,
                    phonetic = "/$word/",
                    translation = translation,
                    example = "This is a $word.",
                    exampleTranslation = "這是 $translation。",
                    level = "toeic_basic",
                    difficulty = 1,
                    topic = "General",
                    subtopic = "Daily",
                    examTags = "TOEIC",
                    partOfSpeech = "n."
                )
            )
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
        quizRepo = QuizRepository(db, preferences, learningRepo, fixedClock)
        reviewRepo = ReviewRepository(db, preferences, fixedClock)
        fakeBilling = FakeBillingRepository()
        trackingTts = TrackingTtsManager(context)

        insertWord(1L, "care", "照顧")
        insertWord(2L, "apple", "蘋果")
        insertWord(3L, "book", "書籍")
    }

    @After
    fun tearDown() {
        db.close()
    }

    @Test
    fun testQuizViewModel_initDoesNotStartQuizOrAutoSpeak() = runBlocking {
        // App launch / Home creation: QuizViewModel is instantiated
        val quizVm = QuizViewModel(
            repository = quizRepo,
            ttsManager = trackingTts,
            settingsPreferences = settingsPreferences,
            entitlementProvider = fakeBilling,
            preferences = preferences,
            ioDispatcher = Dispatchers.Main
        )

        // Verifications:
        // 1. Questions must be empty because init no longer unconditionally starts quiz
        assertTrue(quizVm.uiState.value.questions.isEmpty())
        // 2. No speech triggered on init
        assertNull(trackingTts.lastSpokenText)
    }

    @Test
    fun testQuiz_authorizationLifecycle_blocksWhenUnauthorized_allowsWhenAuthorized() = runBlocking {
        val quizVm = QuizViewModel(
            repository = quizRepo,
            ttsManager = trackingTts,
            settingsPreferences = settingsPreferences,
            entitlementProvider = fakeBilling,
            preferences = preferences,
            ioDispatcher = Dispatchers.Main
        )

        // Attempting startQuiz WITHOUT authorizeQuiz() -> speakAutoQuiz blocked by TtsManager
        quizVm.startQuiz()
        assertNull(trackingTts.lastSpokenText)

        // User enters Quiz Screen -> authorizeQuiz() called
        quizVm.authorizeQuiz()
        val allowed = trackingTts.speakAutoQuiz("apple")
        assertNotNull(allowed)
        assertEquals("apple", trackingTts.lastSpokenText)

        // User leaves Quiz Screen -> revokeQuiz() called
        quizVm.revokeQuiz()
        val blocked = trackingTts.speakAutoQuiz("book")
        assertNull(blocked)
        // lastSpokenText remains "apple" because "book" was blocked
        assertEquals("apple", trackingTts.lastSpokenText)
    }

    @Test
    fun testReview_authorizationLifecycle_blocksWhenUnauthorized_allowsWhenAuthorized() = runBlocking {
        val reviewVm = ReviewViewModel(
            reviewRepository = reviewRepo,
            ttsManager = trackingTts,
            entitlementProvider = fakeBilling
        )

        // Without authorizeReview() -> blocked
        val blocked = trackingTts.speakAutoReview("care")
        assertNull(blocked)
        assertNull(trackingTts.lastSpokenText)

        // User enters Review Screen -> authorizeReview() called
        reviewVm.authorizeReview()
        val allowed = trackingTts.speakAutoReview("care")
        assertNotNull(allowed)
        assertEquals("care", trackingTts.lastSpokenText)

        // User leaves Review Screen -> revokeReview() called
        reviewVm.revokeReview()
        val revokedBlocked = trackingTts.speakAutoReview("apple")
        assertNull(revokedBlocked)
        assertEquals("care", trackingTts.lastSpokenText)
    }

    @Test
    fun testToeic_authorizationLifecycle_blocksWhenUnauthorized_allowsWhenAuthorized() {
        val player = DefaultToeicAudioPlayer(context, trackingTts)

        // Without authorizeToeic() -> blocked
        val blocked = trackingTts.speakAutoToeic("Good morning")
        assertNull(blocked)
        assertNull(trackingTts.lastSpokenText)

        // Entering listening practice -> authorizeToeic()
        player.authorizeToeic()
        val allowed = trackingTts.speakAutoToeic("Good morning")
        assertNotNull(allowed)
        assertEquals("Good morning", trackingTts.lastSpokenText)

        // Exiting listening practice -> revokeToeic()
        player.revokeToeic()
        val revokedBlocked = trackingTts.speakAutoToeic("Next question")
        assertNull(revokedBlocked)
        assertEquals("Good morning", trackingTts.lastSpokenText)
    }

    @Test
    fun testDailyLearning_authorizationLifecycle_and_onScreenDisposed() = runBlocking {
        val vm = DailyLearningViewModel(
            repository = learningRepo,
            ttsManager = trackingTts,
            settingsPreferences = settingsPreferences,
            entitlementProvider = fakeBilling,
            preferences = preferences,
            speechService = null
        )

        // At app start, DailyLearning is NOT authorized
        val blocked = trackingTts.speakAutoDaily("care")
        assertNull(blocked)
        assertNull(trackingTts.lastSpokenText)

        // User taps "開始今日練習" -> authorizeDailyLearning()
        trackingTts.authorizeDailyLearning()
        vm.loadTodayWords()
        vm.onScreenEntered()

        // Daily learning auto-speak is now authorized
        val allowed = trackingTts.speakAutoDaily("care")
        assertNotNull(allowed)
        assertEquals("care", trackingTts.lastSpokenText)

        // Leaving screen or backgrounding triggers onScreenDisposed()
        vm.onScreenDisposed()

        // Authorization revoked: subsequent speakAutoDaily is blocked
        val postDisposeBlocked = trackingTts.speakAutoDaily("apple")
        assertNull(postDisposeBlocked)
        assertEquals("care", trackingTts.lastSpokenText)
    }

    @Test
    fun testFeatureAuthorizations_areCompletelyIndependent() {
        // Authorizing Quiz must NOT authorize DailyLearning, Review, or TOEIC
        trackingTts.authorizeQuiz()
        assertNull(trackingTts.speakAutoDaily("daily"))
        assertNull(trackingTts.speakAutoReview("review"))
        assertNull(trackingTts.speakAutoToeic("toeic"))
        assertNotNull(trackingTts.speakAutoQuiz("quiz"))

        // Authorizing Review must NOT authorize DailyLearning, Quiz, or TOEIC
        trackingTts.revokeQuiz()
        trackingTts.authorizeReview()
        assertNull(trackingTts.speakAutoDaily("daily"))
        assertNull(trackingTts.speakAutoQuiz("quiz"))
        assertNull(trackingTts.speakAutoToeic("toeic"))
        assertNotNull(trackingTts.speakAutoReview("review"))

        // Authorizing TOEIC must NOT authorize DailyLearning, Quiz, or Review
        trackingTts.revokeReview()
        trackingTts.authorizeToeic()
        assertNull(trackingTts.speakAutoDaily("daily"))
        assertNull(trackingTts.speakAutoQuiz("quiz"))
        assertNull(trackingTts.speakAutoReview("review"))
        assertNotNull(trackingTts.speakAutoToeic("toeic"))
    }

    @Test
    fun testOnboardingManualSpeak_worksWithoutAnyAuthorization() {
        val onboardingPrefs = InMemoryOnboardingPreferences()
        val onboardingVm = OnboardingViewModel(
            onboardingPreferences = onboardingPrefs,
            learningRepository = learningRepo,
            ttsManager = trackingTts
        )

        // Onboarding only uses manual speak for assessment word click
        onboardingVm.speakWord("welcome")
        assertEquals(listOf("welcome"), trackingTts.spokenManually)
        assertEquals("welcome", trackingTts.lastSpokenText)

        // Auto-speaks remain completely unauthorized and blocked
        assertNull(trackingTts.speakAutoDaily("care"))
        assertNull(trackingTts.speakAutoQuiz("care"))
        assertNull(trackingTts.speakAutoReview("care"))
        assertNull(trackingTts.speakAutoToeic("care"))
    }
}
