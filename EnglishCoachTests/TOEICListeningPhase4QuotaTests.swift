import XCTest
@testable import EnglishCoach

@MainActor
final class TOEICListeningPhase4QuotaTests: XCTestCase {
    
    private var sut: TOEICListeningUsageManager!
    private var quotaManager: DailyRewardQuotaManager!
    private var mockDefaults: UserDefaults!
    
    override func setUp() {
        super.setUp()
        mockDefaults = UserDefaults(suiteName: "TOEICListeningPhase4QuotaTests")!
        mockDefaults.removePersistentDomain(forName: "TOEICListeningPhase4QuotaTests")
        
        quotaManager = DailyRewardQuotaManager.shared
        quotaManager.setUserDefaultsForTesting(mockDefaults)
        quotaManager.resetForTesting(claimedType: nil, date: nil)
        
        sut = TOEICListeningUsageManager(
            userDefaults: mockDefaults,
            dateProvider: { Date() },
            isPremiumProvider: { false }
        )
    }
    
    override func tearDown() {
        quotaManager.resetForTesting(claimedType: nil, date: nil)
        mockDefaults.removePersistentDomain(forName: "TOEICListeningPhase4QuotaTests")
        super.tearDown()
    }
    
    // MARK: - 1. 免費用戶初始額度為每日 1 段
    func test1_freeUser_initialDailyQuotaIsOne() {
        XCTAssertEqual(sut.maxDailyFreeMaterials, 1)
        XCTAssertEqual(sut.remainingFreeCount, 1, "免費用戶當日初始剩餘免費額度應為 1 段")
        XCTAssertEqual(sut.bonusQuota, 0, "初始獎勵額度應為 0")
        XCTAssertEqual(sut.totalRemainingQuota, 1)
        XCTAssertFalse(sut.isPremiumUser)
        XCTAssertTrue(sut.canAccess(materialId: "p1_01"), "初始狀態應可解鎖首段教材")
    }
    
    // MARK: - 2. 免費用戶首次解鎖教材扣除當日額度
    func test2_freeUser_unlockFirstMaterial_consumesQuota() {
        XCTAssertFalse(sut.isMaterialUnlocked("p1_01"))
        
        // 成功解鎖
        let success = sut.unlockMaterial(materialId: "p1_01")
        XCTAssertTrue(success, "初始有額度時應成功解鎖")
        
        // 驗證額度消耗與狀態
        XCTAssertTrue(sut.isMaterialUnlocked("p1_01"), "解鎖後 isMaterialUnlocked 應為 true")
        XCTAssertEqual(sut.todayUsedCount, 1, "todayUsedCount 應遞增為 1")
        XCTAssertEqual(sut.remainingFreeCount, 0, "免費額度應降為 0")
        XCTAssertEqual(sut.totalRemainingQuota, 0)
        XCTAssertTrue(sut.unlockedMaterialIDs.contains("p1_01"))
    }
    
    // MARK: - 3. 重複進入已解鎖教材不扣除額度
    func test3_freeUser_revisitAlreadyUnlockedMaterial_doesNotDeductQuota() {
        // 先解鎖 p1_01，額度降為 0
        sut.unlockMaterial(materialId: "p1_01")
        XCTAssertEqual(sut.remainingFreeCount, 0)
        XCTAssertEqual(sut.todayUsedCount, 1)
        
        // 再次進入 p1_01（模擬切換頁面或重複播放）
        XCTAssertTrue(sut.canAccess(materialId: "p1_01"), "已解鎖教材應可自由進入")
        let secondUnlock = sut.unlockMaterial(materialId: "p1_01")
        XCTAssertTrue(secondUnlock)
        
        // 額度絕對不得二次扣除
        XCTAssertEqual(sut.todayUsedCount, 1, "重複進入同教材不得二次扣除額度")
        XCTAssertEqual(sut.remainingFreeCount, 0)
    }
    
