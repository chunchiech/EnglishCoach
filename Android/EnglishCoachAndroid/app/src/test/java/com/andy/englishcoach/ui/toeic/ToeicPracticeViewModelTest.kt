package com.andy.englishcoach.ui.toeic

import android.content.Context
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.audio.ToeicAudioPlaybackState
import com.andy.englishcoach.audio.ToeicAudioPlayer
import com.andy.englishcoach.audio.ToeicPlaybackStatus
import com.andy.englishcoach.billing.FakeBillingRepository
import com.andy.englishcoach.billing.PremiumEntitlement
import com.andy.englishcoach.billing.PremiumProduct
import com.andy.englishcoach.data.database.EnglishCoachDatabase
import com.andy.englishcoach.data.database.ToeicQuestionBankImporter
import com.andy.englishcoach.data.database.entity.ToeicAudioMaterialEntity
import com.andy.englishcoach.data.database.entity.ToeicQuestionEntity
import com.andy.englishcoach.data.model.toeic.ToeicPart
import com.andy.englishcoach.data.repository.ToeicListeningRepository
import com.andy.englishcoach.toeic.usage.ToeicUsageManager
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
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

/**
 * Fake implementation of ToeicAudioPlayer for test verification.
 */
class FakeToeicAudioPlayer : ToeicAudioPlayer {
    private val _playbackState = MutableStateFlow(ToeicAudioPlaybackState())
    override val playbackState: StateFlow<ToeicAudioPlaybackState> = _playbackState.asStateFlow()

    var playQuestionCallCount = 0
    var playMaterialCallCount = 0
    var stopCallCount = 0
    var released = false

    override fun playQuestion(question: ToeicQuestionEntity, onCompletion: (() -> Unit)?) {
        playQuestionCallCount++
        _playbackState.value = _playbackState.value.copy(
            status = ToeicPlaybackStatus.PLAYING,
            currentPlayingId = question.id
        )
    }

    override fun playMaterial(material: ToeicAudioMaterialEntity, onCompletion: (() -> Unit)?) {
        playMaterialCallCount++
        _playbackState.value = _playbackState.value.copy(
            status = ToeicPlaybackStatus.PLAYING,
            currentPlayingId = material.id
        )
    }

    override fun playScript(script: String, id: String?, onCompletion: (() -> Unit)?) {
        _playbackState.value = _playbackState.value.copy(
            status = ToeicPlaybackStatus.PLAYING,
            currentPlayingId = id
        )
    }

    override fun pause() {
        _playbackState.value = _playbackState.value.copy(status = ToeicPlaybackStatus.PAUSED)
    }

    override fun resume() {
        _playbackState.value = _playbackState.value.copy(status = ToeicPlaybackStatus.PLAYING)
    }

    override fun stop() {
        stopCallCount++
        _playbackState.value = _playbackState.value.copy(
            status = ToeicPlaybackStatus.IDLE,
            currentPlayingId = null
        )
    }

    override fun setPlaybackSpeed(speed: Float) {
        _playbackState.value = _playbackState.value.copy(speed = speed)
    }

    override fun release() {
        released = true
        stop()
    }
}

@RunWith(RobolectricTestRunner::class)
class ToeicPracticeViewModelTest {

    private lateinit var context: Context
    private lateinit var db: EnglishCoachDatabase
    private lateinit var repository: ToeicListeningRepository
    private lateinit var usageManager: ToeicUsageManager
    private lateinit var fakeBillingRepo: FakeBillingRepository
    private lateinit var fakeAudioPlayer: FakeToeicAudioPlayer

    private val taipeiZone = ZoneId.of("Asia/Taipei")
    private var currentInstant: Instant = Instant.parse("2026-10-24T14:00:00Z")
    private val testClock: Clock
        get() = object : Clock() {
            override fun getZone(): ZoneId = taipeiZone
            override fun withZone(zone: ZoneId?): Clock = this
            override fun instant(): Instant = currentInstant
        }

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        db = Room.inMemoryDatabaseBuilder(context, EnglishCoachDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        fakeBillingRepo = FakeBillingRepository()
        fakeAudioPlayer = FakeToeicAudioPlayer()

        // Populate question bank from JSON file
        val possiblePaths = listOf(
            File("src/main/assets/toeic_listening_102.json"),
            File("app/src/main/assets/toeic_listening_102.json"),
            File("../app/src/main/assets/toeic_listening_102.json")
        )
        val jsonFile = possiblePaths.firstOrNull { it.exists() }
        if (jsonFile != null) {
            FileInputStream(jsonFile).use { stream ->
                ToeicQuestionBankImporter.populateFromStream(db, stream)
            }
        }

        repository = ToeicListeningRepository(context, db, Dispatchers.Unconfined)

        val prefs = context.getSharedPreferences("test_practice_toeic_prefs", Context.MODE_PRIVATE)
        prefs.edit().clear().commit()

        usageManager = ToeicUsageManager(
            preferences = prefs,
            database = db,
            entitlementProvider = fakeBillingRepo,
            clock = testClock
        )
    }

