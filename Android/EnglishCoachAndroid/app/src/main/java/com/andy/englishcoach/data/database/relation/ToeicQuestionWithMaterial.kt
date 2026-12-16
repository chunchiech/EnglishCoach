package com.andy.englishcoach.data.database.relation

import androidx.room.Embedded
import androidx.room.Relation
import com.andy.englishcoach.data.database.entity.ToeicAudioMaterialEntity
import com.andy.englishcoach.data.database.entity.ToeicQuestionEntity

/**
 * 1-to-1 / N-to-1 relationship mapping a TOEIC question to its optional parent audio material.
 */
data class ToeicQuestionWithMaterial(
    @Embedded
    val question: ToeicQuestionEntity,

    @Relation(
        parentColumn = "material_id",
        entityColumn = "id"
    )
    val material: ToeicAudioMaterialEntity? = null
)
