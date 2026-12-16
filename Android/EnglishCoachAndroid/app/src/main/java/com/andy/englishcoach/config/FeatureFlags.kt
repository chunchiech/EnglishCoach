package com.andy.englishcoach.config

/**
 * Global feature flags for EnglishCoach Android.
 * Controls feature rollouts and platform UX parity with EnglishCoach iOS.
 */
object FeatureFlags {
    /**
     * Controls visibility of TOEIC listening practice entry points.
     * When set to true, TOEIC practice entries are visible on Dashboard and navigation.
     * Underlying code, database schemas, question bank assets, and permanent unlock records
     * remain 100% intact.
     */
    const val IS_TOEIC_PRACTICE_ENABLED: Boolean = true
}
