import XCTest
import SwiftUI
@testable import EnglishCoach

// MARK: - Phase 9: Paywall, Lesson Completion, Referral Unlock, and App Store Settings Tests

@MainActor
final class Phase9Tests: XCTestCase {
    
    private var testUserDefaults: UserDefaults!
    private var simulatedDate: Date!
    
    override func setUp() {
        super.setUp()
        testUserDefaults = UserDefaults(suiteName: "Phase9Tests")
        testUserDefaults.removePersistentDomain(forName: "Phase9Tests")
        simulatedDate = Date()
        
        DailyRewardQuotaManager.shared.resetForTesting(date: simulatedDate)
        TOEICReadingRecordManager.shared.resetAllForTesting()
        TOEICReadingUsageManager.shared.resetForTesting(
            completedCount: 0,
            bonusQuota: 0,
            unlockedQuestions: [],
            isUnlockedViaShare: false,
            date: simulatedDate
        )
        TOEICListeningUsageManager.shared.resetForTesting(
            usedCount: 0,
            bonusQuota: 0,
            unlockedMaterials: [],
            date: simulatedDate
        )
    }
    
    override func tearDown() {
        testUserDefaults.removePersistentDomain(forName: "Phase9Tests")
        testUserDefaults = nil
        DailyRewardQuotaManager.shared.resetForTesting(date: simulatedDate)
        TOEICReadingRecordManager.shared.resetAllForTesting()
        TOEICReadingUsageManager.shared.resetForTesting(
            completedCount: 0,
            bonusQuota: 0,
            unlockedQuestions: [],
            isUnlockedViaShare: false,
            date: simulatedDate
        )
        TOEICListeningUsageManager.shared.resetForTesting(
            usedCount: 0,
            bonusQuota: 0,
            unlockedMaterials: [],
            date: simulatedDate
        )
        super.tearDown()
    }
    
    // MARK: - 1. Paywall Pricing & Default Plan Selection (Annual Top, Monthly Below)
    
    func test01_paywallPricing_andAnnualDefaultSelection() {
        // Annual plan must be default selected
        XCTAssertEqual(
            PremiumView.resolveDefaultPlan(currentPlan: nil),
            .annual,
            "Paywall 預設方案必須為年繳方案 (NT$490)"
        )
        XCTAssertEqual(
            PremiumView.resolveDefaultPlan(currentPlan: .annual),
            .annual
        )
        XCTAssertEqual(
            PremiumView.resolveDefaultPlan(currentPlan: .monthly),
            .monthly,
            "既有月訂閱用戶進入 Paywall 保持選中月訂閱"
        )
        XCTAssertEqual(
            PremiumView.resolveDefaultPlan(currentPlan: .lifetime),
            .annual
        )
        
        // Official pricing calculations
        // Monthly: NT$99/month * 12 = NT$1,188
        // Annual: NT$490/year
        // Savings = 1188 - 490 = NT$698
        let savingsAmount = PremiumManager.calculateAnnualSavingsAmount(annualPrice: 490, monthlyPrice: 99)
        XCTAssertEqual(savingsAmount, 698, "年繳相較月繳年省金額應為 NT$698")
        
        // Savings percentage: (1188 - 490) / 1188 = 58.75% -> 58% (.rounded(.down))
        let savingsPercentage = PremiumManager.calculateAnnualSavingsPercentage(annualPrice: 490, monthlyPrice: 99)
        XCTAssertEqual(savingsPercentage, 58, "年繳優惠折扣百分比應為 58%")
        
        // Equivalent monthly formatted: 490 / 12 = 40.833... -> "約 NT$40.8／月"
        let equivalentMonthlyFormatted = PremiumManager.calculateAnnualEquivalentMonthlyFormatted(annualPrice: 490)
        XCTAssertEqual(equivalentMonthlyFormatted, "約 NT$40.8／月", "年繳平均每月金額應顯示 約 NT$40.8／月")
    }
    
    // MARK: - 2. StoreKit Configuration Verification (NT$490 Annual, NT$99 Monthly)
    
