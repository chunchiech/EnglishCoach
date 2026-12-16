package com.andy.englishcoach.ad

/**
 * Result of AdMob production configuration validation.
 */
sealed class AdMobValidationResult {
    object Valid : AdMobValidationResult()
    data class Invalid(val errors: List<String>) : AdMobValidationResult() {
        val summary: String get() = errors.joinToString("; ")
    }
}

/**
 * Validator for AdMob configuration IDs.
 *
 * Rules:
 * 1. Rejects missing, blank, or whitespace-only IDs.
 * 2. Rejects Google's official Android test App ID and test ad-unit IDs.
 * 3. Rejects known all-zero placeholder dummy IDs.
 * 4. Rejects malformed App ID or ad-unit ID strings based on Google's documented syntax:
 *    - App ID: ca-app-pub-[0-9]{16}~[0-9]{10}
 *    - Ad Unit ID: ca-app-pub-[0-9]{16}/[0-9]{10}
 * 5. Rejects identical Rewarded and Interstitial ad-unit IDs.
 * 6. Note: Successful format validation verifies structural compliance only;
 *    it does NOT verify whether the IDs actually exist or belong to this AdMob account.
 */
object AdMobIdValidator {

    // Google Official Android Test IDs
    const val TEST_PUBLISHER_ID = "3940256099942544"
    const val TEST_APP_ID = "ca-app-pub-3940256099942544~3347511713"
    const val TEST_REWARDED_AD_UNIT_ID = "ca-app-pub-3940256099942544/5224354917"
    const val TEST_INTERSTITIAL_AD_UNIT_ID = "ca-app-pub-3940256099942544/1033173712"

    // Known all-zero placeholder dummy IDs
    const val DUMMY_PUBLISHER_ID = "0000000000000000"
    const val DUMMY_APP_ID = "ca-app-pub-0000000000000000~0000000000"
    const val DUMMY_AD_UNIT_ID = "ca-app-pub-0000000000000000/0000000000"

    private val APP_ID_REGEX = Regex("""^ca-app-pub-\d{16}~\d{10}$""")
    private val AD_UNIT_ID_REGEX = Regex("""^ca-app-pub-\d{16}/\d{10}$""")

    /**
     * Validates whether the given IDs meet strict structural requirements for a production release.
     * Note: [interstitialUnitId] is optional when interstitial ads are not in use.
     */
    fun validateProductionConfig(
        appId: String?,
        rewardedUnitId: String?,
        interstitialUnitId: String? = null
    ): AdMobValidationResult {
        val errors = mutableListOf<String>()

        // 1. Missing or blank for required IDs (App ID and Rewarded Ad Unit ID)
        if (appId.isNullOrBlank()) errors.add("AdMob App ID is missing or blank")
        if (rewardedUnitId.isNullOrBlank()) errors.add("Rewarded Ad Unit ID is missing or blank")

        if (errors.isNotEmpty()) {
            return AdMobValidationResult.Invalid(errors)
        }

        val trimmedAppId = appId!!.trim()
        val trimmedRewardedId = rewardedUnitId!!.trim()
        val trimmedInterstitialId = interstitialUnitId?.trim()?.takeIf { it.isNotBlank() }

        // 2. Reject Google official test IDs and test publisher ID
        if (trimmedAppId == TEST_APP_ID || trimmedAppId.contains(TEST_PUBLISHER_ID)) {
            errors.add("AdMob App ID is using Google official test ID / test publisher ID")
        }
        if (trimmedRewardedId == TEST_REWARDED_AD_UNIT_ID || trimmedRewardedId.contains(TEST_PUBLISHER_ID)) {
            errors.add("Rewarded Ad Unit ID is using Google official test ID / test publisher ID")
        }
        if (trimmedInterstitialId != null && (trimmedInterstitialId == TEST_INTERSTITIAL_AD_UNIT_ID || trimmedInterstitialId.contains(TEST_PUBLISHER_ID))) {
            errors.add("Interstitial Ad Unit ID is using Google official test ID / test publisher ID")
        }

        // 3. Reject known all-zero placeholder dummy IDs
        if (trimmedAppId == DUMMY_APP_ID || trimmedAppId.contains(DUMMY_PUBLISHER_ID)) {
            errors.add("AdMob App ID is using all-zero placeholder ID")
        }
        if (trimmedRewardedId == DUMMY_AD_UNIT_ID || trimmedRewardedId.contains(DUMMY_PUBLISHER_ID)) {
            errors.add("Rewarded Ad Unit ID is using all-zero placeholder ID")
        }
        if (trimmedInterstitialId != null && (trimmedInterstitialId == DUMMY_AD_UNIT_ID || trimmedInterstitialId.contains(DUMMY_PUBLISHER_ID))) {
            errors.add("Interstitial Ad Unit ID is using all-zero placeholder ID")
        }

        // 4. Format validation
        if (!APP_ID_REGEX.matches(trimmedAppId)) {
            errors.add("AdMob App ID format is invalid (expected: ca-app-pub-XXXXXXXXXXXXXXXX~XXXXXXXXXX)")
        }
        if (!AD_UNIT_ID_REGEX.matches(trimmedRewardedId)) {
            errors.add("Rewarded Ad Unit ID format is invalid (expected: ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX)")
        }
        if (trimmedInterstitialId != null && !AD_UNIT_ID_REGEX.matches(trimmedInterstitialId)) {
            errors.add("Interstitial Ad Unit ID format is invalid (expected: ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX)")
        }

        // 5. Distinct Rewarded and Interstitial ad units (when Interstitial is provided)
        if (trimmedInterstitialId != null && trimmedRewardedId == trimmedInterstitialId) {
            errors.add("Rewarded and Interstitial ad unit IDs must be distinct and cannot be identical")
        }

        return if (errors.isEmpty()) AdMobValidationResult.Valid else AdMobValidationResult.Invalid(errors)
    }

    /**
     * Checks if a single App ID satisfies production format requirements.
     */
    fun isValidProductionAppId(appId: String?): Boolean {
        if (appId.isNullOrBlank()) return false
        val trimmed = appId.trim()
        if (trimmed.contains(TEST_PUBLISHER_ID) || trimmed.contains(DUMMY_PUBLISHER_ID)) return false
        return APP_ID_REGEX.matches(trimmed)
    }

    /**
     * Checks if a single Ad Unit ID satisfies production format requirements.
     */
    fun isValidProductionAdUnitId(unitId: String?): Boolean {
        if (unitId.isNullOrBlank()) return false
        val trimmed = unitId.trim()
        if (trimmed.contains(TEST_PUBLISHER_ID) || trimmed.contains(DUMMY_PUBLISHER_ID)) return false
        return AD_UNIT_ID_REGEX.matches(trimmed)
    }
}
