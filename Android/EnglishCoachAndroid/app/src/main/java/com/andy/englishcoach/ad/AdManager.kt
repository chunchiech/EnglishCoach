package com.andy.englishcoach.ad

import android.app.Activity
import android.content.Context
import android.util.Log
import com.andy.englishcoach.billing.DefaultBillingRepository
import com.andy.englishcoach.billing.PremiumEntitlementProvider
import com.google.android.gms.ads.AdError
import com.google.android.gms.ads.AdRequest
import com.google.android.gms.ads.FullScreenContentCallback
import com.google.android.gms.ads.LoadAdError
import com.google.android.gms.ads.MobileAds
import com.google.android.gms.ads.interstitial.InterstitialAd
import com.google.android.gms.ads.interstitial.InterstitialAdLoadCallback
import com.google.android.gms.ads.rewarded.RewardedAd
import com.google.android.gms.ads.rewarded.RewardedAdLoadCallback
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Interface abstraction for Google Mobile Ads (AdMob).
 *
 * Rules:
 * 1. Safe Test IDs: Uses Google's official Android test IDs until production IDs are provisioned.
 * 2. Premium Exemption: Premium users are never shown ads.
 * 3. Fail-Open: Ad failure or absence must never block user progression or decrement quota.
 * 4. Strict Reward Verification: Quota bonuses are granted only upon genuine onUserEarnedReward callbacks.
 */
interface AdManager {
    fun initialize(context: Context)
    fun loadRewardedAd(context: Context)
    fun isRewardedAdReady(): Boolean
    fun showRewardedAd(activity: Activity, onRewardEarned: () -> Unit, onAdDismissed: () -> Unit)
    fun showRewardedAd(
        activity: Activity,
        onRewardEarned: () -> Unit,
        onAdDismissed: () -> Unit,
        onError: ((String) -> Unit)?
    ) {
        showRewardedAd(activity, onRewardEarned, onAdDismissed)
    }
    fun loadInterstitialAd(context: Context)
    fun isInterstitialAdReady(): Boolean
    fun showInterstitialAd(activity: Activity, onAdDismissed: () -> Unit)
}

