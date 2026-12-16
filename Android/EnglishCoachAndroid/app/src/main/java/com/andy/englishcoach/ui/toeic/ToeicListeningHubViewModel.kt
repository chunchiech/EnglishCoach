package com.andy.englishcoach.ui.toeic

import android.app.Activity
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.andy.englishcoach.ad.AdManager
import com.andy.englishcoach.billing.PremiumEntitlementProvider
import com.andy.englishcoach.data.database.entity.ToeicQuestionEntity
import com.andy.englishcoach.data.database.relation.ToeicGroupWithQuestions
import com.andy.englishcoach.data.model.toeic.ToeicPart
import com.andy.englishcoach.data.repository.ToeicListeningRepository
import com.andy.englishcoach.toeic.usage.ToeicUsageManager
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch

/**
 * ViewModel for TOEIC Listening Hub landing page.
 * Manages live statistics for Part 1 ~ Part 4:
 * - Question counts from Room database
 * - Daily remaining & bonus quotas from [ToeicUsageManager]
 * - Unlocked question counts
 * - PRO entitlement status
 * - Populates item lists for the Segmented Part selector (Part 1 photos, Part 2 items, Part 3/4 groups)
 */
class ToeicListeningHubViewModel(
    private val repository: ToeicListeningRepository,
    private val usageManager: ToeicUsageManager,
    private val entitlementProvider: PremiumEntitlementProvider,
    private val adManager: AdManager? = null
) : ViewModel() {

    private val _uiState = MutableStateFlow(ToeicListeningHubUiState(isLoading = true))
    val uiState: StateFlow<ToeicListeningHubUiState> = _uiState.asStateFlow()

    private var currentSelectedPart: ToeicPart = ToeicPart.PART1

    init {
        refresh()
    }

    fun selectPart(part: ToeicPart) {
        currentSelectedPart = part
        viewModelScope.launch {
            val isPremium = entitlementProvider.isPremium
            val items = buildItemsForPart(part, isPremium)
            val currentSummaries = _uiState.value.partSummaries
            val currentSummary = currentSummaries.firstOrNull { it.part == part }

            _uiState.value = _uiState.value.copy(
                selectedPart = part,
                itemsForSelectedPart = items,
                totalRemainingQuota = currentSummary?.totalAvailablePractice ?: 0,
                bonusQuota = currentSummary?.bonusQuota ?: 0
            )
        }
    }

    fun refresh() {
        viewModelScope.launch {
            _uiState.value = _uiState.value.copy(isLoading = true)

            // Ensure database is populated
            repository.ensureQuestionBankLoaded()

            val isPremium = entitlementProvider.isPremium
            val totalBankCount = repository.countQuestions()

            val summaries = ToeicPart.entries.map { part ->
                val questionCount = repository.countQuestions(part)
                val remainingFree = usageManager.remainingFreeQuestions(part)
                val bonus = usageManager.bonusQuestions(part)
                val unlockedSet = usageManager.unlockedQuestionIds.value[part] ?: emptySet()
                val canPractice = usageManager.canPractice(part)

                ToeicPartSummary(
                    part = part,
                    totalQuestions = questionCount,
                    remainingQuota = remainingFree,
                    bonusQuota = bonus,
                    unlockedCount = unlockedSet.size,
                    isPremium = isPremium,
                    canPractice = canPractice
                )
            }

            val totalUnlocked = summaries.sumOf { it.unlockedCount }
            val currentSummary = summaries.firstOrNull { it.part == currentSelectedPart }
            val items = buildItemsForPart(currentSelectedPart, isPremium)

            _uiState.value = ToeicListeningHubUiState(
                isPremium = isPremium,
                selectedPart = currentSelectedPart,
                partSummaries = summaries,
                itemsForSelectedPart = items,
                totalQuestionBankCount = totalBankCount,
                totalUnlockedCount = totalUnlocked,
                totalRemainingQuota = currentSummary?.totalAvailablePractice ?: 0,
                bonusQuota = currentSummary?.bonusQuota ?: 0,
                isLoading = false,
                errorMessage = null
            )
        }
    }

    private suspend fun buildItemsForPart(part: ToeicPart, isPremium: Boolean): List<ToeicHubItem> {
        val remaining = usageManager.totalRemainingQuestions(part)
        return when (part) {
            ToeicPart.PART1 -> {
                val questions = repository.getQuestions(part)
                questions.mapIndexed { idx, q ->
                    val isUnlocked = usageManager.isQuestionUnlocked(q.id, part)
                    val topicTag = q.tags.firstOrNull() ?: "日常商務"
                    ToeicHubItem(
                        id = q.id,
                        part = part,
                        title = "照片描述 #${idx + 1}・$topicTag",
                        subtitle = q.promptTranslation.ifBlank { "觀察圖片細節，聆聽四個描述選項" },
                        tag = topicTag,
                        imageName = q.imageName,
                        isUnlocked = isUnlocked,
                        canAccess = isPremium || isUnlocked || remaining > 0,
                        questionCount = 1,
                        targetIndex = idx
                    )
                }
            }
            ToeicPart.PART2 -> {
                val questions = repository.getQuestions(part)
                questions.mapIndexed { idx, q ->
                    val isUnlocked = usageManager.isQuestionUnlocked(q.id, part)
                    val topicTag = q.tags.firstOrNull() ?: "職場問答"
                    ToeicHubItem(
                        id = q.id,
                        part = part,
                        title = "應答問題 #${idx + 1}・$topicTag",
                        subtitle = q.promptTranslation.ifBlank { "聆聽英文問句，選出最適當的回應句" },
                        tag = topicTag,
                        imageName = null,
                        isUnlocked = isUnlocked,
                        canAccess = isPremium || isUnlocked || remaining > 0,
                        questionCount = 1,
                        targetIndex = idx
                    )
                }
            }
            ToeicPart.PART3, ToeicPart.PART4 -> {
                val groups = repository.getGroups(part)
                var accumulatedIndex = 0
                groups.mapIndexed { groupIdx, group ->
                    val startIndex = accumulatedIndex
                    accumulatedIndex += group.questions.size
                    val isGroupUnlocked = group.questions.any { usageManager.isQuestionUnlocked(it.id, part) }
                    val topicTag = if (part == ToeicPart.PART3) "商務對話 #${groupIdx + 1}" else "短篇獨白 #${groupIdx + 1}"
                    ToeicHubItem(
                        id = group.material.id,
                        part = part,
                        title = group.material.title,
                        subtitle = group.material.contextDescription ?: if (part == ToeicPart.PART3) "簡短商務對話" else "簡短獨白廣播",
                        tag = topicTag,
                        imageName = null,
                        isUnlocked = isGroupUnlocked,
                        canAccess = isPremium || isGroupUnlocked || remaining > 0,
                        questionCount = group.questions.size,
                        targetIndex = startIndex
                    )
                }
            }
        }
    }

    /**
     * Triggers rewarded ad for the specified Part to unlock +1 question quota.
     */
    fun watchRewardedAd(
        activity: Activity,
        part: ToeicPart? = null,
        onResult: (Boolean) -> Unit = {}
    ) {
        val targetPart = part ?: currentSelectedPart
        usageManager.showRewardedAdForPart(
            activity = activity,
            part = targetPart,
            onRewardGranted = {
                refresh()
                onResult(true)
            },
            onAdDismissed = {
                refresh()
                onResult(false)
            }
        )
    }
}
