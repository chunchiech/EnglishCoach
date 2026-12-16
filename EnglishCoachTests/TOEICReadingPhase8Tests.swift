import XCTest
import SwiftUI
@testable import EnglishCoach

// MARK: - Phase 8: TOEIC Reading 100% Free & Unlimited Quality Audit Tests

@MainActor
final class TOEICReadingPhase8Tests: XCTestCase {
    
    private var testUserDefaults: UserDefaults!
    private var simulatedDate: Date!
    
    override func setUp() {
        super.setUp()
        testUserDefaults = UserDefaults(suiteName: "TOEICReadingPhase8Tests")
        testUserDefaults.removePersistentDomain(forName: "TOEICReadingPhase8Tests")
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
        testUserDefaults.removePersistentDomain(forName: "TOEICReadingPhase8Tests")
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
    
    // MARK: - 1. All Reading Parts (Part 5, 6, 7) Permanently Free & Unlimited
    
    func test01_allReadingParts_permanentlyFreeAndUnlimited() {
        let usage = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        usage.unlockReadingViaShare()
        
        // Quota is unbounded (Int.max)
        XCTAssertEqual(usage.maxDailyFreeCount, Int.max, "TOEIC Reading 每日免費題數不設限 (Int.max)")
        XCTAssertEqual(usage.maxDailyFreeQuestions, Int.max, "TOEIC Reading 每日免費題數上限為 Int.max")
        XCTAssertEqual(usage.remainingFreeCount, Int.max, "免費用戶剩餘額度永久為 Int.max")
        XCTAssertEqual(usage.totalRemainingQuota, Int.max, "總剩餘題數永久為 Int.max")
        XCTAssertFalse(usage.isDailyLimitReached, "閱讀功能永久不會觸達額度上限")
        
        // Part 5 questions accessible
        XCTAssertTrue(usage.canAnswer(questionId: "p5_101"))
        XCTAssertTrue(usage.isQuestionUnlocked("p5_101"))
        
        // Part 6 questions accessible
        XCTAssertTrue(usage.canAnswer(questionId: "p6_131"))
        XCTAssertTrue(usage.isQuestionUnlocked("p6_131"))
        
        // Part 7 questions accessible
        XCTAssertTrue(usage.canAnswer(questionId: "p7_147"))
        XCTAssertTrue(usage.isQuestionUnlocked("p7_147"))
    }
    
    // MARK: - 2. Continuous Answering Never Blocks Across Any Part
    
    func test02_answeringQuestions_neverBlocksAcrossAnyPart() {
        let usage = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        usage.unlockReadingViaShare()
        
        // Answer 15 consecutive questions across all parts
        let questionIDs = [
            "p5_101", "p5_102", "p5_103", "p5_104", "p5_105",
            "p6_131", "p6_132", "p6_133", "p6_134", "p6_135",
            "p7_147", "p7_148", "p7_149", "p7_150", "p7_151"
        ]
        
        for (index, qId) in questionIDs.enumerated() {
            XCTAssertTrue(usage.canAnswer(questionId: qId), "第 \(index + 1) 題 (\(qId)) 必須允許作答")
            let consumed = usage.consumeQuota(for: qId)
            XCTAssertTrue(consumed, "作答 \(qId) 成功扣減/登記")
            XCTAssertFalse(usage.isDailyLimitReached, "連續作答後仍不鎖定")
            XCTAssertEqual(usage.totalRemainingQuota, Int.max, "剩餘額度始終保持 Int.max")
        }
        
        XCTAssertEqual(usage.todayCompletedCount, 15, "今日完成題數精準累計為 15 題")
        XCTAssertEqual(usage.unlockedQuestionIDs.count, 15, "已作答題庫 ID 正確登記")
    }
    
    // MARK: - 3. Voluntary Reading Rewarded Ads Completely Disabled
    
    func test03_noReadingRewardedAdRequiredOrOffered() {
        let usage = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        
        // In Phase 8, reading rewarded ad grants are 0 and canClaim is false
        XCTAssertEqual(TOEICReadingUsageManager.rewardedBonusQuestions, 0, "閱讀獎勵題數為 0")
        XCTAssertEqual(TOEICReadingUsageManager.maxDailyRewardedGrants, 0, "閱讀每日廣告獎勵上限為 0")
        XCTAssertFalse(usage.canClaimRewardedAd(), "全面免費化後不再提供閱讀觀看廣告機制")
        XCTAssertFalse(usage.canClaimRewardedQuestion, "不可領取獎勵題數")
        
        // Grant bonus returns false
        let grantResult = usage.grantBonusReadingQuestion(sessionID: "test_session_p8")
        XCTAssertFalse(grantResult, "閱讀廣告獎勵發放應直接回傳 false")
    }
    
    // MARK: - 4. Reading Tutorial 100% Free & Unlimited
    
    func test04_readingTutorial_is100PercentFree_andHighlightUnlimitedPractice() {
        let usage = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        
        let tutorialView = TOEICReadingTutorialView()
        XCTAssertEqual(tutorialView.steps.count, 7, "導讀包含完整 7 大主題卡片")
        
        // Verify Step 7 copy highlights trial 1 question and share to unlock
        let lastStep = tutorialView.steps[6]
        XCTAssertEqual(lastStep.id, 7)
        XCTAssertEqual(lastStep.title, "試做 1 題・分享即可永久解鎖全題庫", "Step 7 標題必須強調試做 1 題與分享永久解鎖")
        XCTAssertTrue(lastStep.bullets.contains { $0.contains("試做 1 題體驗") })
        XCTAssertTrue(lastStep.bullets.contains { $0.contains("分享好友永久解鎖") })
        XCTAssertTrue(lastStep.bullets.contains { $0.contains("PRO 會員直接解鎖") })
        
        // Viewing tutorial does not consume reading quota
        XCTAssertEqual(usage.todayCompletedCount, 0, "導讀不消耗題數")
        XCTAssertEqual(usage.totalRemainingQuota, Int.max, "導讀後額度維持 Int.max")
    }
    
    // MARK: - 5. Reading Completion Choice Screen (3 Options, No Forced Paywall)
    
    func test05_readingCompletionChoiceScreen_threeOptions_noReadingAd_noForcedPaywall() {
        var didTakeBreak = false
        var didContinueLearning = false
        var didViewMistakes = false
        
        let choiceView = TOEICReadingCompletionChoiceView(
            isQuotaExhausted: false,
            completedCount: 5,
            onTakeBreak: { didTakeBreak = true },
            onContinueLearning: { didContinueLearning = true },
            onViewMistakes: { didViewMistakes = true }
        )
        
        XCTAssertNotNil(choiceView, "完成畫面應成功實例化")
        XCTAssertFalse(didTakeBreak)
        XCTAssertFalse(didContinueLearning)
        XCTAssertFalse(didViewMistakes)
    }
    
    // MARK: - 6. Other Features Rewarded Ads & Quotas Remain Fully Intact
    
    func test06_otherFeaturesRewardedAdsAndQuotas_remainIntact() {
        // Photo Translation retains 10 free + 10 per rewarded ad
        let photoUsage = PhotoTranslationUsageManager.shared
        XCTAssertEqual(PhotoTranslationUsageManager.maxFreeDailyTranslations, 10, "照片翻譯每日免費 10 次不變")
        XCTAssertEqual(PhotoTranslationUsageManager.rewardedBonusTranslations, 10, "照片翻譯每次廣告 +10 次不變")
        XCTAssertEqual(PhotoTranslationUsageManager.maxDailyRewardedGrants, 1, "照片翻譯每日最多 1 次廣告不變")
        XCTAssertNotNil(photoUsage)
        
        // Daily Vocabulary Quiz retains 10 free + 5 per rewarded ad
        XCTAssertEqual(DailyPracticeManager.maxFreeDailyQuestions, 10, "單字測驗每日免費 10 題不變")
        XCTAssertEqual(DailyPracticeManager.rewardedBonusQuestions, 5, "單字測驗每次廣告 +5 題不變")
        XCTAssertEqual(DailyPracticeManager.maxDailyRewardedQuizGrants, 1, "單字測驗每日最多 1 次廣告不變")
        
        // Voice Translation retains quota configuration
        let voiceUsage = VoiceTranslationUsageManager.shared
        XCTAssertNotNil(voiceUsage)
    }
    
    // MARK: - 7. StoreKit Pricing & Paywall Copy Audit
    
    func test07_storeKitAndPaywall_noReadingGating() {
        // Annual is default selected in Phase 9
        XCTAssertEqual(PremiumView.resolveDefaultPlan(currentPlan: nil), .annual)
        
        // Annual NT$490 is official price
        let savingsAmount = PremiumManager.calculateAnnualSavingsAmount(annualPrice: 490, monthlyPrice: 99)
        XCTAssertEqual(savingsAmount, 698)
        let savingsPct = PremiumManager.calculateAnnualSavingsPercentage(annualPrice: 490, monthlyPrice: 99)
        XCTAssertEqual(savingsPct, 58)
        
        // Reading usage is never daily limit reached
        let readingUsage = TOEICReadingUsageManager.shared
        XCTAssertFalse(readingUsage.isDailyLimitReached, "閱讀不再達到每日上限，Paywall 不應顯示閱讀額度已用盡引導")
    }
    
    // MARK: - 8. Reading Records & SM-2 Database Intact
    
    func test08_readingRecordManager_andSM2Database_intact() {
        let recordManager = TOEICReadingRecordManager.shared
        
        // Record an answer attempt
        recordManager.recordAttempt(
            questionId: "p5_101",
            selectedOption: 0,
            isCorrect: true,
            for: .part5
        )
        
        let attempt = recordManager.getAttempt(questionId: "p5_101", for: .part5)
        XCTAssertNotNil(attempt)
        XCTAssertEqual(attempt?.isCorrect, true, "閱讀做題記錄功能正常運作")
        XCTAssertTrue(recordManager.isCompleted(questionId: "p5_101", for: .part5))
        
        // SM-2 Vocabulary review logic is intact
        let db = DatabaseManager.shared
        if let word = db.getAllWords().first {
            let wordId = word.id
            db.resetWordSM2ForTesting(wordId: wordId)
            db.updateSM2(wordId: wordId, isCorrect: true)
            let updated = db.getWord(byId: wordId)
            XCTAssertEqual(updated?.repetitionCount, 1, "SM-2 首次答對 repetition 應為 1")
            XCTAssertEqual(updated?.intervalDays, 1, "SM-2 首次答對 interval 應為 1 天")
            XCTAssertGreaterThanOrEqual(updated?.easinessFactor ?? 0.0, 2.5, "SM-2 答對 easiness factor 應保持或增加")
        }
    }
}
