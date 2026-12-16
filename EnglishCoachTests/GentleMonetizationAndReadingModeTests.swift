import XCTest
@testable import EnglishCoach

// MARK: - Gentle Monetization & Reading Mode Upgrade Tests

@MainActor
final class GentleMonetizationAndReadingModeTests: XCTestCase {
    
    private var testUserDefaults: UserDefaults!
    
    override func setUp() {
        super.setUp()
        testUserDefaults = UserDefaults(suiteName: "GentleMonetizationAndReadingModeTests")
        testUserDefaults.removePersistentDomain(forName: "GentleMonetizationAndReadingModeTests")
        GentleRecommendationManager.shared.resetForTesting()
        TOEICReadingRecordManager.shared.resetAllForTesting()
        DailyRewardQuotaManager.shared.resetForTesting(date: Date())
        TOEICReadingUsageManager.shared.resetForTesting(
            completedCount: 0,
            bonusQuota: 0,
            unlockedQuestions: [],
            date: Date()
        )
    }
    
    override func tearDown() {
        testUserDefaults.removePersistentDomain(forName: "GentleMonetizationAndReadingModeTests")
        testUserDefaults = nil
        GentleRecommendationManager.shared.resetForTesting()
        TOEICReadingRecordManager.shared.resetAllForTesting()
        DailyRewardQuotaManager.shared.resetForTesting(date: Date())
        TOEICReadingUsageManager.shared.resetForTesting(
            completedCount: 0,
            bonusQuota: 0,
            unlockedQuestions: [],
            date: Date()
        )
        super.tearDown()
    }
    
    // MARK: - 1. Paywall Default Plan & Pricing Audit
    
    func test01_paywall_defaultPlanIsAnnual() {
        let defaultPlan = PremiumView.resolveDefaultPlan(currentPlan: nil)
        XCTAssertEqual(defaultPlan, .annual, "Paywall 預設方案必須為年繳方案 (annual，推薦首選・省 58%)")
    }
    
    func test02_annualSavingsAndEquivalentMonthlyCalculation() {
        // Monthly: NT$99/month * 12 = NT$1188/year
        // Annual: NT$499/year
        // Savings = 1188 - 499 = NT$689
        let savings = PremiumManager.calculateAnnualSavingsAmount(annualPrice: 499, monthlyPrice: 99)
        XCTAssertEqual(savings, 689, "年繳年省金額應為 NT$689")
        
        let savingsPct = PremiumManager.calculateAnnualSavingsPercentage(annualPrice: 499, monthlyPrice: 99)
        XCTAssertEqual(savingsPct, 57, "年繳相較月繳應節省 57% (57.99% 向下取整)")
        
        let equivalentMonthly = PremiumManager.calculateAnnualEquivalentMonthlyFormatted(annualPrice: 499)
        XCTAssertEqual(equivalentMonthly, "約 NT$41.6／月", "年繳平均每月價格應格式化為 約 NT$41.6／月")
    }
    
    // MARK: - 2. Gentle Recommendation Framework Tests
    
    func test03_gentleRecommendation_shownOnlyOncePerUnit() {
        let manager = GentleRecommendationManager(
            userDefaults: testUserDefaults,
            isPremiumProvider: { false }
        )
        
        // All units should initially be eligible for free users
        let units: [GentleRecommendationUnit] = [.toeicPart5, .toeicPart6, .toeicPart7, .wordLearning, .listeningTraining]
        for unit in units {
            XCTAssertTrue(manager.shouldShowRecommendation(for: unit), "初始狀態下 \(unit.rawValue) 應能展示溫和推薦")
        }
        
        // Mark Part 5 shown
        manager.markRecommendationShown(for: .toeicPart5)
        XCTAssertFalse(manager.shouldShowRecommendation(for: .toeicPart5), "展示過一次後，Part 5 不得再次彈出溫和推薦")
        
        // Other units must remain unaffected
        XCTAssertTrue(manager.shouldShowRecommendation(for: .toeicPart6), "Part 6 仍應可展示溫和推薦")
        XCTAssertTrue(manager.shouldShowRecommendation(for: .toeicPart7), "Part 7 仍應可展示溫和推薦")
        XCTAssertTrue(manager.shouldShowRecommendation(for: .wordLearning), "單字學習仍應可展示溫和推薦")
        XCTAssertTrue(manager.shouldShowRecommendation(for: .listeningTraining), "聽力訓練仍應可展示溫和推薦")
    }
    
