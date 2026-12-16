package com.andy.englishcoach.reading

import androidx.lifecycle.ViewModel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update

enum class ReadingScreenDestination {
    DASHBOARD,
    PART5_PRACTICE,
    PART6_PRACTICE,
    PART7_PRACTICE,
    WRONG_REVIEW,
    STATISTICS,
    EXAM_SESSION
}

data class ReadingHubUiState(
    val isLoading: Boolean = true,
    val isEmpty: Boolean = false,
    val errorMessage: String? = null,
    val bank: ToeicReadingBank = ToeicReadingBank(),
    val stats: ReadingDashboardStats? = null,
    val selectedPart7Filter: ReadingPassageKind? = null, // null = all
    val selectedStudyMode: ReadingStudyMode = ReadingStudyMode.PRACTICE
) {
    val filteredPart7Units: List<ReadingUnit>
        get() = if (selectedPart7Filter == null) {
            bank.part7Units
        } else {
            bank.part7Units.filter { it.passageKind == selectedPart7Filter }
        }
}

/**
 * State for an active Part 5, Part 6, Part 7, or Wrong-Answer Review practice session.
 * Preserves per-question selected options & submitted results across passage/question switches
 * and Compose recompositions.
 */
data class ReadingPracticeUiState(
    val modeTitle: String = "",
    val part: ToeicReadingPart = ToeicReadingPart.PART5,
    val isWrongReviewMode: Boolean = false,
    val unitId: String? = null,
    val passages: List<ReadingPassage> = emptyList(),
    val activePassageIndex: Int = 0,
    val questions: List<ReadingQuestion> = emptyList(),
    val questionPassagesMap: Map<String, List<ReadingPassage>> = emptyMap(),
    val currentQuestionIndex: Int = 0,
    val selectedOptions: Map<String, Int> = emptyMap(),
    val submittedQuestionIds: Set<String> = emptySet(),
    val isSessionCompleted: Boolean = false,
    val showTranslation: Boolean = false
) {
    val currentQuestion: ReadingQuestion?
        get() = questions.getOrNull(currentQuestionIndex)

    val currentPassages: List<ReadingPassage>
        get() {
            if (isWrongReviewMode) {
                val qid = currentQuestion?.id ?: return emptyList()
                return questionPassagesMap[qid].orEmpty()
            }
            return passages
        }

    val currentSelectedOption: Int?
        get() = currentQuestion?.let { selectedOptions[it.id] }

    val isCurrentSubmitted: Boolean
        get() = currentQuestion?.let { it.id in submittedQuestionIds } ?: false

    val answeredCount: Int
        get() = submittedQuestionIds.size

    val correctCount: Int
        get() = questions.count { q ->
            q.id in submittedQuestionIds && selectedOptions[q.id] == q.correctAnswer
        }

    val scorePercentage: Int
        get() = if (questions.isEmpty()) 0 else ((correctCount.toDouble() / questions.size) * 100.0).toInt()

    val answeredAccuracyPercentage: Int
        get() = if (answeredCount == 0) 0 else ((correctCount.toDouble() / answeredCount) * 100.0).toInt()

    val hasNext: Boolean
        get() = currentQuestionIndex < questions.lastIndex

    val hasPrevious: Boolean
        get() = currentQuestionIndex > 0
}

/**
 * Unified ViewModel for Stage M6 TOEIC Reading Part 5–7 Dashboard, Practice,
 * Wrong-Answer Review, and Statistics.
 */
