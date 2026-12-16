package com.andy.englishcoach.ui.toeic

import android.content.Context
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.billing.FakeBillingRepository
import com.andy.englishcoach.billing.PremiumEntitlement
import com.andy.englishcoach.billing.PremiumProduct
import com.andy.englishcoach.data.database.EnglishCoachDatabase
import com.andy.englishcoach.data.database.ToeicQuestionBankImporter
import com.andy.englishcoach.data.model.toeic.ToeicPart
import com.andy.englishcoach.data.repository.ToeicListeningRepository
import com.andy.englishcoach.toeic.usage.ToeicUsageManager
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.shadows.ShadowLooper
import java.io.File
import java.io.FileInputStream
import java.time.Clock
import java.time.Instant
import java.time.ZoneId

@RunWith(RobolectricTestRunner::class)
class ToeicListeningHubViewModelTest {

    private lateinit var context: Context
    private lateinit var db: EnglishCoachDatabase
    private lateinit var repository: ToeicListeningRepository
    private lateinit var usageManager: ToeicUsageManager
    private lateinit var fakeBillingRepo: FakeBillingRepository

    private val taipeiZone = ZoneId.of("Asia/Taipei")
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

        // Populate question bank from JSON file
        val possiblePaths = listOf(
            File("src/main/assets/toeic_listening_102.json"),
            File("app/src/main/assets/toeic_listening_102.json"),
            File("../app/src/main/assets/toeic_listening_102.json")
        )
        val jsonFile = possiblePaths.firstOrNull { it.exists() }
        if (jsonFile != null) {
            FileInputStream(jsonFile).use { stream ->
                ToeicQuestionBankImporter.populateFromStream(db, stream)
            }
        }

        repository = ToeicListeningRepository(context, db, Dispatchers.Unconfined)

        val prefs = context.getSharedPreferences("test_hub_toeic_prefs", Context.MODE_PRIVATE)
        prefs.edit().clear().commit()

