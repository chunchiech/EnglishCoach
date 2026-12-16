package com.andy.englishcoach.reading

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.io.File
import java.io.FileInputStream

@RunWith(RobolectricTestRunner::class)
class ToeicReadingSystemTest {

    private lateinit var context: Context
    private lateinit var realBank: ToeicReadingBank

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        val possiblePaths = listOf(
            File("src/main/assets/toeic_reading_bank.json"),
            File("app/src/main/assets/toeic_reading_bank.json"),
            File("../app/src/main/assets/toeic_reading_bank.json")
        )
        val jsonFile = possiblePaths.first { it.exists() }
        realBank = FileInputStream(jsonFile).use { ToeicReadingBankParser.parseStream(it) }
    }

    @Test
    fun assetReadingBankLoadsAllPartsAndPassesStrictIntegrityValidator() {
        assertEquals(100, realBank.part5Questions.size)
        assertEquals(20, realBank.part6Units.size)
        assertEquals(80, realBank.part6Units.sumOf { it.questions.size })
        assertTrue(realBank.part6Units.all { u -> u.questions.any { it.isSentenceInsertion } })
        assertEquals(30, realBank.part7Units.size)
        assertEquals(20, realBank.part7Units.count { it.passageKind == ReadingPassageKind.SINGLE })
        assertEquals(7, realBank.part7Units.count { it.passageKind == ReadingPassageKind.DOUBLE })
        assertEquals(3, realBank.part7Units.count { it.passageKind == ReadingPassageKind.TRIPLE })
        assertEquals(106, realBank.part7Units.sumOf { it.questions.size })
        assertEquals(286, realBank.allQuestions.size)
        assertTrue(
            realBank.part7Units
                .filter { it.passageKind != ReadingPassageKind.SINGLE }
                .all { u -> u.questions.any { it.category == ToeicReadingCategory.CROSS_TEXT } }
        )

        val validation = ToeicReadingBankValidator.validate(realBank)
        assertTrue("Bank validation failed: ${validation.errors}", validation.isValid)
    }

    @Test
    fun part5CorrectAndWrongJudgmentUpdatesStatsAndWeakCategories() {
        val repo = InMemoryToeicReadingRepository(realBank)
        val store = InMemoryToeicReadingRecordStore()
        val vm = ToeicReadingViewModel(repo, store)

        vm.startPart5Practice()
        val q1 = vm.practiceState.value.currentQuestion!!
        // Answer Q1 correctly
        vm.selectOption(q1.correctAnswer)
        vm.submitCurrentAnswer()
        assertTrue(vm.practiceState.value.isCurrentSubmitted)
        assertEquals(1, vm.practiceState.value.correctCount)

        // Move to Q2 and answer wrongly
        vm.nextQuestion()
        val q2 = vm.practiceState.value.currentQuestion!!
        val wrongOption = (q2.correctAnswer + 1) % 4
        vm.selectOption(wrongOption)
        vm.submitCurrentAnswer()

        val stats = vm.hubState.value.stats!!
        assertEquals(2, stats.totalAnsweredCount)
        assertEquals(1, stats.totalCorrectCount)
        assertEquals(50, stats.overallAccuracyPercentage)
        assertEquals(2, stats.part5Stats.practicedQuestionCount)
        assertEquals(50, stats.part5Stats.accuracyPercentage)
        assertEquals(listOf(q2.id), stats.wrongQuestionIds)
        assertTrue(stats.weakCategories.any { it.category == q2.category && it.wrongCount == 1 })
    }

    @Test
    fun part6PassagesContainBlanksAndSentenceInsertionQuestions() {
        val repo = InMemoryToeicReadingRepository(realBank)
        val store = InMemoryToeicReadingRecordStore()
        val vm = ToeicReadingViewModel(repo, store)

        val unit = realBank.part6Units.first()
        vm.startPart6Unit(unit.id)

        val pState = vm.practiceState.value
        assertEquals(ToeicReadingPart.PART6, pState.part)
        assertEquals(1, pState.passages.size)
        assertEquals(4, pState.questions.size)
        assertTrue(pState.questions.any { it.isSentenceInsertion })

        // Verify blank markers exist in passage body and passage stays intact across question switches
        val body = pState.passages.first().body
        pState.questions.forEachIndexed { idx, q ->
            q.questionNumber?.let { num -> assertTrue(body.contains("[$num]")) }
            vm.jumpToQuestion(idx)
            assertEquals(body, vm.practiceState.value.passages.first().body)
            vm.selectOption(q.correctAnswer)
            vm.submitCurrentAnswer()
        }

        vm.completePracticeSession()
        assertTrue(vm.practiceState.value.isSessionCompleted)
        assertEquals(100, vm.practiceState.value.scorePercentage)
        assertEquals(1, vm.hubState.value.stats!!.part6Stats.completedUnitCount)
    }

    @Test
    fun part7SingleDoubleAndTriplePassagesPreserveSelectionsAcrossTabSwitches() {
        val repo = InMemoryToeicReadingRepository(realBank)
        val store = InMemoryToeicReadingRecordStore()
        val vm = ToeicReadingViewModel(repo, store)

        // Single passage
        val single = realBank.part7Units.first { it.passageKind == ReadingPassageKind.SINGLE }
        vm.startPart7Unit(single.id)
        assertEquals(1, vm.practiceState.value.passages.size)

        // Double passage
        val doubleUnit = realBank.part7Units.first { it.passageKind == ReadingPassageKind.DOUBLE }
        vm.startPart7Unit(doubleUnit.id)
        assertEquals(2, vm.practiceState.value.passages.size)
        vm.selectOption(2)
        vm.selectPassageTab(1)
        assertEquals(1, vm.practiceState.value.activePassageIndex)
        assertEquals(2, vm.practiceState.value.currentSelectedOption)

        // Triple passage with cross-text comprehension
        val tripleUnit = realBank.part7Units.first { it.passageKind == ReadingPassageKind.TRIPLE }
        vm.startPart7Unit(tripleUnit.id)
        assertEquals(3, vm.practiceState.value.passages.size)
        assertTrue(tripleUnit.questions.any { it.category == ToeicReadingCategory.CROSS_TEXT })
        vm.selectPassageTab(2)
        assertEquals(2, vm.practiceState.value.activePassageIndex)
    }

    @Test
    fun repeatedWrongAttemptsDoNotDuplicateWrongQuestionEntry() {
        val store = InMemoryToeicReadingRecordStore()
        val q = realBank.part5Questions.first()
        val wrongOption = (q.correctAnswer + 1) % 4

        store.recordQuestionAttempt(q, wrongOption)
        store.recordQuestionAttempt(q, wrongOption)
        store.recordQuestionAttempt(q, wrongOption)

        assertEquals(listOf(q.id), store.getWrongQuestionIds())
        val attempt = store.getAttempt(q.id)!!
        assertEquals(3, attempt.attemptCount)
        assertEquals(3, attempt.wrongCount)
    }

    @Test
    fun wrongAnswerReviewLoadsPassageContextAndClearsMasteredQuestion() {
        val repo = InMemoryToeicReadingRepository(realBank)
        val store = InMemoryToeicReadingRecordStore()
        val vm = ToeicReadingViewModel(repo, store)

        // Answer a Part 6 question wrongly
        val p6Unit = realBank.part6Units.first()
        val p6Q = p6Unit.questions.first()
        store.recordQuestionAttempt(p6Q, (p6Q.correctAnswer + 1) % 4, unitId = p6Unit.id)
        vm.refreshDashboard()

        assertTrue(vm.startWrongAnswerReview())
        assertEquals(ReadingScreenDestination.WRONG_REVIEW, vm.destination.value)
        assertEquals(1, vm.practiceState.value.questions.size)
        // Parent passage must be loaded for Part 6/7 wrong questions!
        assertEquals(1, vm.practiceState.value.currentPassages.size)
        assertEquals(p6Unit.passages.first().id, vm.practiceState.value.currentPassages.first().id)

        // Answer correctly in wrong review -> cleared from pending wrong list
        vm.selectOption(p6Q.correctAnswer)
        vm.submitCurrentAnswer()
        assertTrue(store.getWrongQuestionIds().isEmpty())
    }

    @Test
    fun sharedPreferencesStorePersistsAttemptsWrongIdsAndSessionHistoryAcrossReload() {
        val prefs = context.getSharedPreferences("test_reading_persist_prefs", Context.MODE_PRIVATE)
        prefs.edit().clear().commit()

        val store1 = SharedPreferencesToeicReadingRecordStore(prefs)
        val q1 = realBank.part5Questions[0]
        val q2 = realBank.part5Questions[1]
        store1.recordQuestionAttempt(q1, q1.correctAnswer, timestampMs = 1_000L)
        store1.recordQuestionAttempt(q2, (q2.correctAnswer + 1) % 4, timestampMs = 2_000L)
        store1.recordCompletedSession(
            part = ToeicReadingPart.PART5,
            unitId = null,
            unitTitle = "Part 5 句子填空",
            totalCount = 2,
            correctCount = 1,
            timestampMs = 3_000L
        )

        // Reload fresh store instance from same SharedPreferences
        val store2 = SharedPreferencesToeicReadingRecordStore(prefs)
        assertEquals(2, store2.getAllAttempts().size)
        assertEquals(listOf(q2.id), store2.getWrongQuestionIds())
        assertEquals(1, store2.getRecentSessions().size)
        assertEquals(50, store2.getRecentSessions().first().accuracyPercentage)
    }

    @Test
    fun cancellingIncompletePracticeDoesNotWriteCorruptSessionRecord() {
        val repo = InMemoryToeicReadingRepository(realBank)
        val store = InMemoryToeicReadingRecordStore()
        val vm = ToeicReadingViewModel(repo, store)

        vm.startPart7Unit(realBank.part7Units.first().id)
        val firstQ = vm.practiceState.value.currentQuestion!!
        vm.selectOption(firstQ.correctAnswer)
        // Abandon before submitting or completing
        vm.returnToDashboard()

        assertEquals(ReadingScreenDestination.DASHBOARD, vm.destination.value)
        assertTrue(store.getRecentSessions().isEmpty())
        assertTrue(store.getAllAttempts().isEmpty())
    }

    @Test
    fun emptyAndErrorRepositoryStatesAreHandledGracefully() {
        val emptyVm = ToeicReadingViewModel(
            InMemoryToeicReadingRepository(ToeicReadingBank()),
            InMemoryToeicReadingRecordStore()
        )
        assertTrue(emptyVm.hubState.value.isEmpty)
        assertFalse(emptyVm.hubState.value.isLoading)

        val errorVm = ToeicReadingViewModel(
            InMemoryToeicReadingRepository(Result.failure(RuntimeException("Asset corrupt"))),
            InMemoryToeicReadingRecordStore()
        )
        assertNotNull(errorVm.hubState.value.errorMessage)
        assertTrue(errorVm.hubState.value.errorMessage!!.contains("Asset corrupt"))
    }

    @Test
    fun validatorRejectsDuplicateIdsMissingOptionsContradictionsAndMissingBlanks() {
        val badQ1 = ReadingQuestion(
            id = "dup_1",
            part = ToeicReadingPart.PART5,
            category = ToeicReadingCategory.PART_OF_SPEECH,
            prompt = "Test sentence ______.",
            options = listOf("a", "b", "c"), // only 3 options!
            correctAnswer = 0,
            promptTranslation = "測試句",
            optionsTranslation = listOf("a", "b", "c"),
            explanation = "解析",
            optionExplanations = listOf("(A) 錯誤", "(B) 錯誤", "(C) 錯誤", "(D) 錯誤") // contradicts correctAnswer=0
        )
        val badQ2 = badQ1.copy(options = listOf("a", "b", "c", "d")) // duplicate ID "dup_1"
        val badP6Unit = ReadingUnit(
            id = "bad_p6",
            part = ToeicReadingPart.PART6,
            title = "Bad P6",
            passageKind = ReadingPassageKind.SINGLE,
            passages = listOf(ReadingPassage("bp1", "email", "T", "Body without blank marker", "中文")),
            questions = listOf(
                ReadingQuestion(
                    id = "bp6_q1",
                    part = ToeicReadingPart.PART6,
                    category = ToeicReadingCategory.BUSINESS_VOCAB,
                    questionNumber = 199,
                    prompt = "P",
                    options = listOf("one", "two", "three", "four"),
                    correctAnswer = 0,
                    promptTranslation = "譯",
                    optionsTranslation = listOf("1", "2", "3", "4"),
                    explanation = "解",
                    optionExplanations = listOf("(A) 正確", "(B) 錯誤", "(C) 錯誤", "(D) 錯誤")
                )
            )
        )
        val badBank = ToeicReadingBank(
            part5Questions = listOf(badQ1, badQ2),
            part6Units = listOf(badP6Unit)
        )

        val result = ToeicReadingBankValidator.validate(badBank)
        assertFalse(result.isValid)
        assertTrue(result.errors.any { it.contains("duplicate question ID") })
        assertTrue(result.errors.any { it.contains("expected 4 options") })
        assertTrue(result.errors.any { it.contains("contradicts correctAnswer") })
        assertTrue(result.errors.any { it.contains("blank marker [199] not found") })
    }

    @Test
    fun validatorRejectsDuplicatePassageBodyAndDoubleUnitWithoutCrossText() {
        val dupPassageA = ReadingPassage("dp_a", "email", "Doc A", "Identical body text for duplicate test.", "中文 A")
        val dupPassageB = ReadingPassage("dp_b", "email", "Doc B", "  identical   body text for duplicate test. ", "中文 B")
        val nonCrossQ = ReadingQuestion(
            id = "p7_nc_1",
            part = ToeicReadingPart.PART7,
            category = ToeicReadingCategory.SPECIFIC_INFO,
            passageGroupId = "bad_double",
            questionNumber = 301,
            prompt = "What is stated?",
            options = listOf("Opt A", "Opt B", "Opt C", "Opt D"),
            correctAnswer = 0,
            promptTranslation = "文中提到什麼？",
            optionsTranslation = listOf("A", "B", "C", "D"),
            explanation = "解析",
            optionExplanations = listOf("(A) 正確", "(B) 錯誤", "(C) 錯誤", "(D) 錯誤")
        )
        val badDouble = ReadingUnit(
            id = "bad_double",
            part = ToeicReadingPart.PART7,
            title = "Bad Double",
            passageKind = ReadingPassageKind.DOUBLE,
            passages = listOf(dupPassageA, dupPassageB),
            questions = listOf(nonCrossQ)
        )

        val result = ToeicReadingBankValidator.validate(ToeicReadingBank(part7Units = listOf(badDouble)))
        assertFalse(result.isValid)
        assertTrue(result.errors.any { it.contains("duplicate passage body") })
        assertTrue(result.errors.any { it.contains("cross_text") })
    }

    @Test
    fun expandedM7UnitsSupportPracticeCrossTextAndWrongReviewContext() {
        val repo = InMemoryToeicReadingRepository(realBank)
        val store = InMemoryToeicReadingRecordStore()
        val vm = ToeicReadingViewModel(repo, store)

        // Verify newly added Part 6 unit (p6_unit_20)
        val newP6 = realBank.part6Units.first { it.id == "p6_unit_20" }
        vm.startPart6Unit(newP6.id)
        assertEquals(4, vm.practiceState.value.questions.size)
        assertTrue(vm.practiceState.value.questions.any { it.isSentenceInsertion })

        // Verify newly added Part 7 Double Passage with Purchase Order + Invoice (p7_unit_29)
        val newDouble = realBank.part7Units.first { it.id == "p7_unit_29" }
        assertEquals("採購單", newDouble.passages[0].typeDisplayName)
        assertEquals("發票／單據", newDouble.passages[1].typeDisplayName)
        assertTrue(newDouble.questions.count { it.category == ToeicReadingCategory.CROSS_TEXT } >= 2)

        vm.startPart7Unit(newDouble.id)
        val crossQ = newDouble.questions.first { it.category == ToeicReadingCategory.CROSS_TEXT }
        val crossIdx = newDouble.questions.indexOf(crossQ)
        vm.jumpToQuestion(crossIdx)
        vm.selectOption((crossQ.correctAnswer + 1) % 4)
        vm.submitCurrentAnswer()

        // Wrong review must reload BOTH passages for the Double Passage cross-text question
        assertTrue(vm.startWrongAnswerReview())
        assertEquals(2, vm.practiceState.value.currentPassages.size)
        assertEquals(newDouble.passages.map { it.id }, vm.practiceState.value.currentPassages.map { it.id })
    }

    @Test
    fun readingStatsTrackPart7PassageKindsModeAndPartFilteredWrongReview() {
        val repo = InMemoryToeicReadingRepository(realBank)
        val store = InMemoryToeicReadingRecordStore()
        val vm = ToeicReadingViewModel(repo, store)

        // Record 1 wrong Part 5 and 1 correct Part 7 Single question
        val p5q = realBank.part5Questions.first()
        val p7SingleUnit = realBank.part7Units.first { it.passageKind == ReadingPassageKind.SINGLE }
        val p7q = p7SingleUnit.questions.first()

        store.recordQuestionAttempt(p5q, (p5q.correctAnswer + 1) % 4)
        store.recordQuestionAttempt(p7q, p7q.correctAnswer, unitId = p7SingleUnit.id)
        store.recordCompletedSession(
            part = ToeicReadingPart.PART7,
            unitId = p7SingleUnit.id,
            unitTitle = p7SingleUnit.title,
            totalCount = 1,
            correctCount = 1,
            mode = ReadingSessionRecord.MODE_EXAM
        )

        vm.refreshDashboard()
        val stats = vm.hubState.value.stats!!
        assertEquals(3, stats.part7SetStats.size)
        val singleStat = stats.part7SetStats.first { it.kind == ReadingPassageKind.SINGLE }
        assertEquals(1, singleStat.practicedCount)
        assertEquals(100, singleStat.accuracyPercentage)
        assertEquals(ReadingSessionRecord.MODE_EXAM, stats.recentSessions.first().mode)
        assertEquals("限時測驗", stats.recentSessions.first().modeDisplayLabel)

        // Part-filtered wrong review returns only Part 5 wrong question
        assertTrue(vm.startWrongAnswerReview(partFilter = ToeicReadingPart.PART5))
        assertEquals(1, vm.practiceState.value.questions.size)
        assertEquals(p5q.id, vm.practiceState.value.questions.first().id)
        assertFalse(vm.startWrongAnswerReview(partFilter = ToeicReadingPart.PART7))

        // Partial practice accuracy uses answeredCount (1/1 = 100%, not 1/100)
        vm.startPart5Practice()
        val q0 = vm.practiceState.value.currentQuestion!!
        vm.selectOption(q0.correctAnswer)
        vm.submitCurrentAnswer()
        assertEquals(100, vm.practiceState.value.answeredAccuracyPercentage)
    }

    @Test
    fun timedExamPrioritizesUnattemptedPart5Questions() {
        val repo = InMemoryToeicReadingRepository(realBank)
        val store = InMemoryToeicReadingRecordStore()
        val vm = ToeicReadingViewModel(repo, store)

        // Mark first 3 Part 5 questions as already attempted
        val firstThreeIds = realBank.part5Questions.take(3).map { it.id }.toSet()
        realBank.part5Questions.take(3).forEach { q ->
            store.recordQuestionAttempt(q, q.correctAnswer)
        }

        val config = ReadingExamConfig(
            title = "Fresh P5",
            partFilter = ToeicReadingPart.PART5,
            part5Count = 5,
            part6UnitCount = 0,
            part7UnitCount = 0,
            durationSeconds = 120
        )
        assertTrue(vm.startTimedExam(config))
        val selectedIds = vm.examState.value!!.questions.map { it.id }.toSet()
        assertTrue(
            "Timed exam should prefer unattempted questions over already-attempted ones",
            selectedIds.intersect(firstThreeIds).isEmpty()
        )
    }
}
