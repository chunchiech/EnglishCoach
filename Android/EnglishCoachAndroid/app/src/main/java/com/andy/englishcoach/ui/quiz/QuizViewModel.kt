package com.andy.englishcoach.ui.quiz

import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewModelScope
import com.andy.englishcoach.ad.DailyRewardQuotaManager
import com.andy.englishcoach.ad.DailyRewardType
import com.andy.englishcoach.data.model.ToeicTarget
import com.andy.englishcoach.data.model.quiz.QuizAnswer
import com.andy.englishcoach.data.model.quiz.QuizQuestion
import com.andy.englishcoach.data.model.quiz.QuizResult
import com.andy.englishcoach.data.model.quiz.QuizUiState
import com.andy.englishcoach.data.repository.QuizRepository
import com.andy.englishcoach.util.TtsManager
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

/**
 * ViewModel managing the Quiz interaction, option selection, session progress,
 * and result generation.
 */
class QuizViewModel(
    private val repository: QuizRepository,
    private val ttsManager: TtsManager? = null,
    private val settingsPreferences: com.andy.englishcoach.data.preference.SettingsPreferences? = null,
    private val entitlementProvider: com.andy.englishcoach.billing.PremiumEntitlementProvider = com.andy.englishcoach.billing.DefaultBillingRepository(),
    private val preferences: com.andy.englishcoach.data.preference.DailyLearningPreferences? = null,
    private val ioDispatcher: kotlinx.coroutines.CoroutineDispatcher = kotlinx.coroutines.Dispatchers.IO,
    private val quotaManagerProvider: (() -> DailyRewardQuotaManager)? = null,
    private val studyStreakManager: com.andy.englishcoach.data.preference.StudyStreakManager? = null
) : ViewModel() {


    private val _uiState = MutableStateFlow(QuizUiState())
    val uiState: StateFlow<QuizUiState> = _uiState.asStateFlow()

    private var inMemoryQuizGrants: Int = 0

    val rewardedQuizGrantsCount: Int
        get() = preferences?.getDailyRewardedComboGrants(repository.getTodayDateString()) ?: inMemoryQuizGrants

    fun canClaimRewardedQuiz(): Boolean {
        if (entitlementProvider.isPremium) return false
        val qm = quotaManagerProvider?.invoke()
        if (qm != null && !qm.canClaimDailyReward(isPremium = entitlementProvider.isPremium)) {
            return false
        }
        return rewardedQuizGrantsCount < 1
    }

    fun grantRewardedQuiz(autoRestartQuiz: Boolean = false, sessionId: String? = null): Boolean {
        if (!canClaimRewardedQuiz()) return false
        val qm = quotaManagerProvider?.invoke()
        if (qm != null) {
            return qm.claimDailyReward(
                type = DailyRewardType.COMBO,
                sessionId = sessionId,
                isPremium = entitlementProvider.isPremium
            ) {
                applyRewardedQuizGrant(autoRestartQuiz)
                true
            }
        }
        applyRewardedQuizGrant(autoRestartQuiz)
        return true
    }

    private fun applyRewardedQuizGrant(autoRestartQuiz: Boolean) {
        val today = repository.getTodayDateString()
        if (preferences != null) {
            preferences.recordRewardedComboGrant(today)
        } else {
            inMemoryQuizGrants++
        }
        _uiState.update {
            it.copy(
                canClaimRewardedCombo = false,
                hasClaimedRewardedCombo = true,
                showComboUnlockedPrompt = true
            )
        }
        if (autoRestartQuiz) {
            startQuiz(forceRestart = true)
        }
    }

    fun dismissComboUnlockedPrompt() {
        _uiState.update { it.copy(showComboUnlockedPrompt = false) }
    }

    // Quiz is started explicitly when user navigates to Quiz screen
    // (see QuizScreen DisposableEffect). Do NOT auto-start in init.

    fun startQuiz(target: ToeicTarget? = null, forceRestart: Boolean = false) {
        val current = _uiState.value
        // If we already have an active, non-completed quiz session and not a forced restart,
        // preserve existing questions, answers, and index (e.g., on Activity recreation / recomposition).
        if (!forceRestart && current.questions.isNotEmpty() && !current.isSessionCompleted) {
            return
        }
        _uiState.update { it.copy(isLoading = true) }
        viewModelScope.launch {
            val selectedTarget = target ?: repository.getUserTargetLevel()
            val isPremium = entitlementProvider.isPremium
            val policy = com.andy.englishcoach.billing.DailyTargetPolicy.forIsPremium(isPremium)
            val currentTarget = policy.coerceTarget(settingsPreferences?.getDailyTarget() ?: 10)
            val effectiveLimit = if (currentTarget == com.andy.englishcoach.billing.DailyTargetPolicy.UNLIMITED_TARGET) {
                com.andy.englishcoach.data.repository.DailyLearningRepository.UNLIMITED_BATCH_SIZE
            } else {
                currentTarget + (rewardedQuizGrantsCount * 5)
            }

            val today = repository.getTodayDateString()
            val practiceDate = preferences?.getDailyPracticeDate()
            val todayCompleted = if (practiceDate == today) (preferences?.getDailyPracticeCount() ?: 0) else 0

            val isAlreadyQuizCompleted = repository.isTodayQuizCompleted()
            val hasClaimed = rewardedQuizGrantsCount > 0
            val isExtraQuizDone = preferences?.isExtraQuizCompleted(today) ?: false
            val isDailyLimitReached = !isPremium && todayCompleted >= effectiveLimit && (!hasClaimed || isExtraQuizDone)

            if (isDailyLimitReached && !forceRestart) {
                _uiState.update {
                    it.copy(
                        target = selectedTarget,
                        questions = emptyList(),
                        isLoading = false,
                        isSessionCompleted = false,
                        showPaywall = true,
                        canClaimRewardedCombo = canClaimRewardedQuiz(),
                        hasClaimedRewardedCombo = hasClaimed && !isExtraQuizDone
                    )
                }
                return@launch
            }

            val (questions: List<QuizQuestion>, isExtra: Boolean) = if (isAlreadyQuizCompleted && hasClaimed) {
                if (isExtraQuizDone) {
                    Pair(emptyList<QuizQuestion>(), false)
                } else {
                    val extraQuestions = withContext(ioDispatcher) {
                        repository.generateQuizForSession(
                            target = selectedTarget,
                            totalTarget = effectiveLimit,
                            offset = 10,
                            shuffleQuestions = true
                        ).take(5)
                    }
                    Pair(extraQuestions, true)
                }
            } else {
                val q = withContext(ioDispatcher) {
                    repository.generateQuizForSession(
                        target = selectedTarget,
                        totalTarget = effectiveLimit,
                        offset = todayCompleted,
                        shuffleQuestions = true
                    )
                }
                Pair(q, false)
            }

            _uiState.update {
                it.copy(
                    target = selectedTarget,
                    questions = questions,
                    currentIndex = 0,
                    selectedOption = null,
                    isAnswered = false,
                    answers = emptyList(),
                    isLoading = false,
                    isSessionCompleted = false,
                    result = null,
                    canClaimRewardedCombo = canClaimRewardedQuiz(),
                    hasClaimedRewardedCombo = hasClaimed && !isExtraQuizDone,
                    isExtraSession = isExtra
                )
            }

            if (questions.isNotEmpty() && settingsPreferences?.isAutoSpeakEnabled() != false) {
                ttsManager?.speakAutoQuiz(questions[0].word.word)
            }
        }
    }

    fun selectOption(option: String) {
        val state = _uiState.value
        if (state.isAnswered || state.currentQuestion == null) return

        val currentQuestion = state.currentQuestion!!
        val isCorrect = option == currentQuestion.correctOption
        val answer = QuizAnswer(
            questionIndex = state.currentIndex,
            word = currentQuestion.word,
            chosenOption = option,
            isCorrect = isCorrect
        )

        _uiState.update {
            it.copy(
                selectedOption = option,
                isAnswered = true,
                answers = it.answers + answer
            )
        }
    }

    fun nextQuestion() {
        val state = _uiState.value
        if (!state.isAnswered) return

        if (state.currentIndex < state.questions.size - 1) {
            val nextIndex = state.currentIndex + 1
            _uiState.update {
                it.copy(
                    currentIndex = nextIndex,
                    selectedOption = null,
                    isAnswered = false
                )
            }
            if (settingsPreferences?.isAutoSpeakEnabled() != false) {
                ttsManager?.speakAutoQuiz(state.questions[nextIndex].word.word)
            }
        } else {
            // Reached end of quiz: commit the session atomically
            val answers = state.answers
            val total = state.questions.size
            val correct = answers.count { it.isCorrect }
            val wrong = total - correct
            val scorePercent = if (total == 0) 0 else ((correct.toDouble() / total.toDouble()) * 100).toInt()

            val finalResult = QuizResult(
                totalQuestions = total,
                correctCount = correct,
                wrongCount = wrong,
                scorePercentage = scorePercent,
                answers = answers
            )

            viewModelScope.launch {
                val today = repository.getTodayDateString()
                if (state.isExtraSession) {
                    preferences?.setExtraQuizCompleted(today, true)
                } else {
                    withContext(ioDispatcher) {
                        repository.markTodayQuizCompleted()
                    }
                }

                withContext(ioDispatcher) {
                    repository.commitQuizSession(answers)
                }
                studyStreakManager?.recordStudyActivity()

                _uiState.update {
                    it.copy(
                        isSessionCompleted = true,
                        result = finalResult,
                        canClaimRewardedCombo = canClaimRewardedQuiz(),
                        hasClaimedRewardedCombo = (rewardedQuizGrantsCount > 0) && !state.isExtraSession && !(preferences?.isExtraQuizCompleted(today) ?: false)
                    )
                }
            }
        }
    }

    fun speakWord(text: String) {
        ttsManager?.speakManually(text)
    }

    fun speakSentence(text: String) {
        ttsManager?.speakManuallyExample(text)
    }

    fun authorizeQuiz() {
        ttsManager?.authorizeQuiz()
    }

    fun revokeQuiz() {
        ttsManager?.revokeQuiz()
    }

    fun stopPlayback() {
        ttsManager?.stop()
    }

    override fun onCleared() {
        super.onCleared()
        revokeQuiz()
        stopPlayback()
    }

    class Factory(
        private val repository: QuizRepository,
        private val ttsManager: TtsManager? = null,
        private val settingsPreferences: com.andy.englishcoach.data.preference.SettingsPreferences? = null,
        private val entitlementProvider: com.andy.englishcoach.billing.PremiumEntitlementProvider = com.andy.englishcoach.billing.DefaultBillingRepository(),
        private val preferences: com.andy.englishcoach.data.preference.DailyLearningPreferences? = null,
        private val studyStreakManager: com.andy.englishcoach.data.preference.StudyStreakManager? = null
    ) : ViewModelProvider.Factory {
        @Suppress("UNCHECKED_CAST")
        override fun <T : ViewModel> create(modelClass: Class<T>): T {
            return QuizViewModel(
                repository = repository,
                ttsManager = ttsManager,
                settingsPreferences = settingsPreferences,
                entitlementProvider = entitlementProvider,
                preferences = preferences,
                studyStreakManager = studyStreakManager
            ) as T
        }
    }
}