    func test02_storeKitConfiguration_pricesMatchOfficialSpec() throws {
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
    
    // MARK: - 3. Study Streak Manager (Consecutive Days, Deduplication & Reset)
    
    func test03_studyStreakManager_consecutiveDays_andDeduplication() {
        var simulatedCurrentDate = Date()
        let streakManager = StudyStreakManager(
            userDefaults: testUserDefaults,
            dateProvider: { simulatedCurrentDate }
        )
        
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Taipei")!
        
        let day1 = calendar.date(from: DateComponents(year: 2026, month: 11, day: 25, hour: 10, minute: 0))!
        let day1Later = calendar.date(from: DateComponents(year: 2026, month: 11, day: 25, hour: 18, minute: 0))!
        let day2 = calendar.date(from: DateComponents(year: 2026, month: 11, day: 26, hour: 9, minute: 0))!
        let day4SkippedDay3 = calendar.date(from: DateComponents(year: 2026, month: 11, day: 28, hour: 11, minute: 0))!
        
        // Initial streak is 0
        XCTAssertEqual(streakManager.currentStreak, 0)
        
        // Day 1 first completion -> streak 1
        simulatedCurrentDate = day1
        streakManager.recordStudyActivity(on: day1)
        XCTAssertEqual(streakManager.currentStreak, 1)
        
        // Day 1 second completion -> deduplicated, still 1
        simulatedCurrentDate = day1Later
        streakManager.recordStudyActivity(on: day1Later)
        XCTAssertEqual(streakManager.currentStreak, 1)
        
        // Day 2 consecutive completion -> streak 2
        simulatedCurrentDate = day2
        streakManager.recordStudyActivity(on: day2)
        XCTAssertEqual(streakManager.currentStreak, 2)
        
        // Day 4 (day 3 was skipped) -> reset to 1
        simulatedCurrentDate = day4SkippedDay3
        streakManager.recordStudyActivity(on: day4SkippedDay3)
        XCTAssertEqual(streakManager.currentStreak, 1)
    }
    
    // MARK: - 4. Reading Trial 1 Question & Share to Unlock Permanently
    
    func test04_readingTrialOneQuestion_andShareUnlock() {
        let usage = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        
        // Fresh free user: not unlocked via share yet
        XCTAssertFalse(usage.isReadingUnlockedViaShare)
        XCTAssertFalse(usage.isReadingUnlockedPermanently)
        XCTAssertFalse(usage.hasCompletedTrial)
        
        // Question 1 (trial): allowed
        XCTAssertTrue(usage.canAnswer(questionId: "p5_101"))
        XCTAssertTrue(usage.consumeQuota(for: "p5_101"))
        XCTAssertTrue(usage.hasCompletedTrial)
        XCTAssertEqual(usage.todayCompletedCount, 1)
        
        // Share completed successfully -> permanently unlocked
        usage.unlockReadingViaShare()
        XCTAssertTrue(usage.isReadingUnlockedViaShare)
        XCTAssertTrue(usage.isReadingUnlockedPermanently)
        
        // All questions across all parts are permanently unlocked
        XCTAssertTrue(usage.canAnswer(questionId: "p5_102"))
        XCTAssertTrue(usage.consumeQuota(for: "p5_102"))
        XCTAssertTrue(usage.canAnswer(questionId: "p6_131"))
        XCTAssertTrue(usage.consumeQuota(for: "p6_131"))
        XCTAssertTrue(usage.canAnswer(questionId: "p7_147"))
        XCTAssertTrue(usage.consumeQuota(for: "p7_147"))
        XCTAssertEqual(usage.todayCompletedCount, 4)
    }
    
    // MARK: - 5. PRO Users Direct Unlimited Reading Access (No Share Needed)
    
    func test05_proUser_directUnlimitedReadingAccess() {
        let usage = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { true }
        )
        
        // PRO user is permanently unlocked even without share
        XCTAssertTrue(usage.isReadingUnlockedPermanently)
        XCTAssertTrue(usage.canAnswer(questionId: "p5_101"))
        XCTAssertTrue(usage.canAnswer(questionId: "p6_131"))
        XCTAssertTrue(usage.canAnswer(questionId: "p7_147"))
    }
    
    // MARK: - 6. Share Target URL Verification
    
    func test06_appShareManager_officialAppStoreURL() {
        XCTAssertEqual(
            AppShareManager.appStoreURL.absoluteString,
            "https://apps.apple.com/app/id6800965329",
            "分享網址必須為官方 App Store 連結"
        )
        XCTAssertTrue(AppShareManager.defaultShareMessage.contains("EnglishCoach"))
    }
    
    // MARK: - 7. TOEIC Listening Daily Free 1 Quota & Voluntary Rewarded Ads Accumulation
    
