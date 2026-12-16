package com.andy.englishcoach.data.preference

import android.content.Context
import android.content.SharedPreferences
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import java.time.Clock
import java.time.LocalDate
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.time.temporal.ChronoUnit

/**
 * Tracks consecutive study days (連續學習天數) in Asia/Taipei timezone.
 * Mirrors iOS StudyStreakManager.swift using lightweight SharedPreferences (Room v6 untouched).
 */
class StudyStreakManager(
    private val prefs: SharedPreferences,
    private val clock: Clock = Clock.system(ZoneId.of(TIME_ZONE_ID))
) {

    companion object {
        const val PREF_NAME = "english_coach_study_streak"
        const val TIME_ZONE_ID = "Asia/Taipei"
        private const val KEY_CURRENT_STREAK = "study_streak_current_days"
        private const val KEY_LONGEST_STREAK = "study_streak_longest_days"
        private const val KEY_LAST_STUDY_DATE = "study_streak_last_date"
        private val DATE_FORMATTER = DateTimeFormatter.ISO_LOCAL_DATE

        fun create(context: Context): StudyStreakManager {
            val prefs = context.applicationContext.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE)
            return StudyStreakManager(prefs)
        }
    }

    private val _currentStreak = MutableStateFlow(0)
    val currentStreak: StateFlow<Int> = _currentStreak.asStateFlow()

    private val _longestStreak = MutableStateFlow(0)
    val longestStreak: StateFlow<Int> = _longestStreak.asStateFlow()

    init {
        refreshCurrentStreak()
    }

    private fun todayDate(): LocalDate = LocalDate.now(clock)

    @Synchronized
    fun refreshCurrentStreak(): Int {
        val savedStreak = prefs.getInt(KEY_CURRENT_STREAK, 0).coerceAtLeast(0)
        val savedLongest = prefs.getInt(KEY_LONGEST_STREAK, 0).coerceAtLeast(savedStreak)
        val lastDateStr = prefs.getString(KEY_LAST_STUDY_DATE, null)

        val effectiveStreak = if (lastDateStr.isNullOrBlank()) {
            0
        } else {
            val lastDate = runCatching { LocalDate.parse(lastDateStr, DATE_FORMATTER) }.getOrNull()
            if (lastDate == null) {
                0
            } else {
                val daysBetween = ChronoUnit.DAYS.between(lastDate, todayDate())
                if (daysBetween in 0L..1L) savedStreak else 0
            }
        }

        _currentStreak.value = effectiveStreak
        _longestStreak.value = savedLongest
        return effectiveStreak
    }

    /**
     * Records a completed study activity for today (Asia/Taipei).
     * - Same day: idempotent (keeps existing streak, minimum 1).
     * - Consecutive day (gap == 1): increments streak by 1.
     * - Gap > 1 day or first activity: resets streak to 1.
     */
    @Synchronized
    fun recordStudyActivity(): Int {
        val today = todayDate()
        val todayStr = today.format(DATE_FORMATTER)
        val savedStreak = prefs.getInt(KEY_CURRENT_STREAK, 0).coerceAtLeast(0)
        val savedLongest = prefs.getInt(KEY_LONGEST_STREAK, 0).coerceAtLeast(savedStreak)
        val lastDateStr = prefs.getString(KEY_LAST_STUDY_DATE, null)
        val lastDate = lastDateStr?.let { runCatching { LocalDate.parse(it, DATE_FORMATTER) }.getOrNull() }

        val newStreak = when {
            lastDate == null -> 1
            else -> {
                val daysBetween = ChronoUnit.DAYS.between(lastDate, today)
                when {
                    daysBetween <= 0L -> maxOf(1, savedStreak)
                    daysBetween == 1L -> savedStreak + 1
                    else -> 1
                }
            }
        }
        val newLongest = maxOf(savedLongest, newStreak)

        prefs.edit()
            .putInt(KEY_CURRENT_STREAK, newStreak)
            .putInt(KEY_LONGEST_STREAK, newLongest)
            .putString(KEY_LAST_STUDY_DATE, todayStr)
            .apply()

        _currentStreak.value = newStreak
        _longestStreak.value = newLongest
        return newStreak
    }
}
