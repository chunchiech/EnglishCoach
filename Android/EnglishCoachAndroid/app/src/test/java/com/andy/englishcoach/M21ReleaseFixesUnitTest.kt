package com.andy.englishcoach

import android.content.Context
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.android.billingclient.api.BillingClient
import com.andy.englishcoach.billing.GooglePlayPricingPhaseData
import com.andy.englishcoach.billing.GooglePlayProductData
import com.andy.englishcoach.billing.GooglePlayProductDetailsMapper
import com.andy.englishcoach.billing.GooglePlaySubscriptionOfferData
import com.andy.englishcoach.billing.PremiumProduct
import com.andy.englishcoach.billing.PremiumProductType
import com.andy.englishcoach.data.database.EnglishCoachDatabase
import com.andy.englishcoach.data.database.entity.VocabularyEntity
import com.andy.englishcoach.translation.DailyContextTranslationPreferences
import com.andy.englishcoach.translation.engine.TranslationService
import com.andy.englishcoach.translation.model.TranslationAvailabilityResult
import com.andy.englishcoach.translation.model.TranslationDirection
import com.andy.englishcoach.translation.model.TranslationResult
import com.andy.englishcoach.ui.learning.DailyContextTranslationViewModel
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.shadows.ShadowLooper
import java.time.LocalDate
import java.util.concurrent.atomic.AtomicInteger

@RunWith(RobolectricTestRunner::class)
class M21ReleaseFixesUnitTest {

    private lateinit var context: Context
    private lateinit var db: EnglishCoachDatabase
    private lateinit var prefs: DailyContextTranslationPreferences

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        db = Room.inMemoryDatabaseBuilder(context, EnglishCoachDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        db.vocabularyDao().insertAll(
            listOf(
                VocabularyEntity(
                    word = "negotiate",
                    phonetic = "/nɪˈɡoʊ.ʃi.eɪt/",
                    translation = "協商",
                    example = "We need to negotiate a better contract.",
                    exampleTranslation = "我們需要協商一份更好的合約。",
                    level = "toeic_basic",
                    difficulty = 1,
                    topic = "Business",
                    subtopic = "Contracts",
                    examTags = "TOEIC",
                    partOfSpeech = "v."
                )
            )
        )
        val sp = context.getSharedPreferences("m21_test_prefs", Context.MODE_PRIVATE)
        sp.edit().clear().apply()
        prefs = DailyContextTranslationPreferences(sp) { LocalDate.of(2026, 12, 9) }
    }

    @After
    fun tearDown() {
        db.close()
    }

    private fun awaitCondition(condition: () -> Boolean) {
        for (i in 0 until 80) {
            ShadowLooper.idleMainLooper()
            if (condition()) break
            Thread.sleep(15)
        }
        ShadowLooper.idleMainLooper()
    }

    @Test
    fun translation_freshInstallDownloadsModelOnceAndTranslates_noLoopAfterSuccess() = runBlocking {
        val downloadCalls = AtomicInteger(0)
        val translateCalls = AtomicInteger(0)
        val service = object : TranslationService {
            override val isMock = false
            override suspend fun checkAvailability(direction: TranslationDirection) =
                TranslationAvailabilityResult.ModelNotDownloaded
            override suspend fun downloadModelIfNeeded(direction: TranslationDirection, onProgress: ((Float) -> Unit)?): Result<Unit> {
                downloadCalls.incrementAndGet()
                return Result.success(Unit)
            }
            override suspend fun translate(text: String, direction: TranslationDirection, requestId: String): Result<TranslationResult> {
                translateCalls.incrementAndGet()
                return Result.success(TranslationResult("我們需要協商一份更好的合約。", false, "en", "zh-TW", requestId))
            }
            override fun cancel() {}
            override fun close() {}
        }

        val vm = DailyContextTranslationViewModel(db.vocabularyDao(), db.wordProgressDao(), prefs, translationService = service)
        vm.loadDailyWord()
        awaitCondition { vm.dailyWord.value != null }

        vm.translateSentence()
        awaitCondition { !vm.uiState.value.isTranslating && vm.uiState.value.translatedResult.isNotBlank() }

        assertEquals(1, downloadCalls.get())
        assertEquals(1, translateCalls.get())
        assertFalse(vm.uiState.value.isTranslating)
        assertEquals("我們需要協商一份更好的合約。", vm.uiState.value.translatedResult)
        assertNull(vm.uiState.value.translationError)

        // Translate again manually after success works cleanly
        vm.translateSentence()
        awaitCondition { !vm.uiState.value.isTranslating && translateCalls.get() == 2 }
        assertEquals(2, translateCalls.get())
    }

