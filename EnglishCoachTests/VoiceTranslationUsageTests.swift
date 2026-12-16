import XCTest
import Combine
@testable import EnglishCoach

@MainActor
final class VoiceTranslationUsageTests: XCTestCase {
    
    private var testUserDefaults: UserDefaults!
    private let suiteName = "com.andy.EnglishCoachTests.UsageTests"
    
    override func setUp() {
        super.setUp()
        testUserDefaults = UserDefaults(suiteName: suiteName)
        testUserDefaults.removePersistentDomain(forName: suiteName)
        TranslationPrivacyManager.shared.grantConsent()
    }
    
    override func tearDown() {
        TranslationPrivacyManager.shared.resetForTesting()
        testUserDefaults.removePersistentDomain(forName: suiteName)
        testUserDefaults = nil
        super.tearDown()
    }
    
    // MARK: - 1 & 2. Free User Initial & First Successful Translation
    
    func testUsageManager_freeUserInitialState_andFirstTranslationRemainingNine() {
        let usage = VoiceTranslationUsageManager(
            userDefaults: testUserDefaults,
            isPremiumProvider: { false }
        )
        
        XCTAssertFalse(usage.isPremiumUser)
        XCTAssertEqual(usage.todayCompletedCount, 0)
        XCTAssertEqual(usage.remainingFreeTranslations, 10, "免費使用者每日享有 10 句語音翻譯額度")
        XCTAssertFalse(usage.isDailyLimitReached)
        XCTAssertTrue(usage.canTranslate)
        
        // 1st successful translation
        let req1 = UUID()
        let recorded = usage.recordSuccessfulTranslation(requestID: req1)
        XCTAssertTrue(recorded)
        XCTAssertEqual(usage.todayCompletedCount, 1)
        XCTAssertEqual(usage.remainingFreeTranslations, 9, "首次成功翻譯後應剩餘 9 句")
        XCTAssertFalse(usage.isDailyLimitReached)
        XCTAssertTrue(usage.canTranslate)
    }
    
    // MARK: - 3. Tenth Translation Remaining 0
    
    func testUsageManager_tenthTranslationRemainingZero() {
        let usage = VoiceTranslationUsageManager(
            userDefaults: testUserDefaults,
            isPremiumProvider: { false }
        )
        
        for _ in 1...9 {
            XCTAssertTrue(usage.recordSuccessfulTranslation(requestID: UUID()))
        }
        XCTAssertEqual(usage.todayCompletedCount, 9)
        XCTAssertEqual(usage.remainingFreeTranslations, 1)
        XCTAssertFalse(usage.isDailyLimitReached)
        
        let recorded10 = usage.recordSuccessfulTranslation(requestID: UUID())
        XCTAssertTrue(recorded10)
        XCTAssertEqual(usage.todayCompletedCount, 10)
        XCTAssertEqual(usage.remainingFreeTranslations, 0, "第 10 次成功後剩餘次數應為 0")
        XCTAssertTrue(usage.isDailyLimitReached, "第 10 次完成後應達到每日上限")
        XCTAssertFalse(usage.canTranslate, "達到上限後不可再發起翻譯")
    }
    
    // MARK: - 4. Eleventh Translation Attempt Blocks & Opens Paywall
    
    func testVoiceTranslationViewModel_eleventhAttempt_blocksAndOpensPaywall() async {
        let usage = VoiceTranslationUsageManager(
            userDefaults: testUserDefaults,
            isPremiumProvider: { false }
        )
        // Simulate 10 completed translations
        for _ in 1...10 {
            usage.recordSuccessfulTranslation(requestID: UUID())
        }
        XCTAssertTrue(usage.isDailyLimitReached)
        
        let mockService = MockTranslationService()
        let vm = VoiceTranslationViewModel(
            mockTranslationService: mockService,
            usageManager: usage
        )
        
        // 11th attempt via translate()
        await vm.translate(text: "你好我是學生")
        
        XCTAssertTrue(vm.showQuotaFinishedDialog, "第 11 次發起翻譯時應彈出額度用盡提示（提供完成練習與了解 Premium）而非強制付費牆")
        XCTAssertFalse(vm.showPaywall, "額度用盡時不得自動彈出付費牆")
        XCTAssertFalse(vm.isTranslating, "第 11 次不應啟動新的翻譯工作")
        XCTAssertEqual(vm.recognizedText, "你好我是學生", "免費次數用完時必須保留原文及畫面狀態")
        XCTAssertTrue(vm.translatedText.isEmpty, "不應產生第 11 次翻譯結果")
        
        // 11th attempt via toggleRecording()
        vm.showQuotaFinishedDialog = false
        vm.toggleRecording()
        XCTAssertTrue(vm.showQuotaFinishedDialog, "錄音按鈕在次數用完時應跳出額度用盡提示")
        XCTAssertFalse(vm.showPaywall, "錄音按鈕不得直接強制開啟付費牆")
        XCTAssertFalse(vm.speechManager.isRecording, "不應啟動錄音")
    }
    
