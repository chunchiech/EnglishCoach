package com.andy.englishcoach.translation

import android.content.Context
import android.os.Looper
import androidx.test.core.app.ApplicationProvider
import com.andy.englishcoach.billing.FakeBillingRepository
import com.andy.englishcoach.billing.PremiumEntitlement
import com.andy.englishcoach.billing.PremiumProduct
import com.andy.englishcoach.translation.converter.ChineseConverter
import com.andy.englishcoach.translation.engine.MockTranslationService
import com.andy.englishcoach.translation.engine.TranslationService
import com.andy.englishcoach.translation.model.TranslationAvailabilityResult
import com.andy.englishcoach.translation.model.TranslationDirection
import com.andy.englishcoach.translation.model.TranslationResult
import com.andy.englishcoach.translation.speech.MockSpeechRecognitionService
import com.andy.englishcoach.translation.usage.VoiceTranslationUsageManager
import com.andy.englishcoach.ui.translation.VoiceTranslationViewModel
import com.andy.englishcoach.util.TtsManager
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

@RunWith(RobolectricTestRunner::class)
class VoiceTranslationTest {

    private lateinit var context: Context
    private val dateFormat = SimpleDateFormat("yyyy-MM-dd", Locale.US)

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        // Clear shared preferences before each test
        context.getSharedPreferences("test_voice_translation", Context.MODE_PRIVATE).edit().clear().commit()
    }

    private fun createUsageManager(
        currentDate: Date = dateFormat.parse("2026-10-16")!!,
        isPremium: Boolean = false,
        maxDailyFreeCount: Int = VoiceTranslationUsageManager.MAX_DAILY_FREE_COUNT
    ): VoiceTranslationUsageManager {
        val prefs = context.getSharedPreferences("test_voice_translation", Context.MODE_PRIVATE)
        return VoiceTranslationUsageManager(
            preferences = prefs,
            dateProvider = { currentDate },
            isPremiumProvider = { isPremium },
            maxDailyFreeCount = maxDailyFreeCount
        )
    }

    // ==========================================
    // 1. Chinese Converter Tests (S2T & T2S)
    // ==========================================

    @Test
    fun testChineseConverter_simplifiedToTraditional_phrasesAndVocabulary() {
        // High frequency Taiwanese vocabulary mapping
        assertEquals("電腦程式", ChineseConverter.toTraditional("计算机程序"))
        assertEquals("伺服器", ChineseConverter.toTraditional("服务器"))
        assertEquals("網路連線", ChineseConverter.toTraditional("网络连接"))
        assertEquals("記憶體", ChineseConverter.toTraditional("内存"))
        assertEquals("軟體開發", ChineseConverter.toTraditional("软件开发"))
        assertEquals("硬體", ChineseConverter.toTraditional("硬件"))
        assertEquals("高品質程式碼", ChineseConverter.toTraditional("高质量代码"))
        assertEquals("螢幕", ChineseConverter.toTraditional("屏幕"))
        assertEquals("資料庫", ChineseConverter.toTraditional("数据库"))
        assertEquals("你好我是學生", ChineseConverter.toTraditional("你好我是学生"))
    }

    @Test
    fun testChineseConverter_traditionalToSimplified() {
        assertEquals("你好我是学生", ChineseConverter.toSimplified("你好我是學生"))
        assertEquals("计算机程序", ChineseConverter.toSimplified("電腦程式"))
        assertEquals("服务器", ChineseConverter.toSimplified("伺服器"))
        assertEquals("网络连接", ChineseConverter.toSimplified("網路連線"))
    }

    @Test
    fun testChineseConverter_idempotentOnTraditionalInput() {
        val original = "這是一個繁體中文的測試句子，包含許多詞彙。"
        assertEquals(original, ChineseConverter.toTraditional(original))
    }

    @Test
    fun testChineseConverter_avoidOneToManyTraps() {
        // Ensure single characters are not erroneously converted to rare traditional variants
        assertEquals("出去走走，明天一早出發，不要出現任何意外。", ChineseConverter.toTraditional("出去走走，明天一早出发，不要出现任何意外。"))
        assertEquals("一齣戲", ChineseConverter.toTraditional("一出戏"))
        assertEquals("走出山谷，欣賞美麗的大自然風景。", ChineseConverter.toTraditional("走出山谷，欣赏美丽的大自然风景。"))
        assertEquals("五穀雜糧", ChineseConverter.toTraditional("五谷杂粮"))
        assertEquals("穀物", ChineseConverter.toTraditional("谷物"))
        assertEquals("吃一塊巧克力，克服眼前的困難與挑戰。", ChineseConverter.toTraditional("吃一块巧克力，克服眼前的困难与挑战。"))
        assertEquals("生肖相剋", ChineseConverter.toTraditional("生肖相克"))
        assertEquals("這台智慧型手機的螢幕很清晰。", ChineseConverter.toTraditional("这台智能手机的屏幕很清晰。"))
    }

    @Test
    fun testChineseConverter_highFrequencyDailyPairs() {
        assertEquals("你今天好嗎？", ChineseConverter.toTraditional("你今天好吗？"))
        assertEquals("電視機與音訊設備", ChineseConverter.toTraditional("电视机与音频设备"))
        assertEquals("請問你有什麼問題想問？", ChineseConverter.toTraditional("请问你有什么问题想问？"))
        assertEquals("線上寫高品質程式碼賺錢", ChineseConverter.toTraditional("在线写高质量代码赚钱"))
        assertEquals("請開啟麥克風權限", ChineseConverter.toTraditional("请开启麦克风权限"))
    }

    @Test
    fun testChineseConverter_thirteenContextualSentences() {
        val testCases = listOf(
            "我打算今天出发去硅谷看一出戏，并买一盒巧克力。" to "我打算今天出發去矽谷看一齣戲，並買一盒巧克力。",
            "请问洗手间在哪里？我想买一包卫生纸。" to "請問洗手間在哪裡？我想買一包衛生紙。",
            "我们可以在便利店叫计程车，也可以搭乘地铁。" to "我們可以在便利商店叫計程車，也可以搭乘捷運。",
            "这台智能手机的屏幕和内存质量都很好。" to "這台智慧型手機的螢幕和記憶體品質都很好。",
            "语音识别正在即时翻译这段音频信息。" to "語音辨識正在即時翻譯這段音訊訊息。",
            "请允许麦克风权限以开始录音。" to "請允許麥克風權限以開始錄音。",
            "他在博客上分享了人工智能算法的高质量代码。" to "他在部落格上分享了人工智慧演算法的高品質程式碼。",
            "软件开发需要高效的服务器和网络连接。" to "軟體開發需要高效的伺服器和網路連線。",
            "如果忘记密码，请使用绑定的账号登录。" to "如果忘記密碼，請使用綁定的帳號登入。",
            "五谷杂粮有助于健康，但在山谷中种植需要足够的水源。" to "五穀雜糧有助於健康，但在山谷中種植需要足夠的水源。",
            "生肖相克只是一种传说，不要放在心上。" to "生肖相剋只是一種傳說，不要放在心上。",
            "走出房间，外面正在下雨，天气很湿冷。" to "走出房間，外面正在下雨，天氣很濕冷。",
            "你今天好吗？我有很多关于英语学习的问题想问你。" to "你今天好嗎？我有很多關於英語學習的問題想問你。"
        )

        for ((input, expected) in testCases) {
            val actual = ChineseConverter.toTraditional(input)
            assertEquals("Failed for input: $input", expected, actual)
        }
    }

    // ==========================================
    // 2. Translation Direction Tests
    // ==========================================

    @Test
    fun testTranslationDirection_toggleAndAttributes() {
        val enToZh = TranslationDirection.ENGLISH_TO_CHINESE
        val zhToEn = TranslationDirection.CHINESE_TO_ENGLISH

        assertEquals(zhToEn, enToZh.toggle())
        assertEquals(enToZh, zhToEn.toggle())

        assertEquals("🇺🇸", enToZh.sourceFlag)
        assertEquals("🇹🇼", enToZh.targetFlag)
        assertEquals(Locale.US, enToZh.sourceLocale)
        assertEquals(Locale.TAIWAN, enToZh.targetLocale)

        assertEquals("🇹🇼", zhToEn.sourceFlag)
        assertEquals("🇺🇸", zhToEn.targetFlag)
        assertEquals(Locale.TAIWAN, zhToEn.sourceLocale)
        assertEquals(Locale.US, zhToEn.targetLocale)
    }

    // ==========================================
    // 3. Usage Manager: Premium Gating & Idempotency
    // ==========================================

    @Test
    fun testUsageManager_freeUser_defaultTenDailyTranslations_eleventhBlocks() {
        val manager = createUsageManager(isPremium = false)

        assertEquals(10, VoiceTranslationUsageManager.MAX_DAILY_FREE_COUNT)
        assertEquals(0, manager.todayCompletedCount.value)
        assertEquals(10, manager.remainingFreeTranslations)
        assertTrue(manager.canTranslate)
        assertFalse(manager.isDailyLimitReached)

        for (i in 1..10) {
            assertTrue(manager.recordSuccessfulTranslation("req-$i", isMock = false))
            assertEquals(i, manager.todayCompletedCount.value)
            assertEquals(10 - i, manager.remainingFreeTranslations)
        }

        assertFalse(manager.canTranslate)
        assertTrue(manager.isDailyLimitReached)

        // Quota is exhausted, further translation is blocked
        assertFalse(manager.canTranslate)
        assertEquals(0, manager.remainingFreeTranslations)
        // Idempotent: repeated request ID returns false
        assertFalse(manager.recordSuccessfulTranslation("req-10", isMock = false))
    }

    @Test
    fun testUsageManager_rewardedBonusQuota_maximumOneGrantPerDay_upTo20Total() {
        val manager = createUsageManager(isPremium = false)
        // Baseline: 10 free
        assertEquals(10, manager.effectiveDailyFreeLimit)
        assertEquals(10, manager.remainingFreeTranslations)
        assertEquals(1, VoiceTranslationUsageManager.MAX_DAILY_REWARDED_GRANTS)
        assertTrue(manager.canClaimRewardedTranslations)
        assertFalse(manager.hasClaimedRewardedToday)

        // 1st grant: +10 translations (total 20)
        assertTrue(manager.grantRewardedTranslations())
        assertEquals(1, manager.todayRewardedGrantsCount.value)
        assertEquals(20, manager.effectiveDailyFreeLimit)
        assertEquals(20, manager.remainingFreeTranslations)
        assertTrue(manager.canTranslate)
        assertFalse(manager.isDailyLimitReached)
        assertFalse("已達到每日上限 20 句，當日不可再次領取", manager.canClaimRewardedTranslations)
        assertTrue(manager.hasClaimedRewardedToday)

        // 2nd grant on same day: rejected
        assertFalse(manager.grantRewardedTranslations())
        assertEquals(1, manager.todayRewardedGrantsCount.value)
        assertEquals(20, manager.effectiveDailyFreeLimit)
        assertEquals(20, manager.remainingFreeTranslations)
        assertTrue(manager.canTranslate)
    }

    @Test
    fun testUsageManager_persistsStateAcrossAppRestart() {
        val prefs = context.getSharedPreferences("test_voice_translation_restart", Context.MODE_PRIVATE)
        prefs.edit().clear().commit()
        val testDate = dateFormat.parse("2026-10-24")!!
        val manager = VoiceTranslationUsageManager(
            preferences = prefs,
            dateProvider = { testDate },
            isPremiumProvider = { false }
        )

        // Consume all 10 free translations and grant 1 rewarded bonus
        for (i in 1..10) {
            manager.recordSuccessfulTranslation("persist-req-$i", isMock = false)
        }
        assertTrue(manager.grantRewardedTranslations())

        assertEquals(10, manager.todayCompletedCount.value)
        assertEquals(1, manager.todayRewardedGrantsCount.value)

        // Recreate manager to simulate app kill and restart
        val restartedManager = VoiceTranslationUsageManager(
            preferences = prefs,
            dateProvider = { testDate },
            isPremiumProvider = { false }
        )

        assertEquals(10, restartedManager.todayCompletedCount.value)
        assertEquals(1, restartedManager.todayRewardedGrantsCount.value)
        assertEquals(20, restartedManager.effectiveDailyFreeLimit)
        assertEquals(10, restartedManager.remainingFreeTranslations)
        // Ensure idempotency for previous requests survived restart
        assertFalse(restartedManager.recordSuccessfulTranslation("persist-req-1", isMock = false))
    }

    @Test
    fun testUsageManager_idempotency_sameRequestIdDoesNotIncrementCount() {
        val manager = createUsageManager(isPremium = false, maxDailyFreeCount = 3)

        manager.recordSuccessfulTranslation("req-100", isMock = false)
        assertEquals(1, manager.todayCompletedCount.value)

        // Repeat recording with same request ID
        manager.recordSuccessfulTranslation("req-100", isMock = false)
        manager.recordSuccessfulTranslation("req-100", isMock = false)
        assertEquals(1, manager.todayCompletedCount.value)
        assertEquals(2, manager.remainingFreeTranslations)
    }

    @Test
    fun testUsageManager_boundedRecordedRequestIDs_limitsMemoryAndPrefGrowth() {
        val manager = createUsageManager(isPremium = true)

        // Record 110 distinct request IDs (exceeding MAX_RECORDED_REQUEST_IDS = 100)
        for (i in 1..110) {
            manager.recordSuccessfulTranslation("bulk-req-$i", isMock = false)
        }

        // Recent IDs (e.g. 110) should still be deduplicated
        assertFalse(manager.recordSuccessfulTranslation("bulk-req-110", isMock = false))

        // Oldest evicted ID was removed to keep size capped at 100
        val prefs = context.getSharedPreferences("test_voice_translation", Context.MODE_PRIVATE)
        val savedIds = prefs.getStringSet(VoiceTranslationUsageManager.PREF_KEY_DAILY_REQUEST_IDS, emptySet()) ?: emptySet()
        assertTrue("Saved IDs count must be bounded at or below 100", savedIds.size <= 100)
    }

    @Test
    fun testUsageManager_mockTranslationDoesNotDeductQuota() {
        val manager = createUsageManager(isPremium = false, maxDailyFreeCount = 3)

        // Mock translations (test mode) must not consume official quota
        manager.recordSuccessfulTranslation("req-mock-1", isMock = true)
        manager.recordSuccessfulTranslation("req-mock-2", isMock = true)

        assertEquals(0, manager.todayCompletedCount.value)
        assertEquals(3, manager.remainingFreeTranslations)
        assertTrue(manager.canTranslate)
    }

    @Test
    fun testUsageManager_dailyRollover_resetsQuota() {
        var currentDate = dateFormat.parse("2026-10-15")!!
        val prefs = context.getSharedPreferences("test_voice_translation", Context.MODE_PRIVATE)

        val managerDay1 = VoiceTranslationUsageManager(
            preferences = prefs,
            dateProvider = { currentDate },
            isPremiumProvider = { false },
            maxDailyFreeCount = 3
        )

        // Consume all 3 on Day 1
        managerDay1.recordSuccessfulTranslation("d1-1", isMock = false)
        managerDay1.recordSuccessfulTranslation("d1-2", isMock = false)
        managerDay1.recordSuccessfulTranslation("d1-3", isMock = false)
        assertEquals(3, managerDay1.todayCompletedCount.value)
        assertFalse(managerDay1.canTranslate)

        // Next day arrives: 2026-10-16
        currentDate = dateFormat.parse("2026-10-16")!!
        val managerDay2 = VoiceTranslationUsageManager(
            preferences = prefs,
            dateProvider = { currentDate },
            isPremiumProvider = { false },
            maxDailyFreeCount = 3
        )

        // Quota should be cleanly reset to 3
        assertEquals(0, managerDay2.todayCompletedCount.value)
        assertEquals(3, managerDay2.remainingFreeTranslations)
        assertTrue(managerDay2.canTranslate)
        assertFalse(managerDay2.isDailyLimitReached)
    }

    @Test
    fun testUsageManager_rewardedGrant_persistsAcrossRestart_andResetsOnNextDay() {
        var currentDate = dateFormat.parse("2026-10-25")!!
        val prefs = context.getSharedPreferences("test_voice_translation_rollover", Context.MODE_PRIVATE)
        prefs.edit().clear().commit()

        val managerDay1 = VoiceTranslationUsageManager(
            preferences = prefs,
            dateProvider = { currentDate },
            isPremiumProvider = { false }
        )

        // Day 1: Claim rewarded ad (+10 sentences)
        assertTrue(managerDay1.canClaimRewardedTranslations)
        assertFalse(managerDay1.hasClaimedRewardedToday)
        assertTrue(managerDay1.grantRewardedTranslations())
        assertEquals(20, managerDay1.effectiveDailyFreeLimit)
        assertTrue(managerDay1.hasClaimedRewardedToday)
        assertFalse(managerDay1.canClaimRewardedTranslations)

        // Day 1 Restart: verify state preserved and cannot claim again today
        val restartDay1 = VoiceTranslationUsageManager(
            preferences = prefs,
            dateProvider = { currentDate },
            isPremiumProvider = { false }
        )
        assertTrue(restartDay1.hasClaimedRewardedToday)
        assertFalse(restartDay1.canClaimRewardedTranslations)
        assertEquals(20, restartDay1.effectiveDailyFreeLimit)

        // Day 2 arrives:
        currentDate = dateFormat.parse("2026-10-26")!!
        val managerDay2 = VoiceTranslationUsageManager(
            preferences = prefs,
            dateProvider = { currentDate },
            isPremiumProvider = { false }
        )
        // Correctly resets to basic 10, not claimed today, allowed to claim once
        assertEquals(0, managerDay2.todayCompletedCount.value)
        assertEquals(10, managerDay2.effectiveDailyFreeLimit)
        assertEquals(10, managerDay2.remainingFreeTranslations)
        assertFalse(managerDay2.hasClaimedRewardedToday)
        assertTrue(managerDay2.canClaimRewardedTranslations)

        // Can claim new rewarded grant on Day 2
        assertTrue(managerDay2.grantRewardedTranslations())
        assertEquals(20, managerDay2.effectiveDailyFreeLimit)
        assertTrue(managerDay2.hasClaimedRewardedToday)
    }

    @Test
    fun testUsageManager_premiumUser_unlimitedTranslations() {
        val manager = createUsageManager(isPremium = true)

        assertTrue(manager.isPremiumUser)
        assertTrue(manager.canTranslate)
        assertFalse(manager.isDailyLimitReached)
        assertEquals(Int.MAX_VALUE, manager.remainingFreeTranslations)

        // Even after recording 10 translations, premium users never hit limit
        for (i in 1..10) {
            manager.recordSuccessfulTranslation("req-premium-$i", isMock = false)
        }

        assertTrue(manager.canTranslate)
        assertFalse(manager.isDailyLimitReached)
        assertEquals(Int.MAX_VALUE, manager.remainingFreeTranslations)
    }

    // ==========================================
    // 4. ViewModel Integration Tests
    // ==========================================

    @Test
    fun testViewModel_freeUser_exhaustedQuota_triggersPaywall() = runBlocking {
        val speechService = MockSpeechRecognitionService(simulatedTranscript = "Hello")
        val transService = MockTranslationService(
            customDictionary = mapOf("Hello" to "你好")
        )
        val usageManager = createUsageManager(isPremium = false)
        // Simulate free user has completed all 10 translations today
        usageManager.resetForTesting(10)
        val ttsManager = TtsManager(context)
        val fakeBilling = FakeBillingRepository(initialEntitlement = PremiumEntitlement.Free)

        val viewModel = VoiceTranslationViewModel(
            speechService = speechService,
            translationService = transService,
            ttsManager = ttsManager,
            usageManager = usageManager,
            entitlementProvider = fakeBilling
        )

        assertFalse(viewModel.isPremium.value)
        assertFalse(viewModel.canTranslate)
        assertFalse(viewModel.showPaywall.value)
        assertFalse(viewModel.showQuotaFinishedDialog.value)

        // 1. Free user with 0 remaining quota triggers startRecording -> shows quota dialog, does not record
        viewModel.startRecording()
        shadowOf(Looper.getMainLooper()).idle()
        assertTrue(viewModel.showQuotaFinishedDialog.value)
        assertFalse(viewModel.showPaywall.value)
        assertFalse(speechService.isRecording.value)

        viewModel.dismissQuotaFinishedDialog()
        assertFalse(viewModel.showQuotaFinishedDialog.value)

        // 2. Free user triggers translate -> shows quota dialog, does not translate
        viewModel.translate("Hello")
        shadowOf(Looper.getMainLooper()).idle()
        assertTrue(viewModel.showQuotaFinishedDialog.value)
        assertFalse(viewModel.showPaywall.value)
        assertEquals("", viewModel.translatedText.value)

        viewModel.dismissQuotaFinishedDialog()

        // 3. Free user triggers retryTranslation -> shows quota dialog
        viewModel.retryTranslation()
        shadowOf(Looper.getMainLooper()).idle()
        assertTrue(viewModel.showQuotaFinishedDialog.value)

        // 4. User voluntarily taps "了解 Premium" -> opens paywall
        viewModel.openPaywallFromQuota()
        assertFalse(viewModel.showQuotaFinishedDialog.value)
        assertTrue(viewModel.showPaywall.value)
    }

    @Test
    fun testViewModel_toggleDirection_swapsTextsAndIsolatesRequests() = runBlocking {
        val speechService = MockSpeechRecognitionService()
        val transService = MockTranslationService(
            customDictionary = mapOf("Hello, world!" to "你好，世界！")
        )
        val usageManager = createUsageManager(isPremium = true)
        val ttsManager = TtsManager(context)

        val viewModel = VoiceTranslationViewModel(
            speechService = speechService,
            translationService = transService,
            ttsManager = ttsManager,
            usageManager = usageManager
        )

        // Prepare initial state
        viewModel.translate("Hello, world!")
        shadowOf(Looper.getMainLooper()).idle()

        val initialDirection = viewModel.direction.value
        val initialRequestId = viewModel.currentRequestId.value

        // Toggle direction
        viewModel.toggleDirection()
        shadowOf(Looper.getMainLooper()).idle()

        assertEquals(TranslationDirection.CHINESE_TO_ENGLISH, viewModel.direction.value)
        assertNotEquals(initialDirection, viewModel.direction.value)
        assertNotEquals(initialRequestId, viewModel.currentRequestId.value)

        // Recognized text becomes the previous translation result
        assertEquals("你好，世界！", viewModel.recognizedText.value)
        assertEquals("Hello, world!", viewModel.translatedText.value)
    }

    @Test
    fun testViewModel_speechRecognition_updatesRecognizedText() = runBlocking {
        val speechService = MockSpeechRecognitionService(simulatedTranscript = "Good morning")
        val transService = MockTranslationService(
            customDictionary = mapOf("Good morning" to "早安")
        )
        val usageManager = createUsageManager(isPremium = true)
        val ttsManager = TtsManager(context)

        val viewModel = VoiceTranslationViewModel(
            speechService = speechService,
            translationService = transService,
            ttsManager = ttsManager,
            usageManager = usageManager
        )

        viewModel.startRecording()
        shadowOf(Looper.getMainLooper()).idle()

        assertTrue(speechService.isRecording.value)
        assertEquals("Good morning", viewModel.recognizedText.value)

        viewModel.stopRecordingAndTranslate()
        shadowOf(Looper.getMainLooper()).idle()

        assertFalse(speechService.isRecording.value)
        assertEquals("早安", viewModel.translatedText.value)
    }

    @Test
    fun testViewModel_customQuotaLimit_fourthTranslationTriggersQuotaFinishedDialog() = runBlocking {
        val speechService = MockSpeechRecognitionService()
        // Translation service with isMock = false to simulate real translations
        val realStyleService = object : TranslationService {
            override val isMock: Boolean = false
            override suspend fun checkAvailability(direction: TranslationDirection) =
                TranslationAvailabilityResult.Installed
            override suspend fun downloadModelIfNeeded(direction: TranslationDirection, onProgress: ((Float) -> Unit)?) =
                Result.success(Unit)
            override suspend fun translate(text: String, direction: TranslationDirection, requestId: String) =
                Result.success(TranslationResult("測試結果", false, "en", "zh", requestId))
        }

        val usageManager = createUsageManager(isPremium = false, maxDailyFreeCount = 3)
        val ttsManager = TtsManager(context)

        val viewModel = VoiceTranslationViewModel(
            speechService = speechService,
            translationService = realStyleService,
            ttsManager = ttsManager,
            usageManager = usageManager
        )

        // 1st translation
        viewModel.translate("Text 1")
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(1, usageManager.todayCompletedCount.value)
        assertFalse(viewModel.showPaywall.value)
        assertFalse(viewModel.showQuotaFinishedDialog.value)

        // 2nd translation
        viewModel.translate("Text 2")
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(2, usageManager.todayCompletedCount.value)
        assertFalse(viewModel.showPaywall.value)
        assertFalse(viewModel.showQuotaFinishedDialog.value)

        // 3rd translation
        viewModel.translate("Text 3")
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(3, usageManager.todayCompletedCount.value)
        assertFalse(viewModel.showPaywall.value)
        assertFalse(viewModel.showQuotaFinishedDialog.value)

        // 4th translation attempt -> blocked and triggers quota finished dialog (aligned with iOS UX, does not force paywall!)
        viewModel.translate("Text 4")
        shadowOf(Looper.getMainLooper()).idle()
        assertTrue(viewModel.showQuotaFinishedDialog.value)
        assertFalse(viewModel.showPaywall.value)
        assertEquals(3, usageManager.todayCompletedCount.value)

        // Voluntary tap on "了解 Premium" opens paywall
        viewModel.openPaywallFromQuota()
        assertFalse(viewModel.showQuotaFinishedDialog.value)
        assertTrue(viewModel.showPaywall.value)
    }

    @Test
    fun testViewModel_emptyTextDoesNotDeductQuota() = runBlocking {
        val speechService = MockSpeechRecognitionService()
        val transService = MockTranslationService()
        val usageManager = createUsageManager(isPremium = true)
        val ttsManager = TtsManager(context)

        val viewModel = VoiceTranslationViewModel(
            speechService = speechService,
            translationService = transService,
            ttsManager = ttsManager,
            usageManager = usageManager
        )

        viewModel.translate("   ")
        shadowOf(Looper.getMainLooper()).idle()

        assertEquals(0, usageManager.todayCompletedCount.value)
        assertNotNull(viewModel.statusMessage.value)
    }

    @Test
    fun testViewModel_permissionDenied_setsFriendlyMessage() = runBlocking {
        val speechService = MockSpeechRecognitionService()
        val transService = MockTranslationService()
        val usageManager = createUsageManager(isPremium = true)
        val ttsManager = TtsManager(context)

        val viewModel = VoiceTranslationViewModel(
            speechService = speechService,
            translationService = transService,
            ttsManager = ttsManager,
            usageManager = usageManager
        )

        viewModel.setPermissionDenied(true)
        assertTrue(viewModel.permissionDenied.value)
        assertNotNull(viewModel.errorMessage.value)
        assertTrue(viewModel.errorMessage.value!!.contains("麥克風權限"))
    }

    @Test
    fun testViewModel_premiumEntitlementProvider_updatesIsPremiumState() = runBlocking {
        val fakeBilling = FakeBillingRepository(initialEntitlement = PremiumEntitlement.Free)
        val speechService = MockSpeechRecognitionService()
        val transService = MockTranslationService(
            customDictionary = mapOf("Hello" to "你好")
        )
        val usageManager = createUsageManager(isPremium = false)
        val ttsManager = TtsManager(context)

        val viewModel = VoiceTranslationViewModel(
            speechService = speechService,
            translationService = transService,
            ttsManager = ttsManager,
            usageManager = usageManager,
            entitlementProvider = fakeBilling
        )

        assertFalse(viewModel.isPremium.value)
        assertTrue(viewModel.canTranslate)

        // Exhaust free quota
        usageManager.resetForTesting(10)
        assertFalse(viewModel.canTranslate)

        // Simulate purchasing Premium
        fakeBilling.setEntitlementForTesting(PremiumEntitlement.Premium(PremiumProduct.ANNUAL))
        shadowOf(Looper.getMainLooper()).idle()

        assertTrue(viewModel.isPremium.value)
        assertTrue(viewModel.canTranslate)

        // Now translation succeeds without triggering paywall
        viewModel.translate("Hello")
        shadowOf(Looper.getMainLooper()).idle()
        assertFalse(viewModel.showPaywall.value)
        assertEquals("你好", viewModel.translatedText.value)
    }

    @Test
    fun testVoiceTranslation_recognitionFailure_doesNotDeductQuota() = runBlocking {
        val speechService = MockSpeechRecognitionService()
        val realStyleService = object : TranslationService {
            override val isMock: Boolean = false
            override suspend fun checkAvailability(direction: TranslationDirection) = TranslationAvailabilityResult.Installed
            override suspend fun downloadModelIfNeeded(direction: TranslationDirection, onProgress: ((Float) -> Unit)?) = Result.success(Unit)
            override suspend fun translate(text: String, direction: TranslationDirection, requestId: String) =
                Result.success(TranslationResult("結果", false, "en", "zh", requestId))
        }
        val usageManager = createUsageManager(isPremium = false)
        val ttsManager = TtsManager(context)

        val viewModel = VoiceTranslationViewModel(
            speechService = speechService,
            translationService = realStyleService,
            ttsManager = ttsManager,
            usageManager = usageManager
        )

        // Speech recognition failure
        speechService.simulateError("麥克風收音失敗")
        shadowOf(Looper.getMainLooper()).idle()

        assertEquals(0, usageManager.todayCompletedCount.value)
        assertEquals(10, usageManager.remainingFreeTranslations)
        assertNotNull(viewModel.errorMessage.value)
    }

    @Test
    fun testVoiceTranslation_translationFailure_doesNotDeductQuota() = runBlocking {
        val speechService = MockSpeechRecognitionService()
        val errorService = object : TranslationService {
            override val isMock: Boolean = false
            override suspend fun checkAvailability(direction: TranslationDirection) = TranslationAvailabilityResult.Installed
            override suspend fun downloadModelIfNeeded(direction: TranslationDirection, onProgress: ((Float) -> Unit)?) = Result.success(Unit)
            override suspend fun translate(text: String, direction: TranslationDirection, requestId: String): Result<TranslationResult> {
                return Result.failure(IllegalStateException("模型逾時或網路錯誤"))
            }
        }
        val usageManager = createUsageManager(isPremium = false)
        val ttsManager = TtsManager(context)

        val viewModel = VoiceTranslationViewModel(
            speechService = speechService,
            translationService = errorService,
            ttsManager = ttsManager,
            usageManager = usageManager
        )

        viewModel.translate("Test")
        shadowOf(Looper.getMainLooper()).idle()

        // Translation failed -> NO quota deducted
        assertEquals(0, usageManager.todayCompletedCount.value)
        assertEquals(10, usageManager.remainingFreeTranslations)
        assertNotNull(viewModel.errorMessage.value)
        assertTrue(viewModel.errorMessage.value!!.contains("翻譯失敗"))
    }

    @Test
    fun testVoiceTranslation_emptyResult_doesNotDeductQuota() = runBlocking {
        val speechService = MockSpeechRecognitionService()
        val emptyResultService = object : TranslationService {
            override val isMock: Boolean = false
            override suspend fun checkAvailability(direction: TranslationDirection) = TranslationAvailabilityResult.Installed
            override suspend fun downloadModelIfNeeded(direction: TranslationDirection, onProgress: ((Float) -> Unit)?) = Result.success(Unit)
            override suspend fun translate(text: String, direction: TranslationDirection, requestId: String) =
                Result.success(TranslationResult("", false, "en", "zh", requestId))
        }
        val usageManager = createUsageManager(isPremium = false)
        val ttsManager = TtsManager(context)

        val viewModel = VoiceTranslationViewModel(
            speechService = speechService,
            translationService = emptyResultService,
            ttsManager = ttsManager,
            usageManager = usageManager
        )

        viewModel.translate("Blank Result Test")
        shadowOf(Looper.getMainLooper()).idle()

        // Empty result -> NO quota deducted
        assertEquals(0, usageManager.todayCompletedCount.value)
        assertEquals(10, usageManager.remainingFreeTranslations)
        assertNotNull(viewModel.errorMessage.value)
        assertTrue(viewModel.errorMessage.value!!.contains("翻譯結果為空白"))
    }

    @Test
    fun testVoiceTranslation_toggleDirectionCancellation_doesNotDeductQuota() = runBlocking {
        val speechService = MockSpeechRecognitionService()
        val slowService = object : TranslationService {
            override val isMock: Boolean = false
            override suspend fun checkAvailability(direction: TranslationDirection) = TranslationAvailabilityResult.Installed
            override suspend fun downloadModelIfNeeded(direction: TranslationDirection, onProgress: ((Float) -> Unit)?) = Result.success(Unit)
            override suspend fun translate(text: String, direction: TranslationDirection, requestId: String): Result<TranslationResult> {
                kotlinx.coroutines.delay(200)
                return Result.success(TranslationResult("慢速結果", false, "en", "zh", requestId))
            }
        }
        val usageManager = createUsageManager(isPremium = false)
        val ttsManager = TtsManager(context)

        val viewModel = VoiceTranslationViewModel(
            speechService = speechService,
            translationService = slowService,
            ttsManager = ttsManager,
            usageManager = usageManager
        )

        viewModel.translate("Slow text")
        // User immediately cancels by toggling direction
        viewModel.toggleDirection()
        shadowOf(Looper.getMainLooper()).idle()

        // Quota NOT deducted because requestId was cancelled
        assertEquals(0, usageManager.todayCompletedCount.value)
        assertEquals(10, usageManager.remainingFreeTranslations)
    }

    @Test
    fun testUsageManager_asiaTaipeiTimezoneRollover() {
        val prefs = context.getSharedPreferences("test_voice_translation", Context.MODE_PRIVATE)

        // 2026-10-18 23:59:00 in Asia/Taipei is UTC 2026-10-18 15:59:00
        val cal = java.util.Calendar.getInstance(java.util.TimeZone.getTimeZone("Asia/Taipei"), Locale.US)
        cal.set(2026, java.util.Calendar.OCTOBER, 18, 23, 59, 0)
        var simulatedDate = cal.time

        val manager = VoiceTranslationUsageManager(
            preferences = prefs,
            dateProvider = { simulatedDate },
            isPremiumProvider = { false },
            maxDailyFreeCount = 3
        )

        manager.recordSuccessfulTranslation("req-1", isMock = false)
        manager.recordSuccessfulTranslation("req-2", isMock = false)
        manager.recordSuccessfulTranslation("req-3", isMock = false)
        assertEquals(3, manager.todayCompletedCount.value)
        assertFalse(manager.canTranslate)

        // Cross midnight in Asia/Taipei (+2 minutes -> 00:01 on 2026-10-19)
        cal.add(java.util.Calendar.MINUTE, 2)
        simulatedDate = cal.time

        val nextDayManager = VoiceTranslationUsageManager(
            preferences = prefs,
            dateProvider = { simulatedDate },
            isPremiumProvider = { false },
            maxDailyFreeCount = 3
        )

        assertEquals(0, nextDayManager.todayCompletedCount.value)
        assertEquals(3, nextDayManager.remainingFreeTranslations)
        assertTrue(nextDayManager.canTranslate)
    }

    @Test
    fun testChineseConverter_howAreYou() {
        val traditional = ChineseConverter.toTraditional("你好吗？")
        println("Converted '你好吗？' -> '$traditional'")
        // Also check phrase mapping
        val howAreYouTrans = ChineseConverter.toTraditional("你好吗")
        println("Converted '你好吗' -> '$howAreYouTrans'")
    }

    @Test
    fun testSpeechFlow_onFinalResult_automaticallyTranslates() = runBlocking {
        val speechService = MockSpeechRecognitionService(simulatedTranscript = "")
        val transService = MockTranslationService(
            customDictionary = mapOf("How are you?" to "你好嗎？")
        )
        val usageManager = createUsageManager(isPremium = true)
        val ttsManager = TtsManager(context)

        val viewModel = VoiceTranslationViewModel(
            speechService = speechService,
            translationService = transService,
            ttsManager = ttsManager,
            usageManager = usageManager
        )

        viewModel.startRecording()
        shadowOf(Looper.getMainLooper()).idle()
        assertTrue(speechService.isRecording.value)

        // When SpeechRecognizer emits final result (even if speech ended beforehand):
        speechService.emitFinalResult("How are you?")
        shadowOf(Looper.getMainLooper()).idle()

        // Verify: recognizedText updated AND translation automatically completed!
        assertEquals("How are you?", viewModel.recognizedText.value)
        assertEquals("你好嗎？", viewModel.translatedText.value)
        assertFalse(viewModel.isTranslating.value)
    }

    @Test
    fun testVoiceTranslation_howAreYou_translatesToTraditionalChinese() = runBlocking {
        val speechService = MockSpeechRecognitionService(simulatedTranscript = "How are you?")
        val transService = MockTranslationService(
            customDictionary = mapOf("How are you?" to "你好嗎？")
        )
        val usageManager = createUsageManager(isPremium = true)
        val ttsManager = TtsManager(context)

        val viewModel = VoiceTranslationViewModel(
            speechService = speechService,
            translationService = transService,
            ttsManager = ttsManager,
            usageManager = usageManager
        )

        // 1. Verify direct translation of "How are you?" yields Traditional Chinese
        viewModel.translate("How are you?")
        shadowOf(Looper.getMainLooper()).idle()

        assertEquals("How are you?", viewModel.recognizedText.value)
        assertEquals("你好嗎？", viewModel.translatedText.value)
        assertFalse(viewModel.isTranslating.value)
        // Mock translations do not consume quota
        assertEquals(0, usageManager.todayCompletedCount.value)

        // 2. Verify ChineseConverter produces Traditional Chinese without simplified characters
        val mlKitRawResult = "你好吗？" // Simplified output typical from ML Kit
        val converted = ChineseConverter.toTraditional(mlKitRawResult)
        assertEquals("你好嗎？", converted)
        assertFalse(converted.contains("吗"))
        assertTrue(converted.contains("嗎"))
    }

    @Test
    fun testVoiceTranslation_retryTranslation_recoversFromError() = runBlocking {
        val speechService = MockSpeechRecognitionService()
        val transService = MockTranslationService(
            shouldSimulateError = true,
            errorMessage = "網路異常，請重試",
            customDictionary = mapOf("How are you?" to "你好嗎？")
        )
        val usageManager = createUsageManager(isPremium = true)
        val ttsManager = TtsManager(context)

        val viewModel = VoiceTranslationViewModel(
            speechService = speechService,
            translationService = transService,
            ttsManager = ttsManager,
            usageManager = usageManager
        )

        // Initial translation fails
        viewModel.translate("How are you?")
        shadowOf(Looper.getMainLooper()).idle()

        assertEquals("How are you?", viewModel.recognizedText.value)
        assertEquals("", viewModel.translatedText.value)
        assertNotNull(viewModel.errorMessage.value)
        assertTrue(viewModel.errorMessage.value!!.contains("網路異常"))

        // Simulate network restored and retry
        transService.shouldSimulateError = false
        viewModel.retryTranslation()
        shadowOf(Looper.getMainLooper()).idle()

        assertEquals("How are you?", viewModel.recognizedText.value)
        assertEquals("你好嗎？", viewModel.translatedText.value)
        assertEquals(null, viewModel.errorMessage.value)
    }

    @Test
    fun testVoiceTranslation_chineseToEnglish_flow() = runBlocking {
        val speechService = MockSpeechRecognitionService()
        val transService = MockTranslationService(
            customDictionary = mapOf("你好嗎？" to "How are you?")
        )
        val usageManager = createUsageManager(isPremium = true)
        val ttsManager = TtsManager(context)

        val viewModel = VoiceTranslationViewModel(
            speechService = speechService,
            translationService = transService,
            ttsManager = ttsManager,
            usageManager = usageManager
        )

        // Toggle to Chinese -> English
        viewModel.toggleDirection()
        assertEquals(TranslationDirection.CHINESE_TO_ENGLISH, viewModel.direction.value)

        viewModel.translate("你好嗎？")
        shadowOf(Looper.getMainLooper()).idle()

        assertEquals("你好嗎？", viewModel.recognizedText.value)
        assertEquals("How are you?", viewModel.translatedText.value)
        assertFalse(viewModel.isTranslating.value)
    }

    @Test
    fun testViewModel_modelNotDownloaded_triggersDownloadAndShowsStatus() = runBlocking {
        var downloadCalled = false
        val modelService = object : TranslationService {
            override val isMock: Boolean = false
            override suspend fun checkAvailability(direction: TranslationDirection): TranslationAvailabilityResult {
                return if (!downloadCalled) TranslationAvailabilityResult.ModelNotDownloaded
                else TranslationAvailabilityResult.Installed
            }
            override suspend fun downloadModelIfNeeded(direction: TranslationDirection, onProgress: ((Float) -> Unit)?): Result<Unit> {
                downloadCalled = true
                return Result.success(Unit)
            }
            override suspend fun translate(text: String, direction: TranslationDirection, requestId: String): Result<TranslationResult> {
                return Result.success(TranslationResult("下載後成功翻譯", false, "en", "zh", requestId))
            }
        }
        val speechService = MockSpeechRecognitionService()
        val usageManager = createUsageManager(isPremium = false)
        val ttsManager = TtsManager(context)

        val viewModel = VoiceTranslationViewModel(
            speechService = speechService,
            translationService = modelService,
            ttsManager = ttsManager,
            usageManager = usageManager
        )

        viewModel.translate("Model download test")
        shadowOf(Looper.getMainLooper()).idle()

        assertTrue(downloadCalled)
        assertEquals("下載後成功翻譯", viewModel.translatedText.value)
        assertEquals(1, usageManager.todayCompletedCount.value)
    }

    @Test
    fun testViewModel_modelDownloadFailure_doesNotDeductQuotaAndShowsError() = runBlocking {
        val failingDownloadService = object : TranslationService {
            override val isMock: Boolean = false
            override suspend fun checkAvailability(direction: TranslationDirection) =
                TranslationAvailabilityResult.ModelNotDownloaded
            override suspend fun downloadModelIfNeeded(direction: TranslationDirection, onProgress: ((Float) -> Unit)?): Result<Unit> {
                return Result.failure(java.io.IOException("連線逾時，無法下載語言模型"))
            }
            override suspend fun translate(text: String, direction: TranslationDirection, requestId: String): Result<TranslationResult> {
                throw AssertionError("Should not attempt translation if model download fails")
            }
        }
        val speechService = MockSpeechRecognitionService()
        val usageManager = createUsageManager(isPremium = false)
        val ttsManager = TtsManager(context)

        val viewModel = VoiceTranslationViewModel(
            speechService = speechService,
            translationService = failingDownloadService,
            ttsManager = ttsManager,
            usageManager = usageManager
        )

        viewModel.translate("Failure test")
        shadowOf(Looper.getMainLooper()).idle()

        assertEquals("", viewModel.translatedText.value)
        assertEquals(0, usageManager.todayCompletedCount.value)
        assertNotNull(viewModel.errorMessage.value)
        assertTrue(viewModel.errorMessage.value!!.contains("下載失敗"))
    }

    @Test
    fun testViewModel_ttsLanguageNotSupported_showsErrorMessageWithoutCrashing() = runBlocking {
        val speechService = MockSpeechRecognitionService()
        val transService = MockTranslationService(customDictionary = mapOf("Hello" to "你好"))
        val usageManager = createUsageManager(isPremium = true)
        val unsupportedTts = object : TtsManager(context) {
            override val isReady: Boolean = true
            override fun isLanguageSupported(locale: Locale): Boolean = false
            override fun speakManually(text: String, locale: Locale) {
                throw IllegalStateException("Should not speak if unsupported")
            }
        }

        val viewModel = VoiceTranslationViewModel(
            speechService = speechService,
            translationService = transService,
            ttsManager = unsupportedTts,
            usageManager = usageManager
        )

        viewModel.translate("Hello")
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals("你好", viewModel.translatedText.value)

        // Attempting to speak with unsupported language doesn't crash, shows clear message
        viewModel.speakTranslation()
        shadowOf(Looper.getMainLooper()).idle()

        assertNotNull(viewModel.errorMessage.value)
        assertTrue(viewModel.errorMessage.value!!.contains("尚未支援"))
    }

    @Test
    fun testViewModel_onScreenDisposed_stopsRecordingAndTts() = runBlocking {
        val speechService = MockSpeechRecognitionService()
        val transService = MockTranslationService()
        val usageManager = createUsageManager(isPremium = true)
        var ttsStopped = false
        val mockTts = object : TtsManager(context) {
            override fun stop() {
                ttsStopped = true
            }
        }

        val viewModel = VoiceTranslationViewModel(
            speechService = speechService,
            translationService = transService,
            ttsManager = mockTts,
            usageManager = usageManager
        )

        viewModel.startRecording()
        shadowOf(Looper.getMainLooper()).idle()
        assertTrue(speechService.isRecording.value)

        viewModel.onScreenDisposed()
        shadowOf(Looper.getMainLooper()).idle()

        assertFalse(speechService.isRecording.value)
        assertTrue(ttsStopped)
    }

    @Test
    fun testAndroidSpeechRecognizer_duplicateStart_isSafelyIgnored() {
        val recognizer = com.andy.englishcoach.translation.speech.AndroidSpeechRecognizerManager(context)
        // Calling startListening twice concurrently
        recognizer.startListening(Locale.US)
        recognizer.startListening(Locale.US)
        shadowOf(Looper.getMainLooper()).idle()
        recognizer.destroy()
    }

    @Test
    fun testChineseConverter_toeicBusinessVocabularyExpanded() {
        assertEquals("國際貿易與歷史匯率", ChineseConverter.toTraditional("国际贸易与历史汇率"))
        assertEquals("職員在餐廳廚房規劃訂單", ChineseConverter.toTraditional("职员在餐厅厨房规划订单"))
        assertEquals("營銷績效獎勵與貨運賠償", ChineseConverter.toTraditional("营销绩效奖励与货运赔偿"))
    }

    @Test
    fun testViewModel_manualStopDoesNotDoubleTranslateOrDoubleDeductQuota() = runBlocking {
        val speechService = MockSpeechRecognitionService(simulatedTranscript = "Hello")
        var translateCalls = 0
        val countingRealService = object : TranslationService {
            override val isMock: Boolean = false
            override suspend fun checkAvailability(direction: TranslationDirection) =
                TranslationAvailabilityResult.Installed
            override suspend fun downloadModelIfNeeded(direction: TranslationDirection, onProgress: ((Float) -> Unit)?) =
                Result.success(Unit)
            override suspend fun translate(text: String, direction: TranslationDirection, requestId: String): Result<TranslationResult> {
                translateCalls++
                return Result.success(
                    TranslationResult("你好", isMock = false, sourceLanguage = "en-US", targetLanguage = "zh-TW", requestId = requestId)
                )
            }
            override fun close() {}
        }
        val usageManager = createUsageManager(isPremium = false)
        val mockTts = object : TtsManager(context) {
            override fun stop() {}
        }
        val viewModel = VoiceTranslationViewModel(
            speechService = speechService,
            translationService = countingRealService,
            ttsManager = mockTts,
            usageManager = usageManager
        )

        viewModel.startRecording()
        shadowOf(Looper.getMainLooper()).idle()

        // User taps stop manually -> translates once (even though stopListening also emits finalResult)
        viewModel.stopRecordingAndTranslate()
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(1, translateCalls)
        assertEquals(1, usageManager.todayCompletedCount.value)

        // Late onResults() arrives from the same recording session -> must be ignored!
        speechService.emitFinalResult("Hello")
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals("Late onResults must not trigger a 2nd translation", 1, translateCalls)
        assertEquals("Quota must only be deducted once", 1, usageManager.todayCompletedCount.value)
    }

    @Test
    fun testViewModel_speakOriginalCancelsActiveRecording() = runBlocking {
        val speechService = MockSpeechRecognitionService()
        val transService = MockTranslationService()
        val usageManager = createUsageManager(isPremium = true)
        val spokenTexts = mutableListOf<String>()
        val mockTts = object : TtsManager(context) {
            override fun isLanguageSupported(locale: Locale): Boolean = true
            override fun speakManually(text: String, locale: Locale) {
                spokenTexts.add(text)
            }
            override fun stop() {}
        }
        val viewModel = VoiceTranslationViewModel(
            speechService = speechService,
            translationService = transService,
            ttsManager = mockTts,
            usageManager = usageManager
        )

        viewModel.translate("Hello")
        shadowOf(Looper.getMainLooper()).idle()

        viewModel.startRecording()
        shadowOf(Looper.getMainLooper()).idle()
        assertTrue(speechService.isRecording.value)

        viewModel.speakOriginal()
        shadowOf(Looper.getMainLooper()).idle()
        assertFalse("speakOriginal must cancel active speech recognition", speechService.isRecording.value)
    }
}
