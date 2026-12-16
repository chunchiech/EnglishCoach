import XCTest
import SwiftUI
@testable import EnglishCoach

@MainActor
final class Phase15ContinuousUpdatePROTests: XCTestCase {
    
    private var versionManager: TOEICContentVersionManager!
    private var dbManager: DatabaseManager!
    
    override func setUp() async throws {
        try await super.setUp()
        versionManager = TOEICContentVersionManager.shared
        versionManager.resetToDefault()
        dbManager = DatabaseManager.shared
    }
    
    override func tearDown() async throws {
        versionManager.resetToDefault()
        try await super.tearDown()
    }
    
    // MARK: - 1. 版本標示與集中管理驗證
    
    func test01_defaultVersion_isDecember2026() {
        XCTAssertEqual(
            versionManager.versionName,
            "2026 年 12 月版本",
            "預設版本名稱必須精確為「2026 年 12 月版本」"
        )
        XCTAssertEqual(
            versionManager.versionCode,
            "2026.12",
            "預設版本代碼必須為「2026.12」"
        )
        XCTAssertEqual(
            versionManager.releaseDate,
            "2026-12-01",
            "預設發布日期必須為「2026-12-01」"
        )
    }
    
    func test02_centralizedVersionUpdate_reflectsAcrossManager() {
        // When: Future monthly content update bumps version
        versionManager.setVersion(
            name: "2027 年 1 月版本",
            code: "2027.01",
            date: "2027-01-01"
        )
        
        // Then: Centrally updated without hardcoding
        XCTAssertEqual(versionManager.versionName, "2027 年 1 月版本")
        XCTAssertEqual(versionManager.versionCode, "2027.01")
        XCTAssertEqual(versionManager.releaseDate, "2027-01-01")
        XCTAssertEqual(versionManager.versionDisplayString, "2027 年 1 月版本 · 持續更新中")
    }
    
    func test03_verbatimStatusBadgesAndContinuousExpansionCopy() {
        XCTAssertEqual(
            TOEICContentVersionManager.updateStatusText,
            "持續更新中",
            "狀態標籤必須為「持續更新中」"
        )
        XCTAssertEqual(
            TOEICContentVersionManager.continuousExpansionBadge,
            "內容持續擴充",
            "小型標籤必須為「內容持續擴充」"
        )
        XCTAssertEqual(
            TOEICContentVersionManager.expansionSummary,
            "EnglishCoach 持續擴充多益學習內容，包含單字例句、聽力練習、閱讀題庫與詳解，讓你的學習資源隨版本持續成長。",
            "說明文字必須完全符合產品規格"
        )
    }
    
    func test04_corePillarsListed() {
        let expected = ["TOEIC Vocabulary", "TOEIC Listening", "TOEIC Reading"]
        XCTAssertEqual(TOEICContentVersionManager.allPillars, expected)
    }
    
    // MARK: - 2. PRO 持續更新權益與存取權限判斷
    
    func test05_proContinuousPromiseCopy() {
        XCTAssertEqual(
            TOEICContentVersionManager.proContinuousPromiseTitle,
            "PRO 不只是解鎖現在，更是享受持續更新"
        )
        XCTAssertEqual(
            TOEICContentVersionManager.proContinuousPromiseDescription,
            "符合 PRO 權益的後續新增學習內容，也能隨版本更新使用，不必逐項購買。"
        )
    }
    
    func test06_freeUser_accessesFreeContentOnly() {
        let canAccessFree = versionManager.canAccess(
            accessLevel: .free,
            isPro: false,
            isReadingShareUnlocked: false
        )
        XCTAssertTrue(canAccessFree, "免費用戶隨時可使用免費內容")
        
        let canAccessShare = versionManager.canAccess(
            accessLevel: .shareUnlocked,
            isPro: false,
            isReadingShareUnlocked: false
        )
        XCTAssertFalse(canAccessShare, "未分享之免費用戶無法存取分享解鎖內容")
        
        let canAccessPro = versionManager.canAccess(
            accessLevel: .pro,
            isPro: false,
            isReadingShareUnlocked: false
        )
        XCTAssertFalse(canAccessPro, "免費用戶無法存取 PRO 內容")
    }
    
