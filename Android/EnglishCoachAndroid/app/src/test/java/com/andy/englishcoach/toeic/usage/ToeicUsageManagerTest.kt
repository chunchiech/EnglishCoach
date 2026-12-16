package com.andy.englishcoach.toeic.usage

import android.content.Context
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.ad.AdManager
import com.andy.englishcoach.billing.FakeBillingRepository
import com.andy.englishcoach.billing.PremiumProduct
import com.andy.englishcoach.data.database.EnglishCoachDatabase
import com.andy.englishcoach.data.database.ToeicQuestionBankImporter
import com.andy.englishcoach.data.database.VocabularyDatabaseInitializer
import com.andy.englishcoach.data.database.entity.WordProgressEntity
import com.andy.englishcoach.data.model.toeic.ToeicPart
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.io.File
import java.io.FileInputStream
import java.time.Clock
import java.time.Instant
import java.time.ZoneId

@RunWith(RobolectricTestRunner::class)
class ToeicUsageManagerTest {

    private lateinit var context: Context
    private lateinit var db: EnglishCoachDatabase
    private lateinit var fakeBillingRepo: FakeBillingRepository
    private val taipeiZone = ZoneId.of("Asia/Taipei")

    // Clock starting at 2026-10-24 22:00:00 Taipei time (UTC 14:00:00)
    private var currentInstant: Instant = Instant.parse("2026-10-24T14:00:00Z")
    private val testClock: Clock
        get() = object : Clock() {
            override fun getZone(): ZoneId = taipeiZone
            override fun withZone(zone: ZoneId?): Clock = this
            override fun instant(): Instant = currentInstant
        }

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        db = Room.inMemoryDatabaseBuilder(context, EnglishCoachDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        fakeBillingRepo = FakeBillingRepository()

        // Seed vocabulary and TOEIC 102 questions to test full database coexistence
        val possibleCsvPaths = listOf(
            File("src/main/assets/toeic_3600.csv"),
            File("app/src/main/assets/toeic_3600.csv"),
            File("../app/src/main/assets/toeic_3600.csv")
        )
        val csvFile = possibleCsvPaths.firstOrNull { it.exists() }
        if (csvFile != null) {
            FileInputStream(csvFile).use { stream ->
                VocabularyDatabaseInitializer.populateFromStream(db, stream)
            }
        }

        val possibleJsonPaths = listOf(
            File("src/main/assets/toeic_listening_102.json"),
            File("app/src/main/assets/toeic_listening_102.json"),
            File("../app/src/main/assets/toeic_listening_102.json")
        )
        val jsonFile = possibleJsonPaths.firstOrNull { it.exists() }
        if (jsonFile != null) {
            FileInputStream(jsonFile).use { stream ->
                ToeicQuestionBankImporter.populateFromStream(db, stream)
            }
        }

        // Clear shared preferences
        val prefs = context.getSharedPreferences(ToeicUsageManager.PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().clear().commit()
    }

    @After
    fun tearDown() {
        db.close()
    }

    private fun createManager(
        isPremium: Boolean = false,
        adManager: AdManager? = null
    ): ToeicUsageManager {
        val prefs = context.getSharedPreferences(ToeicUsageManager.PREFS_NAME, Context.MODE_PRIVATE)
        if (isPremium) {
            fakeBillingRepo.setEntitlementForTesting(
                com.andy.englishcoach.billing.PremiumEntitlement.Premium(PremiumProduct.ANNUAL)
            )
        } else {
            fakeBillingRepo.setEntitlementForTesting(
                com.andy.englishcoach.billing.PremiumEntitlement.Free
            )
        }
        return ToeicUsageManager(
            preferences = prefs,
            database = db,
            entitlementProvider = fakeBillingRepo,
            adManager = adManager,
            clock = testClock
        )
    }

    @Test
    fun testInitialFreeTierQuotaPerPart() {
        val manager = createManager(isPremium = false)

        for (part in ToeicPart.entries) {
            assertEquals("Each Part must start with 1 remaining free question", 1, manager.remainingFreeQuestions(part))
            assertEquals("Each Part must start with 0 bonus quota", 0, manager.bonusQuestions(part))
            assertEquals("Each Part must start with total 1 remaining question", 1, manager.totalRemainingQuestions(part))
            assertTrue("User can practice part ${part.id}", manager.canPractice(part))
        }
    }

    @Test
    fun testQuotaDeductionPartitionIsolation() {
        val manager = createManager(isPremium = false)

        // Practice a new question in Part 1
        val resultP1 = manager.recordQuestionAttempt(ToeicPart.PART1, "p1_01")
        assertTrue("First attempt on Part 1 must succeed", resultP1)

        // Part 1 quota is now exhausted
        assertEquals(0, manager.remainingFreeQuestions(ToeicPart.PART1))
        assertEquals(0, manager.totalRemainingQuestions(ToeicPart.PART1))
        assertFalse("Cannot practice an un-unlocked question in Part 1 without quota", manager.canPractice(ToeicPart.PART1, "p1_02"))

        // Attempting another new question in Part 1 must fail
        val resultP1Second = manager.recordQuestionAttempt(ToeicPart.PART1, "p1_02")
        assertFalse("Second new question attempt on Part 1 must fail due to exhausted quota", resultP1Second)

        // But Part 2, Part 3, and Part 4 quotas must remain completely untouched!
        assertEquals(1, manager.remainingFreeQuestions(ToeicPart.PART2))
        assertEquals(1, manager.remainingFreeQuestions(ToeicPart.PART3))
        assertEquals(1, manager.remainingFreeQuestions(ToeicPart.PART4))
        assertTrue(manager.canPractice(ToeicPart.PART2, "p2_01"))
    }

    @Test
    fun testPermanentlyUnlockedQuestionsNeverDeductQuota() {
        val manager = createManager(isPremium = false)

        // 1. Attempt and unlock p1_01
        assertTrue(manager.recordQuestionAttempt(ToeicPart.PART1, "p1_01"))
        assertTrue("p1_01 must be unlocked", manager.isQuestionUnlocked("p1_01"))
        assertTrue("p1_01 must be unlocked for Part 1", manager.isQuestionUnlocked("p1_01", ToeicPart.PART1))
        assertEquals(0, manager.totalRemainingQuestions(ToeicPart.PART1))

        // 2. Practicing p1_01 again is ALWAYS allowed
        assertTrue("Unlocked question is always free to practice", manager.canPractice(ToeicPart.PART1, "p1_01"))
        val reattemptResult = manager.recordQuestionAttempt(ToeicPart.PART1, "p1_01")
        assertTrue("Re-attempting unlocked question must succeed", reattemptResult)

        // Quota remains 0 and is not negatively decremented
        assertEquals(0, manager.totalRemainingQuestions(ToeicPart.PART1))

        // 3. Verify Room database persistence
        val isUnlockedInDb = db.toeicListeningDao().isQuestionUnlocked("p1_01")
        assertTrue("p1_01 must be stored in toeic_unlocked_questions table", isUnlockedInDb)
    }

    @Test
    fun testRewardedAdBonusQuotaAndDeduction() {
        val manager = createManager(isPremium = false)

        // Exhaust daily free question for Part 2
        assertTrue(manager.recordQuestionAttempt(ToeicPart.PART2, "p2_01"))
        assertEquals(0, manager.totalRemainingQuestions(ToeicPart.PART2))
        assertFalse(manager.canPractice(ToeicPart.PART2, "p2_02"))

        // Grant 1 bonus question via rewarded ad
        val grantSuccess = manager.grantRewardedBonus(ToeicPart.PART2, rewardSessionId = "session_abc_1", count = 1)
        assertTrue("Granting rewarded bonus must succeed", grantSuccess)

        assertEquals("Bonus questions must be 1", 1, manager.bonusQuestions(ToeicPart.PART2))
        assertEquals("Total remaining questions must be 1", 1, manager.totalRemainingQuestions(ToeicPart.PART2))
        assertTrue("Can now practice Part 2 again", manager.canPractice(ToeicPart.PART2, "p2_02"))

        // Practice new question p2_02 using bonus quota
        assertTrue(manager.recordQuestionAttempt(ToeicPart.PART2, "p2_02"))
        assertEquals("Bonus questions must now be 0", 0, manager.bonusQuestions(ToeicPart.PART2))
        assertEquals("Total remaining questions must now be 0", 0, manager.totalRemainingQuestions(ToeicPart.PART2))
        assertTrue("p2_02 is now permanently unlocked", manager.isQuestionUnlocked("p2_02"))
    }

    @Test
    fun testDuplicateRewardedAdSessionRejected() {
        val manager = createManager(isPremium = false)

        val firstGrant = manager.grantRewardedBonus(ToeicPart.PART3, rewardSessionId = "session_unique_99", count = 1)
        assertTrue(firstGrant)
        assertEquals(1, manager.bonusQuestions(ToeicPart.PART3))

        // Duplicate claim with same session ID must be rejected!
        val duplicateGrant = manager.grantRewardedBonus(ToeicPart.PART3, rewardSessionId = "session_unique_99", count = 1)
        assertFalse("Duplicate reward session claim must be rejected", duplicateGrant)
        assertEquals("Bonus quota must not increase upon duplicate claim", 1, manager.bonusQuestions(ToeicPart.PART3))
    }

    @Test
    fun testDateRolloverPreservesBonusQuotaAndUnlockedQuestions() {
        val manager = createManager(isPremium = false)

        // On Day 1 (2026-10-24 22:00 Taipei)
        // 1. Consume Part 1 free quota and unlock p1_01
        assertTrue(manager.recordQuestionAttempt(ToeicPart.PART1, "p1_01"))
        assertEquals(0, manager.remainingFreeQuestions(ToeicPart.PART1))

        // 2. Earn 2 bonus questions for Part 1
        manager.grantRewardedBonus(ToeicPart.PART1, rewardSessionId = "ad_1", count = 1)
        manager.grantRewardedBonus(ToeicPart.PART1, rewardSessionId = "ad_2", count = 1)
        assertEquals(2, manager.bonusQuestions(ToeicPart.PART1))
        assertEquals(2, manager.totalRemainingQuestions(ToeicPart.PART1))

        // Advance clock by 3 hours to Day 2 (2026-10-25 01:00 Taipei, UTC 17:00)
        currentInstant = currentInstant.plusSeconds(3 * 3600)

        // Check state on Day 2
        manager.checkAndResetDailyIfNeeded()

        // 1. Daily free quota must be reset to 1
        assertEquals("Daily free quota must be reset to 1 on new day", 1, manager.remainingFreeQuestions(ToeicPart.PART1))

        // 2. Bonus quota must be PRESERVED across days
        assertEquals("Bonus quota must be preserved across day rollover", 2, manager.bonusQuestions(ToeicPart.PART1))

        // 3. Total remaining is 1 + 2 = 3
        assertEquals(3, manager.totalRemainingQuestions(ToeicPart.PART1))

        // 4. Previously unlocked p1_01 is STILL permanently unlocked!
        assertTrue("p1_01 must remain unlocked across days", manager.isQuestionUnlocked("p1_01"))
        assertTrue("Unlocked question is free to practice without deducting quota", manager.canPractice(ToeicPart.PART1, "p1_01"))
    }

    @Test
    fun testProEntitlementUnlimitedAndExpirationRetention() {
        // 1. User has PRO membership
        val manager = createManager(isPremium = true)
        assertTrue(manager.isPremiumUser)

        for (part in ToeicPart.entries) {
            assertEquals(Int.MAX_VALUE, manager.remainingFreeQuestions(part))
            assertEquals(Int.MAX_VALUE, manager.totalRemainingQuestions(part))
            assertTrue(manager.canPractice(part))
        }

        // Practice multiple questions across parts without quota restrictions
        assertTrue(manager.recordQuestionAttempt(ToeicPart.PART1, "p1_01"))
        assertTrue(manager.recordQuestionAttempt(ToeicPart.PART1, "p1_02"))
        assertTrue(manager.recordQuestionAttempt(ToeicPart.PART3, "p3_01_q1"))

        assertTrue(manager.isQuestionUnlocked("p1_01"))
        assertTrue(manager.isQuestionUnlocked("p1_02"))
        assertTrue(manager.isQuestionUnlocked("p3_01_q1"))

        // 2. PRO membership expires / user reverts to Free tier
        fakeBillingRepo.setEntitlementForTesting(com.andy.englishcoach.billing.PremiumEntitlement.Free)
        assertFalse(manager.isPremiumUser)

        // Unlocked questions remain unlocked forever!
        assertTrue(manager.isQuestionUnlocked("p1_01"))
        assertTrue(manager.isQuestionUnlocked("p1_02"))
        assertTrue(manager.isQuestionUnlocked("p3_01_q1"))
        assertTrue(manager.canPractice(ToeicPart.PART1, "p1_01"))
        assertTrue(manager.canPractice(ToeicPart.PART1, "p1_02"))

        // But new questions are subject to free tier quota rules
        assertEquals(1, manager.remainingFreeQuestions(ToeicPart.PART1))
        assertTrue(manager.recordQuestionAttempt(ToeicPart.PART1, "p1_03"))
        assertEquals(0, manager.remainingFreeQuestions(ToeicPart.PART1))
        assertFalse(manager.canPractice(ToeicPart.PART1, "p1_04"))
    }

    @Test
    fun testConcurrentQuestionAttemptThreadSafety() = runBlocking {
        val manager = createManager(isPremium = false)

        // Launch 10 concurrent attempts on a single quota (Part 4)
        val jobs = (1..10).map { index ->
            async(Dispatchers.Default) {
                manager.recordQuestionAttempt(ToeicPart.PART4, "p4_01_q$index")
            }
        }
        val results = jobs.awaitAll()

        // Exactly one attempt must succeed in deducting the 1 free quota!
        val successCount = results.count { it }
        assertEquals("Exactly 1 attempt must succeed out of concurrent requests", 1, successCount)
        assertEquals(0, manager.totalRemainingQuestions(ToeicPart.PART4))
    }

    @Test
    fun testDatabaseCoexistenceVocabularyAndSm2Intact() {
        // Pre-insert an SM-2 progress record
        val progress = WordProgressEntity(
            word = "candidate",
            learned = true,
            learnedDate = "2026-10-24",
            correctCount = 4,
            wrongCount = 1,
            easinessFactor = 2.5,
            intervalDays = 6,
            repetitionCount = 2,
            nextReviewDate = "2026-10-30"
        )
        db.wordProgressDao().insertOrUpdate(progress)

        val manager = createManager(isPremium = false)
        manager.recordQuestionAttempt(ToeicPart.PART1, "p1_01")
        manager.recordQuestionAttempt(ToeicPart.PART2, "p2_01")

        // Verify vocabulary count is 3,600
        assertEquals(3600, db.vocabularyDao().countWords())

        // Verify SM-2 progress record is intact
        val retrievedProgress = db.wordProgressDao().getProgress("candidate")
        assertNotNull(retrievedProgress)
        assertEquals(2.5, retrievedProgress?.easinessFactor ?: 0.0, 0.001)

        // Verify unlocked questions count in Room
        assertEquals(1, db.toeicListeningDao().countUnlockedQuestionsByPart("part1"))
        assertEquals(1, db.toeicListeningDao().countUnlockedQuestionsByPart("part2"))
        assertEquals(2, db.toeicListeningDao().countUnlockedQuestions())
    }

    @Test
    fun testUtcDateDiffersFromTaipeiDate() {
        val manager = createManager(isPremium = false)

        // Day 1: 2026-10-24 22:00 Taipei time (which is 2026-10-24 14:00 UTC)
        assertTrue(manager.recordQuestionAttempt(ToeicPart.PART1, "p1_01"))
        assertEquals(0, manager.remainingFreeQuestions(ToeicPart.PART1))

        // Advance 3 hours to 2026-10-25 01:00 Taipei time (which is 2026-10-24 17:00 UTC)
        // Note: UTC is STILL October 24, but Taipei is already October 25!
        currentInstant = currentInstant.plusSeconds(3 * 3600)

        // Reset check must evaluate under Asia/Taipei timezone
        manager.checkAndResetDailyIfNeeded()
        assertEquals(
            "Even though UTC is still Oct 24, Asia/Taipei is Oct 25, so free quota must reset to 1",
            1,
            manager.remainingFreeQuestions(ToeicPart.PART1)
        )
    }

    @Test
    fun testAdIncompleteDoesNotGrantReward() {
        val fakeAd = FakeAdManager()
        val manager = createManager(isPremium = false, adManager = fakeAd)

        // Exhaust daily quota for Part 1
        assertTrue(manager.recordQuestionAttempt(ToeicPart.PART1, "p1_01"))
        assertEquals(0, manager.totalRemainingQuestions(ToeicPart.PART1))

        // Scenario A: Ad not ready
        fakeAd.isReady = false
        var rewardCallbackTriggered = false
        manager.showRewardedAdForPart(
            activity = org.robolectric.Robolectric.buildActivity(android.app.Activity::class.java).get(),
            part = ToeicPart.PART1,
            onRewardGranted = { rewardCallbackTriggered = true },
            onAdDismissed = {}
        )
        assertFalse("Reward must not be granted when ad is not ready", rewardCallbackTriggered)
        assertEquals(0, manager.bonusQuestions(ToeicPart.PART1))

        // Scenario B: Ad shown, but dismissed early without reward
        fakeAd.isReady = true
        fakeAd.simulateReward = false
        manager.showRewardedAdForPart(
            activity = org.robolectric.Robolectric.buildActivity(android.app.Activity::class.java).get(),
            part = ToeicPart.PART1,
            onRewardGranted = { rewardCallbackTriggered = true },
            onAdDismissed = {}
        )
        assertFalse("Reward must not be granted when ad is closed early without SDK reward", rewardCallbackTriggered)
        assertEquals(0, manager.bonusQuestions(ToeicPart.PART1))

        // Scenario C: Ad completes successfully and SDK fires reward callback
        fakeAd.simulateReward = true
        manager.showRewardedAdForPart(
            activity = org.robolectric.Robolectric.buildActivity(android.app.Activity::class.java).get(),
            part = ToeicPart.PART1,
            onRewardGranted = { rewardCallbackTriggered = true },
            onAdDismissed = {}
        )
        assertTrue("Reward must be granted on genuine SDK reward callback", rewardCallbackTriggered)
        assertEquals(1, manager.bonusQuestions(ToeicPart.PART1))
    }

    @Test
    fun testAppRestartStatePersistence() {
        // App session 1
        val manager1 = createManager(isPremium = false)
        assertTrue(manager1.recordQuestionAttempt(ToeicPart.PART1, "p1_01"))
        manager1.grantRewardedBonus(ToeicPart.PART2, rewardSessionId = "restart_ad_session", count = 3)

        assertEquals(0, manager1.remainingFreeQuestions(ToeicPart.PART1))
        assertEquals(3, manager1.bonusQuestions(ToeicPart.PART2))
        assertTrue(manager1.isQuestionUnlocked("p1_01"))

        // Simulate App kill and restart: create brand new Manager instance
        val prefs = context.getSharedPreferences(ToeicUsageManager.PREFS_NAME, Context.MODE_PRIVATE)
        val manager2 = ToeicUsageManager(
            preferences = prefs,
            database = db,
            entitlementProvider = fakeBillingRepo,
            clock = testClock
        )

        // Verify all state restored accurately after restart
        assertEquals("Daily used count for Part 1 must survive restart", 0, manager2.remainingFreeQuestions(ToeicPart.PART1))
        assertEquals("Bonus quota for Part 2 must survive restart", 3, manager2.bonusQuestions(ToeicPart.PART2))
        assertTrue("Unlocked question p1_01 must survive restart", manager2.isQuestionUnlocked("p1_01"))
        assertTrue("Unlocked question can be practiced freely after restart", manager2.canPractice(ToeicPart.PART1, "p1_01"))

        // Duplicate reward claim with session from prior launch must still be rejected
        val duplicateClaimAfterRestart = manager2.grantRewardedBonus(ToeicPart.PART2, rewardSessionId = "restart_ad_session")
        assertFalse("Duplicate claim from prior launch must be rejected", duplicateClaimAfterRestart)
        assertEquals(3, manager2.bonusQuestions(ToeicPart.PART2))
    }

    @Test
    fun testStartQuestionPracticeOnlyDeductsWhenStartingPractice() {
        val manager = createManager(isPremium = false)

        // Merely checking canPractice or inspecting list does NOT deduct quota
        assertTrue(manager.canPractice(ToeicPart.PART1, "p1_01"))
        assertTrue(manager.canPractice(ToeicPart.PART1, "p1_02"))
        assertEquals(1, manager.remainingFreeQuestions(ToeicPart.PART1))

        // Calling startQuestionPractice deducts quota
        val started = manager.startQuestionPractice(ToeicPart.PART1, "p1_01")
        assertTrue(started)
        assertEquals(0, manager.remainingFreeQuestions(ToeicPart.PART1))

        // Re-entering, replaying, or reviewing p1_01 never deducts
        val reentered = manager.startQuestionPractice(ToeicPart.PART1, "p1_01")
        assertTrue(reentered)
        assertEquals(0, manager.remainingFreeQuestions(ToeicPart.PART1))
    }

    @Test
    fun testPart3GroupAttemptUnlocksAllSubQuestionsAndPersistsAcrossRestarts() {
        val manager1 = createManager(isPremium = false)

        val groupQuestions = listOf("p3_01_q1", "p3_01_q2", "p3_01_q3")
        assertEquals(1, manager1.remainingFreeQuestions(ToeicPart.PART3))

        // Attempting group consumes 1 quota and unlocks all 3 sub-questions
        val success = manager1.recordGroupAttempt(ToeicPart.PART3, groupQuestions)
        assertTrue(success)
        assertEquals(0, manager1.remainingFreeQuestions(ToeicPart.PART3))

        assertTrue(manager1.isQuestionUnlocked("p3_01_q1", ToeicPart.PART3))
        assertTrue(manager1.isQuestionUnlocked("p3_01_q2", ToeicPart.PART3))
        assertTrue(manager1.isQuestionUnlocked("p3_01_q3", ToeicPart.PART3))

        // Simulating App restart by creating a new ToeicUsageManager instance with same database and prefs
        val manager2 = createManager(isPremium = false)
        assertTrue(manager2.isQuestionUnlocked("p3_01_q1", ToeicPart.PART3))
        assertTrue(manager2.isQuestionUnlocked("p3_01_q2", ToeicPart.PART3))
        assertTrue(manager2.isQuestionUnlocked("p3_01_q3", ToeicPart.PART3))

        // Can practice any sub-question freely without deducting quota
        assertTrue(manager2.canPractice(ToeicPart.PART3, "p3_01_q1"))
        assertTrue(manager2.canPractice(ToeicPart.PART3, "p3_01_q2"))
        assertTrue(manager2.canPractice(ToeicPart.PART3, "p3_01_q3"))

        // Submitting group attempt on already unlocked group never re-deducts quota
        assertTrue(manager2.recordGroupAttempt(ToeicPart.PART3, groupQuestions))
    }

    private class FakeAdManager : AdManager {
        var isReady: Boolean = true
        var simulateReward: Boolean = true

        override fun initialize(context: Context) {}
        override fun loadRewardedAd(context: Context) {}
        override fun isRewardedAdReady(): Boolean = isReady
        override fun showRewardedAd(
            activity: android.app.Activity,
            onRewardEarned: () -> Unit,
            onAdDismissed: () -> Unit
        ) {
            if (simulateReward) {
                onRewardEarned()
            }
            onAdDismissed()
        }
        override fun loadInterstitialAd(context: Context) {}
        override fun isInterstitialAdReady(): Boolean = false
        override fun showInterstitialAd(activity: android.app.Activity, onAdDismissed: () -> Unit) {
            onAdDismissed()
        }
    }
}
