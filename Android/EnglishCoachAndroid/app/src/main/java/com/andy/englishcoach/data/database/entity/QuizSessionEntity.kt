package com.andy.englishcoach.data.database.entity

import androidx.room.ColumnInfo
import androidx.room.Entity
import androidx.room.Index
import androidx.room.PrimaryKey

/**
 * Entity representing an immutable record of an officially completed vocabulary quiz session
 * (Daily Quiz or Review Quiz).
 *
 * Guarantees:
 * - Room-backed source of truth for official quiz history.
 * - Decouples official quiz accuracy metrics from per-word SM-2 learning progress.
 * - Onboarding placement tests are never inserted into this table.
 */
@Entity(
    tableName = "quiz_sessions",
    indices = [
        Index(value = ["quiz_type"]),
        Index(value = ["date"]),
        Index(value = ["timestamp_ms"]),
        Index(value = ["level_id"]),
        Index(value = ["level_id", "quiz_type"])
    ]
)
data class QuizSessionEntity(
    @PrimaryKey
    @ColumnInfo(name = "id")
    val id: String,

    @ColumnInfo(name = "quiz_type")
    val quizType: String,

    @ColumnInfo(name = "timestamp_ms")
    val timestampMs: Long = System.currentTimeMillis(),

    @ColumnInfo(name = "date")
    val date: String,

    @ColumnInfo(name = "correct_count")
    val correctCount: Int,

    @ColumnInfo(name = "wrong_count")
    val wrongCount: Int,

    @ColumnInfo(name = "total_count")
    val totalCount: Int,

    @ColumnInfo(name = "level_id")
    val levelId: String? = null
) {
    init {
        require(correctCount >= 0) { "correctCount must be non-negative" }
        require(wrongCount >= 0) { "wrongCount must be non-negative" }
        require(totalCount >= 0) { "totalCount must be non-negative" }
    }

    val accuracyPercentage: Double
        get() = if (totalCount > 0) (correctCount.toDouble() / totalCount.toDouble()) * 100.0 else 0.0

    companion object {
        const val TYPE_DAILY_QUIZ = "DAILY_QUIZ"
        const val TYPE_REVIEW_QUIZ = "REVIEW_QUIZ"
        const val TYPE_LEGACY_MIGRATION = "LEGACY_MIGRATION"
    }
}