class DefaultAdManager(
    private val entitlementProvider: PremiumEntitlementProvider = DefaultBillingRepository(),
    val config: AdConfiguration = AdConfiguration.current()
) : AdManager {

    constructor(
        entitlementProvider: PremiumEntitlementProvider,
        rewardedAdUnitId: String,
        interstitialAdUnitId: String
    ) : this(
        entitlementProvider = entitlementProvider,
        config = AdConfiguration.forTesting(
            rewardedAdUnitId = rewardedAdUnitId,
            interstitialAdUnitId = interstitialAdUnitId,
            isConfigured = rewardedAdUnitId.isNotBlank() && interstitialAdUnitId.isNotBlank()
        )
    )

    companion object {
        private const val TAG = "AdManager"

        // Google Official Android Test Ad Unit IDs
        const val TEST_APP_ID = "ca-app-pub-3940256099942544~3347511713"
        const val TEST_REWARDED_AD_UNIT_ID = "ca-app-pub-3940256099942544/5224354917"
        const val TEST_INTERSTITIAL_AD_UNIT_ID = "ca-app-pub-3940256099942544/1033173712"
    }

    private var isInitialized = false
    private var rewardedAd: RewardedAd? = null
    private var isRewardedAdLoading = false

    private var interstitialAd: InterstitialAd? = null
    private var isInterstitialAdLoading = false

    override fun initialize(context: Context) {
        if (isInitialized) return
        if (!config.isConfigured) {
            Log.w(TAG, "AdMob is not configured for this build (isTest=${config.isTestEnvironment}). Skipping MobileAds initialization.")
            return
        }
        try {
            MobileAds.initialize(context) {
                Log.d(TAG, "Google Mobile Ads initialized successfully (isTest=${config.isTestEnvironment}).")
            }
            isInitialized = true
            loadRewardedAd(context)
            loadInterstitialAd(context)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to initialize Google Mobile Ads", e)
        }
    }

    override fun loadRewardedAd(context: Context) {
        if (entitlementProvider.isPremium) return
        if (!config.isConfigured || config.rewardedAdUnitId.isBlank()) {
            Log.d(TAG, "Rewarded ad load skipped: AdMob is unconfigured.")
            return
        }
        if (rewardedAd != null || isRewardedAdLoading) return

        isRewardedAdLoading = true
        val adRequest = AdRequest.Builder().build()
        RewardedAd.load(
            context,
            config.rewardedAdUnitId,
            adRequest,
            object : RewardedAdLoadCallback() {
                override fun onAdLoaded(ad: RewardedAd) {
                    rewardedAd = ad
                    isRewardedAdLoading = false
                    Log.d(TAG, "Rewarded ad loaded successfully.")
                }

                override fun onAdFailedToLoad(loadAdError: LoadAdError) {
                    rewardedAd = null
                    isRewardedAdLoading = false
                    Log.w(TAG, "Rewarded ad failed to load: ${loadAdError.message}")
                }
            }
        )
    }

    override fun isRewardedAdReady(): Boolean {
        if (entitlementProvider.isPremium) return false
        if (!config.isConfigured) return false
        return rewardedAd != null
    }

    override fun showRewardedAd(
        activity: Activity,
        onRewardEarned: () -> Unit,
        onAdDismissed: () -> Unit
    ) {
        showRewardedAd(activity, onRewardEarned, onAdDismissed, null)
    }

    override fun showRewardedAd(
        activity: Activity,
        onRewardEarned: () -> Unit,
        onAdDismissed: () -> Unit,
        onError: ((String) -> Unit)?
    ) {
        if (entitlementProvider.isPremium) {
            // Premium users do not watch ads
            onAdDismissed()
            return
        }

        if (!config.isConfigured || config.rewardedAdUnitId.isBlank()) {
            Log.w(TAG, "AdMob unconfigured in current environment; fail-open dismiss without reward.")
            onError?.invoke("廣告尚未準備就緒")
            onAdDismissed()
            return
        }

        val ad = rewardedAd
        if (ad == null) {
            Log.w(TAG, "Rewarded ad not ready; fail-open dismiss.")
            loadRewardedAd(activity)
            onError?.invoke("廣告正在載入中，請稍後再試")
            onAdDismissed()
            return
        }

        val rewardEarnedOnce = AtomicBoolean(false)

        ad.fullScreenContentCallback = object : FullScreenContentCallback() {
            override fun onAdDismissedFullScreenContent() {
                rewardedAd = null
                loadRewardedAd(activity)
                onAdDismissed()
            }

            override fun onAdFailedToShowFullScreenContent(adError: AdError) {
                Log.w(TAG, "Rewarded ad failed to show: ${adError.message}")
                rewardedAd = null
                loadRewardedAd(activity)
                onError?.invoke("廣告播放失敗，請稍後再試")
                onAdDismissed()
            }
        }

        ad.show(activity) { rewardItem ->
            if (rewardEarnedOnce.compareAndSet(false, true)) {
                Log.d(TAG, "User earned reward: ${rewardItem.amount} ${rewardItem.type}")
                onRewardEarned()
            }
        }
    }

    override fun loadInterstitialAd(context: Context) {
        if (entitlementProvider.isPremium) return
        if (!config.isConfigured || config.interstitialAdUnitId.isBlank()) {
            Log.d(TAG, "Interstitial ad load skipped: AdMob is unconfigured.")
            return
        }
        if (interstitialAd != null || isInterstitialAdLoading) return

        isInterstitialAdLoading = true
        val adRequest = AdRequest.Builder().build()
        InterstitialAd.load(
            context,
            config.interstitialAdUnitId,
            adRequest,
            object : InterstitialAdLoadCallback() {
                override fun onAdLoaded(ad: InterstitialAd) {
                    interstitialAd = ad
                    isInterstitialAdLoading = false
                    Log.d(TAG, "Interstitial ad loaded successfully.")
                }

                override fun onAdFailedToLoad(loadAdError: LoadAdError) {
                    interstitialAd = null
                    isInterstitialAdLoading = false
                    Log.w(TAG, "Interstitial ad failed to load: ${loadAdError.message}")
                }
            }
        )
    }

    override fun isInterstitialAdReady(): Boolean {
        if (entitlementProvider.isPremium) return false
        if (!config.isConfigured) return false
        return interstitialAd != null
    }

    override fun showInterstitialAd(activity: Activity, onAdDismissed: () -> Unit) {
        if (entitlementProvider.isPremium) {
            onAdDismissed()
            return
        }

        if (!config.isConfigured || config.interstitialAdUnitId.isBlank()) {
            Log.w(TAG, "AdMob unconfigured in current environment; fail-open dismiss.")
            onAdDismissed()
            return
        }

        val ad = interstitialAd
        if (ad == null) {
            Log.w(TAG, "Interstitial ad not ready; fail-open dismiss.")
            loadInterstitialAd(activity)
            onAdDismissed()
            return
        }

        ad.fullScreenContentCallback = object : FullScreenContentCallback() {
            override fun onAdDismissedFullScreenContent() {
                interstitialAd = null
                loadInterstitialAd(activity)
                onAdDismissed()
            }

            override fun onAdFailedToShowFullScreenContent(adError: AdError) {
                Log.w(TAG, "Interstitial ad failed to show: ${adError.message}")
                interstitialAd = null
                loadInterstitialAd(activity)
                onAdDismissed()
            }
        }

        ad.show(activity)
    }
}
