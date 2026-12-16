import XCTest
import Combine
@testable import EnglishCoach

@MainActor
final class DailyRewardQuotaCrossFeatureTests: XCTestCase {
    
    private var simulatedDate: Date!
    
    override func setUp() {
        super.setUp()
        // Fixed reference date: 2026-10-26 12:00:00 UTC (20:00:00 Asia/Taipei)
        simulatedDate = Date(timeIntervalSince1970: 1793016000)
        
        DailyRewardQuotaManager.shared.resetForTesting(date: simulatedDate)
        DailyRewardQuotaManager.shared.dateProvider = { [weak self] in self?.simulatedDate ?? Date() }
        
        DailyPracticeManager.shared.dateProvider = { [weak self] in self?.simulatedDate ?? Date() }
        DailyPracticeManager.shared.resetForTesting()
        
        VoiceTranslationUsageManager.shared.dateProvider = { [weak self] in self?.simulatedDate ?? Date() }
        VoiceTranslationUsageManager.shared.resetForTesting(count: 0, rewardedGrants: 0, date: simulatedDate)
    }
    
    override func tearDown() {
        DailyPracticeManager.shared.resetForTesting()
        DailyRewardQuotaManager.shared.resetForTesting(date: Date())
        DailyRewardQuotaManager.shared.dateProvider = { Date() }
        DailyPracticeManager.shared.dateProvider = { Date() }
        VoiceTranslationUsageManager.shared.dateProvider = { Date() }
        VoiceTranslationUsageManager.shared.resetForTesting(count: 0, rewardedGrants: 0, date: Date())
        super.tearDown()
    }
    
    // MARK: - 1. 當天首次從 Combo 看廣告：成功取得 +5 單字及 +5 題
    func test1_claimComboFirstTimeToday_succeedsAndAddsWordsAndQuiz() {
        XCTAssertTrue(DailyPracticeManager.shared.canClaimDailyComboReward)
        XCTAssertTrue(VoiceTranslationUsageManager.shared.canClaimRewardedTranslations)
        XCTAssertEqual(DailyPracticeManager.shared.effectiveDailyWordLimit, 10)
        XCTAssertEqual(DailyPracticeManager.shared.effectiveDailyQuizLimit, 10)
        
        let granted = DailyPracticeManager.shared.grantDailyComboReward(sessionID: "ad-session-001")
        XCTAssertTrue(granted, "當天首次領取 Combo 獎勵應成功")
        
        XCTAssertEqual(DailyPracticeManager.shared.effectiveDailyWordLimit, 15, "單字目標應從 10 增加到 15")
        XCTAssertEqual(DailyPracticeManager.shared.effectiveDailyQuizLimit, 15, "測驗目標應從 10 增加到 15")
        XCTAssertFalse(DailyPracticeManager.shared.canClaimDailyComboReward)
        XCTAssertEqual(DailyRewardQuotaManager.shared.claimedRewardTypeToday(on: simulatedDate), .combo)
    }
    
    // MARK: - 2. 當天已領取 Combo，再次從 Combo 嘗試：拒絕
    func test2_claimComboTwice_secondAttemptRejected() {
        let first = DailyPracticeManager.shared.grantDailyComboReward(sessionID: "ad-session-002")
        XCTAssertTrue(first)
        
        XCTAssertFalse(DailyPracticeManager.shared.canClaimDailyComboReward)
        let second = DailyPracticeManager.shared.grantDailyComboReward(sessionID: "ad-session-003")
        XCTAssertFalse(second, "已領取過 Combo 獎勵，同一天再次嘗試應被拒絕")
        
        XCTAssertEqual(DailyPracticeManager.shared.effectiveDailyWordLimit, 15, "單字目標不得再次增加")
        XCTAssertEqual(DailyPracticeManager.shared.effectiveDailyQuizLimit, 15, "測驗目標不得再次增加")
    }
    
    // MARK: - 3. 當天已領取 Combo，再從翻譯嘗試：拒絕
    func test3_afterClaimingCombo_translationClaimRejected() {
        let comboGranted = DailyPracticeManager.shared.grantDailyComboReward(sessionID: "ad-session-004")
        XCTAssertTrue(comboGranted)
        
        XCTAssertFalse(VoiceTranslationUsageManager.shared.canClaimRewardedTranslations, "已領取 Combo 獎勵，翻譯領獎入口應為關閉狀態")
        let transGranted = VoiceTranslationUsageManager.shared.grantBonusVoiceTranslations(sessionID: "ad-session-005")
        XCTAssertFalse(transGranted, "跨功能互斥：已領取 Combo 獎勵時，翻譯領取獎勵必須被拒絕")
        
        XCTAssertEqual(VoiceTranslationUsageManager.shared.bonusVoiceTranslations, 0, "翻譯加贈額度不可增加")
        XCTAssertEqual(VoiceTranslationUsageManager.shared.effectiveDailyFreeLimit, 10, "翻譯每日總額度維持基本 10 句")
    }
    
