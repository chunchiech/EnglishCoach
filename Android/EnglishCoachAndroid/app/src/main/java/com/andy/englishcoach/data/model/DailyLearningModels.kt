package com.andy.englishcoach.data.model

/**
 * Domain model representing a daily learning session.
 */
data class DailyLearningSession(
    val target: ToeicTarget,
    val date: String,
    val words: List<Word>,
    val isCompleted: Boolean
)

/**
 * Continuous vocabulary auto-play state (M10).
 * - OFF: continuous mode disabled (single auto-speak of the current word still follows Settings).
 * - PLAYING: word -> example -> next card chain driven exclusively by TTS onDone callbacks.
 * - PAUSED: chain suspended (user pause, manual speak, leaving screen, error, or end reached).
 */
enum class VocabularyAutoPlayState { OFF, PLAYING, PAUSED }

/** Which part of the current card is (or was last) being pronounced. */
enum class VocabularyPlaybackPhase { IDLE, WORD, EXAMPLE }

/**
 * UI State for the Daily Learning screen.
 */
data class DailyLearningUiState(
    val target: ToeicTarget = ToeicTarget.BASIC,
    val words: List<Word> = emptyList(),
    val currentIndex: Int = 0,
    val isCardFlipped: Boolean = false,
    val isLoading: Boolean = true,
    val isCompleted: Boolean = false,
    val isTierCompleted: Boolean = false,
    val isPremium: Boolean = false,
    val canClaimRewardedCombo: Boolean = false,
    val hasClaimedRewardedCombo: Boolean = false,
    val showComboUnlockedPrompt: Boolean = false,
    val isExtraSession: Boolean = false,
    val errorMessage: String? = null,
    val autoPlayState: VocabularyAutoPlayState = VocabularyAutoPlayState.OFF,
    val playbackPhase: VocabularyPlaybackPhase = VocabularyPlaybackPhase.IDLE,
    /** Text currently being spoken by TTS for this screen (null when silent). */
    val speakingText: String? = null,
    /** True when continuous auto-play paused itself because the last card finished. */
    val autoPlayReachedEnd: Boolean = false,
    val autoPlayMessage: String? = null
) {
    val isAutoPlayActive: Boolean
        get() = autoPlayState == VocabularyAutoPlayState.PLAYING

    val isWordSpeaking: Boolean
        get() = speakingText != null && speakingText == currentWord?.word?.trim()

    val isExampleSpeaking: Boolean
        get() = speakingText != null && speakingText == currentWord?.example?.trim()

    val currentWord: Word?
        get() = if (currentIndex in words.indices) words[currentIndex] else null

    val totalWords: Int
        get() = words.size

    val isFirstCard: Boolean
        get() = currentIndex == 0

    val isLastCard: Boolean
        get() = words.isNotEmpty() && currentIndex == words.size - 1

    val progressFraction: Float
        get() = if (words.isEmpty()) 0f else (currentIndex + 1).toFloat() / words.size.toFloat()

    val completedPercentage: Int
        get() = if (words.isEmpty()) 0 else ((currentIndex.toFloat() / words.size.toFloat()) * 100).toInt()
}
