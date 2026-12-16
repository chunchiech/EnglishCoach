package com.andy.englishcoach.data.database.entity

import androidx.room.ColumnInfo
import androidx.room.Entity
import androidx.room.ForeignKey
import androidx.room.Index
import androidx.room.PrimaryKey
import com.andy.englishcoach.data.model.toeic.ToeicPart

/**
 * Entity representing a lawfully unlocked TOEIC question.
 * Once unlocked, the question is permanently free to review and practice.
 */
@Entity(
    tableName = "toeic_unlocked_questions",
    foreignKeys = [
        ForeignKey(
            entity = ToeicQuestionEntity::class,
            parentColumns = ["id"],
            childColumns = ["question_id"],
            onDelete = ForeignKey.CASCADE
        )
    ],
    indices = [
        Index(value = ["part"]),
        Index(value = ["unlocked_at_ms"])
    ]
)
data class ToeicUnlockedQuestionEntity(
    @PrimaryKey
    @ColumnInfo(name = "question_id")
    val questionId: String,

    @ColumnInfo(name = "part")
    val part: String,

    @ColumnInfo(name = "unlocked_at_ms")
    val unlockedAtMs: Long = System.currentTimeMillis()
) {
    val toeicPart: ToeicPart
        get() = ToeicPart.fromId(part)
}