    @After
    fun tearDown() {
        db.close()
    }

    @Test
    fun testPart1Loads25QuestionsWithPhotosAnd4Options() {
        val viewModel = ToeicPracticeViewModel(
            repository = repository,
            usageManager = usageManager,
            entitlementProvider = fakeBillingRepo,
            audioPlayer = fakeAudioPlayer
        )

        viewModel.loadPart(ToeicPart.PART1)
        ShadowLooper.idleMainLooper()

        val state = viewModel.uiState.value
        assertEquals(ToeicPart.PART1, state.part)
        assertEquals(25, state.items.size)

        val current = state.currentQuestion
        assertNotNull(current)
        assertEquals(4, current!!.options.size)
        assertTrue(current.imageName?.startsWith("part1_") == true)
        assertNotNull(current.keyClue)
        assertTrue(current.keyClue.isNotBlank())
    }

    @Test
    fun testPart2Loads25QuestionsWith3Options() {
        val viewModel = ToeicPracticeViewModel(
            repository = repository,
            usageManager = usageManager,
            entitlementProvider = fakeBillingRepo,
            audioPlayer = fakeAudioPlayer
        )

        viewModel.loadPart(ToeicPart.PART2)
        ShadowLooper.idleMainLooper()

        val state = viewModel.uiState.value
        assertEquals(ToeicPart.PART2, state.part)
        assertEquals(25, state.items.size)

        val current = state.currentQuestion
        assertNotNull(current)
        assertEquals(3, current!!.options.size) // Part 2 must have exactly 3 options
        assertTrue(current.imageName.isNullOrBlank())
    }

    @Test
    fun testPart3AndPart4LoadSharedMaterialsAndGroupQuestions() {
        val viewModel = ToeicPracticeViewModel(
            repository = repository,
            usageManager = usageManager,
            entitlementProvider = fakeBillingRepo,
            audioPlayer = fakeAudioPlayer
        )

        viewModel.loadPart(ToeicPart.PART3)
        ShadowLooper.idleMainLooper()

        val state = viewModel.uiState.value
        assertEquals(ToeicPart.PART3, state.part)
        assertEquals(26, state.items.size)

        val currentItem = state.currentItem
        assertNotNull(currentItem)
        assertNotNull(currentItem!!.material)
        assertTrue(currentItem.material!!.title.isNotBlank())
        assertTrue(currentItem.material!!.audioScript.isNotBlank())
        assertEquals(2, currentItem.totalInGroup)
        assertEquals(1, currentItem.questionIndexInGroup)
    }

    @Test
    fun testAnswerSubmissionValidatesCorrectnessAndExposesExplanation() {
        val viewModel = ToeicPracticeViewModel(
            repository = repository,
            usageManager = usageManager,
            entitlementProvider = fakeBillingRepo,
            audioPlayer = fakeAudioPlayer
        )

        viewModel.loadPart(ToeicPart.PART1)
        ShadowLooper.idleMainLooper()

        val question = viewModel.uiState.value.currentQuestion!!
        val correctAnswer = question.correctAnswer

        // Select correct option
        viewModel.selectOption(correctAnswer)
        assertEquals(correctAnswer, viewModel.uiState.value.selectedOption)

        // Submit answer
        viewModel.submitAnswer()
        ShadowLooper.idleMainLooper()

        val submittedState = viewModel.uiState.value
        assertTrue(submittedState.isAnswerSubmitted)
        assertEquals(true, submittedState.isCorrect)
        assertEquals(1, submittedState.scoreCorrectCount)
        assertEquals(1, submittedState.scoreTotalAnswered)
        assertTrue(submittedState.isCurrentQuestionUnlocked)

        // Verify key clue and explanations are populated
        assertFalse(question.keyClue.isEmpty())
        assertFalse(question.promptTranslation.isEmpty())
        assertEquals(4, question.optionsTranslation.size)
        assertEquals(4, question.optionExplanations.size)
    }

