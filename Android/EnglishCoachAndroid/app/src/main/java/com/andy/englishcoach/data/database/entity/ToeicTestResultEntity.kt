package com.andy.englishcoach.data.database.entity

import androidx.room.ColumnInfo
import androidx.room.Entity
import androidx.room.Index
import androidx.room.PrimaryKey
import com.andy.englishcoach.data.model.toeic.ToeicPart
import com.andy.englishcoach.data.model.toeic.ToeicPracticeMode

/**
 * Entity storing practice and test history records for TOEIC listening.
 * Replaces iOS UserDefaults TOEICTestHistoryManager with durable Room persistence.
 */
@Entity(
    tableName = "toeic_test_results",
    indices = [
        Index(value = ["part"]),
        Index(value = ["timestamp_ms"])
    ]
)
data class ToeicTestResultEntity(
    @PrimaryKey
    @ColumnInfo(name = "id")
    val id: String,

    @ColumnInfo(name = "part")
    val part: String,

    @ColumnInfo(name = "mode")
    val mode: String,

    @ColumnInfo(name = "total_count")
    val totalCount: Int,

    @ColumnInfo(name = "correct_count")
    val correctCount: Int,

    @ColumnInfo(name = "timestamp_ms")
    val timestampMs: Long = System.currentTimeMillis(),

    @ColumnInfo(name = "answers_json")
    val answersJson: String = "{}"
) {
    val scorePercentage: Int
        get() = if (totalCount > 0) ((correctCount.toDouble() / totalCount) * 100).toInt() else 0

    val toeicPart: ToeicPart
        get() = ToeicPart.fromId(part)

    val practiceMode: ToeicPracticeMode
        get() = ToeicPracticeMode.fromId(mode)
}
