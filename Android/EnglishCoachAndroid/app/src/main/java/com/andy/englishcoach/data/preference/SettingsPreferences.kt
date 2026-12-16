package com.andy.englishcoach.data.preference

import android.content.Context
import android.content.SharedPreferences

/**
 * Storage abstraction for user profile, audio/TTS settings, and product personalization.
 * Uses exact iOS EnglishCoach AppStorage keys and defaults for parity.
 */
interface SettingsPreferences {
    fun getDisplayName(): String
    fun setDisplayName(name: String)

    fun getAvatarEmoji(): String
    fun setAvatarEmoji(emoji: String)

    fun isHapticFeedbackEnabled(): Boolean
    fun setHapticFeedbackEnabled(enabled: Boolean)

    fun isAutoSpeakEnabled(): Boolean
    fun setAutoSpeakEnabled(enabled: Boolean)

    fun getDailyTarget(): Int
    fun setDailyTarget(target: Int)

    fun hasSeenLearningGuide(): Boolean = false
    fun setHasSeenLearningGuide(seen: Boolean) {}

    fun getThemeMode(): String = "system"
    fun setThemeMode(mode: String) {}
}

/**
 * SharedPreferences implementation of SettingsPreferences.
 */
class SharedPreferencesSettingsPreferences(
    private val prefs: SharedPreferences
) : SettingsPreferences {

    companion object {
        const val KEY_USER_DISPLAY_NAME = "user_display_name"
        const val KEY_USER_AVATAR_EMOJI = "user_avatar_emoji"
        const val KEY_HAPTIC_FEEDBACK = "haptic_feedback_enabled"
        const val KEY_DAILY_TARGET = "daily_learning_target"
        const val KEY_AUTO_SPEAK = "auto_speak_enabled"
        const val KEY_HAS_SEEN_LEARNING_GUIDE = "has_seen_learning_guide_v1"
        const val KEY_THEME_MODE = "app_theme_mode"

        const val DEFAULT_DISPLAY_NAME = "英語學習者"
        const val DEFAULT_AVATAR_EMOJI = "🐶"
        const val DEFAULT_HAPTIC_FEEDBACK = true
        const val DEFAULT_DAILY_TARGET = 10
        const val DEFAULT_AUTO_SPEAK = true

        val AVAILABLE_AVATAR_EMOJIS = listOf(
            "🐶", "🍞", "🎓", "🌟", "🦁", "🐱",
            "🐻", "🦊", "🐨", "🚀", "💡", "🎯"
        )

        fun create(context: Context): SharedPreferencesSettingsPreferences {
            val sharedPrefs = context.getSharedPreferences(
                SharedPreferencesDailyLearningPreferences.PREFS_NAME,
                Context.MODE_PRIVATE
            )
            return SharedPreferencesSettingsPreferences(sharedPrefs)
        }
    }

    override fun getDisplayName(): String {
        return prefs.getString(KEY_USER_DISPLAY_NAME, DEFAULT_DISPLAY_NAME) ?: DEFAULT_DISPLAY_NAME
    }

    override fun setDisplayName(name: String) {
        val trimmed = name.trim()
        if (trimmed.isNotEmpty()) {
            prefs.edit().putString(KEY_USER_DISPLAY_NAME, trimmed).apply()
        }
    }

    override fun getAvatarEmoji(): String {
        return prefs.getString(KEY_USER_AVATAR_EMOJI, DEFAULT_AVATAR_EMOJI) ?: DEFAULT_AVATAR_EMOJI
    }

    override fun setAvatarEmoji(emoji: String) {
        prefs.edit().putString(KEY_USER_AVATAR_EMOJI, emoji).apply()
    }

    override fun isHapticFeedbackEnabled(): Boolean {
        return prefs.getBoolean(KEY_HAPTIC_FEEDBACK, DEFAULT_HAPTIC_FEEDBACK)
    }

    override fun setHapticFeedbackEnabled(enabled: Boolean) {
        prefs.edit().putBoolean(KEY_HAPTIC_FEEDBACK, enabled).apply()
    }

    override fun isAutoSpeakEnabled(): Boolean {
        return prefs.getBoolean(KEY_AUTO_SPEAK, DEFAULT_AUTO_SPEAK)
    }

    override fun setAutoSpeakEnabled(enabled: Boolean) {
        prefs.edit().putBoolean(KEY_AUTO_SPEAK, enabled).apply()
    }

    override fun getDailyTarget(): Int {
        val raw = prefs.getInt(KEY_DAILY_TARGET, DEFAULT_DAILY_TARGET)
        if (raw == -1 || raw == 200 || raw == 300) {
            // Safely migrate deprecated Unlimited (-1) and legacy targets to 100 (matching iOS migration)
            setDailyTarget(100)
            return 100
        }
        return raw
    }

    override fun setDailyTarget(target: Int) {
        prefs.edit().putInt(KEY_DAILY_TARGET, target).apply()
    }

    override fun hasSeenLearningGuide(): Boolean {
        return prefs.getBoolean(KEY_HAS_SEEN_LEARNING_GUIDE, false)
    }

    override fun setHasSeenLearningGuide(seen: Boolean) {
        prefs.edit().putBoolean(KEY_HAS_SEEN_LEARNING_GUIDE, seen).apply()
    }

    override fun getThemeMode(): String {
        return prefs.getString(KEY_THEME_MODE, "system") ?: "system"
    }

    override fun setThemeMode(mode: String) {
        prefs.edit().putString(KEY_THEME_MODE, mode).apply()
    }
}

