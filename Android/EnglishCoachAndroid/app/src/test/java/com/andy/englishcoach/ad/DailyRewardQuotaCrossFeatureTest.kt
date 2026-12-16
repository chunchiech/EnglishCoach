package com.andy.englishcoach.ad

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.billing.FakeBillingRepository
import com.andy.englishcoach.billing.PremiumEntitlement
import com.andy.englishcoach.billing.PremiumProduct
import com.andy.englishcoach.data.preference.DailyLearningPreferences
import com.andy.englishcoach.data.preference.SharedPreferencesDailyLearningPreferences
import com.andy.englishcoach.translation.usage.VoiceTranslationUsageManager
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.util.Date
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger

@RunWith(RobolectricTestRunner::class)
class DailyRewardQuotaCrossFeatureTest {

    private lateinit var context: Context
    private lateinit var quotaManager: DailyRewardQuotaManager
    private lateinit var voiceUsageManager: VoiceTranslationUsageManager
    private lateinit var learningPrefs: DailyLearningPreferences
    private lateinit var billingRepo: FakeBillingRepository

    private var simulatedTime: Long = 1793016000000L // 2026-10-26 in Asia/Taipei

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        val quotaPrefs = context.getSharedPreferences("test_quota_prefs", Context.MODE_PRIVATE)
        quotaPrefs.edit().clear().commit()

        val translationPrefs = context.getSharedPreferences("test_trans_prefs", Context.MODE_PRIVATE)
        translationPrefs.edit().clear().commit()

        val dailyPrefs = context.getSharedPreferences("test_daily_prefs", Context.MODE_PRIVATE)
        dailyPrefs.edit().clear().commit()

        billingRepo = FakeBillingRepository(initialEntitlement = PremiumEntitlement.Free)

        quotaManager = DailyRewardQuotaManager.forTesting(
            preferences = quotaPrefs,
            dateProvider = { Date(simulatedTime) }
        )
        quotaManager.resetForTesting()

        voiceUsageManager = VoiceTranslationUsageManager(
            preferences = translationPrefs,
            dateProvider = { Date(simulatedTime) },
            isPremiumProvider = { billingRepo.isPremium },
            quotaManagerProvider = { quotaManager }
        )
        voiceUsageManager.resetForTesting(count = 0, rewardedGrants = 0)

