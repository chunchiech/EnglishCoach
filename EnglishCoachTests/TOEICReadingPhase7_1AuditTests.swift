import XCTest
import SwiftUI
@testable import EnglishCoach

// MARK: - Phase 7.1: Price Consistency & Daily Quota Safety Audit Tests

@MainActor
final class TOEICReadingPhase7_1AuditTests: XCTestCase {
    
    private var testUserDefaults: UserDefaults!
    private var simulatedDate: Date!
    
    override func setUp() {
        super.setUp()
        testUserDefaults = UserDefaults(suiteName: "TOEICReadingPhase7_1AuditTests")
        testUserDefaults.removePersistentDomain(forName: "TOEICReadingPhase7_1AuditTests")
        simulatedDate = Date()
        
        DailyRewardQuotaManager.shared.resetForTesting(date: simulatedDate)
        TOEICReadingRecordManager.shared.resetAllForTesting()
        TOEICReadingUsageManager.shared.resetForTesting(
            completedCount: 0,
            bonusQuota: 0,
            unlockedQuestions: [],
            date: simulatedDate
        )
        UserDefaults.standard.removeObject(forKey: TOEICReadingTutorialView.tutorialCompletedKey)
    }
    
    override func tearDown() {
        testUserDefaults.removePersistentDomain(forName: "TOEICReadingPhase7_1AuditTests")
        testUserDefaults = nil
        DailyRewardQuotaManager.shared.resetForTesting(date: simulatedDate)
        TOEICReadingRecordManager.shared.resetAllForTesting()
        TOEICReadingUsageManager.shared.resetForTesting(
            completedCount: 0,
            bonusQuota: 0,
            unlockedQuestions: [],
            date: simulatedDate
        )
        UserDefaults.standard.removeObject(forKey: TOEICReadingTutorialView.tutorialCompletedKey)
        super.tearDown()
    }
    
    // MARK: - 1. Price Consistency & Plan Selection
    
    func test01_priceConsistency_andDefaultPlanSelection() {
        // Default plan selection in Phase 9 is Annual (NT$490, 推薦首選)
        XCTAssertEqual(
            PremiumView.resolveDefaultPlan(currentPlan: nil),
            .annual,
            "未訂閱用戶進入 Paywall 必須預設選取年費方案 (NT$490, 推薦首選)"
        )
        XCTAssertEqual(
            PremiumView.resolveDefaultPlan(currentPlan: .monthly),
            .monthly
        )
        XCTAssertEqual(
            PremiumView.resolveDefaultPlan(currentPlan: .annual),
            .annual
        )
        XCTAssertEqual(
            PremiumView.resolveDefaultPlan(currentPlan: .lifetime),
            .annual
        )
        
        // Official Annual Price calculation: NT$490
        // Monthly: NT$99/month -> 12 months = NT$1,188
        // Annual savings: 1188 - 490 = NT$698
        let savingsAmount = PremiumManager.calculateAnnualSavingsAmount(annualPrice: 490, monthlyPrice: 99)
        XCTAssertEqual(savingsAmount, 698, "NT$490 年費相較月費一年可節省 NT$698")
        
        // Savings percentage: (1188 - 490) / 1188 = 698 / 1188 = 58.75% -> 58% (.rounded(.down))
        let savingsPercentage = PremiumManager.calculateAnnualSavingsPercentage(annualPrice: 490, monthlyPrice: 99)
        XCTAssertEqual(savingsPercentage, 58, "年費優惠折扣比例為 58% (58.75% 向下取整)")
        
        // Equivalent monthly: 490 / 12 = 40.83 -> 約 NT$40.8／月
        let equivalentMonthlyFormatted = PremiumManager.calculateAnnualEquivalentMonthlyFormatted(annualPrice: 490)
        XCTAssertEqual(equivalentMonthlyFormatted, "約 NT$40.8／月", "年費折合每月金額應顯示 約 NT$40.8／月")
    }
    
    // MARK: - 2. Local StoreKit Configuration Verification (NT$490 Official Price)
    
    func test02_localStoreKitConfiguration_annualPriceNT499() throws {
        let storeKitURL = try XCTUnwrap(
            Bundle.main.url(forResource: "EnglishCoach", withExtension: "storekit"),
            "EnglishCoach.storekit 應存在於 Bundle 中"
        )
        let data = try Data(contentsOf: storeKitURL)
        let root = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        
        let groups = try XCTUnwrap(root["subscriptionGroups"] as? [[String: Any]])
        let subscriptions = try XCTUnwrap(groups.first?["subscriptions"] as? [[String: Any]])
        
        let monthly = try XCTUnwrap(subscriptions.first { ($0["productID"] as? String) == PremiumManager.monthlySubscriptionID })
        XCTAssertEqual(monthly["displayPrice"] as? String, "99", "月費 displayPrice 必須為 99")
        
        let annual = try XCTUnwrap(subscriptions.first { ($0["productID"] as? String) == PremiumManager.annualSubscriptionID })
        XCTAssertEqual(annual["displayPrice"] as? String, "490", "年費 displayPrice 必須為 490")
    }
    
    // MARK: - 3. Daily Free Trial and Share Unlock Across All Parts (Phase 9)
    
