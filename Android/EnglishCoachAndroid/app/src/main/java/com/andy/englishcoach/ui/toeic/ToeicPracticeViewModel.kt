package com.andy.englishcoach.ui.toeic

import android.app.Activity
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.andy.englishcoach.ad.AdManager
import com.andy.englishcoach.audio.DefaultToeicAudioPlayer
import com.andy.englishcoach.audio.ToeicAudioPlayer
import com.andy.englishcoach.audio.ToeicPlaybackStatus
import com.andy.englishcoach.audio.ToeicScriptSentence
import com.andy.englishcoach.billing.PremiumEntitlementProvider
import com.andy.englishcoach.data.database.entity.ToeicTestResultEntity
import com.andy.englishcoach.data.model.toeic.ToeicPart
import com.andy.englishcoach.data.model.toeic.ToeicPracticeMode
import com.andy.englishcoach.data.repository.ToeicListeningRepository
import com.andy.englishcoach.toeic.usage.ToeicUsageManager
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import java.util.UUID

/**
 * ViewModel managing practice sessions across TOEIC Listening Part 1 ~ Part 4.
 *
 * Responsibilities:
 * 1. Loads questions from [ToeicListeningRepository] (questions for Part 1/2, groups with shared materials for Part 3/4).
 * 2. Manages quota verification and unlocking via [ToeicUsageManager].
 * 3. Integrates with [ToeicAudioPlayer] for audio streaming, TTS fallback, and 0.8x/1.0x/1.2x speed controls.
 * 4. Verifies answers and exposes detailed explanation & translations.
 * 5. Guarantees sub-question navigation within Part 3/4 groups never re-deducts daily quota.
 * 6. Records completed test outcomes into Room database.
 */
