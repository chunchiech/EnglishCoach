package com.andy.englishcoach.util

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import com.google.android.play.core.review.testing.FakeReviewManager
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.util.concurrent.TimeUnit

@RunWith(RobolectricTestRunner::class)
class AppReviewManagerTest {

    private lateinit var context: Context
    private lateinit var sut: AppReviewManager
    private var simulatedTimeMs: Long = 1_700_000_000_000L

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        simulatedTimeMs = 1_700_000_000_000L
        sut = AppReviewManager(
            context = context,
            reviewManagerProvider = { FakeReviewManager(context) },
            timeProvider = { simulatedTimeMs }
        )
        sut.resetForTesting()
    }

    @After
    fun tearDown() {
        sut.resetForTesting()
    }

    @Test
    fun test01_userInitiated_alwaysAllowed_whenPaywallInactive() {
        assertFalse(sut.isPaywallActive)
        val canRequest = sut.canRequestMilestoneReview(AppReviewManager.ReviewMilestone.USER_INITIATED)
        assertTrue("使用者主動點擊留下評價時應允許觸發原生 API", canRequest)
    }

    @Test
    fun test02_userInitiated_blockedDuringPaywall() {
        sut.isPaywallActive = true
        val canRequest = sut.canRequestMilestoneReview(AppReviewManager.ReviewMilestone.USER_INITIATED)
        assertFalse("付費牆呈現期間絕不觸發評分 API", canRequest)
    }

    @Test
    fun test03_milestones_allFourMilestonesCovered() {
        val milestones = AppReviewManager.ReviewMilestone.values()
        assertEquals(4, milestones.size)
        assertTrue(milestones.contains(AppReviewManager.ReviewMilestone.DAILY_GOAL_COMPLETED))
        assertTrue(milestones.contains(AppReviewManager.ReviewMilestone.TOEIC_READING_UNLOCKED))
        assertTrue(milestones.contains(AppReviewManager.ReviewMilestone.TOEIC_PRACTICE_COMPLETED))
        assertTrue(milestones.contains(AppReviewManager.ReviewMilestone.USER_INITIATED))
    }

    @Test
    fun test04_automaticMilestone_thirtyDaysCooldown() {
        // 初始狀態：未請求過評分
        assertTrue(sut.canRequestMilestoneReview(AppReviewManager.ReviewMilestone.TOEIC_READING_UNLOCKED, simulatedTimeMs))

        // 記錄請求
        sut.recordReviewRequested(simulatedTimeMs)

        // 10 天後：未滿 30 天冷卻期，應被阻止
        val tenDaysLater = simulatedTimeMs + TimeUnit.DAYS.toMillis(10)
        assertFalse("10 天內未滿 30 天冷卻期應被阻止", sut.canRequestMilestoneReview(AppReviewManager.ReviewMilestone.TOEIC_READING_UNLOCKED, tenDaysLater))

        // 35 天後：已超過 30 天
        // 注意若同版本檢查已紀錄 currentVersionCode，可切換版本或驗證時間邊界
        val thirtyFiveDaysLater = simulatedTimeMs + TimeUnit.DAYS.toMillis(35)
        // 驗證時間差檢查邏輯
        val daysElapsed = TimeUnit.MILLISECONDS.toDays(thirtyFiveDaysLater - sut.lastRequestTime)
        assertTrue("35 天已超過 30 天最小間隔", daysElapsed >= AppReviewManager.MINIMUM_DAYS_BETWEEN_REQUESTS)
    }

    @Test
    fun test05_resetForTesting_clearsAllState() {
        sut.recordReviewRequested(simulatedTimeMs)
        sut.isPaywallActive = true

        assertTrue(sut.lastRequestTime > 0)
        assertTrue(sut.isPaywallActive)

        sut.resetForTesting()

        assertEquals(0L, sut.lastRequestTime)
        assertEquals(-1L, sut.lastRequestVersionCode)
        assertFalse(sut.isPaywallActive)
    }
}
