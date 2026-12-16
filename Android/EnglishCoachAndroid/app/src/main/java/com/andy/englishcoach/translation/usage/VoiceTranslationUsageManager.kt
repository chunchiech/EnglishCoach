package com.andy.englishcoach.translation.usage

import android.content.Context
import android.content.SharedPreferences
import com.andy.englishcoach.ad.DailyRewardQuotaManager
import com.andy.englishcoach.ad.DailyRewardType
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/**
 * Manages voice translation access and usage tracking.
 * Free users receive 10 free translations/day (Asia/Taipei) + 10 bonus via shared daily rewarded ad.
 * Premium members enjoy unlimited translations with zero ads.
 */
class VoiceTranslationUsageManager(
    private val preferences: SharedPreferences,
    private val dateProvider: () -> Date = { Date() },
    private val isPremiumProvider: () -> Boolean = { false },
    val maxDailyFreeCount: Int = MAX_DAILY_FREE_COUNT,
    private val quotaManagerProvider: (() -> DailyRewardQuotaManager)? = null
) {

    companion object {
        const val MAX_DAILY_FREE_COUNT = 10
        const val REWARDED_BONUS_TRANSLATIONS = 10
        const val MAX_DAILY_REWARDED_GRANTS = 1
        const val MAX_RECORDED_REQUEST_IDS = 100
        const val TIME_ZONE_ID = "Asia/Taipei"
        const val PREF_KEY_DAILY_COUNT = "voice_translation_daily_completed_count"
        const val PREF_KEY_DAILY_DATE = "voice_translation_daily_date"
        const val PREF_KEY_DAILY_REQUEST_IDS = "voice_translation_daily_request_ids"
        const val PREF_KEY_DAILY_REWARDED_GRANTS = "voice_translation_daily_rewarded_grants"
        private const val DATE_FORMAT = "yyyy-MM-dd"

        fun create(context: Context, isPremiumProvider: () -> Boolean): VoiceTranslationUsageManager {
            val prefs = context.getSharedPreferences("english_coach_voice_translation", Context.MODE_PRIVATE)
            val qm = DailyRewardQuotaManager.getInstance(context)
            return VoiceTranslationUsageManager(
                preferences = prefs,
                isPremiumProvider = isPremiumProvider,
                quotaManagerProvider = { qm }
            )
        }
    }

    private val _todayCompletedCount = MutableStateFlow(0)
    val todayCompletedCount: StateFlow<Int> = _todayCompletedCount.asStateFlow()

    private val _todayRewardedGrantsCount = MutableStateFlow(0)
    val todayRewardedGrantsCount: StateFlow<Int> = _todayRewardedGrantsCount.asStateFlow()

    private val recordedRequestIDs = LinkedHashSet<String>()

    init {
        checkAndResetDailyIfNeeded()
    }

    val isPremiumUser: Boolean
        get() = isPremiumProvider()

    val effectiveDailyFreeLimit: Int
        get() = maxDailyFreeCount + (_todayRewardedGrantsCount.value * REWARDED_BONUS_TRANSLATIONS)

    val remainingFreeTranslations: Int
        get() {
            if (isPremiumUser) return Int.MAX_VALUE
            checkAndResetDailyIfNeeded()
            return (effectiveDailyFreeLimit - _todayCompletedCount.value).coerceAtLeast(0)
        }

    val isDailyLimitReached: Boolean
        get() {
            if (isPremiumUser) return false
            checkAndResetDailyIfNeeded()
            return _todayCompletedCount.value >= effectiveDailyFreeLimit
        }

    val canTranslate: Boolean
        get() {
            if (isPremiumUser) return true
            checkAndResetDailyIfNeeded()
            return _todayCompletedCount.value < effectiveDailyFreeLimit
        }

    val canClaimRewardedTranslations: Boolean
        get() {
            if (isPremiumUser) return false
            checkAndResetDailyIfNeeded()
            val qm = quotaManagerProvider?.invoke()
            if (qm != null && !qm.canClaimDailyReward(isPremium = isPremiumUser)) {
                return false
            }
            return _todayRewardedGrantsCount.value < MAX_DAILY_REWARDED_GRANTS
        }

    val hasClaimedRewardedToday: Boolean
        get() {
            checkAndResetDailyIfNeeded()
            val qm = quotaManagerProvider?.invoke()
            if (qm != null) {
                return !qm.canClaimDailyReward(isPremium = isPremiumUser)
            }
            return _todayRewardedGrantsCount.value > 0
        }

    @Synchronized
    fun grantRewardedTranslations(sessionId: String? = null): Boolean {
        if (isPremiumUser) return false
        checkAndResetDailyIfNeeded()
        if (!canClaimRewardedTranslations) return false
        val qm = quotaManagerProvider?.invoke()
        if (qm != null) {
            return qm.claimDailyReward(
                type = DailyRewardType.VOICE_TRANSLATION,
                sessionId = sessionId,
                isPremium = isPremiumUser
            ) {
                _todayRewardedGrantsCount.value += 1
                saveState()
                true
            }
        }
        _todayRewardedGrantsCount.value += 1
        saveState()
        return true
    }

    @Synchronized
    fun checkAndResetDailyIfNeeded() {
        val currentDateStr = getCurrentDateString()
        val savedDate = preferences.getString(PREF_KEY_DAILY_DATE, null)

        if (savedDate != currentDateStr) {
            // New day or first run: reset counter, rewarded grants and tracked request IDs
            _todayCompletedCount.value = 0
            _todayRewardedGrantsCount.value = 0
            recordedRequestIDs.clear()
            preferences.edit()
                .putString(PREF_KEY_DAILY_DATE, currentDateStr)
                .putInt(PREF_KEY_DAILY_COUNT, 0)
                .putInt(PREF_KEY_DAILY_REWARDED_GRANTS, 0)
                .putStringSet(PREF_KEY_DAILY_REQUEST_IDS, emptySet())
                .commit()
        } else {
            // Same day: load persisted values
            val savedCount = preferences.getInt(PREF_KEY_DAILY_COUNT, 0)
            _todayCompletedCount.value = savedCount
            val savedGrants = preferences.getInt(PREF_KEY_DAILY_REWARDED_GRANTS, 0)
            _todayRewardedGrantsCount.value = savedGrants
            val savedIds = preferences.getStringSet(PREF_KEY_DAILY_REQUEST_IDS, emptySet()) ?: emptySet()
            recordedRequestIDs.clear()
            recordedRequestIDs.addAll(savedIds)
        }
    }

    /**
     * Records a successful translation and increments daily usage for free users.
     * Idempotent: same requestId will never increment the count twice.
     * Mock results do not consume official quota.
     * Returns true if newly recorded, false if already recorded or ignored.
     */
    @Synchronized
    fun recordSuccessfulTranslation(requestId: String, isMock: Boolean = false): Boolean {
        checkAndResetDailyIfNeeded()

        if (isMock) {
            // Mock or simulation results never deduct official quota
            return false
        }

        if (requestId.isBlank() || recordedRequestIDs.contains(requestId)) {
            // Prevent double counting the same request
            return false
        }

        if (recordedRequestIDs.size >= MAX_RECORDED_REQUEST_IDS) {
            val oldest = recordedRequestIDs.firstOrNull()
            if (oldest != null) {
                recordedRequestIDs.remove(oldest)
            }
        }
        recordedRequestIDs.add(requestId)

        if (!isPremiumUser) {
            _todayCompletedCount.value += 1
        }

        saveState()
        return true
    }

    @Synchronized
    private fun saveState() {
        val currentDateStr = getCurrentDateString()
        preferences.edit()
            .putString(PREF_KEY_DAILY_DATE, currentDateStr)
            .putInt(PREF_KEY_DAILY_COUNT, _todayCompletedCount.value)
            .putInt(PREF_KEY_DAILY_REWARDED_GRANTS, _todayRewardedGrantsCount.value)
            .putStringSet(PREF_KEY_DAILY_REQUEST_IDS, HashSet(recordedRequestIDs))
            .commit()
    }

    private fun getCurrentDateString(): String {
        val sdf = SimpleDateFormat(DATE_FORMAT, Locale.US).apply {
            timeZone = TimeZone.getTimeZone(TIME_ZONE_ID)
        }
        return sdf.format(dateProvider())
    }

    /**
     * Testing helper to simulate count and date variations.
     */
    @Synchronized
    fun resetForTesting(count: Int, customDateStr: String? = null, rewardedGrants: Int = 0) {
        val targetDate = customDateStr ?: getCurrentDateString()
        _todayCompletedCount.value = count
        _todayRewardedGrantsCount.value = rewardedGrants
        recordedRequestIDs.clear()
        preferences.edit()
            .putString(PREF_KEY_DAILY_DATE, targetDate)
            .putInt(PREF_KEY_DAILY_COUNT, count)
            .putInt(PREF_KEY_DAILY_REWARDED_GRANTS, rewardedGrants)
            .putStringSet(PREF_KEY_DAILY_REQUEST_IDS, emptySet())
            .apply()
        if (rewardedGrants == 0) {
            quotaManagerProvider?.invoke()?.resetForTesting()
        }
    }
}