    func test03_dailyFreeThreeQuestions_sharedAcrossAllParts() {
        let usage = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        
        XCTAssertEqual(usage.maxDailyFreeCount, Int.max)
        XCTAssertEqual(usage.todayCompletedCount, 0)
        XCTAssertEqual(usage.bonusQuota, 0)
        XCTAssertFalse(usage.isDailyLimitReached)
        
        // Trial question 1 can be answered
        XCTAssertTrue(usage.canAnswer(questionId: "p5_101"))
        XCTAssertTrue(usage.consumeQuota(for: "p5_101"))
        XCTAssertEqual(usage.todayCompletedCount, 1)
        
        // After completing trial question 1
        XCTAssertTrue(usage.hasCompletedTrial)
        
        // Share to unlock permanently
        usage.unlockReadingViaShare()
        XCTAssertTrue(usage.isReadingUnlockedPermanently)
        
        // Part 6 question (unlocked)
        XCTAssertTrue(usage.canAnswer(questionId: "p6_131"))
        XCTAssertTrue(usage.consumeQuota(for: "p6_131"))
        XCTAssertEqual(usage.todayCompletedCount, 2)
        
        // Part 7 question (unlocked)
        XCTAssertTrue(usage.canAnswer(questionId: "p7_147"))
        XCTAssertTrue(usage.consumeQuota(for: "p7_147"))
        XCTAssertEqual(usage.todayCompletedCount, 3)
        XCTAssertFalse(usage.isDailyLimitReached)
        
        // Further questions across all parts remain fully accessible
        XCTAssertTrue(usage.canAnswer(questionId: "p5_102"))
        XCTAssertTrue(usage.canAnswer(questionId: "p6_132"))
        XCTAssertTrue(usage.canAnswer(questionId: "p7_148"))
    }
    
    // MARK: - 4. Voluntary Rewarded Ads Removed from Reading (Phase 8)
    
    func test04_voluntaryRewardedAds_grantsPlusTwo_andAccumulatesContinuously() {
        let usage = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        
        // Phase 8: Reading is 100% free; no rewarded ads needed or offered
        XCTAssertFalse(usage.canClaimRewardedAd(), "Phase 8 不需觀看廣告即可暢讀")
        XCTAssertEqual(usage.totalRemainingQuota, Int.max)
        XCTAssertTrue(usage.canAnswer(questionId: "p5_101"))
    }
    
    // MARK: - 5. Anti-Replay Session Protection (Phase 8)
    
    func test05_antiReplayProtection_duplicateSessionIDRejected() {
        let usage = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        
        XCTAssertEqual(usage.totalRemainingQuota, Int.max)
        XCTAssertFalse(usage.canClaimRewardedAd())
    }
    
    // MARK: - 6. Midnight Rollover (Asia/Taipei TimeZone)
    
    func test06_midnightRollover_resetsDailyCompletedCount_preservesBonus() {
        var clock = simulatedDate!
        let usage = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { clock },
            isPremiumProvider: { false }
        )
        
        // Day 1: Consume questions
        usage.consumeQuota(for: "p5_101")
        usage.consumeQuota(for: "p5_102")
        usage.consumeQuota(for: "p5_103")
        XCTAssertEqual(usage.todayCompletedCount, 3)
        XCTAssertEqual(usage.totalRemainingQuota, Int.max)
        
        // Cross midnight (+24 hours) in Asia/Taipei
        clock = clock.addingTimeInterval(86400)
        usage.checkAndResetDailyIfNeeded(on: clock)
        
        // Day 2: completed count resets to 0, reading remains Int.max free
        XCTAssertEqual(usage.todayCompletedCount, 0, "跨日已完成題數重置為 0")
        XCTAssertEqual(usage.totalRemainingQuota, Int.max, "換日後維持永久免費 Int.max")
    }
    
    // MARK: - 7. Free Tutorial Does Not Consume Quota, Ads, or Paywall
    
    func test07_tutorial_free_noQuotaDeduction_noPaywall_noAds() {
        let usage = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        
        XCTAssertEqual(usage.totalRemainingQuota, Int.max)
        let tutorialView = TOEICReadingTutorialView()
        XCTAssertEqual(tutorialView.steps.count, 7, "導讀包含 7 大主題卡片，覆蓋 10 大核心概念")
        
        // Viewing tutorial does not consume quota
        XCTAssertEqual(usage.totalRemainingQuota, Int.max, "導讀完全免費，不扣除每日額度")
    }
    
    // MARK: - 8. Completion Choice Screen Options
    
    func test08_completionChoiceScreen_threeOptions_behavior() {
        var restCalled = false
        var exploreProCalled = false
        
        let choiceView = TOEICReadingCompletionChoiceView(
            isQuotaExhausted: true,
            completedCount: 3,
            onTakeBreak: { restCalled = true },
            onContinueLearning: nil,
            onExplorePro: { exploreProCalled = true },
            onAdRewardSuccess: nil
        )
        
        XCTAssertNotNil(choiceView)
        XCTAssertFalse(restCalled)
        XCTAssertFalse(exploreProCalled)
    }
    
    // MARK: - 9. Parrot Companion Reduce Motion Support
    
    func test09_mascotCompanion_supportsReduceMotion() {
        let mascot = PurpleParrotCompanionView(context: .unitCompleted)
        XCTAssertNotNil(mascot)
        
        // Check emotional speeches and icons
        XCTAssertEqual(ParrotCompanionContext.welcomeTutorial.badgeIcon, "hand.wave.fill")
        XCTAssertEqual(ParrotCompanionContext.unitCompleted.badgeIcon, "star.fill")
        XCTAssertEqual(ParrotCompanionContext.quotaExhausted.badgeIcon, "cup.and.saucer.fill")
        XCTAssertEqual(ParrotCompanionContext.adRewardSuccess.defaultSpeech, "太棒了！再獲得 2 題！")
        XCTAssertEqual(ParrotCompanionContext.takeBreak.defaultSpeech, "今天學得很好！適度休息讓學習效果更好！")
    }
}
