package com.andy.englishcoach.ad

import com.andy.englishcoach.BuildConfig

/**
 * Encapsulates AdMob configuration for the current runtime environment.
 *
 * Separation & Safety Rules:
 * - Debug builds use Google's official Android test IDs for App ID, Rewarded, and Interstitial.
 * - Release builds require explicit production IDs; they NEVER silently fall back to test IDs.
 * - When production IDs are missing, [isConfigured] is false, and AdManager safely disables ad loading
 *   and fails open without throwing exceptions or blocking the user.
 */
data class AdConfiguration(
    val appId: String,
    val rewardedAdUnitId: String,
    val interstitialAdUnitId: String,
    val isConfigured: Boolean,
    val isTestEnvironment: Boolean
) {
    companion object {
        /**
         * Resolves the runtime configuration from the generated [BuildConfig].
         * In Release mode, strictly validates that IDs meet structural production requirements
         * via [AdMobIdValidator] and are not test or placeholder IDs.
         */
        fun current(): AdConfiguration {
            val isTestEnv = BuildConfig.IS_ADMOB_TEST_ENVIRONMENT
            val configured = if (isTestEnv) {
                BuildConfig.IS_ADMOB_CONFIGURED &&
                    BuildConfig.ADMOB_APP_ID.isNotBlank() &&
                    BuildConfig.ADMOB_REWARDED_AD_UNIT_ID.isNotBlank()
            } else {
                BuildConfig.IS_ADMOB_CONFIGURED &&
                    AdMobIdValidator.validateProductionConfig(
                        appId = BuildConfig.ADMOB_APP_ID,
                        rewardedUnitId = BuildConfig.ADMOB_REWARDED_AD_UNIT_ID,
                        interstitialUnitId = BuildConfig.ADMOB_INTERSTITIAL_AD_UNIT_ID
                    ) is AdMobValidationResult.Valid
            }

            return AdConfiguration(
                appId = BuildConfig.ADMOB_APP_ID,
                rewardedAdUnitId = BuildConfig.ADMOB_REWARDED_AD_UNIT_ID,
                interstitialAdUnitId = BuildConfig.ADMOB_INTERSTITIAL_AD_UNIT_ID,
                isConfigured = configured,
                isTestEnvironment = isTestEnv
            )
        }

        /**
         * Test factory for constructing explicit configurations in unit tests.
         */
        fun forTesting(
            appId: String = DefaultAdManager.TEST_APP_ID,
            rewardedAdUnitId: String = DefaultAdManager.TEST_REWARDED_AD_UNIT_ID,
            interstitialAdUnitId: String = DefaultAdManager.TEST_INTERSTITIAL_AD_UNIT_ID,
            isConfigured: Boolean = true,
            isTestEnvironment: Boolean = true
        ): AdConfiguration {
            return AdConfiguration(
                appId = appId,
                rewardedAdUnitId = rewardedAdUnitId,
                interstitialAdUnitId = interstitialAdUnitId,
                isConfigured = isConfigured,
                isTestEnvironment = isTestEnvironment
            )
        }
    }
}
