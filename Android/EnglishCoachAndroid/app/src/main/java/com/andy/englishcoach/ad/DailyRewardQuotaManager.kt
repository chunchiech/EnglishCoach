package com.andy.englishcoach.ad

import android.content.Context
import android.content.SharedPreferences
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/**
 * Supported Rewarded Ad reward types across EnglishCoach Android.
 */
enum class DailyRewardType(val rawValue: String) {
    COMBO("combo"),                         // 5 Words + 5 Quiz questions
    VOICE_TRANSLATION("voice_translation"); // 10 Voice Translation sentences

    companion object {
        fun fromRaw(raw: String?): DailyRewardType? = values().firstOrNull { it.rawValue == raw }
    }
}

/**
 * Thread-safe, unified manager governing the single daily rewarded ad grant
 * shared across all features in EnglishCoach Android (Asia/Taipei timezone).
 */
class DailyRewardQuotaManager(
    private val preferences: SharedPreferences,
    var dateProvider: () -> Date = { Date() }
) {

    companion object {
        const val PREFS_NAME = "englishcoach_daily_reward_quota"
        const val KEY_SHARED_DAILY_REWARD_DATE = "daily_reward_quota_date"
        const val KEY_SHARED_DAILY_REWARD_TYPE = "daily_reward_quota_claimed_type"
        const val KEY_CLAIMED_SESSION_IDS = "daily_reward_claimed_session_ids"
        const val TIME_ZONE_ID = "Asia/Taipei"

        @Volatile
        private var instance: DailyRewardQuotaManager? = null

        fun getInstance(context: Context): DailyRewardQuotaManager {
            return instance ?: synchronized(this) {
                instance ?: run {
                    val prefs = context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                    DailyRewardQuotaManager(prefs).also { instance = it }
                }
            }
        }

        fun forTesting(
            preferences: SharedPreferences,
            dateProvider: () -> Date = { Date() }
        ): DailyRewardQuotaManager {
            return DailyRewardQuotaManager(preferences, dateProvider).also {
                instance = it
            }
        }
    }

    private val lock = Any()
    private val claimedSessionIds = LinkedHashSet<String>()

    private val _hasClaimedRewardToday = MutableStateFlow(false)
    val hasClaimedRewardToday: StateFlow<Boolean> = _hasClaimedRewardToday.asStateFlow()

    private val _todayClaimedRewardType = MutableStateFlow<DailyRewardType?>(null)
    val todayClaimedRewardType: StateFlow<DailyRewardType?> = _todayClaimedRewardType.asStateFlow()

    init {
        loadPersistedState()
    }

    fun getTaipeiDateString(date: Date? = null): String {
        val targetDate = date ?: dateProvider()
        val formatter = SimpleDateFormat("yyyy-MM-dd", Locale.US).apply {
            timeZone = TimeZone.getTimeZone(TIME_ZONE_ID)
        }
        return formatter.format(targetDate)
    }

    /**
     * Checks whether the user can claim ANY rewarded ad today.
     * Returns false if user is Premium, or if the shared daily quota has already been consumed.
     */
    fun canClaimDailyReward(date: Date? = null, isPremium: Boolean): Boolean = synchronized(lock) {
        if (isPremium) return false
        val targetDateStr = getTaipeiDateString(date)
        val savedDate = preferences.getString(KEY_SHARED_DAILY_REWARD_DATE, null)
        val savedType = preferences.getString(KEY_SHARED_DAILY_REWARD_TYPE, null)

        if (savedDate == targetDateStr && !savedType.isNullOrBlank()) {
            return false // Already claimed a rewarded ad today
        }
        return true
    }

    /**
     * Returns the reward type claimed today (if any) under Asia/Taipei timezone.
     */
    fun claimedRewardTypeToday(date: Date? = null): DailyRewardType? = synchronized(lock) {
        val targetDateStr = getTaipeiDateString(date)
        val savedDate = preferences.getString(KEY_SHARED_DAILY_REWARD_DATE, null)
        if (savedDate == targetDateStr) {
            val typeRaw = preferences.getString(KEY_SHARED_DAILY_REWARD_TYPE, null)
            return DailyRewardType.fromRaw(typeRaw)
        }
        return null
    }

    fun isSessionClaimed(sessionId: String): Boolean = synchronized(lock) {
        return claimedSessionIds.contains(sessionId)
    }

    /**
     * Atomically validates eligibility, prevents duplicate session IDs, ensures
     * shared daily limit is not exceeded, executes the feature grant action,
     * and commits persistence upon success.
     */
    fun claimDailyReward(
        type: DailyRewardType,
        sessionId: String? = null,
        date: Date? = null,
        isPremium: Boolean,
        grantAction: () -> Boolean
    ): Boolean = synchronized(lock) {
        // 1. Pro users do not use rewarded ads
        if (isPremium) return false

        // 2. Anti-duplicate session tracking
        if (!sessionId.isNullOrBlank()) {
            if (claimedSessionIds.contains(sessionId)) {
                return false
            }
        }

        // 3. Shared Daily Limit Verification (Asia/Taipei)
        val targetDateStr = getTaipeiDateString(date)
        val savedDate = preferences.getString(KEY_SHARED_DAILY_REWARD_DATE, null)
        val savedType = preferences.getString(KEY_SHARED_DAILY_REWARD_TYPE, null)

        if (savedDate == targetDateStr && !savedType.isNullOrBlank()) {
            return false // Quota already consumed today
        }

        // 4. Execute Feature Grant Action
        val grantSuccess = grantAction()
        if (!grantSuccess) {
            return false
        }

        // 5. Commit and Persist Atomically
        preferences.edit()
            .putString(KEY_SHARED_DAILY_REWARD_DATE, targetDateStr)
            .putString(KEY_SHARED_DAILY_REWARD_TYPE, type.rawValue)
            .apply()

        if (!sessionId.isNullOrBlank()) {
            claimedSessionIds.add(sessionId)
            if (claimedSessionIds.size > 100) {
                val iterator = claimedSessionIds.iterator()
                if (iterator.hasNext()) {
                    iterator.next()
                    iterator.remove()
                }
            }
            saveSessionIds()
        }

        _hasClaimedRewardToday.value = true
        _todayClaimedRewardType.value = type
        return true
    }

    private fun loadPersistedState() = synchronized(lock) {
        val targetDateStr = getTaipeiDateString()
        val savedDate = preferences.getString(KEY_SHARED_DAILY_REWARD_DATE, null)
        val savedType = preferences.getString(KEY_SHARED_DAILY_REWARD_TYPE, null)

        if (savedDate == targetDateStr && !savedType.isNullOrBlank()) {
            _hasClaimedRewardToday.value = true
            _todayClaimedRewardType.value = DailyRewardType.fromRaw(savedType)
        } else {
            _hasClaimedRewardToday.value = false
            _todayClaimedRewardType.value = null
        }

        val rawSessions = preferences.getString(KEY_CLAIMED_SESSION_IDS, null)
        claimedSessionIds.clear()
        if (!rawSessions.isNullOrBlank()) {
            rawSessions.split(",").filter { it.isNotBlank() }.forEach {
                claimedSessionIds.add(it)
            }
        }
    }

    private fun saveSessionIds() {
        preferences.edit()
            .putString(KEY_CLAIMED_SESSION_IDS, claimedSessionIds.joinToString(","))
            .apply()
    }

    fun resetForTesting(date: Date? = null) = synchronized(lock) {
        preferences.edit()
            .remove(KEY_SHARED_DAILY_REWARD_DATE)
            .remove(KEY_SHARED_DAILY_REWARD_TYPE)
            .remove(KEY_CLAIMED_SESSION_IDS)
            .apply()
        claimedSessionIds.clear()
        _hasClaimedRewardToday.value = false
        _todayClaimedRewardType.value = null
    }
}
