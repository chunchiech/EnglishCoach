package com.andy.englishcoach.toeic.usage

import android.app.Activity
import android.content.Context
import android.content.SharedPreferences
import android.os.Build
import android.os.Looper
import android.util.Log
import com.andy.englishcoach.ad.AdManager
import com.andy.englishcoach.billing.DefaultBillingRepository
import com.andy.englishcoach.billing.PremiumEntitlementProvider
import com.andy.englishcoach.data.database.EnglishCoachDatabase
import com.andy.englishcoach.data.database.entity.ToeicUnlockedQuestionEntity
import com.andy.englishcoach.data.model.toeic.ToeicPart
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import java.time.Clock
import java.time.LocalDate
import java.time.ZoneId
import java.util.UUID

/**
 * Manages TOEIC Listening daily practice quota, question unlocking, rewarded ad bonuses,
 * and Premium member entitlements.
 *
 * Rules:
 * 1. Free Tier:
 *    - Part 1 ~ Part 4 each have 1 free new question per day.
 *    - Quota is governed strictly under the "Asia/Taipei" timezone.
 *    - Each Part's quota is managed independently.
 * 2. Rewarded Ads:
 *    - Watching a rewarded ad grants +1 practice quota for the user-selected Part.
 *    - Only verified onUserEarnedReward callbacks can grant quota.
 *    - Duplicate reward session events are rejected.
 * 3. Permanently Unlocked Questions:
 *    - Once lawfully attempted/unlocked, a question is permanently free to practice/review.
 *    - Attempting an unlocked question NEVER deducts daily or bonus quota.
 * 4. Premium Entitlement:
 *    - PRO members enjoy unlimited listening across all Parts.
 *    - PRO status is evaluated through the project's trusted [PremiumEntitlementProvider].
 *    - When PRO expires, previously unlocked questions remain unlocked; new questions follow free rules.
 */
