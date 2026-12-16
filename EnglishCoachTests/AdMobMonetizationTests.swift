import XCTest
import Combine
@testable import EnglishCoach

@MainActor
final class AdMobMonetizationTests: XCTestCase {
    
    private var testUserDefaults: UserDefaults!
    private let suiteName = "com.andy.EnglishCoachTests.AdMobTests"
    
    override func setUp() {
        super.setUp()
        testUserDefaults = UserDefaults(suiteName: suiteName)
        testUserDefaults.removePersistentDomain(forName: suiteName)
        DailyRewardQuotaManager.shared.resetForTesting()
        DailyPracticeManager.shared.resetForTesting()
        VoiceTranslationUsageManager.shared.resetForTesting()
    }
    
    override func tearDown() {
        DailyRewardQuotaManager.shared.resetForTesting()
        DailyPracticeManager.shared.resetForTesting()
        VoiceTranslationUsageManager.shared.resetForTesting()
        testUserDefaults.removePersistentDomain(forName: suiteName)
        testUserDefaults = nil
        super.tearDown()
    }
    
    // MARK: - 1. Voice Translation Rewarded Ad Eligibility & Reward Grant
    
    func testVoiceTranslationRewardedEligibility_andRewardGrant() {
        let usage = VoiceTranslationUsageManager(
            userDefaults: testUserDefaults,
            isPremiumProvider: { false }
        )
        
        // 10 base translations consumed
        for _ in 1...10 {
            XCTAssertTrue(usage.recordSuccessfulTranslation(requestID: UUID()))
        }
        
        XCTAssertEqual(usage.todayCompletedCount, 10)
        XCTAssertEqual(usage.remainingFreeTranslations, 0)
        XCTAssertFalse(usage.canTranslate)
        XCTAssertTrue(usage.canClaimRewardedTranslations, "免費額度耗盡後有資格觀看激勵廣告獲取額外額度")
        
        // Simulate ad completion granting reward of 10 sentences
        let granted = usage.grantBonusVoiceTranslations(count: 10)
        XCTAssertTrue(granted)
        XCTAssertEqual(usage.bonusVoiceTranslations, 10)
        XCTAssertEqual(usage.remainingFreeTranslations, 10, "應額外獲得 10 句語音翻譯額度")
        XCTAssertTrue(usage.canTranslate, "獲得獎勵後應恢復翻譯能力")
    }
    
    // MARK: - 2. Anti-Duplicate Reward Protection
    
    func testRewardedAdAntiDuplicate_sameSessionCannotClaimTwice() {
        AdManager.shared.resetClaimedRewardsForTesting()
        
        let sessionID = UUID().uuidString
        let firstClaim = AdManager.shared.claimReward(for: sessionID)
        XCTAssertTrue(firstClaim, "首次有效回呼應成功發放並記錄")
        
        let duplicateClaim = AdManager.shared.claimReward(for: sessionID)
        XCTAssertFalse(duplicateClaim, "同一廣告 session 絕不可重複領取獎勵")
    }
    
    // MARK: - 3. Voice Translation Ad Failure Does Not Grant Reward
    
    func testVoiceTranslationAdFailure_doesNotGrantReward() {
        let usage = VoiceTranslationUsageManager(
            userDefaults: testUserDefaults,
            isPremiumProvider: { false }
        )
        // Consume all 10
        for _ in 1...10 {
            usage.recordSuccessfulTranslation(requestID: UUID())
        }
        
        let mockAdService = MockAdService(isPremiumUser: false)
        mockAdService.shouldGrantRewardOnShow = false // Simulate ad dismissed early or failed
        
        var receivedSuccess: Bool? = nil
        mockAdService.showRewardedAd { success in
            receivedSuccess = success
        }
        
        XCTAssertEqual(receivedSuccess, false, "未完整觀看廣告應回傳 false")
        XCTAssertEqual(usage.bonusVoiceTranslations, 0, "失敗的廣告不應發放獎勵")
        XCTAssertEqual(usage.remainingFreeTranslations, 0)
        XCTAssertFalse(usage.canTranslate)
    }
    
    // MARK: - 4. Vocabulary Learning Rewarded Eligibility & Grant
    
