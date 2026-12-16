import XCTest
@testable import EnglishCoach

@MainActor
final class AppReviewManagerTests: XCTestCase {
    private var testDefaults: UserDefaults!
    private var sut: AppReviewManager!
    
    override func setUp() {
        super.setUp()
        testDefaults = UserDefaults(suiteName: "AppReviewManagerTests_\(UUID().uuidString)")!
        sut = AppReviewManager(userDefaults: testDefaults, bundle: .main)
    }
    
    override func tearDown() {
        testDefaults.removePersistentDomain(forName: testDefaults.description)
        testDefaults = nil
        sut = nil
        super.tearDown()
    }
    
    // MARK: - 1. Global Removal of Active App Review Prompts
    
    func test01_activeReviewPrompts_areGloballyDisabled() {
        XCTAssertFalse(
            AppReviewManager.isActiveReviewPromptEnabled,
            "Active app review prompts must be completely disabled across iOS."
        )
    }
    
    func test02_reviewNotRequested_onAppLaunchOrZeroCompleted() {
        XCTAssertFalse(
            sut.canRequestReview(todayCompletedCount: 0),
            "Should never request review on app launch or zero progress."
        )
    }
    
    func test03_reviewNotRequested_whenCompletedCountBelowTen() {
        for count in 1...9 {
            XCTAssertFalse(
                sut.canRequestReview(todayCompletedCount: count),
                "Should never request review when completed count (\(count)) is below 10."
            )
        }
    }
    
    func test04_reviewNotRequested_whenCompletedCountReachesTen() {
        XCTAssertFalse(
            sut.canRequestReview(todayCompletedCount: 10),
            "Active review prompts are removed: reaching 10 questions must NOT trigger review."
        )
    }
    
    func test05_reviewNotRequested_whenCompletedCountExceedsTen() {
        XCTAssertFalse(
            sut.canRequestReview(todayCompletedCount: 15),
            "Active review prompts are removed: exceeding 10 questions must NOT trigger review."
        )
    }
    
    // MARK: - 2. Milestones & Scheduling Permanently Disabled
    
    func test06_milestoneDailyGoalCompleted_neverQualifies() {
        XCTAssertFalse(sut.canRequestMilestoneReview(milestone: .dailyGoalCompleted))
    }
    
    func test07_milestoneToeicReadingUnlocked_neverQualifies() {
        XCTAssertFalse(sut.canRequestMilestoneReview(milestone: .toeicReadingUnlocked))
    }
    
    func test08_milestoneToeicPracticeCompleted_neverQualifies() {
        XCTAssertFalse(sut.canRequestMilestoneReview(milestone: .toeicPracticeCompleted))
    }
    
    func test09_milestoneUserInitiated_neverQualifies() {
        XCTAssertFalse(sut.canRequestMilestoneReview(milestone: .userInitiated))
    }
    
    func test10_cooldownElapsedAndNewVersion_stillNeverTriggers() {
        let thirtyFiveDaysAgo = Calendar.current.date(byAdding: .day, value: -35, to: Date())!
        testDefaults.set(thirtyFiveDaysAgo, forKey: "app_review_last_request_date")
        testDefaults.set("0.9.0", forKey: "app_review_last_request_version")
        
        XCTAssertFalse(
            sut.canRequestReview(todayCompletedCount: 10, currentDate: Date()),
            "Even after 35 days and a new version, active review prompts remain permanently disabled."
        )
    }
    
    // MARK: - 3. State Management & Reset
    
    func test11_resetForTesting_clearsLegacyReviewStateAndPaywallFlag() {
        testDefaults.set(Date(), forKey: "app_review_last_request_date")
        testDefaults.set("1.0.0", forKey: "app_review_last_request_version")
        sut.isPaywallActive = true
        
        sut.resetForTesting()
        XCTAssertNil(sut.lastRequestDate)
        XCTAssertNil(sut.lastRequestVersion)
        XCTAssertFalse(sut.isPaywallActive)
    }
    
    // MARK: - 4. All Request Methods Are Strict No-Ops
    
    func test12_requestReviewIfAppropriate_neverExecutesWhenCompletedTen() {
        var actionExecuted = false
        sut.requestReviewIfAppropriate(customAction: { actionExecuted = true }, todayCompletedCount: 10)
        
        XCTAssertFalse(actionExecuted, "Review action must never execute.")
        XCTAssertNil(sut.lastRequestDate, "Must not persist last request date.")
        XCTAssertNil(sut.lastRequestVersion, "Must not persist last request version.")
    }
    
    func test13_requestReviewIfAppropriate_neverExecutesWhenBelowTen() {
        var actionExecuted = false
        sut.requestReviewIfAppropriate(customAction: { actionExecuted = true }, todayCompletedCount: 8)
        
        XCTAssertFalse(actionExecuted)
        XCTAssertNil(sut.lastRequestDate)
    }
    
    func test14_requestReviewIfAppropriate_repeatedCallsNeverExecute() {
        var callCount = 0
        for _ in 1...5 {
            sut.requestReviewIfAppropriate(customAction: { callCount += 1 }, todayCompletedCount: 10)
        }
        XCTAssertEqual(callCount, 0, "Repeated calls must never trigger any review prompt.")
        XCTAssertNil(sut.lastRequestDate)
    }
    
