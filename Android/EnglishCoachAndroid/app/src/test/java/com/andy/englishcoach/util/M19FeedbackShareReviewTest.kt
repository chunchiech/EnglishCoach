package com.andy.englishcoach.util

import android.app.Activity
import android.content.Context
import android.content.Intent
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.christmas.ChristmasThemeManager
import com.google.android.play.core.review.ReviewInfo
import com.google.android.play.core.review.ReviewManager
import com.google.android.play.core.review.testing.FakeReviewManager
import com.google.android.gms.tasks.Task
import com.google.android.gms.tasks.Tasks
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.shadows.ShadowLooper

@RunWith(RobolectricTestRunner::class)
class M19FeedbackShareReviewTest {

    private lateinit var context: Context

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
    }

    @After
    fun tearDown() {
        AppReviewManager.getInstance(context).resetForTesting()
    }

    @Test
    fun buildFeedbackEmailIntent_containsMailtoRecipientSubjectAndBody() {
        val intent = FeedbackAndShareHelper.buildFeedbackEmailIntent(
            category = "功能許願",
            feedbackText = "  希望能增加更多 Part 7 題目  ",
            versionName = "1.3.0",
            versionCode = 19,
            androidRelease = "15"
        )

        assertEquals(Intent.ACTION_SENDTO, intent.action)
        assertNotNull(intent.data)
        assertEquals("mailto", intent.data?.scheme)
        assertTrue(intent.dataString.orEmpty().startsWith("mailto:chunchiech@gmail.com"))
        assertEquals("EnglishCoach 使用者改善建議", intent.getStringExtra(Intent.EXTRA_SUBJECT))

        val body = intent.getStringExtra(Intent.EXTRA_TEXT).orEmpty()
        assertTrue(body.contains("回饋分類：功能許願"))
        assertTrue(body.contains("希望能增加更多 Part 7 題目"))
        assertTrue(body.contains("App 版本：1.3.0 (19) / Android 15"))
    }

    @Test
    fun buildShareChooserIntent_usesExactFiveLineChristmasMessage() {
        val expectedText = listOf(
            "🎄 聖誕快樂！🎄",
            "我最近在使用 EnglishCoach 學習多益，想邀請你一起學英文！",
            "如果你也想提升多益單字與英文口說能力，歡迎到 App Store 或 Google Play 搜尋：",
            "🔍 EnglishCoach TOEIC 多益單字口說",
            "年底一起努力，祝你多益考出好成績！"
        ).joinToString("\n")

        assertEquals(expectedText, ChristmasThemeManager.CHRISTMAS_SHARE_MESSAGE)

        val shareIntent = FeedbackAndShareHelper.buildShareIntent()
        assertEquals(Intent.ACTION_SEND, shareIntent.action)
        assertEquals("text/plain", shareIntent.type)
        assertEquals(expectedText, shareIntent.getStringExtra(Intent.EXTRA_TEXT))

        val chooserIntent = FeedbackAndShareHelper.buildShareChooserIntent()
        assertEquals(Intent.ACTION_CHOOSER, chooserIntent.action)
        val innerIntent = chooserIntent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT)
        assertNotNull(innerIntent)
        assertEquals(expectedText, innerIntent?.getStringExtra(Intent.EXTRA_TEXT))
    }

    @Test
    fun launchStoreReview_withoutActivity_fallsBackSafely() {
        var usedInAppReview: Boolean? = null
        val manager = AppReviewManager(
            context = context,
            reviewManagerProvider = { FakeReviewManager(context) }
        )

        FeedbackAndShareHelper.launchStoreReview(
            context = context,
            reviewManager = manager
        ) { used ->
            usedInAppReview = used
        }

        assertEquals(false, usedInAppReview)
    }

    @Test
    fun launchStoreReview_whenInAppReviewFails_fallsBackToStore() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val failingReviewManager = object : ReviewManager {
            override fun requestReviewFlow(): Task<ReviewInfo> {
                return Tasks.forException(RuntimeException("Play Store unavailable"))
            }

            override fun launchReviewFlow(activity: Activity, reviewInfo: ReviewInfo): Task<Void> {
                return Tasks.forResult(null)
            }
        }
        val manager = AppReviewManager(
            context = activity,
            reviewManagerProvider = { failingReviewManager }
        )
        manager.resetForTesting()

        var usedInAppReview: Boolean? = null
        FeedbackAndShareHelper.launchStoreReview(
            context = activity,
            reviewManager = manager
        ) { used ->
            usedInAppReview = used
        }
        ShadowLooper.idleMainLooper()

        assertEquals(false, usedInAppReview)
    }

    @Test
    fun launchStoreReview_withActivityAndFakeReviewManager_usesInAppReview() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val manager = AppReviewManager(
            context = activity,
            reviewManagerProvider = { FakeReviewManager(activity) }
        )
        manager.resetForTesting()

        var usedInAppReview: Boolean? = null
        FeedbackAndShareHelper.launchStoreReview(
            context = activity,
            reviewManager = manager
        ) { used ->
            usedInAppReview = used
        }
        ShadowLooper.idleMainLooper()

        assertEquals(true, usedInAppReview)
    }
}