        usageManager = ToeicUsageManager(
            preferences = prefs,
            database = db,
            entitlementProvider = fakeBillingRepo,
            clock = testClock
        )
    }

    @After
    fun tearDown() {
        db.close()
    }

    @Test
    fun testHubLoadsAllPartSummariesWithRealData() {
        val viewModel = ToeicListeningHubViewModel(
            repository = repository,
            usageManager = usageManager,
            entitlementProvider = fakeBillingRepo
        )
        ShadowLooper.idleMainLooper()

        val state = viewModel.uiState.value
        assertFalse(state.isLoading)
        assertEquals(4, state.partSummaries.size)

        // Verify total questions across parts
        assertEquals(102, state.totalQuestionBankCount)

        val part1 = state.partSummaries.first { it.part == ToeicPart.PART1 }
        assertEquals(25, part1.totalQuestions)
        assertEquals(1, part1.remainingQuota)
        assertEquals(0, part1.bonusQuota)
        assertEquals(0, part1.unlockedCount)
        assertTrue(part1.canPractice)

        val part2 = state.partSummaries.first { it.part == ToeicPart.PART2 }
        assertEquals(25, part2.totalQuestions)

        val part3 = state.partSummaries.first { it.part == ToeicPart.PART3 }
        assertEquals(26, part3.totalQuestions)

        val part4 = state.partSummaries.first { it.part == ToeicPart.PART4 }
        assertEquals(26, part4.totalQuestions)
    }

    @Test
    fun testHubReflectsQuotaConsumptionAndUnlocking() = runBlocking {
        val viewModel = ToeicListeningHubViewModel(
            repository = repository,
            usageManager = usageManager,
            entitlementProvider = fakeBillingRepo
        )
        ShadowLooper.idleMainLooper()

        // Practice a Part 1 question
        val part1Questions = repository.getQuestions(ToeicPart.PART1)
        val q1 = part1Questions.first()

        val allowed = usageManager.recordQuestionAttempt(ToeicPart.PART1, q1.id)
        assertTrue(allowed)

        viewModel.refresh()
        ShadowLooper.idleMainLooper()

        val p1Summary = viewModel.uiState.value.partSummaries.first { it.part == ToeicPart.PART1 }
        assertEquals(0, p1Summary.remainingQuota)
        assertEquals(1, p1Summary.unlockedCount)
        assertEquals(1, viewModel.uiState.value.totalUnlockedCount)
    }

    @Test
    fun testHubReflectsPremiumUnlimitedAccess() {
        fakeBillingRepo.setEntitlementForTesting(
            PremiumEntitlement.Premium(
                product = PremiumProduct.LIFETIME
            )
        )

        val viewModel = ToeicListeningHubViewModel(
            repository = repository,
            usageManager = usageManager,
            entitlementProvider = fakeBillingRepo
        )
        ShadowLooper.idleMainLooper()

        val state = viewModel.uiState.value
        assertTrue(state.isPremium)
        state.partSummaries.forEach { summary ->
            assertTrue(summary.isPremium)
            assertTrue(summary.canPractice)
            assertEquals(Int.MAX_VALUE, summary.totalAvailablePractice)
        }
    }

    @Test
    fun testHubSegmentedPartSelection_updatesSelectedPartAndItems() {
        val viewModel = ToeicListeningHubViewModel(
            repository = repository,
            usageManager = usageManager,
            entitlementProvider = fakeBillingRepo
        )
        ShadowLooper.idleMainLooper()

        // Default is PART1
        assertEquals(ToeicPart.PART1, viewModel.uiState.value.selectedPart)
        assertEquals(25, viewModel.uiState.value.itemsForSelectedPart.size)
        val p1First = viewModel.uiState.value.itemsForSelectedPart.first()
        assertEquals("p1_01", p1First.id)
        assertEquals("part1_01", p1First.imageName)
        assertEquals("Office", p1First.tag)

        // Select Part 2
        viewModel.selectPart(ToeicPart.PART2)
        ShadowLooper.idleMainLooper()
        assertEquals(ToeicPart.PART2, viewModel.uiState.value.selectedPart)
        assertEquals(25, viewModel.uiState.value.itemsForSelectedPart.size)
        val p2First = viewModel.uiState.value.itemsForSelectedPart.first()
        assertEquals("p2_01", p2First.id)
        assertEquals("Finance", p2First.tag)

        // Select Part 3
        viewModel.selectPart(ToeicPart.PART3)
        ShadowLooper.idleMainLooper()
        assertEquals(ToeicPart.PART3, viewModel.uiState.value.selectedPart)
        assertEquals(9, viewModel.uiState.value.itemsForSelectedPart.size)
        val p3First = viewModel.uiState.value.itemsForSelectedPart.first()
        assertEquals("p3_group_01", p3First.id)
        assertEquals("商務對話 #1", p3First.tag)

        // Select Part 4
        viewModel.selectPart(ToeicPart.PART4)
        ShadowLooper.idleMainLooper()
        assertEquals(ToeicPart.PART4, viewModel.uiState.value.selectedPart)
        assertEquals(9, viewModel.uiState.value.itemsForSelectedPart.size)
        val p4First = viewModel.uiState.value.itemsForSelectedPart.first()
        assertEquals("p4_group_01", p4First.id)
        assertEquals("短篇獨白 #1", p4First.tag)
    }

    @Test
    fun testHubTotalRemainingQuotaIncludesRewardedBonus() {
        // Consume 1 free Part 1 question, then grant +1 rewarded bonus
        usageManager.recordQuestionAttempt(ToeicPart.PART1, "p1_01")
        usageManager.grantRewardedBonus(ToeicPart.PART1, rewardSessionId = "session_bonus_1")

        val viewModel = ToeicListeningHubViewModel(
            repository = repository,
            usageManager = usageManager,
            entitlementProvider = fakeBillingRepo
        )
        ShadowLooper.idleMainLooper()

        val state = viewModel.uiState.value
        assertEquals("Total remaining quota must include bonus quota (0 free + 1 bonus = 1)", 1, state.totalRemainingQuota)
        assertEquals(1, state.bonusQuota)
        val p1Summary = state.partSummaries.first { it.part == ToeicPart.PART1 }
        assertEquals(1, p1Summary.totalAvailablePractice)
    }
}
