package com.andy.englishcoach.util

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.ContextWrapper
import android.content.Intent
import android.net.Uri
import android.os.Build
import com.andy.englishcoach.BuildConfig
import com.andy.englishcoach.christmas.ChristmasThemeManager

/**
 * Pure Intent builders & safe launcher utilities for M19:
 * - Google Play In-App Review + market:// / https:// fallback
 * - mailto: Feedback email composer
 * - Android native ACTION_SEND chooser share
 */
object FeedbackAndShareHelper {

    const val FEEDBACK_RECIPIENT = "chunchiech@gmail.com"
    const val FEEDBACK_SUBJECT = "EnglishCoach 使用者改善建議"

    fun Context.findActivity(): Activity? {
        var current: Context? = this
        while (current is ContextWrapper) {
            if (current is Activity) return current
            current = current.baseContext
        }
        return null
    }

    fun launchIntentSafely(context: Context, intent: Intent): Boolean {
        return try {
            val activity = context.findActivity()
            if (activity != null) {
                activity.startActivity(intent)
            } else {
                val nonTaskIntent = Intent(intent).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                context.startActivity(nonTaskIntent)
            }
            true
        } catch (_: ActivityNotFoundException) {
            false
        } catch (_: Exception) {
            false
        }
    }

    fun buildPlayStoreMarketIntent(packageName: String): Intent {
        return Intent(Intent.ACTION_VIEW, Uri.parse("market://details?id=$packageName"))
    }

    fun buildPlayStoreWebIntent(packageName: String): Intent {
        return Intent(Intent.ACTION_VIEW, Uri.parse("https://play.google.com/store/apps/details?id=$packageName"))
    }

    fun openPlayStoreFallback(context: Context): Boolean {
        val pkg = BuildConfig.APPLICATION_ID.ifBlank { context.packageName }
        return launchIntentSafely(context, buildPlayStoreMarketIntent(pkg)) ||
            launchIntentSafely(context, buildPlayStoreWebIntent(pkg))
    }

    /**
     * Directly opens Google Play Store listing for this app (M22: no In-App Review API).
     * Prioritizes market://details?id={applicationId}, falling back to https://play.google.com/...
     */
    fun openPlayStoreListing(context: Context): Boolean {
        return openPlayStoreFallback(context)
    }

    fun launchStoreReview(
        context: Context,
        reviewManager: AppReviewManager = AppReviewManager.getInstance(context),
        onComplete: (usedInAppReview: Boolean) -> Unit = {}
    ) {
        val activity = context.findActivity()
        if (activity == null) {
            openPlayStoreFallback(context)
            onComplete(false)
            return
        }
        reviewManager.launchInAppReview(
            activity = activity,
            milestone = AppReviewManager.ReviewMilestone.USER_INITIATED
        ) { launched ->
            if (!launched) {
                openPlayStoreFallback(context)
            }
            onComplete(launched)
        }
    }

    fun buildFeedbackEmailBody(
        category: String,
        feedbackText: String,
        versionName: String = BuildConfig.VERSION_NAME,
        versionCode: Int = BuildConfig.VERSION_CODE,
        androidRelease: String = Build.VERSION.RELEASE ?: "unknown"
    ): String {
        return buildString {
            appendLine(FEEDBACK_SUBJECT)
            appendLine("回饋分類：$category")
            appendLine()
            appendLine("使用者回饋：")
            appendLine(feedbackText.trim())
            appendLine()
            append("App 版本：$versionName ($versionCode) / Android $androidRelease")
        }
    }

    fun buildFeedbackEmailIntent(
        category: String,
        feedbackText: String,
        versionName: String = BuildConfig.VERSION_NAME,
        versionCode: Int = BuildConfig.VERSION_CODE,
        androidRelease: String = Build.VERSION.RELEASE ?: "unknown"
    ): Intent {
        val body = buildFeedbackEmailBody(
            category = category,
            feedbackText = feedbackText,
            versionName = versionName,
            versionCode = versionCode,
            androidRelease = androidRelease
        )
        val mailtoUri = Uri.parse(
            "mailto:$FEEDBACK_RECIPIENT?subject=${Uri.encode(FEEDBACK_SUBJECT)}&body=${Uri.encode(body)}"
        )
        return Intent(Intent.ACTION_SENDTO, mailtoUri).apply {
            putExtra(Intent.EXTRA_SUBJECT, FEEDBACK_SUBJECT)
            putExtra(Intent.EXTRA_TEXT, body)
        }
    }

    fun buildShareIntent(text: String = ChristmasThemeManager.CHRISTMAS_SHARE_MESSAGE): Intent {
        return Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(Intent.EXTRA_TEXT, text)
        }
    }

    fun buildShareChooserIntent(
        text: String = ChristmasThemeManager.CHRISTMAS_SHARE_MESSAGE,
        chooserTitle: String = "分享 EnglishCoach"
    ): Intent {
        return Intent.createChooser(buildShareIntent(text), chooserTitle)
    }

    fun launchShareChooser(
        context: Context,
        text: String = ChristmasThemeManager.CHRISTMAS_SHARE_MESSAGE,
        chooserTitle: String = "分享 EnglishCoach"
    ): Boolean {
        return launchIntentSafely(context, buildShareChooserIntent(text, chooserTitle))
    }
}