class ToeicReadingViewModel(
    private val repository: ToeicReadingRepository,
    private val recordStore: ToeicReadingRecordStore,
    private val clock: () -> Long = { System.currentTimeMillis() },
    private val studyStreakManager: com.andy.englishcoach.data.preference.StudyStreakManager? = null
) : ViewModel() {

    private val _destination = MutableStateFlow(ReadingScreenDestination.DASHBOARD)
    val destination: StateFlow<ReadingScreenDestination> = _destination.asStateFlow()

    private val _hubState = MutableStateFlow(ReadingHubUiState(isLoading = true))
    val hubState: StateFlow<ReadingHubUiState> = _hubState.asStateFlow()

    private val _practiceState = MutableStateFlow(ReadingPracticeUiState())
    val practiceState: StateFlow<ReadingPracticeUiState> = _practiceState.asStateFlow()

    private val _examState = MutableStateFlow<ReadingExamUiState?>(null)
    val examState: StateFlow<ReadingExamUiState?> = _examState.asStateFlow()

    init {
        refreshDashboard()
    }

    fun refreshDashboard() {
        val result = repository.loadBank()
        result.fold(
            onSuccess = { bank ->
                if (bank.isEmpty) {
                    _hubState.value = ReadingHubUiState(
                        isLoading = false,
                        isEmpty = true,
                        errorMessage = null,
                        bank = bank,
                        stats = recordStore.computeDashboardStats(bank)
                    )
                } else {
                    _hubState.value = _hubState.value.copy(
                        isLoading = false,
                        isEmpty = false,
                        errorMessage = null,
                        bank = bank,
                        stats = recordStore.computeDashboardStats(bank)
                    )
                }
            },
            onFailure = { err ->
                _hubState.value = ReadingHubUiState(
                    isLoading = false,
                    isEmpty = false,
                    errorMessage = "無法載入 TOEIC 閱讀題庫：${err.message ?: "請稍後重試"}"
                )
            }
        )
    }

    fun setPart7Filter(kind: ReadingPassageKind?) {
        _hubState.update { it.copy(selectedPart7Filter = kind) }
    }

    fun setStudyMode(mode: ReadingStudyMode) {
        _hubState.update { it.copy(selectedStudyMode = mode) }
    }

    fun openStatistics() {
        refreshDashboard()
        _destination.value = ReadingScreenDestination.STATISTICS
    }

    fun returnToDashboard() {
        // Cancelling an incomplete session does not write a corrupt session summary
        _examState.value = null
        refreshDashboard()
        _destination.value = ReadingScreenDestination.DASHBOARD
    }

    fun startPart5Practice(startIndex: Int = 0, categoryFilter: ToeicReadingCategory? = null) {
        val allPart5 = _hubState.value.bank.part5Questions.ifEmpty { repository.getPart5Questions() }
        val filtered = if (categoryFilter == null) allPart5 else allPart5.filter { it.category == categoryFilter }
        if (filtered.isEmpty()) return

        val clamped = startIndex.coerceIn(0, filtered.lastIndex)
        _practiceState.value = ReadingPracticeUiState(
            modeTitle = if (categoryFilter == null) "Part 5 句子填空" else "Part 5・${categoryFilter.displayName}",
            part = ToeicReadingPart.PART5,
            isWrongReviewMode = false,
            unitId = null,
            passages = emptyList(),
            questions = filtered,
            currentQuestionIndex = clamped
        )
        _destination.value = ReadingScreenDestination.PART5_PRACTICE
    }

    fun startPart6Unit(unitId: String) {
        val unit = (_hubState.value.bank.part6Units.ifEmpty { repository.getPart6Units() })
            .firstOrNull { it.id == unitId } ?: return
        _practiceState.value = ReadingPracticeUiState(
            modeTitle = "Part 6・${unit.title}",
            part = ToeicReadingPart.PART6,
            isWrongReviewMode = false,
            unitId = unit.id,
            passages = unit.passages,
            activePassageIndex = 0,
            questions = unit.questions,
            currentQuestionIndex = 0
        )
        _destination.value = ReadingScreenDestination.PART6_PRACTICE
    }

    fun startPart7Unit(unitId: String) {
        val unit = (_hubState.value.bank.part7Units.ifEmpty { repository.getPart7Units() })
            .firstOrNull { it.id == unitId } ?: return
        _practiceState.value = ReadingPracticeUiState(
            modeTitle = "Part 7 (${unit.passageKind.displayLabel})・${unit.title}",
            part = ToeicReadingPart.PART7,
            isWrongReviewMode = false,
            unitId = unit.id,
            passages = unit.passages,
            activePassageIndex = 0,
            questions = unit.questions,
            currentQuestionIndex = 0
        )
        _destination.value = ReadingScreenDestination.PART7_PRACTICE
    }

    fun startWrongAnswerReview(partFilter: ToeicReadingPart? = null): Boolean {
        val bank = _hubState.value.bank.takeUnless { it.isEmpty } ?: repository.loadBank().getOrNull() ?: return false
        val wrongIds = recordStore.getWrongQuestionIds()
        val allWrongQuestions = wrongIds.mapNotNull { id -> bank.allQuestions.firstOrNull { it.id == id } }
        val questions = if (partFilter == null) {
            allWrongQuestions
        } else {
            allWrongQuestions.filter { it.part == partFilter }
        }
        if (questions.isEmpty()) return false

        val passagesByQuestion = mutableMapOf<String, List<ReadingPassage>>()
        val allUnits = bank.part6Units + bank.part7Units
        questions.forEach { q ->
            val unit = allUnits.firstOrNull { u -> u.questions.any { it.id == q.id } }
            if (unit != null) {
                passagesByQuestion[q.id] = unit.passages
            }
        }

        val titlePrefix = if (partFilter == null) "錯題複習" else "${partFilter.shortTitle} 錯題複習"
        _practiceState.value = ReadingPracticeUiState(
            modeTitle = "$titlePrefix（${questions.size} 題）",
            part = questions.first().part,
            isWrongReviewMode = true,
            unitId = null,
            passages = emptyList(),
            activePassageIndex = 0,
            questions = questions,
            questionPassagesMap = passagesByQuestion,
            currentQuestionIndex = 0
        )
        _destination.value = ReadingScreenDestination.WRONG_REVIEW
        return true
    }

    fun selectOption(optionIndex: Int) {
        val state = _practiceState.value
        val question = state.currentQuestion ?: return
        if (question.id in state.submittedQuestionIds) return
        if (optionIndex !in question.options.indices) return
        _practiceState.update {
            it.copy(selectedOptions = it.selectedOptions + (question.id to optionIndex))
        }
    }

    fun submitCurrentAnswer() {
        val state = _practiceState.value
        val question = state.currentQuestion ?: return
        if (question.id in state.submittedQuestionIds) return
        val selected = state.selectedOptions[question.id] ?: return

        recordStore.recordQuestionAttempt(
            question = question,
            selectedOption = selected,
            unitId = state.unitId ?: question.passageGroupId
        )

        _practiceState.update {
            it.copy(submittedQuestionIds = it.submittedQuestionIds + question.id)
        }
        refreshDashboard()
    }

    fun addCurrentQuestionToWrongReview() {
        val state = _practiceState.value
        val question = state.currentQuestion ?: return
        recordStore.markWrongQuestionManually(question, state.unitId ?: question.passageGroupId)
        refreshDashboard()
    }

    fun selectPassageTab(index: Int) {
        val passages = _practiceState.value.currentPassages
        if (index !in passages.indices) return
        _practiceState.update { it.copy(activePassageIndex = index) }
    }

    fun toggleTranslation() {
        _practiceState.update { it.copy(showTranslation = !it.showTranslation) }
    }

    fun jumpToQuestion(index: Int) {
        val state = _practiceState.value
        if (index !in state.questions.indices) return
        _practiceState.update {
            it.copy(
                currentQuestionIndex = index,
                activePassageIndex = if (it.isWrongReviewMode) 0 else it.activePassageIndex
            )
        }
    }

    fun nextQuestion() {
        val state = _practiceState.value
        if (state.hasNext) {
            jumpToQuestion(state.currentQuestionIndex + 1)
        } else {
            completePracticeSession()
        }
    }

    fun previousQuestion() {
        val state = _practiceState.value
        if (state.hasPrevious) {
            jumpToQuestion(state.currentQuestionIndex - 1)
        }
    }

    fun completePracticeSession() {
        val state = _practiceState.value
        if (state.isSessionCompleted) return
        if (state.answeredCount > 0) {
            recordStore.recordCompletedSession(
                part = state.part,
                unitId = state.unitId,
                unitTitle = state.modeTitle,
                totalCount = state.answeredCount,
                correctCount = state.correctCount,
                mode = if (state.isWrongReviewMode) {
                    ReadingSessionRecord.MODE_WRONG_REVIEW
                } else {
                    ReadingSessionRecord.MODE_PRACTICE
                }
            )
            studyStreakManager?.recordStudyActivity()
        }
        _practiceState.update { it.copy(isSessionCompleted = true) }
        refreshDashboard()
    }

    // MARK: - Stage M8-D: Timed Exam Mode

    fun startTimedExam(config: ReadingExamConfig = ReadingExamConfig.QUICK_MIXED): Boolean {
        val bank = _hubState.value.bank.takeUnless { it.isEmpty } ?: repository.loadBank().getOrNull() ?: return false
        val examQuestions = mutableListOf<ReadingQuestion>()
        val passagesByQuestion = mutableMapOf<String, List<ReadingPassage>>()
        val unitIdByQuestion = mutableMapOf<String, String>()

        if (config.specificUnitId != null) {
            val targetUnit = (bank.part6Units + bank.part7Units).firstOrNull { it.id == config.specificUnitId }
                ?: return false
            targetUnit.questions.forEach { q ->
                examQuestions.add(q)
                passagesByQuestion[q.id] = targetUnit.passages
                unitIdByQuestion[q.id] = targetUnit.id
            }
        } else {
            val attemptedIds = recordStore.getAllAttempts().map { it.questionId }.toSet()
            if (config.part5Count > 0) {
                // Prioritize unattempted Part 5 questions so repeat exams deliver fresh items
                val orderedPart5 = bank.part5Questions.sortedBy { if (it.id in attemptedIds) 1 else 0 }
                examQuestions.addAll(orderedPart5.take(config.part5Count))
            }
            if (config.part6UnitCount > 0) {
                val orderedPart6Units = bank.part6Units.sortedBy { unit ->
                    if (unit.questions.all { it.id in attemptedIds }) 1 else 0
                }
                orderedPart6Units.take(config.part6UnitCount).forEach { unit ->
                    unit.questions.forEach { q ->
                        examQuestions.add(q)
                        passagesByQuestion[q.id] = unit.passages
                        unitIdByQuestion[q.id] = unit.id
                    }
                }
            }
            if (config.part7UnitCount > 0) {
                // Ensure balanced mix of single, double, and triple units, prioritizing unattempted units
                val orderedPart7Units = bank.part7Units.sortedBy { unit ->
                    if (unit.questions.all { it.id in attemptedIds }) 1 else 0
                }
                val selectedUnits = selectBalancedPart7Units(orderedPart7Units, config.part7UnitCount)
                selectedUnits.forEach { unit ->
                    unit.questions.forEach { q ->
                        examQuestions.add(q)
                        passagesByQuestion[q.id] = unit.passages
                        unitIdByQuestion[q.id] = unit.id
                    }
                }
            }
        }

        if (examQuestions.isEmpty()) return false

        val nowMs = clock()
        val endMs = nowMs + config.durationSeconds * 1000L
        _examState.value = ReadingExamUiState(
            config = config,
            questions = examQuestions,
            questionPassagesMap = passagesByQuestion,
            questionUnitIdMap = unitIdByQuestion,
            currentQuestionIndex = 0,
            activePassageIndex = 0,
            selectedOptions = emptyMap(),
            startTimeMs = nowMs,
            endTimeMs = endMs,
            remainingSeconds = config.durationSeconds
        )
        _destination.value = ReadingScreenDestination.EXAM_SESSION
        return true
    }

    fun startUnitTimedExam(unitId: String, durationSeconds: Int? = null): Boolean {
        val bank = _hubState.value.bank.takeUnless { it.isEmpty } ?: repository.loadBank().getOrNull() ?: return false
        val unit = (bank.part6Units + bank.part7Units).firstOrNull { it.id == unitId } ?: return false
        val baseConfig = ReadingExamConfig.forUnit(unit)
        val config = if (durationSeconds != null && durationSeconds > 0) {
            baseConfig.copy(durationSeconds = durationSeconds)
        } else {
            baseConfig
        }
        return startTimedExam(config)
    }

    private fun selectBalancedPart7Units(units: List<ReadingUnit>, count: Int): List<ReadingUnit> {
        if (count <= 0 || units.isEmpty()) return emptyList()
        val chosen = mutableListOf<ReadingUnit>()
        val singles = units.filter { it.passageKind == ReadingPassageKind.SINGLE }
        val doubles = units.filter { it.passageKind == ReadingPassageKind.DOUBLE }
        val triples = units.filter { it.passageKind == ReadingPassageKind.TRIPLE }

        if (chosen.size < count && singles.isNotEmpty()) chosen.add(singles.first())
        if (chosen.size < count && doubles.isNotEmpty()) chosen.add(doubles.first())
        if (chosen.size < count && triples.isNotEmpty()) chosen.add(triples.first())

        for (u in units) {
            if (chosen.size >= count) break
            if (chosen.none { it.id == u.id }) {
                chosen.add(u)
            }
        }
        return chosen
    }

    fun selectExamOption(optionIndex: Int) {
        val state = _examState.value ?: return
        if (state.isSubmitted) return
        val question = state.currentQuestion ?: return
        if (optionIndex !in question.options.indices) return
        _examState.update { cur ->
            cur?.copy(selectedOptions = cur.selectedOptions + (question.id to optionIndex))
        }
    }

    fun jumpToExamQuestion(index: Int) {
        val state = _examState.value ?: return
        if (index !in state.questions.indices) return
        val prevPassages = state.currentPassages
        val nextQuestion = state.questions[index]
        val nextPassages = state.questionPassagesMap[nextQuestion.id].orEmpty()
        val samePassageSet = prevPassages.map { it.id } == nextPassages.map { it.id }
        _examState.update { cur ->
            cur?.copy(
                currentQuestionIndex = index,
                activePassageIndex = if (samePassageSet) cur.activePassageIndex.coerceIn(0, (nextPassages.size - 1).coerceAtLeast(0)) else 0
            )
        }
    }

    fun nextExamQuestion() {
        val state = _examState.value ?: return
        if (state.hasNext) {
            jumpToExamQuestion(state.currentQuestionIndex + 1)
        }
    }

    fun previousExamQuestion() {
        val state = _examState.value ?: return
        if (state.hasPrevious) {
            jumpToExamQuestion(state.currentQuestionIndex - 1)
        }
    }

    fun selectExamPassageTab(index: Int) {
        val state = _examState.value ?: return
        if (index !in state.currentPassages.indices) return
        _examState.update { it?.copy(activePassageIndex = index) }
    }

    /**
     * Recomputes remaining exam seconds from absolute wall-clock deadline (endTimeMs).
     * Guarantees rotation and background/foreground transitions never reset or drift the timer.
     */
    fun tickExamTimer() {
        val state = _examState.value ?: return
        if (state.isSubmitted) return
        val remainingMs = state.endTimeMs - clock()
        val remainingSec = ((remainingMs + 999L) / 1000L).toInt().coerceAtLeast(0)
        if (remainingMs <= 0L || remainingSec <= 0) {
            submitExam(autoSubmitted = true)
        } else if (remainingSec != state.remainingSeconds) {
            _examState.update { it?.copy(remainingSeconds = remainingSec) }
        }
    }

    fun onExamForegroundResumed() {
        tickExamTimer()
    }

    fun requestExamSubmitConfirmation() {
        _examState.update { cur ->
            if (cur == null || cur.isSubmitted) cur else cur.copy(showSubmitConfirmation = true)
        }
    }

    fun dismissExamSubmitConfirmation() {
        _examState.update { it?.copy(showSubmitConfirmation = false) }
    }

    fun requestExamExitConfirmation() {
        val cur = _examState.value
        if (cur == null || cur.isSubmitted) {
            returnToDashboard()
        } else {
            _examState.update { it?.copy(showExitConfirmation = true) }
        }
    }

    fun dismissExamExitConfirmation() {
        _examState.update { it?.copy(showExitConfirmation = false) }
    }

    fun abandonExamAndReturnToDashboard() {
        // Discards unfinished exam cleanly without writing fake scores or corrupt sessions
        _examState.value = null
        refreshDashboard()
        _destination.value = ReadingScreenDestination.DASHBOARD
    }

    fun submitExam(autoSubmitted: Boolean = false) {
        val state = _examState.value ?: return
        if (state.isSubmitted) return

        val nowMs = clock()
        val elapsedSec = ((nowMs - state.startTimeMs) / 1000L)
            .toInt()
            .coerceIn(0, state.config.durationSeconds)
        val remainingSec = if (autoSubmitted) {
            0
        } else {
            ((state.endTimeMs - nowMs).coerceAtLeast(0L) / 1000L).toInt()
        }

        // Persist every answered question into recordStore (unanswered questions remain unattempted, never faked)
        state.questions.forEach { q ->
            val selected = state.selectedOptions[q.id]
            if (selected != null) {
                recordStore.recordQuestionAttempt(
                    question = q,
                    selectedOption = selected,
                    unitId = state.questionUnitIdMap[q.id] ?: q.passageGroupId,
                    timestampMs = nowMs
                )
            }
        }

        // Persist official exam session summary
        val sessionPart = state.config.partFilter ?: state.questions.firstOrNull()?.part ?: ToeicReadingPart.PART5
        recordStore.recordCompletedSession(
            part = sessionPart,
            unitId = state.config.specificUnitId,
            unitTitle = state.config.title,
            totalCount = state.questions.size,
            correctCount = state.correctCount,
            timestampMs = nowMs,
            mode = ReadingSessionRecord.MODE_EXAM
        )
        studyStreakManager?.recordStudyActivity()

        _examState.value = state.copy(
            remainingSeconds = remainingSec,
            elapsedSeconds = elapsedSec,
            isSubmitted = true,
            isAutoSubmitted = autoSubmitted,
            showSubmitConfirmation = false,
            showExitConfirmation = false,
            isReviewingDetails = false
        )
        refreshDashboard()
    }

    fun openExamDetailedReview(questionIndex: Int = 0) {
        val state = _examState.value ?: return
        if (!state.isSubmitted) return
        val clamped = questionIndex.coerceIn(0, state.questions.lastIndex.coerceAtLeast(0))
        _examState.update {
            it?.copy(
                isReviewingDetails = true,
                currentQuestionIndex = clamped,
                activePassageIndex = 0
            )
        }
    }

    fun closeExamDetailedReview() {
        _examState.update { it?.copy(isReviewingDetails = false) }
    }

    fun toggleExamReviewTranslation() {
        _examState.update { it?.copy(showTranslationInReview = !it.showTranslationInReview) }
    }
}
