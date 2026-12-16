import XCTest
@testable import EnglishCoach

@MainActor
final class DailyPracticeAdButtonVisibilityTests: XCTestCase {
    private var sut: DailyPracticeManager!
    private var testUserDefaults: UserDefaults!
    private let testSuiteName = "DailyPracticeAdButtonVisibilityTests"
    
    override func setUp() {
        super.setUp()
        testUserDefaults = UserDefaults(suiteName: testSuiteName)
        testUserDefaults.removePersistentDomain(forName: testSuiteName)
        
        sut = DailyPracticeManager.shared
        sut.resetForTesting()
        AdManager.shared.resetClaimedRewardsForTesting()
        DailyRewardQuotaManager.shared.resetForTesting(date: Date())
    }
    
    override func tearDown() {
        sut.resetForTesting()
        AdManager.shared.resetClaimedRewardsForTesting()
        DailyRewardQuotaManager.shared.resetForTesting(date: Date())
        testUserDefaults.removePersistentDomain(forName: testSuiteName)
        super.tearDown()
    }
    
    // MARK: - 1. Fresh Free User (Day Start)
    func test01_freshFreeUser_showsAdButton() {
        // Given: Free user at start of day (0 words, 0 quiz completed)
        sut.setPracticeCountsForTesting(words: 0, quiz: 0)
        
        // Then:
        XCTAssertFalse(sut.isPremiumUser)
        XCTAssertEqual(sut.effectiveDailyWordLimit, 10)
        XCTAssertEqual(sut.effectiveDailyQuizLimit, 10)
        XCTAssertFalse(sut.isTodayPracticeFullyCompleted)
        XCTAssertTrue(sut.canClaimDailyComboReward)
        XCTAssertTrue(sut.shouldShowDailyPracticeRewardedAdButton, "尚有可使用的今日額度時，依照現有規則顯示廣告入口")
    }
    
    // MARK: - 2. Free User Mid-Practice (Partial Quota Consumed)
    func test02_freeUserInProgress_showsAdButton() {
        // Given: User has learned 5 words and completed 3 quiz questions
        sut.setPracticeCountsForTesting(words: 5, quiz: 3)
        
        // Then:
        XCTAssertFalse(sut.isTodayPracticeFullyCompleted)
        XCTAssertTrue(sut.canClaimDailyComboReward)
        XCTAssertTrue(sut.shouldShowDailyPracticeRewardedAdButton, "學習進行中且未領取獎勵時，繼續顯示廣告入口")
    }
    
    // MARK: - 3. Words 100% Completed, Quiz 0% (Must NOT Rely Solely on Word Progress)
    func test03_freeUserWords100Percent_quiz0Percent_notFullyCompleted_showsAdButton() {
        // Given: 10 words completed, but 0 quiz completed
        sut.setPracticeCountsForTesting(words: 10, quiz: 0)
        
        // Then:
        XCTAssertFalse(sut.isTodayPracticeFullyCompleted, "單字完成但測驗未完成，不可判定為全數完成")
        XCTAssertTrue(sut.canClaimDailyComboReward)
        XCTAssertTrue(sut.shouldShowDailyPracticeRewardedAdButton, "不得只依單項進度 100% 判斷，測驗未完成且有獎勵額度時應顯示入口")
    }
    
    // MARK: - 4. Words 0% Completed, Quiz 100% (Must NOT Rely Solely on Quiz Progress)
    func test04_freeUserWords0Percent_quiz100Percent_notFullyCompleted_showsAdButton() {
        // Given: 0 words completed, 10 quiz completed
        sut.setPracticeCountsForTesting(words: 0, quiz: 10)
        
        // Then:
        XCTAssertFalse(sut.isTodayPracticeFullyCompleted, "測驗完成但單字未學完，不可判定為全數完成")
        XCTAssertTrue(sut.canClaimDailyComboReward)
        XCTAssertTrue(sut.shouldShowDailyPracticeRewardedAdButton, "不得只依測驗進度 100% 判斷，單字未完成且有獎勵額度時應顯示入口")
    }
    
    // MARK: - 5. Base Quota 100% Completed, Reward Unclaimed (Must NOT Erroneously Hide Button)
    func test05_freeUserBaseQuota100Percent_unclaimedReward_showsAdButton() {
        // Given: User completed both base 10 words and 10 quiz questions
        sut.setPracticeCountsForTesting(words: 10, quiz: 10)
        
        // Then:
        XCTAssertTrue(sut.isTodayPracticeFullyCompleted, "基礎 10 題與 10 字已完成")
        XCTAssertTrue(sut.canClaimDailyComboReward, "尚未領取廣告獎勵，Combo 獎勵依然可用")
        XCTAssertTrue(
            sut.shouldShowDailyPracticeRewardedAdButton,
            "不得只依照「今日進度 100%」判斷，尚有獎勵額度可領取時，不可錯誤隱藏廣告按鈕"
        )
    }
    
