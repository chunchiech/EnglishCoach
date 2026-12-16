package com.andy.englishcoach.ui.dashboard

import com.andy.englishcoach.billing.DailyTargetPolicy
import com.andy.englishcoach.data.model.ToeicTarget

enum class DashboardCtaAction {
    START_LEARNING,
    START_QUIZ,
    NAVIGATE_REVIEW,
    COMPLETED
}

data class DashboardUiState(
    val greeting: String = "早安",
    val targetLevel: ToeicTarget = ToeicTarget.BASIC,
    val todayProgress: Float = 0f,
    val todayWordsCompletedCount: Int = 0,
    val maxWordsCount: Int = 10,
    val todayQuizCompletedCount: Int = 0,
    val maxQuizCount: Int = 10,
    val remainingVoiceTranslations: Int = 10,
    val maxVoiceTranslations: Int = 10,
    val dailyPracticeQuotaUsed: Int = 0,
    val maxPracticeQuota: Int = 10,
    val isDailyLimitReached: Boolean = false,
    val isLearningCompleted: Boolean = false,
    val isQuizCompleted: Boolean = false,
    val ctaTitle: String = "開始今日練習",
    val ctaAction: DashboardCtaAction = DashboardCtaAction.START_LEARNING,
    val learnedWords: Int = 0,
    val totalWords: Int = 0,
    val accuracy: Double? = null,
    val totalAttempts: Int = 0,
    val totalCorrect: Int = 0,
    val totalWrong: Int = 0,
    val reviewCount: Int = 0,
    val isPremium: Boolean = false,
    val currentEntitlement: com.andy.englishcoach.billing.PremiumEntitlement = com.andy.englishcoach.billing.PremiumEntitlement.Free,
    val isLoading: Boolean = false,
    val dailyTarget: Int = 10,
    val showDailyTargetSheet: Boolean = false,
    val availableDailyTargets: List<Int> = DailyTargetPolicy.Premium.allowedTargets,
    val legacyAccuracy: Double? = null,
    val legacyTotalAttempts: Int = 0,
    val legacyCorrectCount: Int = 0,
    val legacyWrongCount: Int = 0,
    val studyStreakDays: Int = 0,
    val totalCoreVocabularyCount: Int = 3600,
    val canClaimDailyComboReward: Boolean = false,
    val hasClaimedDailyComboReward: Boolean = false,
    val isChristmasSeason: Boolean = false,
    val isReadingUnlockedPermanently: Boolean = false
) {
    val isUnlimitedTarget: Boolean get() = dailyTarget == DailyTargetPolicy.UNLIMITED_TARGET
    val dailyTargetText: String
        get() = if (isUnlimitedTarget) "不限" else "${dailyTarget} 題"

    val hasQuizRecords: Boolean get() = totalAttempts > 0 && accuracy != null

    val accuracyDisplayText: String
        get() = if (hasQuizRecords && accuracy != null) {
            String.format(java.util.Locale.US, "%.1f%%", accuracy)
        } else {
            "--"
        }

    val accuracySubTitle: String
        get() = if (hasQuizRecords) "正式測驗總體正確率" else "尚無測驗紀錄"

    val hasLegacyStats: Boolean get() = legacyTotalAttempts > 0 && legacyAccuracy != null

    val legacyAccuracyDisplayText: String
        get() = if (hasLegacyStats && legacyAccuracy != null) {
            String.format(java.util.Locale.US, "%.1f%%", legacyAccuracy)
        } else {
            "--"
        }
}