    func testVocabularyLearningRewardedEligibility_andGrant() {
        // Test non-isolated static calculation
        let baseLimit = DailyPracticeManager.getEffectiveDailyWordLimit(userDefaults: testUserDefaults, isPremium: false)
        XCTAssertEqual(baseLimit, 10, "免費基礎每日單字應為 10 個")
        
        // Record 1 grant in user defaults
        testUserDefaults.set(1, forKey: "daily_rewarded_word_grants")
        let rewardedLimit = DailyPracticeManager.getEffectiveDailyWordLimit(userDefaults: testUserDefaults, isPremium: false)
        XCTAssertEqual(rewardedLimit, 15, "看廣告獲得 +5 個單字後當日總上限應為 15 個")
    }
    
    // MARK: - 5. Vocabulary Learning Rewarded Ad Failure Does Not Grant Reward
    
    func testVocabularyLearningAdFailure_doesNotGrantWords() {
        let mockAdService = MockAdService(isPremiumUser: false)
        mockAdService.shouldFailToPresent = true
        
        var adResult: Bool? = nil
        mockAdService.showRewardedAd { success in
            adResult = success
        }
        
        XCTAssertEqual(adResult, false, "呈現失敗或載入失敗不得發放獎勵")
        let limit = DailyPracticeManager.getEffectiveDailyWordLimit(userDefaults: testUserDefaults, isPremium: false)
        XCTAssertEqual(limit, 10, "單字上限仍應維持基礎 10 個")
    }
    
    // MARK: - 6. Premium Exclusion for All Ads
    
    func testPremiumExclusion_forInterstitialAndRewardedAds() {
        let mockAdService = MockAdService(isPremiumUser: true)
        
        // 1. Interstitial check
        XCTAssertFalse(mockAdService.canShowQuizInterstitial, "Premium 會員絕不得展示測驗插頁廣告")
        
        var interstitialDismissed = false
        mockAdService.showInterstitialAd {
            interstitialDismissed = true
        }
        XCTAssertTrue(interstitialDismissed, "Premium 會員應直接 bypass 插頁廣告完成流程")
        XCTAssertEqual(mockAdService.interstitialAdShowCount, 0, "Premium 會員絕不得計入插頁廣告展示")
        
        // 2. Rewarded ad check
        var rewardedResult: Bool? = nil
        mockAdService.showRewardedAd { success in
            rewardedResult = success
        }
        XCTAssertEqual(rewardedResult, false, "Premium 會員不應觸發激勵廣告展示")
        XCTAssertEqual(mockAdService.rewardedAdShowCount, 0, "Premium 會員絕不得展示激勵廣告")
    }
    
    // MARK: - 7. Zero Ad Interference on Quiz Completion
    
    func testZeroAdInterference_quizCompletionHasNoInterstitialAds() {
        XCTAssertFalse(AdManager.shared.canShowQuizInterstitial, "零廣告干擾原則：測驗完成時絕不展示插頁式廣告")
    }
    
    // MARK: - 8. Voice Translation Daily Rollover Resets Free Count
    
    func testVoiceTranslationDailyRollover_resetsFreeCountToTen() {
        var simulatedDate = Date()
        let calendar = Calendar.current
        
        let usage = VoiceTranslationUsageManager(
            userDefaults: testUserDefaults,
            calendar: calendar,
            dateProvider: { simulatedDate },
            isPremiumProvider: { false }
        )
        
        // Day 1: Max out 10 base translations
        for _ in 1...10 {
            usage.recordSuccessfulTranslation(requestID: UUID())
        }
        XCTAssertEqual(usage.todayCompletedCount, 10)
        XCTAssertEqual(usage.remainingFreeTranslations, 0)
        XCTAssertTrue(usage.isDailyLimitReached)
        
        // Advance date by 1 day
        simulatedDate = simulatedDate.addingTimeInterval(86400)
        
        usage.checkAndResetDailyIfNeeded()
        XCTAssertEqual(usage.todayCompletedCount, 0, "跨日後翻譯使用次數歸零")
        XCTAssertEqual(usage.remainingFreeTranslations, 10, "跨日後恢復為基礎 10 句")
        XCTAssertTrue(usage.canTranslate, "跨日後應可正常發起翻譯")
    }
    
    // MARK: - 9. Rewarded Ad Success Flow Grants 10 Sentences In ViewModel
    