    @Test
    fun translation_installedModelSkipsDownloadAndTranslates() = runBlocking {
        val downloadCalls = AtomicInteger(0)
        val service = object : TranslationService {
            override val isMock = false
            override suspend fun checkAvailability(direction: TranslationDirection) =
                TranslationAvailabilityResult.Installed
            override suspend fun downloadModelIfNeeded(direction: TranslationDirection, onProgress: ((Float) -> Unit)?): Result<Unit> {
                downloadCalls.incrementAndGet()
                return Result.success(Unit)
            }
            override suspend fun translate(text: String, direction: TranslationDirection, requestId: String): Result<TranslationResult> {
                return Result.success(TranslationResult("已離線翻譯", false, "en", "zh-TW", requestId))
            }
            override fun cancel() {}
            override fun close() {}
        }

        val vm = DailyContextTranslationViewModel(db.vocabularyDao(), db.wordProgressDao(), prefs, translationService = service)
        vm.loadDailyWord()
        awaitCondition { vm.dailyWord.value != null }

        vm.translateSentence()
        awaitCondition { !vm.uiState.value.isTranslating && vm.uiState.value.translatedResult.isNotBlank() }

        assertEquals(0, downloadCalls.get())
        assertEquals("已離線翻譯", vm.uiState.value.translatedResult)
    }

    @Test
    fun translation_downloadFailureNetworkTimeoutAndRetryCap_noInfiniteLoop() = runBlocking {
        val translateCalls = AtomicInteger(0)
        val service = object : TranslationService {
            override val isMock = false
            override suspend fun checkAvailability(direction: TranslationDirection) =
                TranslationAvailabilityResult.ModelNotDownloaded
            override suspend fun downloadModelIfNeeded(direction: TranslationDirection, onProgress: ((Float) -> Unit)?): Result<Unit> {
                translateCalls.incrementAndGet()
                return Result.failure(Exception("離線翻譯模型下載逾時，請確認網路連線後手動重試。"))
            }
            override suspend fun translate(text: String, direction: TranslationDirection, requestId: String): Result<TranslationResult> {
                return Result.failure(IllegalStateException("Should not translate"))
            }
            override fun cancel() {}
            override fun close() {}
        }

        val vm = DailyContextTranslationViewModel(db.vocabularyDao(), db.wordProgressDao(), prefs, translationService = service)
        vm.loadDailyWord()
        awaitCondition { vm.dailyWord.value != null }

        // Initial attempt -> fails once
        vm.translateSentence()
        awaitCondition { !vm.uiState.value.isTranslating && vm.uiState.value.translationError != null }
        assertEquals(1, translateCalls.get())

        // Retry 1 & Retry 2 allowed; Retry 3 blocked by MAX_TRANSLATE_RETRIES = 2
        vm.translateSentence()
        awaitCondition { !vm.uiState.value.isTranslating && vm.uiState.value.translationRetryCount == 1 }
        vm.translateSentence()
        awaitCondition { !vm.uiState.value.isTranslating && vm.uiState.value.translationRetryCount == 2 }
        assertEquals(3, translateCalls.get())

        vm.translateSentence()
        ShadowLooper.idleMainLooper()
        assertEquals(3, translateCalls.get())
        assertTrue(vm.uiState.value.translationError.orEmpty().contains("重試上限"))
    }