    // MARK: - 5. Premium User Unlimited Translations
    
    func testUsageManager_premiumUser_unlimitedTranslations() async {
        let usage = VoiceTranslationUsageManager(
            userDefaults: testUserDefaults,
            isPremiumProvider: { true }
        )
        
        XCTAssertTrue(usage.isPremiumUser)
        XCTAssertEqual(usage.remainingFreeTranslations, Int.max, "Premium 用戶剩餘次數應為不限次數")
        XCTAssertFalse(usage.isDailyLimitReached)
        XCTAssertTrue(usage.canTranslate)
        
        // Continuous recordings
        for _ in 1...5 {
            let res = usage.recordSuccessfulTranslation(requestID: UUID())
            XCTAssertTrue(res)
        }
        
        // Premium users do not consume free count
        XCTAssertEqual(usage.todayCompletedCount, 0, "Premium 用戶不扣除免費用量")
        XCTAssertTrue(usage.canTranslate)
        XCTAssertFalse(usage.isDailyLimitReached)
        
        let mockService = MockTranslationService()
        let vm = VoiceTranslationViewModel(
            mockTranslationService: mockService,
            usageManager: usage
        )
        
        await vm.translate(text: "Unlimited translation test")
        XCTAssertFalse(vm.showPaywall, "Premium 用戶絕不彈出付費牆")
        XCTAssertFalse(vm.isTranslating)
        XCTAssertTrue(vm.translatedText.contains("Unlimited translation test"))
    }
    
    // MARK: - 6, 7 & 8. Failures, Timeouts, Mock & Deduplication Do Not Count
    
    func testUsageManager_failuresTimeoutsAndMockDoNotDeductCount() async {
        let usage = VoiceTranslationUsageManager(
            userDefaults: testUserDefaults,
            isPremiumProvider: { false }
        )
        let mockService = MockTranslationService()
        let vm = VoiceTranslationViewModel(
            mockTranslationService: mockService,
            usageManager: usage
        )
        
        // Mock translation in simulator/test
        await vm.translate(text: "Mock text")
        XCTAssertTrue(vm.isMockResult)
        XCTAssertEqual(usage.todayCompletedCount, 0, "Mock 結果絕不扣除次數")
        XCTAssertEqual(usage.remainingFreeTranslations, 10)
        
        // Failure simulation
        mockService.shouldThrowError = .translationFailed("逾時中斷")
        await vm.translate(text: "Failed text")
        XCTAssertNotNil(vm.errorMessage)
        XCTAssertEqual(usage.todayCompletedCount, 0, "翻譯失敗或逾時不扣除次數")
        XCTAssertEqual(usage.remainingFreeTranslations, 10)
        
        // Cancel recording simulation
        vm.speechManager.cancelRecording()
        XCTAssertEqual(usage.todayCompletedCount, 0, "取消錄音不扣除次數")
    }
    
    func testUsageManager_sameRequestID_preventsDoubleCounting() {
        let usage = VoiceTranslationUsageManager(
            userDefaults: testUserDefaults,
            isPremiumProvider: { false }
        )
        
        let duplicateID = UUID()
        let first = usage.recordSuccessfulTranslation(requestID: duplicateID)
        XCTAssertTrue(first)
        XCTAssertEqual(usage.todayCompletedCount, 1)
        
        let second = usage.recordSuccessfulTranslation(requestID: duplicateID)
        XCTAssertFalse(second, "相同的 requestID 不得重複計次")
        XCTAssertEqual(usage.todayCompletedCount, 1, "重複計次被拒絕後 count 維持 1")
    }
    
    // MARK: - 9. Day Rollover Resets to 10 Remaining
    