    // MARK: - 4. 額度耗盡後阻擋新教材解鎖
    func test4_freeUser_exhaustedQuota_blocksNewMaterials() {
        // 解鎖 p1_01 耗盡額度
        sut.unlockMaterial(materialId: "p1_01")
        XCTAssertEqual(sut.totalRemainingQuota, 0)
        
        // 嘗試解鎖尚未解鎖的 p1_02
        XCTAssertFalse(sut.canAccess(materialId: "p1_02"), "額度耗盡且未解鎖教材不得直接進入")
        let attempt = sut.unlockMaterial(materialId: "p1_02")
        XCTAssertFalse(attempt, "額度耗盡時解鎖新教材應返回 false")
        XCTAssertFalse(sut.isMaterialUnlocked("p1_02"))
    }
    
    // MARK: - 5. 獎勵廣告解鎖 +1 段與共用每日上限驗證
    func test5_rewardedAdGrant_addsBonusQuota_enforcesSharedDailyLimit() {
        // 消耗完免費 1 段
        sut.unlockMaterial(materialId: "p1_01")
        XCTAssertEqual(sut.totalRemainingQuota, 0)
        
        // 檢查是否可觀看廣告
        XCTAssertTrue(sut.canClaimRewardedAd(), "免費用戶今日尚未領取獎勵時應可領取")
        
        // 觀看獎勵廣告成功解鎖
        let grantSuccess = sut.grantBonusListeningMaterial(sessionID: "ad-session-001")
        XCTAssertTrue(grantSuccess, "成功觀看廣告應獲得獎勵額度")
        XCTAssertEqual(sut.bonusQuota, 1, "bonusQuota 應增加 1")
        XCTAssertEqual(sut.totalRemainingQuota, 1)
        
        // 使用獎勵額度解鎖 p1_02
        XCTAssertTrue(sut.canAccess(materialId: "p1_02"))
        let unlockSuccess = sut.unlockMaterial(materialId: "p1_02")
        XCTAssertTrue(unlockSuccess)
        XCTAssertTrue(sut.isMaterialUnlocked("p1_02"))
        XCTAssertEqual(sut.bonusQuota, 0, "獎勵額度消耗完畢")
        XCTAssertEqual(sut.totalRemainingQuota, 0)
        
        // 驗證 Phase 9 自願多次觀看廣告：可再次領取並累加
        XCTAssertTrue(sut.canClaimRewardedAd(), "Phase 9 支援自願多次觀看廣告")
        let secondGrant = sut.grantBonusListeningMaterial(sessionID: "ad-session-002")
        XCTAssertTrue(secondGrant, "Phase 9 自願多次觀看可累加獎勵額度")
        XCTAssertEqual(sut.bonusQuota, 1)
        
        // 重複 Session ID 應被嚴格攔截
        let duplicateAttempt = sut.grantBonusListeningMaterial(sessionID: "ad-session-002")
        XCTAssertFalse(duplicateAttempt, "重複同一 Session ID 領取獎勵廣告應被嚴格攔截")
    }
    
    // MARK: - 6. Phase 9 聽力獎勵獨立自願領取機制
    func test6_crossFeatureAdConflict_blocksListeningGrant() {
        // 模擬使用者今日已在「單字 Combo」領取過獎勵廣告
        let claimed = quotaManager.claimDailyReward(
            type: .combo,
            sessionID: "combo-session-01",
            isPremium: false
        ) {
            return true
        }
        XCTAssertTrue(claimed)
        
        // 驗證 Phase 9 聽力模組開放自願觀看廣告與額度累加
        XCTAssertTrue(sut.canClaimRewardedAd(), "Phase 9 聽力模組開放自願觀看廣告")
        let listeningGrant = sut.grantBonusListeningMaterial(sessionID: "listening-session-01")
        XCTAssertTrue(listeningGrant, "Phase 9 聽力模組獎勵可累加發放")
        XCTAssertEqual(sut.bonusQuota, 1)
    }
    
