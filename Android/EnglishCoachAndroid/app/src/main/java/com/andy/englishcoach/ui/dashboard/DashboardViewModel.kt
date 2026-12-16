package com.andy.englishcoach.ui.dashboard

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.andy.englishcoach.billing.DailyTargetPolicy
import com.andy.englishcoach.billing.DefaultBillingRepository
import com.andy.englishcoach.billing.PremiumEntitlementProvider
import com.andy.englishcoach.data.database.EnglishCoachDatabase
import com.andy.englishcoach.data.model.ToeicTarget
import com.andy.englishcoach.data.preference.DailyLearningPreferences
import com.andy.englishcoach.data.preference.InMemorySettingsPreferences
import com.andy.englishcoach.data.preference.SettingsPreferences
import com.andy.englishcoach.data.preference.SharedPreferencesDailyLearningPreferences
import com.andy.englishcoach.data.repository.DailyLearningRepository
import com.andy.englishcoach.data.repository.QuizRepository
import com.andy.englishcoach.data.repository.ReviewRepository
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.time.Clock
import java.time.LocalTime

/**
 * ViewModel for the EnglishCoach Home / Dashboard Hub.
 * Coordinates target level selection, daily goal status, quota tracking,
 * learning statistics, and review center integration.
 * Source of truth: iOS DashboardView.swift & DailyPracticeManager.swift.
 */
