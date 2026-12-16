package com.andy.englishcoach.data.database.entity

import androidx.room.ColumnInfo
import androidx.room.Entity
import androidx.room.ForeignKey
import androidx.room.Index
import androidx.room.PrimaryKey
import com.andy.englishcoach.data.model.toeic.ToeicPart

/**
 * Unified Room entity for TOEIC Listening questions (Part 1, Part 2, Part 3, and Part 4).
 * Single unified table avoids duplicating schemas across the four parts while supporting
 * specific fields such as imageName (Part 1) and materialId (Part 3 & 4 shared transcripts).
 */
@Entity(
    tableName = "toeic_questions",
    foreignKeys = [
        ForeignKey(
            entity = ToeicAudioMaterialEntity::class,
            parentColumns = ["id"],
            childColumns = ["material_id"],
            onDelete = ForeignKey.SET_NULL
        )
    ],
    indices = [
        Index(value = ["part"]),
        Index(value = ["material_id"])
    ]
)
data class ToeicQuestionEntity(
    @PrimaryKey
    @ColumnInfo(name = "id")
    val id: String,

    @ColumnInfo(name = "part")
    val part: String,

    @ColumnInfo(name = "material_id")
    val materialId: String? = null,

    @ColumnInfo(name = "image_name")
    val imageName: String? = null,

    @ColumnInfo(name = "audio_script")
    val audioScript: String,

    @ColumnInfo(name = "audio_file_name")
    val audioFileName: String? = null,

    @ColumnInfo(name = "prompt")
    val prompt: String,

    @ColumnInfo(name = "options")
    val options: List<String>,

    @ColumnInfo(name = "correct_answer")
    val correctAnswer: Int,

    @ColumnInfo(name = "prompt_translation")
    val promptTranslation: String,

    @ColumnInfo(name = "options_translation")
    val optionsTranslation: List<String>,

    @ColumnInfo(name = "script_translation")
    val scriptTranslation: String,

    @ColumnInfo(name = "key_clue")
    val keyClue: String,

    @ColumnInfo(name = "option_explanations")
    val optionExplanations: List<String>,

    @ColumnInfo(name = "difficulty")
    val difficulty: Int = 1,

    @ColumnInfo(name = "tags")
    val tags: List<String> = emptyList(),

    @ColumnInfo(name = "question_order")
    val questionOrder: Int = 0,

    @ColumnInfo(name = "version")
    val version: Int = 1,

    @ColumnInfo(name = "is_enabled")
    val isEnabled: Boolean = true
) {
    val toeicPart: ToeicPart
        get() = ToeicPart.fromId(part)
}