        learningPrefs = SharedPreferencesDailyLearningPreferences(dailyPrefs)
    }

    @After
    fun tearDown() {
        quotaManager.resetForTesting()
    }

    // MARK: - 1. 當天首次從 Combo 看廣告：成功取得 +5 單字及 +5 題
    @Test
    fun test1_claimComboFirstTimeToday_succeeds() {
        assertTrue(quotaManager.canClaimDailyReward(isPremium = false))
        assertTrue(voiceUsageManager.canClaimRewardedTranslations)

        val session = "combo-session-001"
        val granted = quotaManager.claimDailyReward(
            type = DailyRewardType.COMBO,
            sessionId = session,
            isPremium = false
        ) {
            val today = quotaManager.getTaipeiDateString()
            learningPrefs.recordRewardedComboGrant(today)
            true
        }
        assertTrue("當天首次領取 Combo 獎勵應成功", granted)
        assertFalse(quotaManager.canClaimDailyReward(isPremium = false))
        assertEquals(DailyRewardType.COMBO, quotaManager.claimedRewardTypeToday())
        assertEquals(1, learningPrefs.getDailyRewardedComboGrants(quotaManager.getTaipeiDateString()))
    }

    // MARK: - 2. 當天已領取 Combo，再次從 Combo 嘗試：拒絕
    @Test
    fun test2_claimComboTwice_secondAttemptRejected() {
        val first = quotaManager.claimDailyReward(
            type = DailyRewardType.COMBO,
            sessionId = "session-002",
            isPremium = false
        ) { true }
        assertTrue(first)

        val second = quotaManager.claimDailyReward(
            type = DailyRewardType.COMBO,
            sessionId = "session-003",
            isPremium = false
        ) { true }
        assertFalse("已領取過 Combo，再次領取應被拒絕", second)
    }

    // MARK: - 3. 當天已領取 Combo，再從翻譯嘗試：拒絕
    @Test
    fun test3_afterClaimingCombo_translationClaimRejected() {
        val comboGranted = quotaManager.claimDailyReward(
            type = DailyRewardType.COMBO,
            sessionId = "session-004",
            isPremium = false
        ) { true }
        assertTrue(comboGranted)

        assertFalse("已領取 Combo，翻譯領獎入口應為關閉狀態", voiceUsageManager.canClaimRewardedTranslations)
        val transGranted = voiceUsageManager.grantRewardedTranslations(sessionId = "session-005")
        assertFalse("跨功能互斥：已領取 Combo 時翻譯必須被拒絕", transGranted)
        assertEquals(10, voiceUsageManager.effectiveDailyFreeLimit)
    }

    // MARK: - 4. 當天首次從翻譯看廣告：成功增加 10 句
    @Test
    fun test4_claimTranslationFirstTimeToday_succeedsAndAddsTenTranslations() {
        assertTrue(voiceUsageManager.canClaimRewardedTranslations)
        assertEquals(10, voiceUsageManager.effectiveDailyFreeLimit)

        val granted = voiceUsageManager.grantRewardedTranslations(sessionId = "session-006")
        assertTrue("當天首次領取翻譯廣告獎勵應成功", granted)
        assertEquals(20, voiceUsageManager.effectiveDailyFreeLimit)
        assertFalse(voiceUsageManager.canClaimRewardedTranslations)
        assertEquals(DailyRewardType.VOICE_TRANSLATION, quotaManager.claimedRewardTypeToday())
    }

    // MARK: - 5. 當天已領取翻譯獎勵，再從 Combo 嘗試：拒絕
    @Test
    fun test5_afterClaimingTranslation_comboClaimRejected() {
        val transGranted = voiceUsageManager.grantRewardedTranslations(sessionId = "session-007")
        assertTrue(transGranted)

        assertFalse("已領取翻譯獎勵，Combo 應為不可領取", quotaManager.canClaimDailyReward(isPremium = false))
        val comboGranted = quotaManager.claimDailyReward(
            type = DailyRewardType.COMBO,
            sessionId = "session-008",
            isPremium = false
        ) { true }
        assertFalse("跨功能互斥：已領取翻譯時 Combo 必須被拒絕", comboGranted)
    }

    // MARK: - 6. 當天已領取翻譯獎勵，再從翻譯嘗試：拒絕
    @Test
    fun test6_claimTranslationTwice_secondAttemptRejected() {
        val first = voiceUsageManager.grantRewardedTranslations(sessionId = "session-009")
        assertTrue(first)

        val second = voiceUsageManager.grantRewardedTranslations(sessionId = "session-010")
        assertFalse("已領取過翻譯獎勵，再次嘗試應被拒絕", second)
        assertEquals(20, voiceUsageManager.effectiveDailyFreeLimit)
    }

    // MARK: - 7. 同時觸發兩個功能獎勵請求（並發多執行緒）：最多只能有一份成功發放
    @Test
    fun test7_concurrentClaimAttempts_threadSafeSingleWinner() {
        val threadCount = 20
        val executor = Executors.newFixedThreadPool(threadCount)
        val startLatch = CountDownLatch(1)
        val doneLatch = CountDownLatch(threadCount)
        val successCount = AtomicInteger(0)

        for (i in 0 until threadCount) {
            executor.submit {
                try {
                    startLatch.await()
                    val type = if (i % 2 == 0) DailyRewardType.COMBO else DailyRewardType.VOICE_TRANSLATION
                    val session = "concurrent-$i"
                    val ok = quotaManager.claimDailyReward(
                        type = type,
                        sessionId = session,
                        isPremium = false
                    ) { true }
                    if (ok) {
                        successCount.incrementAndGet()
                    }
                } finally {
                    doneLatch.countDown()
                }
            }
        }

        startLatch.countDown()
        val finished = doneLatch.await(5, TimeUnit.SECONDS)
        assertTrue("All concurrent threads finished", finished)
        assertEquals("無論多少並發執行緒競爭，全 App 當天只能有 1 個獲獎成功", 1, successCount.get())
        executor.shutdown()
    }

    // MARK: - 8. 同一廣告重複觸發 callback（同一 session ID）：拒絕重複發獎
    @Test
    fun test8_duplicateSessionCallback_rejected() {
        val session = "unique-session-replay"
        val first = quotaManager.claimDailyReward(
            type = DailyRewardType.COMBO,
            sessionId = session,
            isPremium = false
        ) { true }
        assertTrue(first)

        val duplicate = quotaManager.claimDailyReward(
            type = DailyRewardType.COMBO,
            sessionId = session,
            isPremium = false
        ) { true }
        assertFalse("同一 session ID 重複到達應被拒絕", duplicate)
    }

    // MARK: - 9. 廣告取消或失敗（grant 返回 false）：每日額度不消耗
    @Test
    fun test9_adFailureOrCancelled_quotaNotConsumed() {
        val failed = quotaManager.claimDailyReward(
            type = DailyRewardType.COMBO,
            sessionId = "failed-session",
            isPremium = false
        ) { false }
        assertFalse(failed)

        assertTrue("失敗未消耗額度，依然可以領取", quotaManager.canClaimDailyReward(isPremium = false))
        assertTrue(voiceUsageManager.canClaimRewardedTranslations)

        val success = voiceUsageManager.grantRewardedTranslations(sessionId = "subsequent-success")
        assertTrue(success)
        assertEquals(20, voiceUsageManager.effectiveDailyFreeLimit)
    }

    // MARK: - 10. App 重啟後（重新載入 SharedPreferences）：當日已使用額度仍有效
    @Test
    fun test10_appRestartSimulation_persistedStateRemainsActive() {
        val granted = voiceUsageManager.grantRewardedTranslations(sessionId = "restart-session-1")
        assertTrue(granted)

        // Instantiate new managers reading from the same preferences
        val reloadedQuotaPrefs = context.getSharedPreferences("test_quota_prefs", Context.MODE_PRIVATE)
        val newQuotaManager = DailyRewardQuotaManager(
            preferences = reloadedQuotaPrefs,
            dateProvider = { Date(simulatedTime) }
        )
        val reloadedTransPrefs = context.getSharedPreferences("test_trans_prefs", Context.MODE_PRIVATE)
        val newVoiceManager = VoiceTranslationUsageManager(
            preferences = reloadedTransPrefs,
            dateProvider = { Date(simulatedTime) },
            isPremiumProvider = { false },
            quotaManagerProvider = { newQuotaManager }
        )

        assertFalse("重啟後當日額度應維持已消耗狀態", newQuotaManager.canClaimDailyReward(isPremium = false))
        assertFalse("重啟後翻譯按鈕維持已領取狀態", newVoiceManager.canClaimRewardedTranslations)
        assertEquals(20, newVoiceManager.effectiveDailyFreeLimit)
    }

    // MARK: - 11. Asia/Taipei 日期變更後：重新允許一次
    @Test
    fun test11_crossDayBoundaryAsiaTaipei_resetsDailyQuota() {
        val grantedDay1 = voiceUsageManager.grantRewardedTranslations(sessionId = "day1-session")
        assertTrue(grantedDay1)
        assertFalse(voiceUsageManager.canClaimRewardedTranslations)

        // Advance simulated time by 24 hours
        simulatedTime += 86400000L

        voiceUsageManager.checkAndResetDailyIfNeeded()

        assertTrue("跨日後重新允許領取一次廣告獎勵", quotaManager.canClaimDailyReward(isPremium = false))
        assertTrue("新的一天翻譯恢復可領取", voiceUsageManager.canClaimRewardedTranslations)

        // Day 2 user chooses Combo
        val day2Combo = quotaManager.claimDailyReward(
            type = DailyRewardType.COMBO,
            sessionId = "day2-combo",
            isPremium = false
        ) { true }
        assertTrue("新的一天成功領取 Combo", day2Combo)

        assertFalse("Day 2 領取 Combo 後，翻譯再次互斥鎖定", voiceUsageManager.canClaimRewardedTranslations)
    }

    // MARK: - 12. PRO 使用者：不允許領取獎勵廣告
    @Test
    fun test12_proUser_cannotClaimRewardedAd() {
        assertFalse("PRO 會員不得參與廣告領獎", quotaManager.canClaimDailyReward(isPremium = true))

        val proAttempt = quotaManager.claimDailyReward(
            type = DailyRewardType.COMBO,
            sessionId = "pro-combo",
            isPremium = true
        ) { true }
        assertFalse("PRO 會員嘗試領取 Combo 應返回 false", proAttempt)

        val proTransAttempt = quotaManager.claimDailyReward(
            type = DailyRewardType.VOICE_TRANSLATION,
            sessionId = "pro-trans",
            isPremium = true
        ) { true }
        assertFalse("PRO 會員嘗試領取翻譯應返回 false", proTransAttempt)
    }

    // MARK: - 13. 既有免費額度不受影響
    @Test
    fun test13_baseFreeQuotasRemainUntouched() {
        assertEquals(10, voiceUsageManager.remainingFreeTranslations)
        assertEquals(10, voiceUsageManager.effectiveDailyFreeLimit)

        for (i in 1..3) {
            assertTrue(voiceUsageManager.recordSuccessfulTranslation(requestId = "req-$i"))
        }
        assertEquals(3, voiceUsageManager.todayCompletedCount.value)
        assertEquals(7, voiceUsageManager.remainingFreeTranslations)

        // Claim ad reward
        val granted = voiceUsageManager.grantRewardedTranslations(sessionId = "base-quota-test")
        assertTrue(granted)
        assertEquals(20, voiceUsageManager.effectiveDailyFreeLimit)
        assertEquals(17, voiceUsageManager.remainingFreeTranslations)
    }
}
