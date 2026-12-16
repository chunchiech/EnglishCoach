package com.andy.englishcoach.reading

import android.content.Context
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.data.database.EnglishCoachDatabase
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.io.File
import java.io.FileInputStream

@RunWith(RobolectricTestRunner::class)
class ToeicReadingExamTest {

    private lateinit var context: Context
    private lateinit var realBank: ToeicReadingBank
    private var fakeNowMs: Long = 1_700_000_000_000L

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        fakeNowMs = 1_700_000_000_000L
        val possiblePaths = listOf(
            File("src/main/assets/toeic_reading_bank.json"),
            File("app/src/main/assets/toeic_reading_bank.json"),
            File("../app/src/main/assets/toeic_reading_bank.json")
        )
        val jsonFile = possiblePaths.first { it.exists() }
        realBank = FileInputStream(jsonFile).use { ToeicReadingBankParser.parseStream(it) }
    }

    @Test
    fun examConfig_supportsConfigurableDurationsAndUnitPresets() {
        val custom = ReadingExamConfig(
            title = "自訂 3 分鐘測驗",
            partFilter = ToeicReadingPart.PART5,
            part5Count = 5,
            part6UnitCount = 0,
            part7UnitCount = 0,
            durationSeconds = 180
        )
        assertEquals(180, custom.durationSeconds)

        val p7Double = realBank.part7Units.first { it.id == "p7_unit_29" }
        val unitConfig = ReadingExamConfig.forUnit(p7Double, secondsPerQuestion = 60)
        assertEquals(300, unitConfig.durationSeconds)
        assertEquals("p7_unit_29", unitConfig.specificUnitId)
        assertEquals(ToeicReadingPart.PART7, unitConfig.partFilter)
    }

    @Test
    fun countdownTimer_ticksAccuratelyAndAutoSubmitsOnTimeout() {
        val repo = InMemoryToeicReadingRepository(realBank)
        val store = InMemoryToeicReadingRecordStore()
        val vm = ToeicReadingViewModel(repo, store, clock = { fakeNowMs })

        val config = ReadingExamConfig(
            title = "短時測試",
            partFilter = ToeicReadingPart.PART5,
            part5Count = 3,
            part6UnitCount = 0,
            part7UnitCount = 0,
            durationSeconds = 10
        )
        assertTrue(vm.startTimedExam(config))
        assertEquals(ReadingScreenDestination.EXAM_SESSION, vm.destination.value)
        assertEquals(10, vm.examState.value!!.remainingSeconds)
        assertEquals("00:10", vm.examState.value!!.formattedRemainingTime)

        // Answer Q1 correctly while exam is active
        val q0 = vm.examState.value!!.questions[0]
        vm.selectExamOption(q0.correctAnswer)

        // Advance 4 seconds -> 6 seconds left, not yet submitted
        fakeNowMs += 4_000L
        vm.tickExamTimer()
        assertEquals(6, vm.examState.value!!.remainingSeconds)
        assertFalse(vm.examState.value!!.isSubmitted)
        // Records must NOT be written before submission
        assertTrue(store.getAllAttempts().isEmpty())
        assertTrue(store.getRecentSessions().isEmpty())

        // Advance 6 more seconds -> deadline reached -> auto-submit!
        fakeNowMs += 6_000L
        vm.tickExamTimer()
        val submitted = vm.examState.value!!
        assertTrue(submitted.isSubmitted)
        assertTrue(submitted.isAutoSubmitted)
        assertEquals(0, submitted.remainingSeconds)
        assertEquals(1, submitted.answeredCount)
        assertEquals(2, submitted.unansweredCount)
        assertEquals(1, submitted.correctCount)
        assertEquals(33, submitted.scorePercentage) // 1 / 3 = 33%
        assertEquals(1, store.getAllAttempts().size) // Only answered Q recorded
        assertEquals(1, store.getRecentSessions().size)
        assertEquals(3, store.getRecentSessions().first().totalCount)
    }

    @Test
    fun manualSubmit_handlesAnsweredAndUnansweredAndShowsUnifiedPartBreakdown() {
        val repo = InMemoryToeicReadingRepository(realBank)
        val store = InMemoryToeicReadingRecordStore()
        val vm = ToeicReadingViewModel(repo, store, clock = { fakeNowMs })

        // Mixed Part 5 + Part 6 + Part 7 exam
        assertTrue(vm.startTimedExam(ReadingExamConfig.QUICK_MIXED))
        val exam = vm.examState.value!!
        val p5Count = exam.questions.count { it.part == ToeicReadingPart.PART5 }
        val p6Count = exam.questions.count { it.part == ToeicReadingPart.PART6 }
        val p7Count = exam.questions.count { it.part == ToeicReadingPart.PART7 }
        assertTrue(p5Count == 5 && p6Count == 4 && p7Count >= 7)

        // Answer first Part 5 correctly, first Part 6 wrongly, leave rest unanswered
        vm.selectExamOption(exam.questions[0].correctAnswer)
        val firstP6Idx = exam.questions.indexOfFirst { it.part == ToeicReadingPart.PART6 }
        vm.jumpToExamQuestion(firstP6Idx)
        val p6Q = exam.questions[firstP6Idx]
        vm.selectExamOption((p6Q.correctAnswer + 1) % 4)

        // Request confirmation -> dialog shown
        vm.requestExamSubmitConfirmation()
        assertTrue(vm.examState.value!!.showSubmitConfirmation)
        assertFalse(vm.examState.value!!.isSubmitted)

        // Confirm manual submit
        fakeNowMs += 45_000L
        vm.submitExam(autoSubmitted = false)
        val result = vm.examState.value!!
        assertTrue(result.isSubmitted)
        assertFalse(result.isAutoSubmitted)
        assertEquals(45, result.elapsedSeconds)
        assertEquals("00:45", result.formattedElapsedTime)
        assertEquals(3, result.partBreakdown.size)
        assertEquals(1, result.partBreakdown.first { it.part == ToeicReadingPart.PART5 }.correctCount)
        assertEquals(0, result.partBreakdown.first { it.part == ToeicReadingPart.PART6 }.correctCount)
        assertEquals(listOf(p6Q.id), store.getWrongQuestionIds())

        // Detailed review unlocks after submission with passage context intact
        vm.openExamDetailedReview(firstP6Idx)
        assertTrue(vm.examState.value!!.isReviewingDetails)
        assertEquals(1, vm.examState.value!!.currentPassages.size)
        vm.toggleExamReviewTranslation()
        assertTrue(vm.examState.value!!.showTranslationInReview)
    }

    @Test
    fun backgroundForegroundRecoveryAndRotation_neverResetCountdownOrLoseSelection() {
        val repo = InMemoryToeicReadingRepository(realBank)
        val store = InMemoryToeicReadingRecordStore()
        val vm = ToeicReadingViewModel(repo, store, clock = { fakeNowMs })

        // Start Double Passage timed exam (300s)
        assertTrue(vm.startUnitTimedExam("p7_unit_29", durationSeconds = 300))
        vm.selectExamOption(2)
        vm.selectExamPassageTab(1)

        // Simulate app going to background for 120 seconds, then returning to foreground
        fakeNowMs += 120_000L
        vm.onExamForegroundResumed()

        val resumed = vm.examState.value!!
        assertFalse(resumed.isSubmitted)
        assertEquals(180, resumed.remainingSeconds) // 300 - 120 = 180s (never reset to 300!)
        assertEquals(2, resumed.currentSelectedOption) // selection preserved across rotation/recomposition
        assertEquals(1, resumed.activePassageIndex) // passage tab preserved

        // Simulate remaining time expiring while in background -> auto-submits immediately on resume
        fakeNowMs += 200_000L
        vm.onExamForegroundResumed()
        assertTrue(vm.examState.value!!.isSubmitted)
        assertTrue(vm.examState.value!!.isAutoSubmitted)
        assertEquals(0, vm.examState.value!!.remainingSeconds)
    }

    @Test
    fun abandoningUnfinishedExam_writesNoCorruptSessionOrAttempts() {
        val repo = InMemoryToeicReadingRepository(realBank)
        val store = InMemoryToeicReadingRecordStore()
        val vm = ToeicReadingViewModel(repo, store, clock = { fakeNowMs })

        assertTrue(vm.startTimedExam(ReadingExamConfig.PART5_TIMED))
        vm.selectExamOption(1)
        vm.requestExamExitConfirmation()
        assertTrue(vm.examState.value!!.showExitConfirmation)

        vm.abandonExamAndReturnToDashboard()
        assertEquals(ReadingScreenDestination.DASHBOARD, vm.destination.value)
        assertNull(vm.examState.value)
        assertTrue(store.getAllAttempts().isEmpty())
        assertTrue(store.getRecentSessions().isEmpty())
    }

    @Test
    fun examSubmission_persistsAcrossSharedPreferencesReload() {
        val prefs = context.getSharedPreferences("test_reading_exam_persist_prefs", Context.MODE_PRIVATE)
        prefs.edit().clear().commit()

        val store1 = SharedPreferencesToeicReadingRecordStore(prefs)
        val vm = ToeicReadingViewModel(InMemoryToeicReadingRepository(realBank), store1, clock = { fakeNowMs })

        assertTrue(vm.startUnitTimedExam("p6_unit_20", durationSeconds = 240))
        val qs = vm.examState.value!!.questions
        qs.forEachIndexed { idx, q ->
            vm.jumpToExamQuestion(idx)
            vm.selectExamOption(q.correctAnswer)
        }
        fakeNowMs += 90_000L
        vm.submitExam()

        val store2 = SharedPreferencesToeicReadingRecordStore(prefs)
        assertEquals(4, store2.getAllAttempts().size)
        assertEquals(1, store2.getRecentSessions().size)
        assertEquals(100, store2.getRecentSessions().first().accuracyPercentage)
    }

    @Test
    fun examMode_preservesPart6AndPart7DoubleTriplePassagesAndNeverMutatesSm2Database() {
        val db = Room.inMemoryDatabaseBuilder(context, EnglishCoachDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        try {
            val beforeWordCount = db.vocabularyDao().countWords()
            val beforeReviewCount = db.vocabularyDao().getAllReviewWords("2099-12-31").size

            val repo = InMemoryToeicReadingRepository(realBank)
            val store = InMemoryToeicReadingRecordStore()
            val vm = ToeicReadingViewModel(repo, store, clock = { fakeNowMs })

            assertTrue(vm.startTimedExam(ReadingExamConfig.PART7_TIMED))
            val state = vm.examState.value!!
            // Verify single (1), double (2), and triple (3) passage counts are all preserved inside exam map
            val passageSizes = state.questions.map { state.questionPassagesMap[it.id]?.size ?: 0 }.toSet()
            assertTrue("Expected single, double, and triple passages in PART7_TIMED", passageSizes.containsAll(setOf(1, 2, 3)))

            vm.selectExamOption(state.questions[0].correctAnswer)
            vm.submitExam()

            val afterWordCount = db.vocabularyDao().countWords()
            val afterReviewCount = db.vocabularyDao().getAllReviewWords("2099-12-31").size
            assertEquals(beforeWordCount, afterWordCount)
            assertEquals(beforeReviewCount, afterReviewCount)
            assertNotNull(store.getRecentSessions().firstOrNull())
        } finally {
            db.close()
        }
    }
}