    func test04_gentleRecommendation_suppressedForPremiumUsers() {
        var isPremiumMock = true
        let manager = GentleRecommendationManager(
            userDefaults: testUserDefaults,
            isPremiumProvider: { isPremiumMock }
        )
        
        let units: [GentleRecommendationUnit] = [.toeicPart5, .toeicPart6, .toeicPart7, .wordLearning, .listeningTraining]
        for unit in units {
            XCTAssertFalse(manager.shouldShowRecommendation(for: unit), "PRO 用戶全面靜默，不得展示任何 PRO 推薦")
        }
        
        // Switch to free
        isPremiumMock = false
        XCTAssertTrue(manager.shouldShowRecommendation(for: .toeicPart5), "轉為非 PRO 後應可正常展示推薦")
    }
    
    func test05_gentleRecommendation_dismissPermanentlyMarksShown() {
        let manager = GentleRecommendationManager(
            userDefaults: testUserDefaults,
            isPremiumProvider: { false }
        )
        XCTAssertTrue(manager.shouldShowRecommendation(for: .wordLearning))
        
        manager.dismissRecommendation(for: .wordLearning)
        XCTAssertFalse(manager.shouldShowRecommendation(for: .wordLearning), "點擊稍後再說或關閉後，該單元不應再彈出推薦")
    }
    
    // MARK: - 3. TOEIC Reading Modes Preferences & Default Tests
    
    func test06_readingMode_defaultIsLearnMode() {
        let defaultPart5 = TOEICReadingModePreferences.getSavedMode(for: .part5)
        let defaultPart6 = TOEICReadingModePreferences.getSavedMode(for: .part6)
        let defaultPart7 = TOEICReadingModePreferences.getSavedMode(for: .part7)
        
        XCTAssertEqual(defaultPart5, .learn, "Part 5 預設模式必須為學習模式 (learn)")
        XCTAssertEqual(defaultPart6, .learn, "Part 6 預設模式必須為學習模式 (learn)")
        XCTAssertEqual(defaultPart7, .learn, "Part 7 預設模式必須為學習模式 (learn)")
    }
    
    func test07_readingMode_independentPreferencesPerPart() {
        TOEICReadingModePreferences.saveMode(.test, for: .part5)
        TOEICReadingModePreferences.saveMode(.learn, for: .part6)
        TOEICReadingModePreferences.saveMode(.test, for: .part7)
        
        XCTAssertEqual(TOEICReadingModePreferences.getSavedMode(for: .part5), .test)
        XCTAssertEqual(TOEICReadingModePreferences.getSavedMode(for: .part6), .learn)
        XCTAssertEqual(TOEICReadingModePreferences.getSavedMode(for: .part7), .test)
        
        // Reset back to learn
        TOEICReadingModePreferences.saveMode(.learn, for: .part5)
        TOEICReadingModePreferences.saveMode(.learn, for: .part7)
        XCTAssertEqual(TOEICReadingModePreferences.getSavedMode(for: .part5), .learn)
    }
    
    // MARK: - 4. TOEIC Part 5 / 6 / 7 Data & Scoring Integrity
    
    func test08_part5_questionsAndLearnScoring() {
        let bank = TOEICReadingBank.shared
        let part5Questions = bank.getQuestions(for: .part5)
        XCTAssertEqual(part5Questions.count, 100, "Part 5 應有 100 道題目")
        
        // Simulate answering question 1 in learn mode
        let q1 = part5Questions[0]
        TOEICReadingRecordManager.shared.recordAttempt(
            questionId: q1.id,
            selectedOption: q1.correctAnswer,
            isCorrect: true,
            for: .part5
        )
        
        let attempt = TOEICReadingRecordManager.shared.getAttempt(questionId: q1.id, in: .part5)
        XCTAssertNotNil(attempt)
        XCTAssertTrue(attempt!.isCorrect)
        XCTAssertEqual(attempt!.selectedOption, q1.correctAnswer)
        XCTAssertEqual(TOEICReadingRecordManager.shared.correctCount(for: .part5), 1)
    }
    