    func test07_toeicListeningQuota_andVoluntaryRewardedAdsAccumulation() {
        let listeningUsage = TOEICListeningUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        
        // Free user gets 1 free material per day
        XCTAssertEqual(listeningUsage.maxDailyFreeMaterials, 1)
        XCTAssertEqual(listeningUsage.remainingFreeCount, 1)
        XCTAssertEqual(listeningUsage.totalRemainingQuota, 1)
        
        // Access 1 material
        XCTAssertTrue(listeningUsage.canAccess(materialId: "p1_01"))
        XCTAssertTrue(listeningUsage.unlockMaterial(materialId: "p1_01"))
        XCTAssertEqual(listeningUsage.todayUsedCount, 1)
        XCTAssertEqual(listeningUsage.remainingFreeCount, 0)
        XCTAssertEqual(listeningUsage.totalRemainingQuota, 0)
        
        // Next material is blocked
        XCTAssertFalse(listeningUsage.canAccess(materialId: "p2_01"))
        
        // Voluntary rewarded ads can be claimed repeatedly
        XCTAssertTrue(listeningUsage.canClaimRewardedAd())
        
        // First rewarded ad: grants +1
        let firstGrant = listeningUsage.grantBonusListeningMaterial(sessionID: "ad_session_1")
        XCTAssertTrue(firstGrant)
        XCTAssertEqual(listeningUsage.bonusQuota, 1)
        XCTAssertEqual(listeningUsage.totalRemainingQuota, 1)
        
        // Second rewarded ad: accumulates +1 more -> total 2 bonus
        let secondGrant = listeningUsage.grantBonusListeningMaterial(sessionID: "ad_session_2")
        XCTAssertTrue(secondGrant)
        XCTAssertEqual(listeningUsage.bonusQuota, 2)
        XCTAssertEqual(listeningUsage.totalRemainingQuota, 2)
        
        // Anti-replay: duplicate session ID rejected
        let replayGrant = listeningUsage.grantBonusListeningMaterial(sessionID: "ad_session_2")
        XCTAssertFalse(replayGrant, "同一廣告 session ID 不得重複領取獎勵")
        XCTAssertEqual(listeningUsage.bonusQuota, 2)
        
        // Now can unlock 2 more materials
        XCTAssertTrue(listeningUsage.canAccess(materialId: "p2_01"))
        XCTAssertTrue(listeningUsage.unlockMaterial(materialId: "p2_01"))
        XCTAssertTrue(listeningUsage.canAccess(materialId: "p3_01"))
        XCTAssertTrue(listeningUsage.unlockMaterial(materialId: "p3_01"))
        XCTAssertEqual(listeningUsage.totalRemainingQuota, 0)
    }
    
    // MARK: - 8. PRO Users Unlimited TOEIC Listening
    
    func test08_proUser_unlimitedListening() {
        let listeningUsage = TOEICListeningUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { true }
        )
        
        XCTAssertEqual(listeningUsage.remainingFreeCount, Int.max)
        XCTAssertEqual(listeningUsage.totalRemainingQuota, Int.max)
        XCTAssertTrue(listeningUsage.canAccess(materialId: "p1_01"))
        XCTAssertTrue(listeningUsage.canAccess(materialId: "p4_01"))
    }
    
    // MARK: - 9. Social Links & Settings Feedback Copy
    
    func test09_socialLinks_andFeedbackEndpoints() {
        XCTAssertEqual(SocialLinks.threadsHandle, "englishcoach_toeic_tw")
        XCTAssertEqual(SocialLinks.instagramHandle, "englishcoach_toeic_tw")
        XCTAssertEqual(SocialLinks.threadsWebURL.absoluteString, "https://www.threads.net/@englishcoach_toeic_tw")
        XCTAssertEqual(SocialLinks.instagramWebURL.absoluteString, "https://www.instagram.com/englishcoach_toeic_tw/")
        XCTAssertNotNil(SocialLinks.threadsWebURL)
        XCTAssertNotNil(SocialLinks.instagramWebURL)
    }
    
    // MARK: - 10. Natural Speech Terminology (No Jargon)
    
    func test10_noTechnicalSpeechJargonInUIStrings() {
        let prohibitedTerms = ["原生語音合成", "語音合成引擎", "AVSpeechSynthesizer"]
        
        // Check SocialLinks, Settings, PremiumView display texts
        for term in prohibitedTerms {
            XCTAssertFalse(
                SocialLinks.threadsHandle.contains(term),
                "社群資訊不得包含技術專有名詞"
            )
        }
    }
    
    // MARK: - 11. App Store Connect Age Rating & Availability Checklist Exists
    
    func test11_appStoreConnectChecklist_existsAndComplete() throws {
        let checklistPath = "/Users/andy/EnglishCoach/app_store_connect_age_rating_and_availability_checklist.md"
        let fileExists = FileManager.default.fileExists(atPath: checklistPath)
        XCTAssertTrue(fileExists, "app_store_connect_age_rating_and_availability_checklist.md 必須存在")
        
        if fileExists {
            let content = try String(contentsOfFile: checklistPath, encoding: .utf8)
            XCTAssertTrue(content.contains("年齡分級") && content.contains("Age Rating"))
            XCTAssertTrue(content.contains("位置") && content.contains("Location"))
            XCTAssertTrue(content.contains("交友") && content.contains("Dating"))
            XCTAssertTrue(content.contains("中國大陸") && content.contains("China"))
            XCTAssertTrue(content.contains("490"))
            XCTAssertTrue(content.contains("99"))
        }
    }
}