/**
 * In-memory implementation of SettingsPreferences for isolated unit testing.
 */
class InMemorySettingsPreferences(
    private var displayName: String = SharedPreferencesSettingsPreferences.DEFAULT_DISPLAY_NAME,
    private var avatarEmoji: String = SharedPreferencesSettingsPreferences.DEFAULT_AVATAR_EMOJI,
    private var hapticFeedbackEnabled: Boolean = SharedPreferencesSettingsPreferences.DEFAULT_HAPTIC_FEEDBACK,
    private var autoSpeakEnabled: Boolean = SharedPreferencesSettingsPreferences.DEFAULT_AUTO_SPEAK,
    private var dailyTarget: Int = SharedPreferencesSettingsPreferences.DEFAULT_DAILY_TARGET,
    private var seenLearningGuide: Boolean = false,
    private var themeMode: String = "system"
) : SettingsPreferences {

    override fun isAutoSpeakEnabled(): Boolean = autoSpeakEnabled

    override fun setAutoSpeakEnabled(enabled: Boolean) {
        autoSpeakEnabled = enabled
    }

    override fun getDisplayName(): String = displayName

    override fun setDisplayName(name: String) {
        val trimmed = name.trim()
        if (trimmed.isNotEmpty()) {
            displayName = trimmed
        }
    }

    override fun getAvatarEmoji(): String = avatarEmoji

    override fun setAvatarEmoji(emoji: String) {
        avatarEmoji = emoji
    }

    override fun isHapticFeedbackEnabled(): Boolean = hapticFeedbackEnabled

    override fun setHapticFeedbackEnabled(enabled: Boolean) {
        hapticFeedbackEnabled = enabled
    }

    override fun getDailyTarget(): Int {
        if (dailyTarget == -1 || dailyTarget == 200 || dailyTarget == 300) {
            dailyTarget = 100
        }
        return dailyTarget
    }

    override fun setDailyTarget(target: Int) {
        dailyTarget = target
    }

    override fun hasSeenLearningGuide(): Boolean = seenLearningGuide

    override fun setHasSeenLearningGuide(seen: Boolean) {
        seenLearningGuide = seen
    }

    override fun getThemeMode(): String = themeMode

    override fun setThemeMode(mode: String) {
        themeMode = mode
    }
}
