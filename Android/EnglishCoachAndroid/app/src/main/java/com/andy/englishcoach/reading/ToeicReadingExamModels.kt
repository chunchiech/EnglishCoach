package com.andy.englishcoach.reading

/**
 * Study mode selector mirroring iOS TOEICReadingMode (.learn vs .test),
 * extended with configurable Timed Exam Mode for Android Stage M8-D.
 */
enum class ReadingStudyMode(
    val id: String,
    val displayLabel: String,
    val subtitle: String
) {
    PRACTICE(
        id = "practice",
        displayLabel = "練習模式",
        subtitle = "即時批改・詳解學習"
    ),
    EXAM(
        id = "exam",
        displayLabel = "限時測驗",
        subtitle = "模擬考場・交卷統一批改"
    )
}

/**
 * Configurable Timed Exam specification (never hardcoded to a single fixed duration).
 */
data class ReadingExamConfig(
    val title: String,
    val partFilter: ToeicReadingPart? = null,
    val part5Count: Int = 5,
    val part6UnitCount: Int = 1,
    val part7UnitCount: Int = 2,
    val durationSeconds: Int = 900,
    val specificUnitId: String? = null
) {
    init {
        require(durationSeconds > 0) { "durationSeconds must be positive" }
    }

    companion object {
        val QUICK_MIXED = ReadingExamConfig(
            title = "綜合限時模擬測驗（Part 5–7）",
            partFilter = null,
            part5Count = 5,
            part6UnitCount = 1,
            part7UnitCount = 2,
            durationSeconds = 900 // 15 minutes
        )

        val PART5_TIMED = ReadingExamConfig(
            title = "Part 5 限時衝刺測驗",
            partFilter = ToeicReadingPart.PART5,
            part5Count = 15,
            part6UnitCount = 0,
            part7UnitCount = 0,
            durationSeconds = 480 // 8 minutes
        )

        val PART6_TIMED = ReadingExamConfig(
            title = "Part 6 段落限時測驗",
            partFilter = ToeicReadingPart.PART6,
            part5Count = 0,
            part6UnitCount = 2,
            part7UnitCount = 0,
            durationSeconds = 360 // 6 minutes
        )

        val PART7_TIMED = ReadingExamConfig(
            title = "Part 7 多篇限時測驗",
            partFilter = ToeicReadingPart.PART7,
            part5Count = 0,
            part6UnitCount = 0,
            part7UnitCount = 3,
            durationSeconds = 840 // 14 minutes
        )

        fun forUnit(
            unit: ReadingUnit,
            secondsPerQuestion: Int = 55,
            minDurationSeconds: Int = 120
        ): ReadingExamConfig {
            val computed = (unit.questions.size * secondsPerQuestion).coerceAtLeast(minDurationSeconds)
            return ReadingExamConfig(
                title = "${unit.part.shortTitle} 限時測驗・${unit.title}",
                partFilter = unit.part,
                part5Count = 0,
                part6UnitCount = if (unit.part == ToeicReadingPart.PART6) 1 else 0,
                part7UnitCount = if (unit.part == ToeicReadingPart.PART7) 1 else 0,
                durationSeconds = computed,
                specificUnitId = unit.id
            )
        }
    }
}

data class ReadingExamPartResult(
    val part: ToeicReadingPart,
    val totalCount: Int,
    val answeredCount: Int,
    val correctCount: Int
) {
    val accuracyPercentage: Int
        get() = if (totalCount <= 0) 0 else ((correctCount.toDouble() / totalCount) * 100.0).toInt()
}

data class ReadingExamUiState(
    val config: ReadingExamConfig,
    val questions: List<ReadingQuestion> = emptyList(),
    val questionPassagesMap: Map<String, List<ReadingPassage>> = emptyMap(),
    val questionUnitIdMap: Map<String, String> = emptyMap(),
    val currentQuestionIndex: Int = 0,
    val activePassageIndex: Int = 0,
    val selectedOptions: Map<String, Int> = emptyMap(),
    val startTimeMs: Long = 0L,
    val endTimeMs: Long = 0L,
    val remainingSeconds: Int = config.durationSeconds,
    val elapsedSeconds: Int = 0,
    val isSubmitted: Boolean = false,
    val isAutoSubmitted: Boolean = false,
    val isReviewingDetails: Boolean = false,
    val showSubmitConfirmation: Boolean = false,
    val showExitConfirmation: Boolean = false,
    val showTranslationInReview: Boolean = false
) {
    val currentQuestion: ReadingQuestion?
        get() = questions.getOrNull(currentQuestionIndex)

    val currentPassages: List<ReadingPassage>
        get() {
            val qid = currentQuestion?.id ?: return emptyList()
            return questionPassagesMap[qid].orEmpty()
        }

    val currentSelectedOption: Int?
        get() = currentQuestion?.let { selectedOptions[it.id] }

    val answeredCount: Int
        get() = questions.count { it.id in selectedOptions }

    val unansweredCount: Int
        get() = (questions.size - answeredCount).coerceAtLeast(0)

    val correctCount: Int
        get() = questions.count { q -> selectedOptions[q.id] == q.correctAnswer }

    val scorePercentage: Int
        get() = if (questions.isEmpty()) 0 else ((correctCount.toDouble() / questions.size) * 100.0).toInt()

    val hasNext: Boolean
        get() = currentQuestionIndex < questions.lastIndex

    val hasPrevious: Boolean
        get() = currentQuestionIndex > 0

    val isLowTimeWarning: Boolean
        get() = !isSubmitted && remainingSeconds in 1..60

    val formattedRemainingTime: String
        get() {
            val clamped = remainingSeconds.coerceAtLeast(0)
            val mins = clamped / 60
            val secs = clamped % 60
            return "%02d:%02d".format(mins, secs)
        }

    val formattedElapsedTime: String
        get() {
            val clamped = elapsedSeconds.coerceAtLeast(0)
            val mins = clamped / 60
            val secs = clamped % 60
            return "%02d:%02d".format(mins, secs)
        }

    val partBreakdown: List<ReadingExamPartResult>
        get() = ToeicReadingPart.entries.mapNotNull { part ->
            val partQs = questions.filter { it.part == part }
            if (partQs.isEmpty()) {
                null
            } else {
                ReadingExamPartResult(
                    part = part,
                    totalCount = partQs.size,
                    answeredCount = partQs.count { it.id in selectedOptions },
                    correctCount = partQs.count { selectedOptions[it.id] == it.correctAnswer }
                )
            }
        }
}