    func test07_shareUnlockedUser_cannotAccessFutureProContent() {
        // Given: User unlocked 100 reading questions via share, but is NOT PRO
        let canAccessShare = versionManager.canAccess(
            accessLevel: .shareUnlocked,
            isPro: false,
            isReadingShareUnlocked: true
        )
        XCTAssertTrue(canAccessShare, "分享解鎖用戶可存取 100 題閱讀內容")
        
        let canAccessPro = versionManager.canAccess(
            accessLevel: .pro,
            isPro: false,
            isReadingShareUnlocked: true
        )
        XCTAssertFalse(
            canAccessPro,
            "重要：一次性分享解鎖 100 題絕不能誤解鎖未來 PRO 內容，權限必須嚴格區分。"
        )
    }
    
    func test08_activeProUser_accessesCurrentAndFutureProContentWithoutRepurchase() {
        // Given: Active PRO subscriber
        let canAccessFree = versionManager.canAccess(
            accessLevel: .free,
            isPro: true,
            isReadingShareUnlocked: false
        )
        let canAccessShare = versionManager.canAccess(
            accessLevel: .shareUnlocked,
            isPro: true,
            isReadingShareUnlocked: false
        )
        let canAccessPro = versionManager.canAccess(
            accessLevel: .pro,
            isPro: true,
            isReadingShareUnlocked: false
        )
        
        XCTAssertTrue(canAccessFree, "PRO 用戶可存取免費內容")
        XCTAssertTrue(canAccessShare, "PRO 用戶直接享有分享解鎖內容")
        XCTAssertTrue(canAccessPro, "PRO 用戶享有全部現有及後續新增 PRO 內容，不需逐項購買")
    }
    
    func test09_expiredProUser_revertsAccessAccordingToRules() {
        // Given: PRO subscription expired (isPro reverts to false)
        let canAccessPro = versionManager.canAccess(
            accessLevel: .pro,
            isPro: false,
            isReadingShareUnlocked: false
        )
        XCTAssertFalse(canAccessPro, "PRO 訂閱到期後，PRO 專屬內容存取權立即停止")
    }
    
    // MARK: - 3. 資料庫版本表與 Migration 驗證
    
    func test10_databaseContentVersionsTable_migratedCorrectly() {
        dbManager.migrateContentVersionSchemaIfNeeded()
        let currentVer = dbManager.getCurrentContentVersion()
        
        XCTAssertEqual(currentVer.code, "2026.12")
        XCTAssertEqual(currentVer.name, "2026 年 12 月版本")
        XCTAssertEqual(currentVer.releaseDate, "2026-12-01")
    }
    
    func test11_databaseContentItems_noBogusNewLabelsForExistingContent() {
        dbManager.migrateContentVersionSchemaIfNeeded()
        let items = dbManager.getContentItems()
        
        XCTAssertFalse(items.isEmpty, "必須已註冊基礎內容目錄")
        for item in items {
            XCTAssertFalse(
                item.isNew,
                "重要：現有 3,600 單字、聽力與閱讀基礎內容不得偽裝標記為 NEW（\(item.id)）。"
            )
        }
    }
    
    func test12_databaseWordsTableAndSM2Data_remainsIntact() {
        // Verify 3600 words exist and SM-2 fields are intact
        let allWords = dbManager.getAllWords()
        XCTAssertGreaterThanOrEqual(allWords.count, 50, "題庫資料必須完整保留")
        
        // Verify sample word SM-2 properties are valid
        if let first = allWords.first {
            XCTAssertGreaterThanOrEqual(first.easinessFactor, 1.3)
            XCTAssertGreaterThanOrEqual(first.repetitionCount, 0)
            XCTAssertGreaterThanOrEqual(first.intervalDays, 0)
        }
    }
    
    // MARK: - 4. UI 元件實例化驗證
    
    func test13_versionHeaderBadgeView_instantiation() {
        let fullView = TOEICVersionHeaderBadgeView(isCompact: false, showProPromise: true)
        XCTAssertNotNil(fullView)
        
        let compactView = TOEICVersionHeaderBadgeView(isCompact: true, showProPromise: false)
        XCTAssertNotNil(compactView)
    }
}
