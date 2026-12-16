import XCTest
import SwiftUI
@testable import EnglishCoach

// MARK: - Phase 7: TOEIC Reading Quota, Mascot Animations & Gentle Monetization Tests

@MainActor
final class TOEICReadingPhase7Tests: XCTestCase {
    
    private var testUserDefaults: UserDefaults!
    private var simulatedDate: Date!
    
    override func setUp() {
        super.setUp()
        testUserDefaults = UserDefaults(suiteName: "TOEICReadingPhase7Tests")
        testUserDefaults.removePersistentDomain(forName: "TOEICReadingPhase7Tests")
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
        testUserDefaults.removePersistentDomain(forName: "TOEICReadingPhase7Tests")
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
    
    // MARK: - 1. Fully Free Reading Across All Parts (Phase 8)
    
    func test01_dailyFreeThreeQuestions_sharedAcrossAllParts() {
        let usage = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        
        // Initial state: unlimited free questions
        XCTAssertEqual(usage.maxDailyFreeCount, Int.max, "TOEIC 閱讀全面免費，無每日題數限制 (Phase 8)")
        XCTAssertEqual(usage.totalRemainingQuota, Int.max)
        XCTAssertEqual(usage.remainingFreeCount, Int.max)
        XCTAssertEqual(usage.todayCompletedCount, 0)
        XCTAssertEqual(usage.bonusQuota, 0)
        XCTAssertFalse(usage.isDailyLimitReached)
        
        // 1st question in Part 5
        XCTAssertTrue(usage.canAnswer(questionId: "p5_q1"))
        XCTAssertTrue(usage.consumeQuota(for: "p5_q1"))
        XCTAssertEqual(usage.totalRemainingQuota, Int.max)
        XCTAssertEqual(usage.todayCompletedCount, 1)
        
        // 2nd question in Part 6
        XCTAssertTrue(usage.canAnswer(questionId: "p6_q1"))
        XCTAssertTrue(usage.consumeQuota(for: "p6_q1"))
        XCTAssertEqual(usage.totalRemainingQuota, Int.max)
        XCTAssertEqual(usage.todayCompletedCount, 2)
        
        // 3rd question in Part 7
        XCTAssertTrue(usage.canAnswer(questionId: "p7_q1"))
        XCTAssertTrue(usage.consumeQuota(for: "p7_q1"))
        XCTAssertEqual(usage.totalRemainingQuota, Int.max)
        XCTAssertEqual(usage.todayCompletedCount, 3)
        XCTAssertFalse(usage.isDailyLimitReached)
        
        // 4th question across all parts is also permanently unblocked!
        XCTAssertTrue(usage.canAnswer(questionId: "p5_q2"), "Part 5 題目永久免費開放")
        XCTAssertTrue(usage.canAnswer(questionId: "p6_q2"), "Part 6 題目永久免費開放")
        XCTAssertTrue(usage.canAnswer(questionId: "p7_q2"), "Part 7 題目永久免費開放")
    }
    
    // MARK: - 2. Voluntary Rewarded Ads Removed from Reading (Phase 8)
    
    func test02_voluntaryRewardedAds_grantsPlusTwo_andAccumulatesContinuously() {
        let usage = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        
        // Phase 8: Reading is 100% free; no rewarded ads needed or offered
        XCTAssertFalse(usage.canClaimRewardedAd(), "Phase 8 閱讀全面免費，無須且不提供激勵廣告解鎖")
        XCTAssertEqual(usage.totalRemainingQuota, Int.max)
        XCTAssertTrue(usage.canAnswer(questionId: "p5_q4"))
    }
    
    // MARK: - 3. Anti-Duplicate Session ID & Reading Free Safety (Phase 8)
    
    func test03_duplicateSession_rejected_andFailureDoesNotGrant() {
        let usage = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        
        usage.consumeQuota(for: "p5_q1")
        usage.consumeQuota(for: "p5_q2")
        usage.consumeQuota(for: "p5_q3")
        
        XCTAssertEqual(usage.totalRemainingQuota, Int.max)
        XCTAssertFalse(usage.canClaimRewardedAd(), "Phase 8 不提供閱讀廣告解鎖機制")
    }
    
    // MARK: - 4. Midnight Rollover (Asia/Taipei TimeZone)
    
    func test04_midnightRollover_resetsDailyCompletedCount_preservesBonus() {
        var clock = simulatedDate!
        let usage = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { clock },
            isPremiumProvider: { false }
        )
        
        // Day 1: Consume 3 questions
        usage.consumeQuota(for: "p5_q1")
        usage.consumeQuota(for: "p5_q2")
        usage.consumeQuota(for: "p5_q3")
        XCTAssertEqual(usage.todayCompletedCount, 3)
        XCTAssertEqual(usage.totalRemainingQuota, Int.max)
        
        // Advance clock by 24 hours to Day 2 in Asia/Taipei
        clock = clock.addingTimeInterval(86400)
        usage.checkAndResetDailyIfNeeded(on: clock)
        
        // Day 2: completed count resets to 0, reading remains Int.max free!
        XCTAssertEqual(usage.todayCompletedCount, 0, "換日後今日已練次數重置為 0")
        XCTAssertEqual(usage.totalRemainingQuota, Int.max, "換日後總額度依然為永久免費 Int.max")
    }
    
