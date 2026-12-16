package com.andy.englishcoach.ui.toeic

import com.andy.englishcoach.data.model.toeic.ToeicPart

/**
 * Summary for a specific TOEIC Part on the hub landing page.
 */
data class ToeicPartSummary(
    val part: ToeicPart,
    val totalQuestions: Int = 0,
    val remainingQuota: Int = 0,
    val bonusQuota: Int = 0,
    val unlockedCount: Int = 0,
    val isPremium: Boolean = false,
    val canPractice: Boolean = false
) {
    val totalAvailablePractice: Int
        get() = if (isPremium) Int.MAX_VALUE else (remainingQuota + bonusQuota)
}

/**
 * Detailed item for the selected Part's list (photograph, question, or dialogue/talk group).
 * Used to populate the material list under the Segmented Part selector.
 */
data class ToeicHubItem(
    val id: String,
    val part: ToeicPart,
    val title: String,
    val subtitle: String,
    val tag: String,
    val imageName: String? = null,
    val isUnlocked: Boolean = false,
    val canAccess: Boolean = false,
    val questionCount: Int = 1,
    val targetIndex: Int = 0
)

/**
 * UI State for the TOEIC Listening Hub landing screen.
 * Aligned with iOS TOEICListeningHomeView.
 */
data class ToeicListeningHubUiState(
    val isPremium: Boolean = false,
    val selectedPart: ToeicPart = ToeicPart.PART1,
    val partSummaries: List<ToeicPartSummary> = emptyList(),
    val itemsForSelectedPart: List<ToeicHubItem> = emptyList(),
    val totalQuestionBankCount: Int = 0,
    val totalUnlockedCount: Int = 0,
    val totalRemainingQuota: Int = 0,
    val bonusQuota: Int = 0,
    val isLoading: Boolean = false,
    val errorMessage: String? = null
)