    @Test
    fun translation_rapidClicksAndUserCancellationAndReentry_handledCleanly() = runBlocking {
        val gate = CompletableDeferred<Unit>()
        val startedCalls = AtomicInteger(0)
        var cancelled = false
        val service = object : TranslationService {
            override val isMock = false
            override suspend fun checkAvailability(direction: TranslationDirection) =
                TranslationAvailabilityResult.Installed
            override suspend fun downloadModelIfNeeded(direction: TranslationDirection, onProgress: ((Float) -> Unit)?) =
                Result.success(Unit)
            override suspend fun translate(text: String, direction: TranslationDirection, requestId: String): Result<TranslationResult> {
                startedCalls.incrementAndGet()
                gate.await()
                return Result.success(TranslationResult("完成", false, "en", "zh-TW", requestId))
            }
            override fun cancel() { cancelled = true }
            override fun close() {}
        }

        val vm = DailyContextTranslationViewModel(db.vocabularyDao(), db.wordProgressDao(), prefs, translationService = service)
        vm.loadDailyWord()
        awaitCondition { vm.dailyWord.value != null }

        // Rapid taps while in-flight -> only 1 job starts
        vm.translateSentence()
        vm.translateSentence()
        vm.translateSentence()
        awaitCondition { startedCalls.get() == 1 }
        assertTrue(vm.uiState.value.isTranslating)

        // User cancels -> clears loading & notifies
        vm.cancelTranslation()
        ShadowLooper.idleMainLooper()
        assertFalse(vm.uiState.value.isTranslating)
        assertTrue(cancelled)
        assertEquals("已取消翻譯", vm.uiState.value.translationError)

        // Screen dispose / re-entry clears state safely
        vm.onScreenDisposed()
        assertFalse(vm.uiState.value.isTranslating)
    }

    @Test
    fun billingMapper_extractsSubsLocalizedPriceAndNonTrialOfferToken() {
        val monthlyData = GooglePlayProductData(
            productId = PremiumProduct.MONTHLY.productId,
            productType = BillingClient.ProductType.SUBS,
            subscriptionOffers = listOf(
                GooglePlaySubscriptionOfferData(
                    basePlanId = "monthly-base",
                    offerId = "free-trial",
                    offerToken = "trial-token-0",
                    pricingPhases = listOf(
                        GooglePlayPricingPhaseData("NT$0", "TWD", 0L, "P7D"),
                        GooglePlayPricingPhaseData("NT$150", "TWD", 150_000_000L, "P1M")
                    )
                ),
                GooglePlaySubscriptionOfferData(
                    basePlanId = "monthly-base",
                    offerId = null,
                    offerToken = "standard-monthly-token",
                    pricingPhases = listOf(
                        GooglePlayPricingPhaseData("NT$150", "TWD", 150_000_000L, "P1M")
                    )
                )
            )
        )
        val mappedMonthly = GooglePlayProductDetailsMapper.mapProductData(monthlyData)
        assertNotNull(mappedMonthly)
        assertEquals(PremiumProductType.SUBSCRIPTION, mappedMonthly?.type)
        assertEquals("NT$150", mappedMonthly?.displayPrice)
        assertEquals("standard-monthly-token", mappedMonthly?.offerToken)

        val annualData = GooglePlayProductData(
            productId = PremiumProduct.ANNUAL.productId,
            productType = BillingClient.ProductType.SUBS,
            subscriptionOffers = listOf(
                GooglePlaySubscriptionOfferData(
                    basePlanId = "annual-base",
                    offerId = null,
                    offerToken = "standard-annual-token",
                    pricingPhases = listOf(
                        GooglePlayPricingPhaseData("NT$990", "TWD", 990_000_000L, "P1Y")
                    )
                )
            )
        )
        val mappedAnnual = GooglePlayProductDetailsMapper.mapProductData(annualData)
        assertNotNull(mappedAnnual)
        assertEquals("NT$990", mappedAnnual?.displayPrice)
        assertEquals("standard-annual-token", mappedAnnual?.offerToken)
    }
}