    // MARK: - 7. Asia/Taipei 跨日重置與已解鎖教材保留
    func test7_dayRollover_asiaTaipei_resetsFreeQuota_preservesUnlocked() {
        let calendar = Calendar.current
        var components = DateComponents()
        components.year = 2026
        components.month = 10
        components.day = 29
        components.hour = 10
        components.timeZone = DailyRewardQuotaManager.taipeiTimeZone
        let day1 = calendar.date(from: components)!
        
        // 模擬 Day 1
        sut.dateProvider = { day1 }
        sut.checkAndResetDailyIfNeeded(on: day1)
        sut.unlockMaterial(materialId: "p1_01")
        XCTAssertEqual(sut.remainingFreeCount, 0)
        XCTAssertTrue(sut.isMaterialUnlocked("p1_01"))
        
        // 模擬跨日至 Day 2 (Asia/Taipei)
        components.day = 30
        let day2 = calendar.date(from: components)!
        sut.dateProvider = { day2 }
        sut.checkAndResetDailyIfNeeded(on: day2)
        
        // 跨日後免費額度恢復為 1
        XCTAssertEqual(sut.remainingFreeCount, 1, "跨日後 Asia/Taipei 時區免費額度應恢復為 1 段")
        XCTAssertEqual(sut.todayUsedCount, 0)
        
        // 之前已解鎖的教材仍然保持已解鎖狀態
        XCTAssertTrue(sut.isMaterialUnlocked("p1_01"), "先前已解鎖的教材跨日後依然享有解鎖資格")
        
        // Day 2 使用新額度解鎖新教材
        let day2Unlock = sut.unlockMaterial(materialId: "p1_02")
        XCTAssertTrue(day2Unlock)
        XCTAssertTrue(sut.isMaterialUnlocked("p1_02"))
        XCTAssertEqual(sut.remainingFreeCount, 0)
    }
    
    // MARK: - 8. Premium 會員全教材無限暢聽與免廣告
    func test8_premiumUser_unlimitedListening_noQuotaDeductions() {
        let premiumSut = TOEICListeningUsageManager(
            userDefaults: mockDefaults,
            dateProvider: { Date() },
            isPremiumProvider: { true }
        )
        
        XCTAssertTrue(premiumSut.isPremiumUser)
        XCTAssertEqual(premiumSut.remainingFreeCount, Int.max, "Premium 會員無額度上限")
        XCTAssertEqual(premiumSut.totalRemainingQuota, Int.max)
        XCTAssertFalse(premiumSut.canClaimRewardedAd(), "Premium 會員不顯示且無法領取獎勵廣告")
        
        // 可以任意進入任何教材
        XCTAssertTrue(premiumSut.canAccess(materialId: "p1_01"))
        XCTAssertTrue(premiumSut.canAccess(materialId: "p2_99"))
        XCTAssertTrue(premiumSut.unlockMaterial(materialId: "p1_01"))
        XCTAssertTrue(premiumSut.unlockMaterial(materialId: "p2_99"))
        
        // 額度永不消耗
        XCTAssertEqual(premiumSut.remainingFreeCount, Int.max)
    }
    
    // MARK: - 9. 廣告取消或失敗時不發放額度
    func test9_adCancellationOrFailure_doesNotGrantBonus() {
        let beforeBonus = sut.bonusQuota
        
        // 模擬觀看中途關閉或未完成，回調未執行或回傳 false
        let fakeFailGrant = quotaManager.claimDailyReward(
            type: .toeicListening,
            sessionID: "fail-session",
            isPremium: false
        ) {
            return false // 廣告未達獎勵標準
        }
        
        XCTAssertFalse(fakeFailGrant)
        XCTAssertEqual(sut.bonusQuota, beforeBonus, "廣告失敗或取消不得增加額度")
        XCTAssertTrue(sut.canClaimRewardedAd(), "未領取成功前不消耗當日獎勵廣告資格")
    }
}