    // MARK: - 4. 當天首次從翻譯看廣告：成功增加 10 句
    func test4_claimTranslationFirstTimeToday_succeedsAndAddsTenTranslations() {
        XCTAssertTrue(VoiceTranslationUsageManager.shared.canClaimRewardedTranslations)
        XCTAssertEqual(VoiceTranslationUsageManager.shared.effectiveDailyFreeLimit, 10)
        XCTAssertEqual(VoiceTranslationUsageManager.shared.bonusVoiceTranslations, 0)
        
        let granted = VoiceTranslationUsageManager.shared.grantBonusVoiceTranslations(sessionID: "ad-session-006")
        XCTAssertTrue(granted, "當天首次領取翻譯廣告獎勵應成功")
        
        XCTAssertEqual(VoiceTranslationUsageManager.shared.bonusVoiceTranslations, 10)
        XCTAssertEqual(VoiceTranslationUsageManager.shared.effectiveDailyFreeLimit, 20, "成功後每日額度由 10 增加為 20 句")
        XCTAssertFalse(VoiceTranslationUsageManager.shared.canClaimRewardedTranslations)
        XCTAssertEqual(DailyRewardQuotaManager.shared.claimedRewardTypeToday(on: simulatedDate), .voiceTranslation)
    }
    
    // MARK: - 5. 當天已領取翻譯獎勵，再從 Combo 嘗試：拒絕
    func test5_afterClaimingTranslation_comboClaimRejected() {
        let transGranted = VoiceTranslationUsageManager.shared.grantBonusVoiceTranslations(sessionID: "ad-session-007")
        XCTAssertTrue(transGranted)
        
        XCTAssertFalse(DailyPracticeManager.shared.canClaimDailyComboReward, "已領取翻譯獎勵，Combo 領獎入口應為關閉狀態")
        let comboGranted = DailyPracticeManager.shared.grantDailyComboReward(sessionID: "ad-session-008")
        XCTAssertFalse(comboGranted, "跨功能互斥：已領取翻譯獎勵時，單字與測驗 Combo 領取必須被拒絕")
        
        XCTAssertEqual(DailyPracticeManager.shared.effectiveDailyWordLimit, 10, "單字目標維持基本 10 個")
        XCTAssertEqual(DailyPracticeManager.shared.effectiveDailyQuizLimit, 10, "測驗目標維持基本 10 題")
    }
    
    // MARK: - 6. 當天已領取翻譯獎勵，再從翻譯嘗試：拒絕
    func test6_claimTranslationTwice_secondAttemptRejected() {
        let first = VoiceTranslationUsageManager.shared.grantBonusVoiceTranslations(sessionID: "ad-session-009")
        XCTAssertTrue(first)
        
        XCTAssertFalse(VoiceTranslationUsageManager.shared.canClaimRewardedTranslations)
        let second = VoiceTranslationUsageManager.shared.grantBonusVoiceTranslations(sessionID: "ad-session-010")
        XCTAssertFalse(second, "已領取過翻譯獎勵，同一天再次嘗試應被拒絕")
        
        XCTAssertEqual(VoiceTranslationUsageManager.shared.bonusVoiceTranslations, 10, "加贈額度不可再次增加")
        XCTAssertEqual(VoiceTranslationUsageManager.shared.effectiveDailyFreeLimit, 20)
    }
    
