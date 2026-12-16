package com.andy.englishcoach.phototranslation

import android.content.Context
import android.content.SharedPreferences
import com.andy.englishcoach.billing.DefaultBillingRepository
import com.andy.englishcoach.billing.PremiumEntitlementProvider
import java.time.Clock
import java.time.LocalDate
import java.time.ZoneId
import java.time.format.DateTimeFormatter

/**
 * Quota manager for Photo & Screenshot Translation.
 * Source of truth: iOS PhotoTranslationUsageManager.swift:
 * - 10 free translations per day (reset Asia/Taipei midnight)
 * - Rewarded ad grants +10 bonus translations (persists across daily rollover)
 * - PRO users have unlimited photo translations
 */
class PhotoTranslationUsageManager(
    private val prefs: SharedPreferences,
    private val entitlementProvider: PremiumEntitlementProvider = DefaultBillingRepository(),
    private val clock: Clock = Clock.system(ZoneId.of("Asia/Taipei"))
) {
    companion object {
        const val PREFS_NAME = "englishcoach_photo_translation_usage"
        const val KEY_USED_COUNT = "photo_translation_used_count"
        const val KEY_LAST_RESET_DATE = "photo_translation_last_reset_date"
        const val KEY_BONUS_QUOTA = "photo_translation_bonus_quota"
        const val DAILY_FREE_LIMIT = 10
        const val BONUS_PER_AD = 10

        fun create(
            context: Context,
            entitlementProvider: PremiumEntitlementProvider
        ): PhotoTranslationUsageManager {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            return PhotoTranslationUsageManager(prefs, entitlementProvider)
        }
    }

    private val claimedSessionIds = mutableSetOf<String>()

    private fun todayString(): String = LocalDate.now(clock).format(DateTimeFormatter.ISO_LOCAL_DATE)

    private fun ensureCurrentDay() {
        val today = todayString()
        val lastReset = prefs.getString(KEY_LAST_RESET_DATE, null)
        if (lastReset != today) {
            prefs.edit()
                .putString(KEY_LAST_RESET_DATE, today)
                .putInt(KEY_USED_COUNT, 0)
                .apply()
        }
    }

    val isPremium: Boolean
        get() = entitlementProvider.isPremium

    val usedCountToday: Int
        get() {
            ensureCurrentDay()
            return prefs.getInt(KEY_USED_COUNT, 0)
        }

    val bonusQuota: Int
        get() = prefs.getInt(KEY_BONUS_QUOTA, 0)

    val remainingTranslations: Int
        get() {
            if (isPremium) return Int.MAX_VALUE
            ensureCurrentDay()
            val freeRemaining = maxOf(0, DAILY_FREE_LIMIT - usedCountToday)
            return freeRemaining + bonusQuota
        }

    fun canTranslate(): Boolean {
        return isPremium || remainingTranslations > 0
    }

    fun recordUsage() {
        if (isPremium) return
        ensureCurrentDay()
        val used = prefs.getInt(KEY_USED_COUNT, 0)
        if (used < DAILY_FREE_LIMIT) {
            prefs.edit().putInt(KEY_USED_COUNT, used + 1).apply()
        } else {
            val bonus = prefs.getInt(KEY_BONUS_QUOTA, 0)
            if (bonus > 0) {
                prefs.edit().putInt(KEY_BONUS_QUOTA, bonus - 1).apply()
            }
        }
    }

    fun grantRewardedAdBonus(sessionId: String? = null): Boolean {
        if (isPremium) return false
        if (sessionId != null && !claimedSessionIds.add(sessionId)) {
            return false
        }
        val currentBonus = prefs.getInt(KEY_BONUS_QUOTA, 0)
        prefs.edit().putInt(KEY_BONUS_QUOTA, currentBonus + BONUS_PER_AD).apply()
        return true
    }
}