    func test15_requestOfficialStoreReview_neverExecutesForAnyMilestone() {
        for milestone in AppReviewManager.ReviewMilestone.allCases {
            var invoked = false
            sut.requestOfficialStoreReview(milestone: milestone) {
                invoked = true
            }
            XCTAssertFalse(invoked, "Milestone \(milestone.rawValue) must never invoke store review.")
        }
        XCTAssertNil(sut.lastRequestDate)
    }
    
    func test16_requestReviewConvenience_isStrictNoOp() {
        sut.requestReview(todayCompletedCount: 10, isPaywallActive: false)
        XCTAssertNil(sut.lastRequestDate)
        XCTAssertNil(sut.lastRequestVersion)
    }
    
    // MARK: - 5. Paywall Compatibility (Zero Regression on StoreKit Subscriptions)
    
    func test17_canRequestReview_whenPaywallIsActive_returnsFalse() {
        XCTAssertFalse(sut.canRequestReview(todayCompletedCount: 10, isPaywallActive: true))
        sut.isPaywallActive = true
        XCTAssertFalse(sut.canRequestReview(todayCompletedCount: 10))
        sut.isPaywallActive = false
        XCTAssertFalse(sut.canRequestReview(todayCompletedCount: 10))
    }
    
    func test18_requestReviewIfAppropriate_whenPaywallIsActive_doesNotTrigger() {
        sut.isPaywallActive = true
        var actionTriggered = false
        sut.requestReviewIfAppropriate(customAction: { actionTriggered = true }, todayCompletedCount: 10)
        XCTAssertFalse(actionTriggered)
        XCTAssertNil(sut.lastRequestDate)
    }
    
    func test19_requestReviewIfAppropriate_afterPaywallDismissed_remainsDisabled() {
        sut.isPaywallActive = true
        var actionTriggered = false
        sut.requestReviewIfAppropriate(customAction: { actionTriggered = true }, todayCompletedCount: 10)
        XCTAssertFalse(actionTriggered)
        
        sut.isPaywallActive = false
        sut.requestReviewIfAppropriate(customAction: { actionTriggered = true }, todayCompletedCount: 10)
        XCTAssertFalse(actionTriggered)
        XCTAssertNil(sut.lastRequestDate)
    }
    
    // MARK: - 6. Non-Blocking & Learning Flow Independence
    
    func test20_reviewNoOp_doesNotBlockMainThread() {
        let start = CACurrentMediaTime()
        sut.requestReviewIfAppropriate(todayCompletedCount: 10)
        let elapsed = CACurrentMediaTime() - start
        XCTAssertLessThan(elapsed, 0.1, "Disabled review API must return immediately without blocking main thread.")
    }
    
    func test21_lessonCompletion_andDailyQuotas_unaffectedByReviewRemoval() {
        let practiceManager = DailyPracticeManager.shared
        practiceManager.resetForTesting()
        for i in 1...10 {
            _ = practiceManager.recordCompletedQuestion(id: "completion_q_\(i)")
        }
        XCTAssertEqual(practiceManager.todayCompletedCount, 10)
        XCTAssertTrue(practiceManager.isDailyLimitReached)
        
        sut.requestReviewIfAppropriate(todayCompletedCount: practiceManager.todayCompletedCount)
        XCTAssertEqual(practiceManager.todayCompletedCount, 10)
        XCTAssertEqual(practiceManager.effectiveDailyQuizLimit, 10)
        XCTAssertNil(sut.lastRequestDate)
    }
    
    func test22_voiceTranslationQuota_andWordCounts_unaffectedByReviewRemoval() {
        let practiceManager = DailyPracticeManager.shared
        practiceManager.resetForTesting()
        let voiceUsage = VoiceTranslationUsageManager.shared
        voiceUsage.resetForTesting(count: 0, rewardedGrants: 0, date: Date())
        
        sut.requestReviewIfAppropriate(todayCompletedCount: 10)
        XCTAssertNil(sut.lastRequestDate)
        XCTAssertEqual(practiceManager.todayCompletedWordsCount, 0)
        XCTAssertEqual(practiceManager.todayCompletedCount, 0)
    }
    
    func test23_inAppFeedbackSheet_andNeutralReviewEntry_remainAvailableAndClean() {
        let feedbackSheet = InAppFeedbackSheet()
        XCTAssertNotNil(feedbackSheet)
        XCTAssertEqual(InAppFeedbackSheet.FeedbackCategory.allCases.count, 4)
        XCTAssertTrue(TOEICReadingShareUnlockView.hasInAppFeedbackSheet)
        XCTAssertTrue(TOEICReadingShareUnlockView.hasReviewInvitationCard)
        XCTAssertTrue(TOEICReadingShareUnlockView.hasStoreReviewButton)
        XCTAssertEqual(
            TOEICReadingShareUnlockView.appStoreWriteReviewURL.absoluteString,
            "https://apps.apple.com/app/id6800965329?action=write-review"
        )
        XCTAssertEqual(
            SettingsView.appStoreWriteReviewURL.absoluteString,
            "https://apps.apple.com/app/id6800965329?action=write-review"
        )
    }
}
