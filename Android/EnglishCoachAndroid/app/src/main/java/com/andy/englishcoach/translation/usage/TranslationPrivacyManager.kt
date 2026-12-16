package com.andy.englishcoach.translation.usage

import android.content.Context
import android.content.SharedPreferences

/**
 * Manages user consent for Voice/Photo/Speaking translation privacy disclosure.
 * Source of truth: iOS TranslationPrivacyManager.swift.
 */
class TranslationPrivacyManager(
    private val prefs: SharedPreferences
) {
    companion object {
        const val PREFS_NAME = "englishcoach_translation_privacy"
        const val KEY_CONSENT_GRANTED = "translation_privacy_consent_granted"

        fun create(context: Context): TranslationPrivacyManager {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            return TranslationPrivacyManager(prefs)
        }
    }

    val isConsentGranted: Boolean
        get() = prefs.getBoolean(KEY_CONSENT_GRANTED, false)

    fun grantConsent() {
        prefs.edit().putBoolean(KEY_CONSENT_GRANTED, true).apply()
    }

    fun revokeConsent() {
        prefs.edit().putBoolean(KEY_CONSENT_GRANTED, false).apply()
    }
}