class ToeicPracticeViewModel(
    private val repository: ToeicListeningRepository,
    private val usageManager: ToeicUsageManager,
    private val entitlementProvider: PremiumEntitlementProvider,
    private val audioPlayer: ToeicAudioPlayer,
    private val adManager: AdManager? = null,
    private val wrongStore: com.andy.englishcoach.toeic.usage.ToeicListeningWrongStore? = null,
    private val studyStreakManager: com.andy.englishcoach.data.preference.StudyStreakManager? = null
) : ViewModel() {

    private val _uiState = MutableStateFlow(ToeicPracticeUiState(isLoading = true))
    val uiState: StateFlow<ToeicPracticeUiState> = _uiState.asStateFlow()

    // Tracks submitted answers by questionId so previousQuestion()/nextQuestion() restore state
    // without allowing re-submission score inflation, and persists real answersJson.
    private val submittedAnswers = linkedMapOf<String, Int>()

    init {
        viewModelScope.launch {
            audioPlayer.playbackState.collect { playbackState ->
                _uiState.value = _uiState.value.copy(playbackState = playbackState)
            }
        }
    }

    /**
     * Initializes a practice session for the specified [part] optionally starting at [initialIndex].
     */
    fun loadPart(part: ToeicPart, initialIndex: Int = 0) {
        audioPlayer.stop()
        viewModelScope.launch {
            _uiState.value = _uiState.value.copy(
                part = part,
                isLoading = true,
                errorMessage = null
            )

            // Ensure question bank is initialized
            repository.ensureQuestionBankLoaded()

            val isPremium = entitlementProvider.isPremium
            val remaining = usageManager.totalRemainingQuestions(part)

            val items = when (part) {
                ToeicPart.PART1, ToeicPart.PART2 -> {
                    val questions = repository.getQuestions(part)
                    questions.mapIndexed { idx, q ->
                        ToeicPracticeItem(
                            question = q,
                            material = null,
                            groupIndex = idx,
                            totalInGroup = 1,
                            questionIndexInGroup = 1
                        )
                    }
                }
                ToeicPart.PART3, ToeicPart.PART4 -> {
                    val groups = repository.getGroups(part)
                    val result = mutableListOf<ToeicPracticeItem>()
                    groups.forEachIndexed { groupIdx, group ->
                        group.questions.forEachIndexed { qIdx, question ->
                            result.add(
                                ToeicPracticeItem(
                                    question = question,
                                    material = group.material,
                                    groupIndex = groupIdx,
                                    totalInGroup = group.questions.size,
                                    questionIndexInGroup = qIdx + 1
                                )
                            )
                        }
                    }
                    result
                }
            }

            val clampedIndex = if (initialIndex in items.indices) initialIndex else 0
            val targetQuestion = items.getOrNull(clampedIndex)?.question
            val isTargetUnlocked = targetQuestion?.let { usageManager.isQuestionUnlocked(it.id, part) } ?: false
            submittedAnswers.clear()

            _uiState.value = _uiState.value.copy(
                part = part,
                items = items,
                currentIndex = clampedIndex,
                selectedOption = null,
                isAnswerSubmitted = false,
                isCorrect = null,
                isCurrentQuestionUnlocked = isTargetUnlocked,
                showQuotaExhaustedDialog = false,
                isCompleted = false,
                scoreCorrectCount = 0,
                scoreTotalAnswered = 0,
                remainingQuota = remaining,
                isPremium = isPremium,
                isLoading = false
            )

            // Initial check: if target question is locked and no quota remains, prompt quota dialog
            if (targetQuestion != null && !isTargetUnlocked && !usageManager.canPractice(part, targetQuestion.id)) {
                _uiState.value = _uiState.value.copy(showQuotaExhaustedDialog = true)
            }
        }
    }

    // MARK: - Option Selection & Answer Submission

    fun selectOption(index: Int) {
        if (_uiState.value.isAnswerSubmitted) return
        _uiState.value = _uiState.value.copy(selectedOption = index)
    }

    fun submitAnswer() {
        val currentState = _uiState.value
        val question = currentState.currentQuestion ?: return
        val selected = currentState.selectedOption ?: return
        if (currentState.isAnswerSubmitted) return

        val part = currentState.part

        // 1. Quota & Unlock verification
        val isPart3Or4 = (part == ToeicPart.PART3 || part == ToeicPart.PART4)
        val material = currentState.currentItem?.material
        val currentGroupIds = if (isPart3Or4 && material != null) {
            val materialId = material.id
            currentState.items.filter { it.material?.id == materialId }.map { it.question.id }
        } else {
            listOf(question.id)
        }

        val allowed = if (isPart3Or4 && currentGroupIds.size > 1) {
            usageManager.recordGroupAttempt(part, currentGroupIds)
        } else {
            usageManager.recordQuestionAttempt(part, question.id)
        }

        if (!allowed) {
            _uiState.value = _uiState.value.copy(showQuotaExhaustedDialog = true)
            return
        }

        // 2. Validate answer correctness (guard against duplicate submission of same questionId)
        val isCorrect = (selected == question.correctAnswer)
        wrongStore?.recordAnswer(question.id, isCorrect)
        val isNewlyAnswered = !submittedAnswers.containsKey(question.id)
        submittedAnswers[question.id] = selected
        val newAnswered = if (isNewlyAnswered) currentState.scoreTotalAnswered + 1 else currentState.scoreTotalAnswered
        val newCorrect = if (isNewlyAnswered && isCorrect) currentState.scoreCorrectCount + 1 else currentState.scoreCorrectCount

        _uiState.value = currentState.copy(
            isAnswerSubmitted = true,
            isCorrect = isCorrect,
            isCurrentQuestionUnlocked = true,
            scoreTotalAnswered = newAnswered,
            scoreCorrectCount = newCorrect,
            remainingQuota = usageManager.totalRemainingQuestions(part)
        )
    }

    private fun isGroupAlreadyUnlocked(item: ToeicPracticeItem?): Boolean {
        if (item == null || item.material == null) return false
        val materialId = item.material.id
        val groupQuestions = _uiState.value.items.filter { it.material?.id == materialId }
        return groupQuestions.any { usageManager.isQuestionUnlocked(it.question.id, _uiState.value.part) }
    }

    // MARK: - Navigation

    fun nextQuestion() {
        audioPlayer.stop()
        val currentState = _uiState.value
        val nextIndex = currentState.currentIndex + 1

        if (nextIndex < currentState.items.size) {
            val nextItem = currentState.items[nextIndex]
            val isUnlocked = usageManager.isQuestionUnlocked(nextItem.question.id, currentState.part) ||
                    isGroupAlreadyUnlocked(nextItem)
            val priorSelection = submittedAnswers[nextItem.question.id]
            val priorSubmitted = priorSelection != null
            val priorCorrect = priorSelection?.let { it == nextItem.question.correctAnswer }

            _uiState.value = currentState.copy(
                currentIndex = nextIndex,
                selectedOption = priorSelection,
                isAnswerSubmitted = priorSubmitted,
                isCorrect = priorCorrect,
                isCurrentQuestionUnlocked = isUnlocked,
                remainingQuota = usageManager.totalRemainingQuestions(currentState.part)
            )

            // Check eligibility for the next question
            if (!isUnlocked && !usageManager.canPractice(currentState.part, nextItem.question.id)) {
                _uiState.value = _uiState.value.copy(showQuotaExhaustedDialog = true)
            }
        } else {
            // Completed all questions
            finishPracticeSession()
        }
    }

    fun previousQuestion() {
        audioPlayer.stop()
        val currentState = _uiState.value
        val prevIndex = currentState.currentIndex - 1

        if (prevIndex >= 0) {
            val prevItem = currentState.items[prevIndex]
            val isUnlocked = usageManager.isQuestionUnlocked(prevItem.question.id, currentState.part) ||
                    isGroupAlreadyUnlocked(prevItem)
            val priorSelection = submittedAnswers[prevItem.question.id]
            val priorSubmitted = priorSelection != null
            val priorCorrect = priorSelection?.let { it == prevItem.question.correctAnswer }

            _uiState.value = currentState.copy(
                currentIndex = prevIndex,
                selectedOption = priorSelection,
                isAnswerSubmitted = priorSubmitted,
                isCorrect = priorCorrect,
                isCurrentQuestionUnlocked = isUnlocked
            )
        }
    }

    fun finishPracticeSession() {
        audioPlayer.stop()
        val currentState = _uiState.value
        val answersSnapshot = submittedAnswers.toMap()
        if (currentState.scoreTotalAnswered > 0) {
            viewModelScope.launch {
                val serializedAnswers = org.json.JSONObject().apply {
                    answersSnapshot.forEach { (qId, optionIdx) -> put(qId, optionIdx) }
                }.toString()
                val result = ToeicTestResultEntity(
                    id = UUID.randomUUID().toString(),
                    part = currentState.part.id,
                    mode = ToeicPracticeMode.LEARNING.id,
                    totalCount = currentState.scoreTotalAnswered,
                    correctCount = currentState.scoreCorrectCount,
                    timestampMs = System.currentTimeMillis(),
                    answersJson = serializedAnswers
                )
                repository.saveTestResult(result)
                studyStreakManager?.recordStudyActivity()
            }
        }
        _uiState.value = currentState.copy(isCompleted = true)
    }

    fun refreshEntitlementState() {
        val current = _uiState.value
        val isPremium = entitlementProvider.isPremium
        val remaining = usageManager.totalRemainingQuestions(current.part)
        val currentQuestion = current.currentQuestion
        val unlocked = isPremium ||
            (currentQuestion != null && usageManager.isQuestionUnlocked(currentQuestion.id, current.part))
        _uiState.value = current.copy(
            isPremium = isPremium,
            remainingQuota = remaining,
            isCurrentQuestionUnlocked = unlocked,
            showQuotaExhaustedDialog = if (isPremium) false else current.showQuotaExhaustedDialog
        )
    }

    // MARK: - Audio Playback

    fun toggleAudioPlayback() {
        val currentState = _uiState.value
        if (currentState.playbackState.status == ToeicPlaybackStatus.PLAYING) {
            audioPlayer.pause()
        } else if (currentState.playbackState.status == ToeicPlaybackStatus.PAUSED) {
            authorizeToeic()
            audioPlayer.resume()
        } else {
            playCurrentAudio()
        }
    }

    fun replayFromStart() {
        audioPlayer.stop()
        playCurrentAudio()
    }

    private fun playCurrentAudio() {
        val currentItem = _uiState.value.currentItem ?: return
        authorizeToeic()
        if (currentItem.material != null) {
            audioPlayer.playMaterial(currentItem.material)
        } else {
            audioPlayer.playQuestion(currentItem.question)
        }
    }

    fun currentSentences(): List<ToeicScriptSentence> {
        return _uiState.value.currentSentences
    }

    fun playSentence(sentenceIndex: Int) {
        val state = _uiState.value
        val item = state.currentItem ?: return
        val sentences = state.currentSentences
        if (sentenceIndex !in sentences.indices) return
        authorizeToeic()
        val audioId = item.material?.id ?: item.question.id
        audioPlayer.playSentence(
            sentences = sentences.map { it.spokenText },
            sentenceIndex = sentenceIndex,
            id = audioId
        )
    }

    fun toggleSentencePlayback(sentenceIndex: Int) {
        val playback = _uiState.value.playbackState
        when {
            playback.currentSentenceIndex == sentenceIndex &&
                playback.status == ToeicPlaybackStatus.PLAYING -> audioPlayer.pause()
            playback.currentSentenceIndex == sentenceIndex &&
                playback.status == ToeicPlaybackStatus.PAUSED -> {
                authorizeToeic()
                audioPlayer.resume()
            }
            else -> playSentence(sentenceIndex)
        }
    }

    fun replaySentence(sentenceIndex: Int) {
        playSentence(sentenceIndex)
    }

    fun pauseAudio() {
        audioPlayer.pause()
    }

    fun stopAudio() {
        audioPlayer.stop()
    }

    fun setPlaybackSpeed(speed: Float) {
        audioPlayer.setPlaybackSpeed(speed)
    }

    // MARK: - Rewarded Ads & Quota Management

    fun watchRewardedAd(activity: Activity) {
        val part = _uiState.value.part
        usageManager.showRewardedAdForPart(
            activity = activity,
            part = part,
            onRewardGranted = {
                val remaining = usageManager.totalRemainingQuestions(part)
                _uiState.value = _uiState.value.copy(
                    remainingQuota = remaining,
                    showQuotaExhaustedDialog = false
                )
            },
            onAdDismissed = {
                val remaining = usageManager.totalRemainingQuestions(part)
                _uiState.value = _uiState.value.copy(
                    remainingQuota = remaining,
                    showQuotaExhaustedDialog = false
                )
            }
        )
    }

    fun dismissQuotaDialog() {
        _uiState.value = _uiState.value.copy(showQuotaExhaustedDialog = false)
    }

    fun authorizeToeic() {
        audioPlayer.authorizeToeic()
    }

    fun revokeToeic() {
        audioPlayer.revokeToeic()
    }

    override fun onCleared() {
        super.onCleared()
        revokeToeic()
        audioPlayer.stop()
        audioPlayer.release()
    }
}