    // MARK: - 7. 同時觸發兩個功能獎勵請求（並發多執行緒）：最多只能有一份成功發放
    func test7_concurrentClaimAttempts_threadSafeSingleWinner() {
        let expectation = XCTestExpectation(description: "Concurrent reward claims")
        let dispatchGroup = DispatchGroup()
        let queue = DispatchQueue(label: "com.andy.EnglishCoachTests.concurrent", attributes: .concurrent)
        
        var comboSuccessCount = 0
        var translationSuccessCount = 0
        let stateLock = NSLock()
        
        for i in 0..<10 {
            dispatchGroup.enter()
            queue.async {
                let session = "concurrent-combo-\(i)"
                let ok = DailyRewardQuotaManager.shared.claimDailyReward(
                    type: .combo,
                    sessionID: session,
                    on: self.simulatedDate,
                    isPremium: false,
                    grantAction: { true }
                )
                if ok {
                    stateLock.lock()
                    comboSuccessCount += 1
                    stateLock.unlock()
                }
                dispatchGroup.leave()
            }
            
            dispatchGroup.enter()
            queue.async {
                let session = "concurrent-trans-\(i)"
                let ok = DailyRewardQuotaManager.shared.claimDailyReward(
                    type: .voiceTranslation,
                    sessionID: session,
                    on: self.simulatedDate,
                    isPremium: false,
                    grantAction: { true }
                )
                if ok {
                    stateLock.lock()
                    translationSuccessCount += 1
                    stateLock.unlock()
                }
                dispatchGroup.leave()
            }
        }
        
        dispatchGroup.notify(queue: .main) {
            let totalSuccess = comboSuccessCount + translationSuccessCount
            XCTAssertEqual(totalSuccess, 1, "無論多個執行緒如何並發競爭，全 App 當天只能有 1 個獲獎成功（實際: \(totalSuccess)）")
            expectation.fulfill()
        }
        
        wait(for: [expectation], timeout: 5.0)
    }
    
    // MARK: - 8. 同一廣告重複觸發 callback（同一 session ID）：拒絕重複發獎
    func test8_duplicateSessionCallback_rejected() {
        let sessionID = "unique-session-replay-protection"
        let first = DailyPracticeManager.shared.grantDailyComboReward(sessionID: sessionID)
        XCTAssertTrue(first)
        
        // Simulating ad SDK delivering duplicate callback for the same transaction/session
        let duplicate = DailyPracticeManager.shared.grantDailyComboReward(sessionID: sessionID)
        XCTAssertFalse(duplicate, "同一廣告 session 回呼重複到達，必須被拒絕")
        
        let duplicateOnTranslation = VoiceTranslationUsageManager.shared.grantBonusVoiceTranslations(sessionID: sessionID)
        XCTAssertFalse(duplicateOnTranslation, "同一廣告 session 亦不得在翻譯功能重複兌換")
    }
    
    // MARK: - 9. 廣告取消或失敗（grant 返回 false）：每日額度不消耗
    func test9_adFailureOrCancelled_quotaNotConsumed() {
        let failedAttempt = DailyRewardQuotaManager.shared.claimDailyReward(
            type: .combo,
            sessionID: "failed-ad-session",
            on: simulatedDate,
            isPremium: false,
            grantAction: {
                // Feature action encounters failure (e.g. ad canceled by user or invalid state)
                return false
            }
        )
        XCTAssertFalse(failedAttempt)
        
        // Quota should still be available
        XCTAssertTrue(DailyRewardQuotaManager.shared.canClaimDailyReward(on: simulatedDate, isPremium: false), "失敗後每日額度應保持可用")
        XCTAssertTrue(DailyPracticeManager.shared.canClaimDailyComboReward)
        XCTAssertTrue(VoiceTranslationUsageManager.shared.canClaimRewardedTranslations)
        
        // Now legitimate attempt succeeds
        let nextSuccess = DailyPracticeManager.shared.grantDailyComboReward(sessionID: "subsequent-success")
        XCTAssertTrue(nextSuccess, "失敗未消耗額度，後續成功觀看能正常發放")
    }
    
    // MARK: - 10. App 重啟後（重新載入 UserDefaults）：當日已使用額度仍有效
    func test10_appRestartSimulation_persistedStateRemainsActive() {
        let granted = DailyPracticeManager.shared.grantDailyComboReward(sessionID: "restart-session-1")
        XCTAssertTrue(granted)
        
        // Simulate app kill & relaunch by instantiating brand new managers reading from the same UserDefaults
        let newQuotaManager = DailyRewardQuotaManager(
            userDefaults: .standard,
            dateProvider: { [weak self] in self?.simulatedDate ?? Date() }
        )
        
        XCTAssertFalse(newQuotaManager.canClaimDailyReward(on: simulatedDate, isPremium: false), "重啟後當日額度應維持已消耗狀態")
        XCTAssertFalse(DailyPracticeManager.shared.canClaimDailyComboReward, "重啟後 Combo 按鈕維持停用/隱藏狀態")
        XCTAssertFalse(VoiceTranslationUsageManager.shared.canClaimRewardedTranslations, "重啟後翻譯按鈕維持今日已領取狀態")
        XCTAssertEqual(DailyPracticeManager.shared.effectiveDailyWordLimit, 15, "重啟後已解鎖的單字目標維持 15")
        XCTAssertEqual(DailyPracticeManager.shared.effectiveDailyQuizLimit, 15, "重啟後已解鎖的測驗目標維持 15")
    }
    