class ToeicUsageManager(
    private val preferences: SharedPreferences,
    private val database: EnglishCoachDatabase? = null,
    private val entitlementProvider: PremiumEntitlementProvider = DefaultBillingRepository(),
    private val adManager: AdManager? = null,
    private val clock: Clock = Clock.system(ZoneId.of(TIME_ZONE_ID))
) {
    companion object {
        private const val TAG = "ToeicUsageManager"
        const val MAX_FREE_DAILY_QUESTIONS_PER_PART = 1
        const val REWARDED_BONUS_PER_WATCH = 1
        const val TIME_ZONE_ID = "Asia/Taipei"
        const val PREFS_NAME = "english_coach_toeic_usage"

        private const val PREF_KEY_DAILY_DATE = "toeic_usage_daily_date"
        private const val PREF_KEY_CLAIMED_REWARD_SESSIONS = "toeic_claimed_reward_session_ids"
        private const val MAX_RECORDED_REWARD_SESSIONS = 100

        private fun kDailyUsedKey(part: ToeicPart): String = "toeic_daily_used_${part.id}"
        private fun kBonusQuotaKey(part: ToeicPart): String = "toeic_bonus_quota_${part.id}"
        private fun kUnlockedKey(part: ToeicPart): String = "toeic_unlocked_questions_${part.id}"

        fun create(
            context: Context,
            database: EnglishCoachDatabase,
            entitlementProvider: PremiumEntitlementProvider = DefaultBillingRepository(),
            adManager: AdManager? = null
        ): ToeicUsageManager {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            return ToeicUsageManager(
                preferences = prefs,
                database = database,
                entitlementProvider = entitlementProvider,
                adManager = adManager
            )
        }
    }

    private val taipeiZone: ZoneId = ZoneId.of(TIME_ZONE_ID)
    private val ioScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    private fun shouldOffloadRoomToIo(): Boolean {
        val isRobolectric = Build.FINGERPRINT.equals("robolectric", ignoreCase = true)
        return !isRobolectric && Looper.myLooper() == Looper.getMainLooper()
    }

    private val _dailyUsedCount = MutableStateFlow<Map<ToeicPart, Int>>(emptyMap())
    val dailyUsedCount: StateFlow<Map<ToeicPart, Int>> = _dailyUsedCount.asStateFlow()

    private val _bonusQuota = MutableStateFlow<Map<ToeicPart, Int>>(emptyMap())
    val bonusQuota: StateFlow<Map<ToeicPart, Int>> = _bonusQuota.asStateFlow()

    private val _unlockedQuestionIds = MutableStateFlow<Map<ToeicPart, Set<String>>>(emptyMap())
    val unlockedQuestionIds: StateFlow<Map<ToeicPart, Set<String>>> = _unlockedQuestionIds.asStateFlow()

    private val claimedRewardSessionIds = LinkedHashSet<String>()

    init {
        loadInitialState()
    }

    val isPremiumUser: Boolean
        get() = entitlementProvider.isPremium

    // MARK: - State Inspection

    fun remainingFreeQuestions(part: ToeicPart): Int {
        if (isPremiumUser) return Int.MAX_VALUE
        checkAndResetDailyIfNeeded()
        val used = _dailyUsedCount.value[part] ?: 0
        return (MAX_FREE_DAILY_QUESTIONS_PER_PART - used).coerceAtLeast(0)
    }

    fun bonusQuestions(part: ToeicPart): Int {
        checkAndResetDailyIfNeeded()
        return _bonusQuota.value[part] ?: 0
    }

    fun totalRemainingQuestions(part: ToeicPart): Int {
        if (isPremiumUser) return Int.MAX_VALUE
        return remainingFreeQuestions(part) + bonusQuestions(part)
    }

    fun isQuestionUnlocked(questionId: String, part: ToeicPart? = null): Boolean {
        if (part != null) {
            return _unlockedQuestionIds.value[part]?.contains(questionId) == true
        }
        return _unlockedQuestionIds.value.values.any { it.contains(questionId) }
    }

    fun canPractice(part: ToeicPart, questionId: String? = null): Boolean {
        if (isPremiumUser) return true
        checkAndResetDailyIfNeeded()

        // If question is already unlocked, free forever
        if (questionId != null && isQuestionUnlocked(questionId, part)) {
            return true
        }

        return totalRemainingQuestions(part) > 0
    }

    // MARK: - Quota Consumption & Unlocking

    /**
     * Records a question attempt.
     * Deducts quota if question is new, and unlocks the question permanently.
     * Thread-safe: prevents race conditions and double deductions.
     *
     * @return true if the attempt was allowed and processed, false if quota was insufficient.
     */
    @Synchronized
    fun recordQuestionAttempt(part: ToeicPart, questionId: String): Boolean {
        checkAndResetDailyIfNeeded()

        // 1. PRO user: always permitted and permanently unlocks question
        if (isPremiumUser) {
            persistUnlock(part, questionId)
            return true
        }

        // 2. Already unlocked: never re-deduct quota
        if (isQuestionUnlocked(questionId, part)) {
            return true
        }

        // 3. New question: verify quota availability
        if (!canPractice(part, questionId)) {
            return false
        }

        // 4. Deduct quota: free daily quota first, then bonus quota
        val currentUsed = _dailyUsedCount.value[part] ?: 0
        val usedMap = _dailyUsedCount.value.toMutableMap()
        val bonusMap = _bonusQuota.value.toMutableMap()

        if (currentUsed < MAX_FREE_DAILY_QUESTIONS_PER_PART) {
            val newUsed = currentUsed + 1
            usedMap[part] = newUsed
            preferences.edit().putInt(kDailyUsedKey(part), newUsed).commit()
            _dailyUsedCount.value = usedMap
        } else {
            val currentBonus = bonusMap[part] ?: 0
            if (currentBonus > 0) {
                val newBonus = currentBonus - 1
                bonusMap[part] = newBonus
                preferences.edit().putInt(kBonusQuotaKey(part), newBonus).commit()
                _bonusQuota.value = bonusMap
            } else {
                return false
            }
        }

        // 5. Permanently unlock question
        persistUnlock(part, questionId)
        return true
    }

    /**
     * Formal entry point when a user initiates practice on a question.
     * Guarantees quota deduction only occurs upon actually starting practice (not during list browsing).
     * Re-entering, re-playing audio, or re-viewing explanations of an already started/unlocked question
     * NEVER re-deducts quota.
     */
    @Synchronized
    fun startQuestionPractice(part: ToeicPart, questionId: String): Boolean {
        return recordQuestionAttempt(part, questionId)
    }

    /**
     * Records a question group attempt for Part 3 & Part 4.
     * Free quota unit is the entire question group (題組).
     * Consumes at most 1 quota for the entire group, and atomically unlocks all questions in the group permanently.
     * Thread-safe and transactional.
     */
    @Synchronized
    fun recordGroupAttempt(part: ToeicPart, questionIds: List<String>): Boolean {
        checkAndResetDailyIfNeeded()

        // 1. PRO user: always permitted and permanently unlocks all group questions
        if (isPremiumUser) {
            persistUnlocks(part, questionIds)
            return true
        }

        // 2. If any question in this group is already unlocked, the whole group is free to practice
        if (questionIds.any { isQuestionUnlocked(it, part) }) {
            persistUnlocks(part, questionIds)
            return true
        }

        // 3. New group: verify quota availability
        if (totalRemainingQuestions(part) <= 0) {
            return false
        }

        // 4. Deduct exactly 1 quota for the entire group
        val currentUsed = _dailyUsedCount.value[part] ?: 0
        val usedMap = _dailyUsedCount.value.toMutableMap()
        val bonusMap = _bonusQuota.value.toMutableMap()

        if (currentUsed < MAX_FREE_DAILY_QUESTIONS_PER_PART) {
            val newUsed = currentUsed + 1
            usedMap[part] = newUsed
            preferences.edit().putInt(kDailyUsedKey(part), newUsed).commit()
            _dailyUsedCount.value = usedMap
        } else {
            val currentBonus = bonusMap[part] ?: 0
            if (currentBonus > 0) {
                val newBonus = currentBonus - 1
                bonusMap[part] = newBonus
                preferences.edit().putInt(kBonusQuotaKey(part), newBonus).commit()
                _bonusQuota.value = bonusMap
            } else {
                return false
            }
        }

        // 5. Permanently unlock all questions in the group
        persistUnlocks(part, questionIds)
        return true
    }

    @Synchronized
    fun persistUnlocks(part: ToeicPart, questionIds: Collection<String>) {
        if (questionIds.isEmpty()) return
        val currentSet = (_unlockedQuestionIds.value[part] ?: emptySet()).toMutableSet()
        val added = currentSet.addAll(questionIds)
        if (added) {
            val newMap = _unlockedQuestionIds.value.toMutableMap()
            newMap[part] = currentSet
            _unlockedQuestionIds.value = newMap

            // Save to preferences (apply is non-blocking on Main Thread and updates in-memory map immediately)
            preferences.edit().putStringSet(kUnlockedKey(part), currentSet).apply()

            // Save to Room database atomically within transaction (offloaded to IO on production Main Thread
            // so Room never throws IllegalStateException: Cannot access database on the main thread)
            database?.let { db ->
                val writeBlock: () -> Unit = {
                    try {
                        db.runInTransaction {
                            questionIds.forEach { qId ->
                                db.toeicListeningDao().insertUnlockedQuestion(
                                    ToeicUnlockedQuestionEntity(
                                        questionId = qId,
                                        part = part.id
                                    )
                                )
                            }
                        }
                    } catch (e: Exception) {
                        Log.w(TAG, "Error inserting unlocked questions into Room: ${e.message}")
                    }
                }
                if (shouldOffloadRoomToIo()) {
                    ioScope.launch { writeBlock() }
                } else {
                    writeBlock()
                }
            }
        }
    }

    private fun persistUnlock(part: ToeicPart, questionId: String) {
        persistUnlocks(part, listOf(questionId))
    }

    // MARK: - Rewarded Ads Grant

    /**
     * Grants bonus quota for a specific Part after verified rewarded ad completion.
     * Prevents duplicate grants via [rewardSessionId].
     */
    @Synchronized
    fun grantRewardedBonus(
        part: ToeicPart,
        rewardSessionId: String? = null,
        count: Int = REWARDED_BONUS_PER_WATCH
    ): Boolean {
        checkAndResetDailyIfNeeded()

        if (!rewardSessionId.isNullOrBlank()) {
            if (claimedRewardSessionIds.contains(rewardSessionId)) {
                Log.w(TAG, "Duplicate reward claim rejected for session: $rewardSessionId")
                return false
            }
            if (claimedRewardSessionIds.size >= MAX_RECORDED_REWARD_SESSIONS) {
                claimedRewardSessionIds.firstOrNull()?.let { claimedRewardSessionIds.remove(it) }
            }
            claimedRewardSessionIds.add(rewardSessionId)
            preferences.edit()
                .putStringSet(PREF_KEY_CLAIMED_REWARD_SESSIONS, claimedRewardSessionIds)
                .commit()
        }

        val bonusMap = _bonusQuota.value.toMutableMap()
        val currentBonus = bonusMap[part] ?: 0
        val newBonus = currentBonus + count
        bonusMap[part] = newBonus
        preferences.edit().putInt(kBonusQuotaKey(part), newBonus).commit()
        _bonusQuota.value = bonusMap

        Log.d(TAG, "Granted $count bonus quota for ${part.id}. New bonus: $newBonus")
        return true
    }

    /**
     * Shows a rewarded ad for the selected Part.
     * Only invokes [onRewardGranted] upon verified SDK callback.
     */
    fun showRewardedAdForPart(
        activity: Activity,
        part: ToeicPart,
        onRewardGranted: () -> Unit,
        onAdDismissed: () -> Unit
    ) {
        if (isPremiumUser) {
            onAdDismissed()
            return
        }

        val adMgr = adManager
        if (adMgr == null || !adMgr.isRewardedAdReady()) {
            Log.w(TAG, "Rewarded ad is not ready; preloading for next attempt.")
            adMgr?.loadRewardedAd(activity)
            onAdDismissed()
            return
        }

        val sessionId = UUID.randomUUID().toString()
        adMgr.showRewardedAd(
            activity = activity,
            onRewardEarned = {
                val granted = grantRewardedBonus(part, sessionId)
                if (granted) {
                    onRewardGranted()
                }
            },
            onAdDismissed = onAdDismissed
        )
    }

    // MARK: - Daily Rollover & Persistence

    @Synchronized
    fun checkAndResetDailyIfNeeded() {
        val currentDateStr = getCurrentDateString()
        val savedDate = preferences.getString(PREF_KEY_DAILY_DATE, null)

        if (savedDate != currentDateStr) {
            Log.d(TAG, "New day detected (saved=$savedDate, current=$currentDateStr). Resetting daily used count.")
            val editor = preferences.edit()
            val resetUsedMap = mutableMapOf<ToeicPart, Int>()

            for (part in ToeicPart.entries) {
                resetUsedMap[part] = 0
                editor.putInt(kDailyUsedKey(part), 0)
            }
            editor.putString(PREF_KEY_DAILY_DATE, currentDateStr)
            editor.commit()

            _dailyUsedCount.value = resetUsedMap
            // Note: _bonusQuota and _unlockedQuestionIds are PRESERVED!
        }
    }

    private fun loadInitialState() {
        checkAndResetDailyIfNeeded()

        val usedMap = mutableMapOf<ToeicPart, Int>()
        val bonusMap = mutableMapOf<ToeicPart, Int>()
        val unlockedMap = mutableMapOf<ToeicPart, Set<String>>()

        // 1. Load unlocked questions from Room if database is provided
        val dbUnlockedMap = mutableMapOf<ToeicPart, MutableSet<String>>()
        database?.let { db ->
            if (shouldOffloadRoomToIo()) {
                // Hydrate asynchronously on IO and merge into _unlockedQuestionIds without blocking Main Thread
                ioScope.launch {
                    try {
                        val hydrated = mutableMapOf<ToeicPart, Set<String>>()
                        for (part in ToeicPart.entries) {
                            val ids = db.toeicListeningDao().getUnlockedQuestionIdsByPart(part.id)
                            if (ids.isNotEmpty()) {
                                hydrated[part] = ids.toSet()
                            }
                        }
                        if (hydrated.isNotEmpty()) {
                            synchronized(this@ToeicUsageManager) {
                                val merged = _unlockedQuestionIds.value.toMutableMap()
                                hydrated.forEach { (part, ids) ->
                                    merged[part] = (merged[part] ?: emptySet()) + ids
                                }
                                _unlockedQuestionIds.value = merged
                            }
                        }
                    } catch (e: Exception) {
                        Log.w(TAG, "Error hydrating unlocked questions from Room: ${e.message}")
                    }
                }
            } else {
                try {
                    for (part in ToeicPart.entries) {
                        val ids = db.toeicListeningDao().getUnlockedQuestionIdsByPart(part.id)
                        dbUnlockedMap.getOrPut(part) { mutableSetOf() }.addAll(ids)
                    }
                } catch (e: Exception) {
                    Log.w(TAG, "Error loading unlocked questions from Room: ${e.message}")
                }
            }
        }

        // 2. Load preferences and merge
        for (part in ToeicPart.entries) {
            usedMap[part] = preferences.getInt(kDailyUsedKey(part), 0)
            bonusMap[part] = preferences.getInt(kBonusQuotaKey(part), 0)

            val prefUnlocked = preferences.getStringSet(kUnlockedKey(part), emptySet()) ?: emptySet()
            val combinedUnlocked = (dbUnlockedMap[part] ?: emptySet()) + prefUnlocked
            unlockedMap[part] = combinedUnlocked
        }

        _dailyUsedCount.value = usedMap
        _bonusQuota.value = bonusMap
        _unlockedQuestionIds.value = unlockedMap

        // Load claimed reward session IDs
        val savedSessions = preferences.getStringSet(PREF_KEY_CLAIMED_REWARD_SESSIONS, emptySet()) ?: emptySet()
        claimedRewardSessionIds.clear()
        claimedRewardSessionIds.addAll(savedSessions)
    }

    private fun getCurrentDateString(): String {
        return LocalDate.now(clock.withZone(taipeiZone)).toString()
    }

    /**
     * Resets state for testing purposes only.
     */
    fun resetForTesting() {
        val editor = preferences.edit()
        for (part in ToeicPart.entries) {
            editor.remove(kDailyUsedKey(part))
            editor.remove(kBonusQuotaKey(part))
            editor.remove(kUnlockedKey(part))
        }
        editor.remove(PREF_KEY_DAILY_DATE)
        editor.remove(PREF_KEY_CLAIMED_REWARD_SESSIONS)
        editor.apply()

        _dailyUsedCount.value = ToeicPart.entries.associateWith { 0 }
        _bonusQuota.value = ToeicPart.entries.associateWith { 0 }
        _unlockedQuestionIds.value = ToeicPart.entries.associateWith { emptySet() }
        claimedRewardSessionIds.clear()
    }
}