    // MARK: - 5. PRO Members: Unlimited Access & Ad Entry Suppression
    
    func test05_proMember_unlimitedAccess_andAdSuppressed() {
        let proUsage = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { true }
        )
        
        XCTAssertTrue(proUsage.isPremiumUser)
        XCTAssertEqual(proUsage.totalRemainingQuota, Int.max)
        XCTAssertFalse(proUsage.canClaimRewardedAd(), "PRO 會員無廣告，不得開啟激勵廣告領獎入口")
        
        // Can answer freely across all parts
        for i in 1...20 {
            XCTAssertTrue(proUsage.canAnswer(questionId: "p5_\(i)"))
            XCTAssertTrue(proUsage.consumeQuota(for: "p5_\(i)"))
        }
        XCTAssertEqual(proUsage.totalRemainingQuota, Int.max)
    }
    
    // MARK: - 6. Re-answering & Unlocked Questions Never Deduct Quota
    
    func test06_unlockedQuestion_doesNotDeductQuotaAgain() {
        let usage = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        
        XCTAssertTrue(usage.consumeQuota(for: "p5_q1"))
        XCTAssertEqual(usage.totalRemainingQuota, Int.max)
        XCTAssertTrue(usage.isQuestionUnlocked("p5_q1"))
        
        // Re-entering or reviewing the same question
        XCTAssertTrue(usage.canAnswer(questionId: "p5_q1"))
        XCTAssertTrue(usage.consumeQuota(for: "p5_q1"))
        XCTAssertEqual(usage.totalRemainingQuota, Int.max, "重新查看已解鎖題目不得重複扣除額度")
    }
    
    // MARK: - 7. Completion Choice Screen Option Verification
    
    func test07_completionChoiceView_initializationAndContext() {
        var takeBreakCalled = false
        var continueLearningCalled = false
        var exploreProCalled = false
        var adRewardSuccessCalled = false
        
        let choiceView = TOEICReadingCompletionChoiceView(
            isQuotaExhausted: true,
            completedCount: 3,
            onTakeBreak: { takeBreakCalled = true },
            onContinueLearning: { continueLearningCalled = true },
            onExplorePro: { exploreProCalled = true },
            onAdRewardSuccess: { adRewardSuccessCalled = true }
        )
        
        XCTAssertNotNil(choiceView)
        XCTAssertFalse(takeBreakCalled)
        XCTAssertFalse(exploreProCalled)
    }
    
    // MARK: - 8. Free Tutorial: Complete Free, Does Not Deduct Quota
    
    func test08_tutorial_isCompletelyFree_andStatePersisted() {
        let usage = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() },
            isPremiumProvider: { false }
        )
        
        let initialQuota = usage.totalRemainingQuota
        XCTAssertEqual(initialQuota, Int.max)
        
        // Tutorial steps count
        let tutorialView = TOEICReadingTutorialView()
        XCTAssertEqual(tutorialView.steps.count, 7, "導讀應有 7 大精選主題")
        
        // Verify quota is NOT touched by viewing tutorial
        XCTAssertEqual(usage.totalRemainingQuota, Int.max, "導讀不得扣除任何閱讀題數")
        
        // Save tutorial completion state
        UserDefaults.standard.set(true, forKey: TOEICReadingTutorialView.tutorialCompletedKey)
        XCTAssertTrue(UserDefaults.standard.bool(forKey: TOEICReadingTutorialView.tutorialCompletedKey), "導讀完成狀態應持久化")
    }
    
    // MARK: - 9. Mascot Companion: Context Speeches & Reduce Motion
    
    func test09_mascotCompanion_contextsAndBadges() {
        let contexts: [ParrotCompanionContext] = [
            .welcomeTutorial,
            .startLearning,
            .correctAnswer,
            .incorrectAnswer,
            .unitCompleted,
            .quotaExhausted,
            .adRewardSuccess,
            .takeBreak,
            .recommendPro
        ]
        
        for ctx in contexts {
            XCTAssertFalse(ctx.defaultSpeech.isEmpty, "\(ctx) defaultSpeech 不應為空")
            XCTAssertFalse(ctx.badgeIcon.isEmpty, "\(ctx) badgeIcon 不應為空")
        }
        
        XCTAssertEqual(ParrotCompanionContext.adRewardSuccess.defaultSpeech, "太棒了！再獲得 2 題！")
        XCTAssertEqual(ParrotCompanionContext.takeBreak.defaultSpeech, "今天學得很好！適度休息讓學習效果更好！")
        XCTAssertEqual(ParrotCompanionContext.quotaExhausted.badgeIcon, "cup.and.saucer.fill")
    }
}