    @Test
    fun testQuotaDeductionAndLockedQuestionInterception() {
        val viewModel = ToeicPracticeViewModel(
            repository = repository,
            usageManager = usageManager,
            entitlementProvider = fakeBillingRepo,
            audioPlayer = fakeAudioPlayer
        )

        viewModel.loadPart(ToeicPart.PART1)
        ShadowLooper.idleMainLooper()

        // 1. Initial free daily quota is 1
        assertEquals(1, viewModel.uiState.value.remainingQuota)

        // 2. Submit Q1 -> consumes daily quota
        val q1 = viewModel.uiState.value.currentQuestion!!
        viewModel.selectOption(q1.correctAnswer)
        viewModel.submitAnswer()
        ShadowLooper.idleMainLooper()

        assertEquals(0, viewModel.uiState.value.remainingQuota)
        assertTrue(usageManager.isQuestionUnlocked(q1.id, ToeicPart.PART1))

        // 3. Move to Q2 -> should prompt quota dialog since quota is 0 and Q2 is locked
        viewModel.nextQuestion()
        ShadowLooper.idleMainLooper()

        val q2State = viewModel.uiState.value
        assertEquals(1, q2State.currentIndex)
        assertFalse(q2State.isCurrentQuestionUnlocked)
        assertTrue(q2State.showQuotaExhaustedDialog)

        // Submitting without unlocking should be blocked
        viewModel.selectOption(0)
        viewModel.submitAnswer()
        ShadowLooper.idleMainLooper()

        assertFalse(viewModel.uiState.value.isAnswerSubmitted)
    }

    @Test
    fun testPart3GroupNavigationDoesNotReDeductQuota() {
        val viewModel = ToeicPracticeViewModel(
            repository = repository,
            usageManager = usageManager,
            entitlementProvider = fakeBillingRepo,
            audioPlayer = fakeAudioPlayer
        )

        viewModel.loadPart(ToeicPart.PART3)
        ShadowLooper.idleMainLooper()

        // Daily quota is 1
        assertEquals(1, viewModel.uiState.value.remainingQuota)

        // Practice sub-question 1 of Group 1
        val item1 = viewModel.uiState.value.currentItem!!
        val materialId = item1.material!!.id
        viewModel.selectOption(item1.question.correctAnswer)
        viewModel.submitAnswer()
        ShadowLooper.idleMainLooper()

        // Quota is now 0, but all questions in group 1 are unlocked together
        assertEquals(0, viewModel.uiState.value.remainingQuota)
        assertTrue(usageManager.isQuestionUnlocked(item1.question.id, ToeicPart.PART3))

        // Move to sub-question 2 of Group 1
        viewModel.nextQuestion()
        ShadowLooper.idleMainLooper()

        val item2 = viewModel.uiState.value.currentItem!!
        assertEquals(materialId, item2.material?.id)
        assertTrue(usageManager.isQuestionUnlocked(item2.question.id, ToeicPart.PART3))
        assertFalse(viewModel.uiState.value.showQuotaExhaustedDialog)
        assertTrue(viewModel.uiState.value.isCurrentQuestionUnlocked)

        // Can submit without quota dialog
        viewModel.selectOption(item2.question.correctAnswer)
        viewModel.submitAnswer()
        ShadowLooper.idleMainLooper()

        assertTrue(viewModel.uiState.value.isAnswerSubmitted)
        assertFalse(viewModel.uiState.value.showQuotaExhaustedDialog)
    }