    func test09_part6_unitsAndTestModeScoring() {
        let bank = TOEICReadingBank.shared
        let part6Units = bank.getUnits(for: .part6)
        XCTAssertEqual(part6Units.count, 20, "Part 6 應有 20 個篇章")
        
        let unit1 = part6Units[0]
        XCTAssertEqual(unit1.questions.count, 4, "每個篇章應有 4 道題目")
        
        // Simulate in-memory test answers for unit 1: 3 correct, 1 wrong
        var testAnswers: [String: Int] = [:]
        for (idx, q) in unit1.questions.enumerated() {
            if idx == 0 {
                testAnswers[q.id] = (q.correctAnswer + 1) % 4 // wrong
            } else {
                testAnswers[q.id] = q.correctAnswer // correct
            }
        }
        
        // Submit test answers
        for q in unit1.questions {
            if let userChoice = testAnswers[q.id] {
                let isCorrect = userChoice == q.correctAnswer
                TOEICReadingRecordManager.shared.recordAttempt(
                    questionId: q.id,
                    selectedOption: userChoice,
                    isCorrect: isCorrect,
                    for: .part6
                )
            }
        }
        
        XCTAssertEqual(TOEICReadingRecordManager.shared.completedCount(for: .part6), 4)
        XCTAssertEqual(TOEICReadingRecordManager.shared.correctCount(for: .part6), 3)
        XCTAssertEqual(TOEICReadingRecordManager.shared.accuracy(for: .part6), 75.0)
    }
    
    func test10_part7_singleDoubleTriplePassagesAndTestSubmission() {
        let bank = TOEICReadingBank.shared
        let part7Units = bank.getUnits(for: .part7)
        let totalPart7Questions = part7Units.reduce(0) { $0 + $1.questions.count }
        XCTAssertEqual(totalPart7Questions, 106, "Part 7 應有 106 道題目")
        
        // Check single, double, triple units
        let singleSets = part7Units.filter { $0.resolvedSetType == .single }
        let doubleSets = part7Units.filter { $0.resolvedSetType == .double }
        let tripleSets = part7Units.filter { $0.resolvedSetType == .triple }
        
        XCTAssertFalse(singleSets.isEmpty, "單篇題組不應為空")
        XCTAssertFalse(doubleSets.isEmpty, "雙篇題組不應為空")
        XCTAssertFalse(tripleSets.isEmpty, "三篇題組不應為空")
        
        // Simulate test mode submission for first set
        let firstUnit = part7Units[0]
        for q in firstUnit.questions {
            TOEICReadingRecordManager.shared.recordAttempt(
                questionId: q.id,
                selectedOption: q.correctAnswer,
                isCorrect: true,
                for: .part7
            )
        }
        
        XCTAssertEqual(TOEICReadingRecordManager.shared.correctCount(for: .part7), firstUnit.questions.count)
        XCTAssertEqual(TOEICReadingRecordManager.shared.accuracy(for: .part7), 100.0)
    }
    
    // MARK: - 5. Quota & Free Tier Compatibility
    
    func test11_readingQuota_threeFreePerDayAndAdIncrement() {
        let fixedDate = Date()
        DailyRewardQuotaManager.shared.resetForTesting(date: fixedDate)
        let usage = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { fixedDate },
            isPremiumProvider: { false }
        )
        
        // Phase 8: Permanently 100% free with unlimited quota
        XCTAssertTrue(usage.canAnswer(questionId: "test_q1"), "所有用戶永久享有完全免費無限制閱讀")
        XCTAssertEqual(usage.totalRemainingQuota, Int.max)
        
        // Consuming questions never blocks subsequent questions
        XCTAssertTrue(usage.consumeQuota(for: "test_q1"))
        XCTAssertEqual(usage.totalRemainingQuota, Int.max)
        XCTAssertTrue(usage.consumeQuota(for: "test_q2"))
        XCTAssertEqual(usage.totalRemainingQuota, Int.max)
        XCTAssertTrue(usage.consumeQuota(for: "test_q3"))
        XCTAssertEqual(usage.totalRemainingQuota, Int.max)
        XCTAssertTrue(usage.canAnswer(questionId: "test_q4"), "無每日題數限制，新題目隨時可作答")
        
        // No rewarded ads required or offered for reading
        XCTAssertFalse(usage.canClaimRewardedAd(), "Phase 8 不需觀看廣告即可暢讀")
        
        // PRO user also has unlimited
        let proUsage = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { fixedDate },
            isPremiumProvider: { true }
        )
        XCTAssertTrue(proUsage.canAnswer(questionId: "test_q999"), "PRO 用戶無限制作答全題庫")
    }
}