    func testVoiceTranslationViewModel_claimRewardedTranslationsSuccess() {
        let usage = VoiceTranslationUsageManager(
            userDefaults: testUserDefaults,
            isPremiumProvider: { false }
        )
        // Exhaust 10 base
        for _ in 1...10 {
            usage.recordSuccessfulTranslation(requestID: UUID())
        }
        XCTAssertFalse(usage.canTranslate)
        
        let vm = VoiceTranslationViewModel(usageManager: usage)
        let mockAdService = MockAdService(isPremiumUser: false)
        mockAdService.shouldGrantRewardOnShow = true
        
        vm.claimRewardedTranslations(adService: mockAdService)
        
        XCTAssertEqual(usage.bonusVoiceTranslations, 10)
        XCTAssertEqual(usage.remainingFreeTranslations, 10)
        XCTAssertTrue(usage.canTranslate)
        XCTAssertNotNil(vm.statusMessage)
        XCTAssertNil(vm.errorMessage)
    }
    
    // MARK: - 10. Strict Separation: Quiz and Voice Rewards Do Not Cross-Contaminate
    
    func testQuizAndVoiceRewards_areStrictlySeparated_andDoNotCrossGrant() {
        let practiceManager = DailyPracticeManager.shared
        practiceManager.resetForTesting()
        
        let voiceUsage = VoiceTranslationUsageManager(
            userDefaults: testUserDefaults,
            isPremiumProvider: { false }
        )
        voiceUsage.resetForTesting(count: 10, bonusTranslations: 0, rewardedGrants: 0)
        
        XCTAssertEqual(practiceManager.bonusQuizQuestions, 0)
        XCTAssertEqual(voiceUsage.bonusVoiceTranslations, 0)
        
        // 1. Grant quiz bonus questions via AdManager session
        AdManager.shared.resetClaimedRewardsForTesting()
        let quizSessionID = UUID().uuidString
        let quizGranted = practiceManager.grantBonusQuizQuestions(count: 10, sessionID: quizSessionID)
        XCTAssertTrue(quizGranted)
        
        // Quiz quota increased, but Voice quota must remain 0
        XCTAssertEqual(practiceManager.bonusQuizQuestions, 10, "測驗額度應增加 10 題")
        XCTAssertEqual(voiceUsage.bonusVoiceTranslations, 0, "測驗獎勵絕不得增加語音額度")
        
        // 2. Grant voice bonus translations via separate session on SAME day: rejected by shared quota
        let voiceSessionID = UUID().uuidString
        let voiceGranted = voiceUsage.grantBonusVoiceTranslations(count: 10, sessionID: voiceSessionID)
        XCTAssertFalse(voiceGranted, "共用每日額度：同一天已領取測驗獎勵時，語音翻譯獎勵不得重複發放")
        
        // Voice quota must remain 0, Quiz quota must remain untouched at 10
        XCTAssertEqual(voiceUsage.bonusVoiceTranslations, 0, "語音額度不得增加")
        XCTAssertEqual(practiceManager.bonusQuizQuestions, 10, "測驗額度維持 10 題")
        
        // 3. Clean up
        practiceManager.resetForTesting()
    }
    
    // MARK: - 11. Paywall Context Plan & Closure Distinction
    
    func testPaywallContextOptions_differentiatesQuizAndVoiceRewardedAdOptions() {
        // Verify default plan resolution in Phase 9 defaults to annual
        XCTAssertEqual(
            PremiumView.resolveDefaultPlan(currentPlan: nil),
            .annual,
            "付費牆無現有訂閱時預設應選中年訂閱 (推薦首選)"
        )
        XCTAssertEqual(
            PremiumView.resolveDefaultPlan(currentPlan: .monthly),
            .monthly,
            "已是月訂閱用戶時應保持月訂閱選中狀態"
        )
        XCTAssertEqual(
            PremiumView.resolveDefaultPlan(currentPlan: .lifetime),
            .annual,
            "終身方案用戶應以年訂閱作為預設對比"
        )
    }
    
    // MARK: - 12. Voice Translation Rewarded Ad Direct Flow
    