    @Test
    fun testAudioControlsAndSpeedSelection() {
        val viewModel = ToeicPracticeViewModel(
            repository = repository,
            usageManager = usageManager,
            entitlementProvider = fakeBillingRepo,
            audioPlayer = fakeAudioPlayer
        )

        viewModel.loadPart(ToeicPart.PART1)
        ShadowLooper.idleMainLooper()

        // Toggle play
        viewModel.toggleAudioPlayback()
        assertEquals(1, fakeAudioPlayer.playQuestionCallCount)
        assertEquals(ToeicPlaybackStatus.PLAYING, fakeAudioPlayer.playbackState.value.status)

        // Speed adjustment
        viewModel.setPlaybackSpeed(1.2f)
        assertEquals(1.2f, fakeAudioPlayer.playbackState.value.speed)

        viewModel.setPlaybackSpeed(0.8f)
        assertEquals(0.8f, fakeAudioPlayer.playbackState.value.speed)

        // Pause
        viewModel.toggleAudioPlayback()
        assertEquals(ToeicPlaybackStatus.PAUSED, fakeAudioPlayer.playbackState.value.status)

        // Next question stops audio
        viewModel.nextQuestion()
        assertTrue(fakeAudioPlayer.stopCallCount >= 1)
    }

    @Test
    fun testPracticeCompletionPersistsResultToDatabase() = runBlocking {
        val viewModel = ToeicPracticeViewModel(
            repository = repository,
            usageManager = usageManager,
            entitlementProvider = fakeBillingRepo,
            audioPlayer = fakeAudioPlayer
        )

        viewModel.loadPart(ToeicPart.PART2)
        ShadowLooper.idleMainLooper()

        val q = viewModel.uiState.value.currentQuestion!!
        viewModel.selectOption(q.correctAnswer)
        viewModel.submitAnswer()
        ShadowLooper.idleMainLooper()

        // Finish session
        viewModel.finishPracticeSession()
        ShadowLooper.idleMainLooper()

        assertTrue(viewModel.uiState.value.isCompleted)

        // Verify test result in database
        val results = repository.getTestResults(ToeicPart.PART2)
        assertEquals(1, results.size)
        assertEquals(1, results.first().totalCount)
        assertEquals(1, results.first().correctCount)
        assertEquals(100, results.first().scorePercentage)
    }

    @Test
    fun testLoadPartWithInitialIndexLoadsTargetQuestion() {
        val viewModel = ToeicPracticeViewModel(
            repository = repository,
            usageManager = usageManager,
            entitlementProvider = fakeBillingRepo,
            audioPlayer = fakeAudioPlayer
        )

        viewModel.loadPart(ToeicPart.PART1, 5)
        ShadowLooper.idleMainLooper()

        val state = viewModel.uiState.value
        assertEquals(5, state.currentIndex)
        assertEquals("p1_06", state.currentQuestion?.id)
    }

    @Test
    fun testPreviousQuestionPreservesSubmittedAnswerAndPreventsScoreInflation() = runBlocking {
        val proBilling = FakeBillingRepository(PremiumEntitlement.Premium(PremiumProduct.ANNUAL))
        val proUsageManager = ToeicUsageManager(
            preferences = context.getSharedPreferences("test_practice_pro_prefs", Context.MODE_PRIVATE).apply { edit().clear().commit() },
            database = db,
            entitlementProvider = proBilling,
            clock = testClock
        )
        val viewModel = ToeicPracticeViewModel(
            repository = repository,
            usageManager = proUsageManager,
            entitlementProvider = proBilling,
            audioPlayer = fakeAudioPlayer
        )

        viewModel.loadPart(ToeicPart.PART1)
        ShadowLooper.idleMainLooper()

        val q1 = viewModel.uiState.value.currentQuestion!!
        viewModel.selectOption(q1.correctAnswer)
        viewModel.submitAnswer()
        assertEquals(1, viewModel.uiState.value.scoreTotalAnswered)
        assertEquals(1, viewModel.uiState.value.scoreCorrectCount)

        // Move to Q2 then navigate back to Q1
        viewModel.nextQuestion()
        viewModel.previousQuestion()
        assertTrue("Previously submitted question must remain submitted", viewModel.uiState.value.isAnswerSubmitted)
        assertEquals(q1.correctAnswer, viewModel.uiState.value.selectedOption)

        // Attempting to re-submit Q1 must not inflate scoreTotalAnswered
        viewModel.submitAnswer()
        assertEquals(1, viewModel.uiState.value.scoreTotalAnswered)
        assertEquals(1, viewModel.uiState.value.scoreCorrectCount)

        // Finishing persists actual non-empty answersJson
        viewModel.finishPracticeSession()
        ShadowLooper.idleMainLooper()
        val saved = repository.getTestResults(ToeicPart.PART1).first()
        assertTrue("answersJson must contain submitted question id", saved.answersJson.contains(q1.id))
    }
}
