package com.andy.englishcoach.data.sm2

import java.time.LocalDate
import java.time.format.DateTimeFormatter
import kotlin.math.round

/**
 * State representing SM-2 parameters for a word.
 */
data class SM2State(
    val easinessFactor: Double = 2.5,
    val intervalDays: Int = 0,
    val repetitionCount: Int = 0,
    val nextReviewDate: String? = null
) {
    companion object {
        val INITIAL = SM2State()
    }
}

/**
 * Calculation result containing updated SM-2 parameters.
 */
data class SM2Result(
    val easinessFactor: Double,
    val intervalDays: Int,
    val repetitionCount: Int,
    val nextReviewDate: String
)

/**
 * Pure Kotlin implementation of the SuperMemo 2 (SM-2) spaced repetition algorithm.
 * 100% parity with EnglishCoach iOS implementation in DatabaseManager.swift:
 * - isCorrect == true  -> q = 4
 * - isCorrect == false -> q = 1
 * - q < 3 resets interval to 1 and repetition count to 0
 * - q >= 3 sets interval to 1 (rep 0), 6 (rep 1), round(interval * EF) (rep >= 2), and increments repCount
 * - EF' = EF + (0.1 - (5 - q) * (0.08 + (5 - q) * 0.02)), clamped to minimum 1.3
 * - nextReviewDate = reviewDate + interval days (formatted as yyyy-MM-dd)
 */
object SM2Engine {

    val DATE_FORMATTER: DateTimeFormatter = DateTimeFormatter.ofPattern("yyyy-MM-dd")

    const val MIN_EASINESS_FACTOR: Double = 1.3
    const val DEFAULT_EASINESS_FACTOR: Double = 2.5
    const val MAX_INTERVAL_DAYS: Int = 36500
    const val MAX_REPETITION_COUNT: Int = 10000

    /**
     * Updates SM-2 state based on boolean correctness (matching iOS updateSM2).
     */
    fun calculate(
        currentState: SM2State,
        isCorrect: Boolean,
        reviewDate: LocalDate = LocalDate.now()
    ): SM2Result {
        val q = if (isCorrect) 4 else 1
        return calculate(currentState, q, reviewDate)
    }

    /**
     * Updates SM-2 state based on raw quality rating (0..5).
     * Mirrors iOS DatabaseManager.swift defensive bounds:
     * - Invalid / non-finite EF falls back to DEFAULT_EASINESS_FACTOR (2.5)
     * - repCount >= 2 uses max(1, interval) * EF with non-finite protection
     * - interval clamped to [1, 36500] and repCount clamped to [0, 10000]
     */
    fun calculate(
        currentState: SM2State,
        quality: Int,
        reviewDate: LocalDate = LocalDate.now()
    ): SM2Result {
        var repCount = currentState.repetitionCount.coerceIn(0, MAX_REPETITION_COUNT)
        var interval = currentState.intervalDays.coerceAtLeast(0)
        var ef = if (currentState.easinessFactor.isFinite() && currentState.easinessFactor > 0.0) {
            currentState.easinessFactor
        } else {
            DEFAULT_EASINESS_FACTOR
        }

        if (quality < 3) {
            repCount = 0
            interval = 1
        } else {
            interval = when (repCount) {
                0 -> 1
                1 -> 6
                else -> {
                    val rawInterval = maxOf(1, interval).toDouble() * ef
                    if (rawInterval.isFinite()) {
                        round(rawInterval).toLong().coerceIn(1L, MAX_INTERVAL_DAYS.toLong()).toInt()
                    } else {
                        MAX_INTERVAL_DAYS
                    }
                }
            }
            repCount += 1
        }

        val qDouble = quality.coerceIn(0, 5).toDouble()
        ef += (0.1 - (5.0 - qDouble) * (0.08 + (5.0 - qDouble) * 0.02))
        if (!ef.isFinite() || ef < MIN_EASINESS_FACTOR) {
            ef = MIN_EASINESS_FACTOR
        }

        val safeInterval = interval.coerceIn(1, MAX_INTERVAL_DAYS)
        val safeRepCount = repCount.coerceIn(0, MAX_REPETITION_COUNT)
        val nextDate = reviewDate.plusDays(safeInterval.toLong()).format(DATE_FORMATTER)

        return SM2Result(
            easinessFactor = ef,
            intervalDays = safeInterval,
            repetitionCount = safeRepCount,
            nextReviewDate = nextDate
        )
    }
}
