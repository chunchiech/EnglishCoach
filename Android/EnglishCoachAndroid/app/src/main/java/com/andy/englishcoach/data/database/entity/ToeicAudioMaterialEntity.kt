package com.andy.englishcoach.data.database.entity

import androidx.room.ColumnInfo
import androidx.room.Entity
import androidx.room.Index
import androidx.room.PrimaryKey

/**
 * Shared audio material / dialogue transcript entity for TOEIC Listening Part 3 & Part 4.
 * Prevents redundant duplication of long scripts and audio files across multiple sub-questions.
 */
@Entity(
    tableName = "toeic_audio_materials",
    indices = [
        Index(value = ["part"])
    ]
)
data class ToeicAudioMaterialEntity(
    @PrimaryKey
    @ColumnInfo(name = "id")
    val id: String,

    @ColumnInfo(name = "part")
    val part: String,

    @ColumnInfo(name = "title")
    val title: String,

    @ColumnInfo(name = "context_description")
    val contextDescription: String? = null,

    @ColumnInfo(name = "audio_script")
    val audioScript: String,

    @ColumnInfo(name = "script_translation")
    val scriptTranslation: String,

    @ColumnInfo(name = "audio_file_name")
    val audioFileName: String? = null,

    @ColumnInfo(name = "audio_duration_ms")
    val audioDurationMs: Long = 0L,

    @ColumnInfo(name = "created_at")
    val createdAt: Long = System.currentTimeMillis()
)
