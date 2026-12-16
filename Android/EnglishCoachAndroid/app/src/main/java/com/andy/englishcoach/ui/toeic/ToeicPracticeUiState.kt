package com.andy.englishcoach.ui.toeic

import com.andy.englishcoach.audio.ToeicAudioPlaybackState
import com.andy.englishcoach.audio.ToeicScriptSentence
import com.andy.englishcoach.audio.ToeicScriptSentenceParser
import com.andy.englishcoach.data.database.entity.ToeicAudioMaterialEntity
import com.andy.englishcoach.data.database.entity.ToeicQuestionEntity
import com.andy.englishcoach.data.model.toeic.ToeicPart

/**
 * Encapsulates a single practice item with optional audio material and group context.
 */
data class ToeicPracticeItem(
    val question: ToeicQuestionEntity,
    val material: ToeicAudioMaterialEntity? = null,
    val groupIndex: Int = 0,
    val totalInGroup: Int = 1,
    val questionIndexInGroup: Int = 1
)

/**
 * UI State for TOEIC Listening practice interface.
 */
data class ToeicPracticeUiState(
    val part: ToeicPart = ToeicPart.PART1,
    val items: List<ToeicPracticeItem> = emptyList(),
    val currentIndex: Int = 0,
    val selectedOption: Int? = null,
    val isAnswerSubmitted: Boolean = false,
    val isCorrect: Boolean? = null,
    val isCurrentQuestionUnlocked: Boolean = false,
    val showQuotaExhaustedDialog: Boolean = false,
    val playbackState: ToeicAudioPlaybackState = ToeicAudioPlaybackState(),
    val isCompleted: Boolean = false,
    val scoreCorrectCount: Int = 0,
    val scoreTotalAnswered: Int = 0,
    val remainingQuota: Int = 0,
    val isPremium: Boolean = false,
    val isLoading: Boolean = false,
    val errorMessage: String? = null
) {
    val currentItem: ToeicPracticeItem?
        get() = items.getOrNull(currentIndex)

    val currentQuestion: ToeicQuestionEntity?
        get() = currentItem?.question

    val currentMaterial: ToeicAudioMaterialEntity?
        get() = currentItem?.material

    val totalCount: Int
        get() = items.size

    val hasNext: Boolean
        get() = currentIndex < items.size - 1

    val hasPrevious: Boolean
        get() = currentIndex > 0

    val currentSentences: List<ToeicScriptSentence>
        get() {
            val item = currentItem ?: return emptyList()
            val script = item.material?.audioScript ?: item.question.audioScript
            val defaultSpeaker = if (part == ToeicPart.PART4 && item.material != null) "講者" else null
            return ToeicScriptSentenceParser.parse(script, defaultSpeakerLabel = defaultSpeaker)
        }
}