    // MARK: - 11. Asia/Taipei 日期變更後：重新允許一次
    func test11_crossDayBoundaryAsiaTaipei_resetsDailyQuota() {
        // Claim Combo on Day 1
        let grantedDay1 = DailyPracticeManager.shared.grantDailyComboReward(sessionID: "day1-session")
        XCTAssertTrue(grantedDay1)
        XCTAssertFalse(DailyPracticeManager.shared.canClaimDailyComboReward)
        XCTAssertFalse(VoiceTranslationUsageManager.shared.canClaimRewardedTranslations)
        
        // Fast-forward 24 hours (simulating next calendar day in Asia/Taipei)
        simulatedDate = simulatedDate.addingTimeInterval(86400)
        
        DailyPracticeManager.shared.checkAndResetDailyIfNeeded()
        VoiceTranslationUsageManager.shared.checkAndResetDailyIfNeeded()
        
        XCTAssertTrue(DailyRewardQuotaManager.shared.canClaimDailyReward(on: simulatedDate, isPremium: false), "跨日後應重新允許領取一次廣告獎勵")
        XCTAssertTrue(DailyPracticeManager.shared.canClaimDailyComboReward, "新的一天 Combo 應恢復可領取")
        XCTAssertTrue(VoiceTranslationUsageManager.shared.canClaimRewardedTranslations, "新的一天 翻譯亦恢復可領取（兩者擇一）")
        
        // On Day 2, user chooses Translation this time
        let day2TranslationGranted = VoiceTranslationUsageManager.shared.grantBonusVoiceTranslations(sessionID: "day2-session")
        XCTAssertTrue(day2TranslationGranted, "新的一天可選擇領取翻譯獎勵")
        
        // Then Combo is locked for Day 2
        XCTAssertFalse(DailyPracticeManager.shared.canClaimDailyComboReward, "Day 2 領取翻譯後，Combo 再次互斥鎖定")
    }
    
    // MARK: - 12. PRO 使用者：不允許領取獎勵廣告
    func test12_proUser_cannotClaimRewardedAd() {
        let proQuotaAllowed = DailyRewardQuotaManager.shared.canClaimDailyReward(on: simulatedDate, isPremium: true)
        XCTAssertFalse(proQuotaAllowed, "PRO 會員不得參與廣告領獎")
        
        let comboAttempt = DailyRewardQuotaManager.shared.claimDailyReward(
            type: .combo,
            sessionID: "pro-combo",
            on: simulatedDate,
            isPremium: true,
            grantAction: { true }
        )
        XCTAssertFalse(comboAttempt, "PRO 會員呼叫 Combo grant 應返回 false")
        
        let transAttempt = DailyRewardQuotaManager.shared.claimDailyReward(
            type: .voiceTranslation,
            sessionID: "pro-trans",
            on: simulatedDate,
            isPremium: true,
            grantAction: { true }
        )
        XCTAssertFalse(transAttempt, "PRO 會員呼叫 Translation grant 應返回 false")
    }
    
    // MARK: - 13. 既有免費額度不受影響
    func test13_baseFreeQuotasRemainUntouched() {
        // Fresh free user
        XCTAssertEqual(DailyPracticeManager.shared.effectiveDailyWordLimit, 10, "免費使用者每日基本單字額度為 10")
        XCTAssertEqual(DailyPracticeManager.shared.effectiveDailyQuizLimit, 10, "免費使用者每日基本測驗額度為 10")
        XCTAssertEqual(VoiceTranslationUsageManager.shared.remainingFreeTranslations, 10, "免費使用者每日基本翻譯額度為 10")
        XCTAssertEqual(VoiceTranslationUsageManager.shared.effectiveDailyFreeLimit, 10)
        
        // Complete 3 translations without touching rewarded ads
        for _ in 1...3 {
            XCTAssertTrue(VoiceTranslationUsageManager.shared.recordSuccessfulTranslation(requestID: UUID()))
        }
        XCTAssertEqual(VoiceTranslationUsageManager.shared.todayCompletedCount, 3)
        XCTAssertEqual(VoiceTranslationUsageManager.shared.remainingFreeTranslations, 7, "基本翻譯扣減正常運作")
        
        // Claim ad reward
        XCTAssertTrue(VoiceTranslationUsageManager.shared.grantBonusVoiceTranslations(sessionID: "base-free-quota-test"))
        XCTAssertEqual(VoiceTranslationUsageManager.shared.effectiveDailyFreeLimit, 20)
        XCTAssertEqual(VoiceTranslationUsageManager.shared.remainingFreeTranslations, 17, "領取 +10 獎勵後，剩餘額度正確由 7 變 17")
    }
}