class DashboardViewModel(
    private val learningRepository: DailyLearningRepository,
    private val quizRepository: QuizRepository,
    private val reviewRepository: ReviewRepository,
    private val preferences: DailyLearningPreferences,
    private val database: EnglishCoachDatabase,
    private val clock: Clock = Clock.systemDefaultZone(),
    private val entitlementProvider: PremiumEntitlementProvider = DefaultBillingRepository(),
    private val settingsPreferences: SettingsPreferences = InMemorySettingsPreferences(),
    private val voiceTranslationUsageManager: com.andy.englishcoach.translation.usage.VoiceTranslationUsageManager? = null,
    private val studyStreakManager: com.andy.englishcoach.data.preference.StudyStreakManager? = null,
    private val christmasThemeManager: com.andy.englishcoach.christmas.ChristmasThemeManager? = null
) : ViewModel() {

    private val _uiState = MutableStateFlow(DashboardUiState(isLoading = true))
    val uiState: StateFlow<DashboardUiState> = _uiState.asStateFlow()

    init {
        refresh()
        viewModelScope.launch {
            entitlementProvider.entitlement.collect {
                refresh()
            }
        }
    }

    fun setTargetLevel(target: ToeicTarget) {
        learningRepository.setUserTargetLevel(target)
        refresh()
    }

    /**
     * iOS parity: Free users tapping 750+ / 860+ are gated to Paywall.
     * Returns true if level was changed, false if Paywall should be presented.
     */
    fun selectTargetLevelWithGate(target: ToeicTarget): Boolean {
        if (!entitlementProvider.isPremium && target != ToeicTarget.BASIC) {
            return false
        }
        learningRepository.setUserTargetLevel(target)
        preferences.clearDailyCache()
        refresh()
        return true
    }

    fun selectDailyTarget(target: Int): Boolean {
        val isPremium = entitlementProvider.isPremium
        val policy = DailyTargetPolicy.forIsPremium(isPremium)
        if (!policy.isTargetAllowed(target)) {
            return false
        }
        settingsPreferences.setDailyTarget(target)

        val today = learningRepository.getTodayDateString()
        val practiceDate = preferences.getDailyPracticeDate()
        val todayCompletedCount = if (practiceDate == today) preferences.getDailyPracticeCount() else 0

        // If target is greater than what has been completed, or target is unlimited:
        // Clear completion dates so the remaining new words can be learned and quizzed
        if (target == DailyTargetPolicy.UNLIMITED_TARGET || target > todayCompletedCount) {
            preferences.setLearningCompletedDate("")
            preferences.setQuizCompletedDate("")
        }

        refresh()
        return true
    }

    fun setDailyTargetSheetVisible(visible: Boolean) {
        _uiState.update { it.copy(showDailyTargetSheet = visible) }
    }

    fun refresh() {
        viewModelScope.launch {
            val newState = withContext(Dispatchers.IO) {
                calculateDashboardState()
            }
            _uiState.update { current ->
                newState.copy(showDailyTargetSheet = current.showDailyTargetSheet)
            }
        }
    }

    fun refreshSync(): DashboardUiState {
        val newState = calculateDashboardState()
        _uiState.update { current ->
            newState.copy(showDailyTargetSheet = current.showDailyTargetSheet)
        }
        return newState
    }

    fun calculateDashboardState(): DashboardUiState {
        val target = learningRepository.getUserTargetLevel()
        val today = learningRepository.getTodayDateString()

        // Greeting based on current time
        val hour = LocalTime.now(clock).hour
        val greeting = when {
            hour < 12 -> "早安"
            hour < 18 -> "午安"
            else -> "晚安"
        }

        val isPremium = entitlementProvider.isPremium
        val policy = DailyTargetPolicy.forIsPremium(isPremium)
        val dailyTarget = policy.coerceTarget(settingsPreferences.getDailyTarget())
        val isUnlimited = dailyTarget == DailyTargetPolicy.UNLIMITED_TARGET
        val maxPracticeQuota = SharedPreferencesDailyLearningPreferences.DEFAULT_MAX_FREE_DAILY_QUESTIONS

        val effectiveLimit = if (isUnlimited) DailyLearningRepository.UNLIMITED_BATCH_SIZE else dailyTarget
        val todayWords = learningRepository.getTodayWords(target = target, limit = effectiveLimit)
        val reviewCount = reviewRepository.getReviewCount(date = today, targetLevel = target)

        // Quota & Quiz counts
        val practiceDate = preferences.getDailyPracticeDate()
        val dailyPracticeQuotaUsed = if (practiceDate == today) preferences.getDailyPracticeCount() else 0
        val isDailyLimitReached = if (isPremium) {
            if (isUnlimited) false else dailyPracticeQuotaUsed >= dailyTarget
        } else {
            dailyPracticeQuotaUsed >= maxPracticeQuota
        }

        val isQuizCompleted = quizRepository.isTodayQuizCompleted()
        val isLearningCompleted = learningRepository.isTodayLearningCompleted()

        val todayProgress = when {
            isUnlimited -> if (dailyPracticeQuotaUsed > 0) 1f else 0f
            dailyTarget > 0 -> (dailyPracticeQuotaUsed.toFloat() / dailyTarget.toFloat()).coerceIn(0f, 1f)
            else -> 0f
        }

        val recordedWordsCount = preferences.getDailyCompletedWordsCount(today)
        val todayWordsCompletedCount = if (isLearningCompleted) {
            effectiveLimit
        } else {
            maxOf(
                minOf(recordedWordsCount, effectiveLimit),
                if (todayProgress > 0) minOf(dailyPracticeQuotaUsed, effectiveLimit) else 0
            )
        }
        val maxWordsCount = if (isUnlimited) DailyTargetPolicy.UNLIMITED_TARGET else dailyTarget

        val remainingVoice = voiceTranslationUsageManager?.remainingFreeTranslations ?: 10
        val maxVoice = voiceTranslationUsageManager?.effectiveDailyFreeLimit ?: 10

        val todayQuizCompletedCount = if (isUnlimited) {
            dailyPracticeQuotaUsed
        } else {
            minOf(dailyPracticeQuotaUsed, dailyTarget)
        }

        val maxQuizCount = if (isUnlimited) DailyTargetPolicy.UNLIMITED_TARGET else dailyTarget

        // Vocabulary & Progress Statistics
        val totalWords = database.vocabularyDao().countWordsByLevel(target.rawLevel)
        val unlearnedCount = database.vocabularyDao().countUnlearnedWordsByLevel(target.rawLevel)
        val learnedWords = maxOf(0, totalWords - unlearnedCount)
        val totalCoreWords = runCatching { database.vocabularyDao().countWords() }.getOrDefault(3600).takeIf { it > 0 } ?: 3600
        val streakDays = studyStreakManager?.refreshCurrentStreak() ?: 0

        // Official quiz accuracy scoped strictly to current TOEIC level
        var totalCorrect = 0
        var totalWrong = 0
        var totalAttempts = 0
        var hasValidAttempts = false
        try {
            val summary = database.quizSessionDao().getOfficialAccuracySummaryByLevel(target.rawLevel)
            if (summary.sessionCount > 0 && summary.totalAttempts > 0) {
                totalCorrect = summary.totalCorrect
                totalWrong = summary.totalWrong
                totalAttempts = summary.totalAttempts
                hasValidAttempts = true
            }
        } catch (_: Exception) {
            // Table may be empty or uninitialized in test scenarios
        }

        val accuracy: Double? = if (hasValidAttempts && totalAttempts > 0) {
            (totalCorrect.toDouble() / totalAttempts.toDouble()) * 100.0
        } else {
            null
        }

        // Legacy historical statistics (isolated from official quiz accuracy)
        var legacyCorrect = 0
        var legacyWrong = 0
        var legacyAttempts = 0
        var hasLegacyData = false
        try {
            val legacySummary = database.quizSessionDao().getLegacyAccuracySummary()
            if (legacySummary.sessionCount > 0 && legacySummary.totalAttempts > 0) {
                legacyCorrect = legacySummary.totalCorrect
                legacyWrong = legacySummary.totalWrong
                legacyAttempts = legacySummary.totalAttempts
                hasLegacyData = true
            }
        } catch (_: Exception) {
            // Table may be empty or uninitialized in test scenarios
        }

        val legacyAccuracy: Double? = if (hasLegacyData && legacyAttempts > 0) {
            (legacyCorrect.toDouble() / legacyAttempts.toDouble()) * 100.0
        } else {
            null
        }

        // CTA Button Title & Action (strictly aligned with iOS)
        val isLearningDoneAwaitingQuiz = isLearningCompleted && !isQuizCompleted
        val isTierActuallyDone = learningRepository.isTierCompleted(target)
        val (ctaTitle, ctaAction) = when {
            isLearningDoneAwaitingQuiz -> {
                "開始今日測驗 ➜" to DashboardCtaAction.START_QUIZ
            }
            isDailyLimitReached -> {
                "🎉 今日學習已完成" to DashboardCtaAction.COMPLETED
            }
            isTierActuallyDone -> {
                if (reviewCount > 0) {
                    "本目標已完成 · 前往複習 ➜" to DashboardCtaAction.NAVIGATE_REVIEW
                } else {
                    "🎉 本目標單字已全部學完" to DashboardCtaAction.COMPLETED
                }
            }
            todayProgress > 0f -> {
                "繼續今日學習 ➜" to DashboardCtaAction.START_LEARNING
            }
            else -> {
                "開始今日練習" to DashboardCtaAction.START_LEARNING
            }
        }

        val comboGrantsToday = preferences.getDailyRewardedComboGrants(today)
        val canClaimCombo = !isPremium && comboGrantsToday < 1
        val hasClaimedCombo = !isPremium && comboGrantsToday > 0
        val isChristmas = christmasThemeManager?.isChristmasSeason ?: false
        val isReadingUnlocked = christmasThemeManager?.isReadingUnlockedPermanently() ?: false

        return DashboardUiState(
            greeting = greeting,
            targetLevel = target,
            todayProgress = todayProgress,
            todayWordsCompletedCount = todayWordsCompletedCount,
            maxWordsCount = maxWordsCount,
            todayQuizCompletedCount = todayQuizCompletedCount,
            maxQuizCount = maxQuizCount,
            remainingVoiceTranslations = remainingVoice,
            maxVoiceTranslations = maxVoice,
            dailyPracticeQuotaUsed = dailyPracticeQuotaUsed,
            maxPracticeQuota = maxPracticeQuota,
            isDailyLimitReached = isDailyLimitReached,
            isLearningCompleted = isLearningCompleted,
            isQuizCompleted = isQuizCompleted,
            ctaTitle = ctaTitle,
            ctaAction = ctaAction,
            learnedWords = learnedWords,
            totalWords = totalWords,
            accuracy = accuracy,
            totalAttempts = totalAttempts,
            totalCorrect = totalCorrect,
            totalWrong = totalWrong,
            reviewCount = reviewCount,
            isPremium = isPremium,
            currentEntitlement = entitlementProvider.entitlement.value,
            isLoading = false,
            dailyTarget = dailyTarget,
            legacyAccuracy = legacyAccuracy,
            legacyTotalAttempts = legacyAttempts,
            legacyCorrectCount = legacyCorrect,
            legacyWrongCount = legacyWrong,
            studyStreakDays = streakDays,
            totalCoreVocabularyCount = totalCoreWords,
            canClaimDailyComboReward = canClaimCombo,
            hasClaimedDailyComboReward = hasClaimedCombo,
            isChristmasSeason = isChristmas,
            isReadingUnlockedPermanently = isReadingUnlocked
        )
    }
}
