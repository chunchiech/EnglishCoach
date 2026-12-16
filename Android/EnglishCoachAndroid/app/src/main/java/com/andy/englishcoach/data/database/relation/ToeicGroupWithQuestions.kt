package com.andy.englishcoach.data.database.relation

import androidx.room.Embedded
import androidx.room.Relation
import com.andy.englishcoach.data.database.entity.ToeicAudioMaterialEntity
import com.andy.englishcoach.data.database.entity.ToeicQuestionEntity

/**
 * 1-to-N relationship mapping a shared audio material to all its associated questions.
 * Used for Part 3 & Part 4 question groups.
 */
data class ToeicGroupWithQuestions(
    @Embedded
    val material: ToeicAudioMaterialEntity,

    @Relation(
        parentColumn = "id",
        entityColumn = "material_id"
    )
    val questions: List<ToeicQuestionEntity> = emptyList()
)