    func testUsageManager_dayRollover_resetsToTenRemaining() {
        var simulatedDate = Date(timeIntervalSince1970: 1700000000) // Day 1
        let calendar = Calendar.current
        
        let usage = VoiceTranslationUsageManager(
            userDefaults: testUserDefaults,
            calendar: calendar,
            dateProvider: { simulatedDate },
            isPremiumProvider: { false }
        )
        
        // Day 1: Consume all 10 translations
        for _ in 1...10 {
            usage.recordSuccessfulTranslation(requestID: UUID())
        }
        XCTAssertEqual(usage.remainingFreeTranslations, 0)
        XCTAssertFalse(usage.canTranslate)
        
        // Advance date by 1 day (86,400 seconds)
        simulatedDate = simulatedDate.addingTimeInterval(86400)
        
        usage.checkAndResetDailyIfNeeded()
        XCTAssertEqual(usage.todayCompletedCount, 0, "跨日後今日完成次數應歸零")
        XCTAssertEqual(usage.remainingFreeTranslations, 10, "跨日後免費次數應重置為 10 句")
        XCTAssertTrue(usage.canTranslate, "跨日後應可正常發起翻譯")
    }
    
    // MARK: - 10. Dismiss Paywall Does Not Auto-Start Translation
    
    func testVoiceTranslationViewModel_dismissPaywall_doesNotAutoStartTranslation() async {
        let usage = VoiceTranslationUsageManager(
            userDefaults: testUserDefaults,
            isPremiumProvider: { false }
        )
        for _ in 1...10 {
            usage.recordSuccessfulTranslation(requestID: UUID())
        }
        
        let mockService = MockTranslationService()
        let vm = VoiceTranslationViewModel(
            mockTranslationService: mockService,
            usageManager: usage
        )
        
        // Attempt translation when exhausted
        await vm.translate(text: "待翻譯文字")
        XCTAssertTrue(vm.showQuotaFinishedDialog, "額度用盡應顯示完成/引導彈窗")
        XCTAssertFalse(vm.showPaywall, "額度用盡不得自動彈出付費牆")
        XCTAssertFalse(vm.isTranslating)
        XCTAssertEqual(vm.recognizedText, "待翻譯文字")
        
        // User dismisses dialog
        vm.showQuotaFinishedDialog = false
        
        // Verify state remains idle without automatic translation
        XCTAssertFalse(vm.isTranslating, "提示關閉後不得自動開始翻譯")
        XCTAssertFalse(vm.speechManager.isRecording)
        XCTAssertEqual(vm.recognizedText, "待翻譯文字", "原文完整保留")
        XCTAssertTrue(vm.translatedText.isEmpty)
    }
    
    // MARK: - 11. Bonus Voice Translations Grant & Deduction
    
    func testVoiceTranslation_bonusTranslationsGrantAndRollover() {
        var simulatedDate = Date(timeIntervalSince1970: 1700000000)
        let calendar = Calendar.current
        
        let usage = VoiceTranslationUsageManager(
            userDefaults: testUserDefaults,
            calendar: calendar,
            dateProvider: { simulatedDate },
            isPremiumProvider: { false }
        )
        
        // 1. Consume 10 base free translations
        for _ in 1...10 {
            XCTAssertTrue(usage.recordSuccessfulTranslation(requestID: UUID()))
        }
        XCTAssertEqual(usage.todayCompletedCount, 10)
        XCTAssertEqual(usage.remainingFreeTranslations, 0)
        XCTAssertFalse(usage.canTranslate)
        XCTAssertTrue(usage.isDailyLimitReached)
        
        // 2. Grant 10 bonus translations
        let granted = usage.grantBonusVoiceTranslations(count: 10)
        XCTAssertTrue(granted)
        XCTAssertEqual(usage.bonusVoiceTranslations, 10)
        XCTAssertEqual(usage.remainingFreeTranslations, 10)
        XCTAssertTrue(usage.canTranslate)
        XCTAssertFalse(usage.isDailyLimitReached)
        
        // 3. Consume 3 bonus translations
        for _ in 1...3 {
            XCTAssertTrue(usage.recordSuccessfulTranslation(requestID: UUID()))
        }
        XCTAssertEqual(usage.todayCompletedCount, 10)
        XCTAssertEqual(usage.bonusVoiceTranslations, 7)
        XCTAssertEqual(usage.remainingFreeTranslations, 7)
        
        // 4. Day rollover: base count resets to 0, bonus translations preserved!
        simulatedDate = simulatedDate.addingTimeInterval(86400)
        usage.checkAndResetDailyIfNeeded()
        
        XCTAssertEqual(usage.todayCompletedCount, 0, "跨日後每日已用次數歸零")
        XCTAssertEqual(usage.bonusVoiceTranslations, 7, "額外語音額度跨日不被清除")
        XCTAssertEqual(usage.remainingFreeTranslations, 17, "次日享 10 句免費 + 7 句獎勵 = 17 句")
    }
}
