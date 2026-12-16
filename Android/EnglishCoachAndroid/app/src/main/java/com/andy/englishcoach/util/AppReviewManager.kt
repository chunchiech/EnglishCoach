package com.andy.englishcoach.util

import android.app.Activity
import android.content.Context
import android.content.SharedPreferences
import com.google.android.play.core.review.ReviewInfo
import com.google.android.play.core.review.ReviewManager
import com.google.android.play.core.review.ReviewManagerFactory
import java.util.concurrent.TimeUnit

/**
 * Android 官方原生評價管理員 (Google Play In-App Review API)
 * 嚴格遵循 Google Play 官方評價政策與 Android HIG：
 *
 * 1. 使用 Google Play In-App Review API (ReviewManager, ReviewInfo)。
 * 2. 在完成重要學習里程碑後，適當時機請求原生評價。
 * 3. 不自行模擬或製作 Google Play 評分介面。
 * 4. 評價 API 的呼叫與實際顯示分開處理：Google Play 系統自行決定是否向使用者顯示評價視窗。
 * 5. 不保證 Google Play 一定顯示評價視窗，呼叫後皆平順返回接續原流程。
 * 6. 不以滿意度篩選公開評價對象、不要求五星或特定分數、不提供獎勵換取評價。
 * 7. 不因未評價而限制任何功能或權益。
 * 8. 設計合理的觸發冷卻與頻率限制（30 天間隔、版本檢查），不重複打擾使用者。
 */
class AppReviewManager(
    private val context: Context,
    private val reviewManagerProvider: () -> ReviewManager = { ReviewManagerFactory.create(context) },
    private val timeProvider: () -> Long = { System.currentTimeMillis() }
) {

    companion object {
        const val PREFS_NAME = "englishcoach_app_review_prefs"
        const val KEY_LAST_REQUEST_TIME = "last_review_request_time"
        const val KEY_LAST_REQUEST_VERSION_CODE = "last_review_request_version_code"
        
        const val MINIMUM_DAYS_BETWEEN_REQUESTS = 30
        const val TARGET_DAILY_QUESTIONS = 10

        @Volatile
        private var instance: AppReviewManager? = null

        fun getInstance(context: Context): AppReviewManager {
            return instance ?: synchronized(this) {
                instance ?: AppReviewManager(context.applicationContext).also { instance = it }
            }
        }
    }

    /**
     * 學習里程碑觸發點
     */
    enum class ReviewMilestone {
        /// 完成每日學習目標（例如 10 題）
        DAILY_GOAL_COMPLETED,
        /// 成功解鎖 TOEIC 閱讀題庫
        TOEIC_READING_UNLOCKED,
        /// 完成一組 TOEIC 練習
        TOEIC_PRACTICE_COMPLETED,
        /// 使用者主動點擊「留下商店評價」
        USER_INITIATED
    }

    private val prefs: SharedPreferences by lazy {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
    }

    var isPaywallActive: Boolean = false

    val lastRequestTime: Long
        get() = prefs.getLong(KEY_LAST_REQUEST_TIME, 0L)

    val lastRequestVersionCode: Long
        get() = prefs.getLong(KEY_LAST_REQUEST_VERSION_CODE, -1L)

    val currentVersionCode: Long
        get() {
            return try {
                val pInfo = context.packageManager.getPackageInfo(context.packageName, 0)
                if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.P) {
                    pInfo.longVersionCode
                } else {
                    @Suppress("DEPRECATION")
                    pInfo.versionCode.toLong()
                }
            } catch (_: Exception) {
                1L
            }
        }

    /**
     * 檢查特定里程碑是否符合請求原生評價資格
     */
    fun canRequestMilestoneReview(
        milestone: ReviewMilestone,
        currentTimeMs: Long = timeProvider()
    ): Boolean {
        // 付費牆呈現期間絕不觸發評分
        if (isPaywallActive) return false

        return when (milestone) {
            ReviewMilestone.USER_INITIATED -> {
                // 使用者主動點擊「留下商店評價」，不設 30 天冷卻限制，交由 Google Play 內部配額管理
                true
            }
            ReviewMilestone.DAILY_GOAL_COMPLETED,
            ReviewMilestone.TOEIC_READING_UNLOCKED,
            ReviewMilestone.TOEIC_PRACTICE_COMPLETED -> {
                // 自動里程碑觸發：同版本不重複打擾
                if (lastRequestVersionCode == currentVersionCode) {
                    return false
                }
                // 距離上次請求需間隔至少 30 天
                val lastTime = lastRequestTime
                if (lastTime > 0) {
                    val daysElapsed = TimeUnit.MILLISECONDS.toDays(currentTimeMs - lastTime)
                    if (daysElapsed < MINIMUM_DAYS_BETWEEN_REQUESTS) {
                        return false
                    }
                }
                true
            }
        }
    }

    /**
     * 記錄已請求評價時間與版本
     */
    fun recordReviewRequested(timestamp: Long = timeProvider()) {
        prefs.edit()
            .putLong(KEY_LAST_REQUEST_TIME, timestamp)
            .putLong(KEY_LAST_REQUEST_VERSION_CODE, currentVersionCode)
            .apply()
    }

    /**
     * 重置評價狀態（供測試使用）
     */
    fun resetForTesting() {
        prefs.edit().clear().apply()
        isPaywallActive = false
    }

    /**
     * 啟動 Google Play In-App Review 流程
     *
     * 流程：
     * 1. 取得 ReviewManager 並呼叫 requestReviewFlow() 取得 ReviewInfo。
     * 2. 使用取得的 ReviewInfo 呼叫 launchReviewFlow(activity, reviewInfo)。
     * 3. 流程結束後回呼 onComplete(Boolean)。不論 Google Play 是否實際彈出評價對話框，
     *    皆視為正常完成並接續 App 既有流程。
     */
    fun launchInAppReview(
        activity: Activity,
        milestone: ReviewMilestone = ReviewMilestone.USER_INITIATED,
        onComplete: (Boolean) -> Unit = {}
    ) {
        if (!canRequestMilestoneReview(milestone)) {
            onComplete(false)
            return
        }

        val manager = reviewManagerProvider()
        val requestTask = manager.requestReviewFlow()
        requestTask.addOnCompleteListener { task ->
            if (task.isSuccessful) {
                val reviewInfo: ReviewInfo = task.result
                val flowTask = manager.launchReviewFlow(activity, reviewInfo)
                flowTask.addOnCompleteListener { _ ->
                    // 記錄觸發
                    recordReviewRequested()
                    // Google Play 官方規範：不管使用者是否評分或系統是否有跳出視窗，流程皆正常結束接續
                    onComplete(true)
                }
            } else {
                // 請求失敗（例如無 Google Play 服務或網路異常），平順接續
                onComplete(false)
            }
        }
    }
}