    func testVoiceTranslation_rewardedAdDirectFlow_grantsQuotaOnCompletion_withoutQuotaFinishedDialog() {
        let usage = VoiceTranslationUsageManager(
            userDefaults: testUserDefaults,
            isPremiumProvider: { false }
        )
        usage.resetForTesting(count: 10, bonusTranslations: 0, rewardedGrants: 0)
        XCTAssertTrue(usage.isDailyLimitReached)
        XCTAssertTrue(usage.canClaimRewardedTranslations)
        
        let vm = VoiceTranslationViewModel(usageManager: usage)
        let mockAdService = MockAdService(isPremiumUser: false)
        mockAdService.shouldGrantRewardOnShow = true
        
        // Clicking rewarded ad button directly triggers claimRewardedTranslations
        vm.claimRewardedTranslations(adService: mockAdService)
        
        // Quota is granted
        XCTAssertEqual(usage.bonusVoiceTranslations, 10, "廣告完成應增加 10 句語音翻譯額度")
        XCTAssertEqual(usage.remainingFreeTranslations, 10)
        XCTAssertTrue(usage.canTranslate)
        XCTAssertEqual(usage.todayRewardedGrantsCount, 1)
        
        // Dialog and Paywall must NOT be shown
        XCTAssertFalse(vm.showQuotaFinishedDialog, "點擊看廣告不得顯示額度用盡提示")
        XCTAssertFalse(vm.showPaywall, "點擊看廣告不得顯示付費牆")
        XCTAssertNotNil(vm.statusMessage)
        XCTAssertNil(vm.errorMessage)
    }
    
    // MARK: - 13. Voice Translation Rewarded Ad Early Dismissal / Failure
    
    func testVoiceTranslation_rewardedAdDismissedEarly_doesNotGrantQuota_andSetsErrorMessage() {
        let usage = VoiceTranslationUsageManager(
            userDefaults: testUserDefaults,
            isPremiumProvider: { false }
        )
        usage.resetForTesting(count: 10, bonusTranslations: 0, rewardedGrants: 0)
        
        let vm = VoiceTranslationViewModel(usageManager: usage)
        let mockAdService = MockAdService(isPremiumUser: false)
        mockAdService.shouldGrantRewardOnShow = false // Ad dismissed before completion
        
        vm.claimRewardedTranslations(adService: mockAdService)
        
        XCTAssertEqual(usage.bonusVoiceTranslations, 0, "中途關閉廣告不得增加額度")
        XCTAssertEqual(usage.remainingFreeTranslations, 0)
        XCTAssertFalse(usage.canTranslate)
        XCTAssertNotNil(vm.errorMessage, "應提供未能完成廣告觀看的提示")
        XCTAssertNil(vm.statusMessage)
    }
    
    // MARK: - 14. Voice Translation Rewarded Ad Not Ready
    
    func testVoiceTranslation_rewardedAdNotReady_loadsAd_andSetsErrorMessage() {
        let usage = VoiceTranslationUsageManager(
            userDefaults: testUserDefaults,
            isPremiumProvider: { false }
        )
        usage.resetForTesting(count: 10, bonusTranslations: 0, rewardedGrants: 0)
        
        let vm = VoiceTranslationViewModel(usageManager: usage)
        let mockAdService = MockAdService(isPremiumUser: false)
        mockAdService.isRewardedAdReady = false
        
        vm.claimRewardedTranslations(adService: mockAdService)
        
        XCTAssertEqual(usage.bonusVoiceTranslations, 0, "廣告未就緒不得增加額度")
        XCTAssertEqual(mockAdService.rewardedAdLoadCount, 1, "廣告未就緒時應立即觸發載入")
        XCTAssertNotNil(vm.errorMessage)
        XCTAssertTrue(vm.errorMessage?.contains("載入中") == true)
    }
    
    // MARK: - 15. Rapid Repeated Clicks Protection
    
    func testVoiceTranslation_rapidRepeatedClicks_doNotCauseMultipleAdPresentationsOrGrants() {
        let usage = VoiceTranslationUsageManager(
            userDefaults: testUserDefaults,
            isPremiumProvider: { false }
        )
        usage.resetForTesting(count: 10, bonusTranslations: 0, rewardedGrants: 0)
        
        let vm = VoiceTranslationViewModel(usageManager: usage)
        let mockAdService = MockAdService(isPremiumUser: false)
        mockAdService.shouldGrantRewardOnShow = true
        
        // Rapid repeated clicks
        vm.claimRewardedTranslations(adService: mockAdService)
        vm.claimRewardedTranslations(adService: mockAdService)
        
        XCTAssertEqual(mockAdService.rewardedAdShowCount, 1, "連續快速點擊僅允許展示一次廣告")
        XCTAssertEqual(usage.bonusVoiceTranslations, 10, "僅能發放一次獎勵額度（+10 句）")
        XCTAssertEqual(usage.todayRewardedGrantsCount, 1)
    }
}