    // MARK: - 6. Free User Claims Reward, In Progress (Button Hidden, Extra Quota Active)
    func test06_freeUserClaimsReward_inProgress_hidesAdButton() {
        // Given: Base 10 completed, user claims Combo Reward (+5 words + 5 quiz)
        sut.setPracticeCountsForTesting(words: 10, quiz: 10)
        let sessionID = UUID().uuidString
        let granted = sut.grantDailyComboReward(count: 5, sessionID: sessionID)
        XCTAssertTrue(granted)
        
        // Then: Limits expand to 15
        XCTAssertEqual(sut.effectiveDailyWordLimit, 15)
        XCTAssertEqual(sut.effectiveDailyQuizLimit, 15)
        XCTAssertFalse(sut.isTodayPracticeFullyCompleted, "已解鎖額外額度（10/15），尚未全部學完")
        XCTAssertFalse(sut.canClaimDailyComboReward, "今日已成功領取過 Combo 廣告獎勵")
        XCTAssertFalse(sut.shouldShowDailyPracticeRewardedAdButton, "已領取今日廣告獎勵後，不可再顯示廣告入口")
    }
    
    // MARK: - 7. Free User Completes Extra Words But Quiz Incomplete
    func test07_freeUserCompletesRewardWords_quizIncomplete_hidesAdButton() {
        // Given: 15 words completed, but only 10 quiz completed
        sut.setPracticeCountsForTesting(words: 10, quiz: 10)
        _ = sut.grantDailyComboReward(count: 5, sessionID: UUID().uuidString)
        sut.setPracticeCountsForTesting(words: 15, quiz: 10)
        
        // Then:
        XCTAssertFalse(sut.isTodayPracticeFullyCompleted, "額外測驗尚未完成")
        XCTAssertFalse(sut.canClaimDailyComboReward)
        XCTAssertFalse(sut.shouldShowDailyPracticeRewardedAdButton, "已領取過獎勵且不可再領時，維持隱藏")
    }
    
    // MARK: - 8. Free User Completes All 15 Words & All 15 Quiz (All Available Quota Completed)
    func test08_freeUserAllQuota100Percent_completed_hidesAdButton() {
        // Given: User completed all 15 words and all 15 quiz questions
        sut.setPracticeCountsForTesting(words: 10, quiz: 10)
        _ = sut.grantDailyComboReward(count: 5, sessionID: UUID().uuidString)
        sut.setPracticeCountsForTesting(words: 15, quiz: 15)
        
        // Then:
        XCTAssertTrue(sut.isTodayPracticeFullyCompleted, "15 個單字與 15 題測驗已全部完成")
        XCTAssertFalse(sut.canClaimDailyComboReward, "今日額度已滿且已領取獎勵")
        XCTAssertFalse(
            sut.shouldShowDailyPracticeRewardedAdButton,
            "當使用者已完成今日所有可用的單字及測驗額度，隱藏「看廣告，解鎖 5 個單字＋5 題測驗」按鈕"
        )
    }
    
    // MARK: - 9. Repeatable Ad Allowed Scenario (If Enabled/Permitted)
    func test09_repeatableAdAllowed_continuesToShowAdButton() {
        // Given: User completed their available quota (10/10 words & 10/10 quiz),
        // and policy allows claiming an ad reward (canClaimDailyComboReward == true)
        sut.setPracticeCountsForTesting(words: 10, quiz: 10)
        
        XCTAssertTrue(sut.isTodayPracticeFullyCompleted, "當前可用額度已全部完成")
        XCTAssertTrue(sut.canClaimDailyComboReward, "系統允許觀看廣告解鎖額外額度")
        XCTAssertTrue(
            sut.shouldShowDailyPracticeRewardedAdButton,
            "若使用者用完額度，且仍允許觀看廣告，繼續顯示入口"
        )
    }
    
    // MARK: - 10. Free User Consumed Shared Quota in Another Feature (Mutual Exclusion)
    func test10_freeUserSharedRewardConsumedInOtherFeature_hidesAdButton() {
        // Given: User starts day, but watches a rewarded ad in Voice Translation first
        sut.setPracticeCountsForTesting(words: 0, quiz: 0)
        let voiceUsage = VoiceTranslationUsageManager(
            userDefaults: testUserDefaults,
            isPremiumProvider: { false }
        )
        let voiceGranted = voiceUsage.grantBonusVoiceTranslations(count: 10, sessionID: UUID().uuidString)
        XCTAssertTrue(voiceGranted)
        
        // Then: Daily shared reward is consumed
        XCTAssertFalse(DailyRewardQuotaManager.shared.canClaimDailyReward(isPremium: false))
        XCTAssertFalse(sut.canClaimDailyComboReward, "今日已在其他功能領取過獎勵")
        XCTAssertFalse(
            sut.shouldShowDailyPracticeRewardedAdButton,
            "今日已在其他功能領取過獎勵時，每日練習廣告按鈕必須隱藏"
        )
    }
    
    // MARK: - 11. PRO User Never Sees Rewarded Ad Button
    func test11_proUser_neverShowsAdButton() {
        // Given: Premium user via provider
        sut.isPremiumProvider = { true }
        defer { sut.isPremiumProvider = { false } }
        
        // At day start
        sut.setPracticeCountsForTesting(words: 0, quiz: 0)
        XCTAssertTrue(sut.isPremiumUser)
        XCTAssertFalse(
            sut.shouldShowDailyPracticeRewardedAdButton,
            "PRO 會員於開始時不顯示此廣告入口"
        )
        
        // At target completion
        sut.setPracticeCountsForTesting(words: 10, quiz: 10)
        XCTAssertFalse(
            sut.shouldShowDailyPracticeRewardedAdButton,
            "PRO 會員完成目標時不顯示此廣告入口"
        )
    }
}
