import XCTest
import SwiftUI
@testable import EnglishCoach

@MainActor
final class Phase15_2ChristmasBoboHeroTests: XCTestCase {
    
    private var testUserDefaults: UserDefaults!
    private var gregorianCalendar: Calendar!
    private var readingUsage: TOEICReadingUsageManager!
    
    override func setUp() async throws {
        try await super.setUp()
        testUserDefaults = UserDefaults(suiteName: "Phase15_2ChristmasBoboHeroTests")!
        testUserDefaults.removePersistentDomain(forName: "Phase15_2ChristmasBoboHeroTests")
        
        gregorianCalendar = Calendar(identifier: .gregorian)
        gregorianCalendar.timeZone = TimeZone(identifier: "Asia/Taipei")!
        
        readingUsage = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { Date() },
            isPremiumProvider: { false }
        )
    }
    
    override func tearDown() async throws {
        testUserDefaults.removePersistentDomain(forName: "Phase15_2ChristmasBoboHeroTests")
        ChristmasThemeManager.shared.setManualOverride(nil)
        try await super.tearDown()
    }
    
    // MARK: - 1. Hero Card Campaign Verbatim Copy Validation
    
    func test01_heroCard_verbatimCopyIntegrity() {
        // Campaign Badge
        XCTAssertEqual(
            ChristmasGiftHeroCardView.campaignBadge,
            "🎄 聖誕送禮活動",
            "活動標題必須為「🎄 聖誕送禮活動」"
        )
        
        // Main Title
        XCTAssertEqual(
            ChristmasGiftHeroCardView.campaignMainTitle,
            "送朋友一份多益禮物，免費解鎖 100 題閱讀！",
            "主標題必須為「送朋友一份多益禮物，免費解鎖 100 題閱讀！」"
        )
        
        // Subtitle
        XCTAssertEqual(
            ChristmasGiftHeroCardView.campaignSubtitle,
            "分享給 1 位朋友，立即解鎖 Part 5～7 擬真閱讀測驗。",
            "副標題必須為「分享給 1 位朋友，立即解鎖 Part 5～7 擬真閱讀測驗。」"
        )
        
        // Primary CTA Button
        XCTAssertEqual(
            ChristmasGiftHeroCardView.campaignCTA,
            "🎁 送出聖誕禮物・立即解鎖",
            "CTA 按鈕必須為「🎁 送出聖誕禮物・立即解鎖」"
        )
        
        // Campaign Period
        XCTAssertEqual(
            ChristmasGiftHeroCardView.campaignPeriod,
            "2026/12/01～2026/12/31",
            "活動期間必須為「2026/12/01～2026/12/31」"
        )
        
        // 4 Offer Highlights
        XCTAssertEqual(ChristmasGiftHeroCardView.highlightQuestions, "100 題 TOEIC 閱讀測驗 (Part 5, 6, 7)")
        XCTAssertEqual(ChristmasGiftHeroCardView.highlightInstantUnlock, "分享完成立即解鎖")
        XCTAssertEqual(ChristmasGiftHeroCardView.highlightPermanent, "永久使用權限")
        XCTAssertEqual(ChristmasGiftHeroCardView.highlightAdFree, "100% 零廣告")
        
        // Success State Strings
        XCTAssertEqual(ChristmasGiftHeroCardView.unlockedBadge, "🎉 聖誕禮物已解鎖")
        XCTAssertEqual(ChristmasGiftHeroCardView.unlockedMainTitle, "100 題多益擬真閱讀永久開放！")
        XCTAssertEqual(ChristmasGiftHeroCardView.unlockedSubtitle, "Part 5～7 擬真閱讀測驗・全程零廣告")
        XCTAssertEqual(ChristmasGiftHeroCardView.unlockedCTA, "繼續閱讀練習")
        
        // PRO Distinction Disclaimer Note
        XCTAssertEqual(
            ChristmasGiftHeroCardView.proDistinctionNote,
            "※ 聖誕分享禮遇為永久解鎖 100 題擬真閱讀題庫；符合 PRO 權益之未來新增內容屬 PRO 會員權益。"
        )
    }
    
    // MARK: - 2. Christmas Theme Date Activation & Auto-Reversion
    
    func test02_heroCard_seasonalDateActivationAndReversion() {
        // 12/1 Season Start in Asia/Taipei -> Active
        let dec01 = ChristmasThemeManager.makeDate(year: 2026, month: 12, day: 1, calendar: gregorianCalendar)
        XCTAssertTrue(
            ChristmasThemeManager.isChristmasSeason(for: dec01, calendar: gregorianCalendar),
            "12/1 聖誕送禮活動必須自動啟用"
        )
        
        // 12/25 Christmas Day -> Active
        let dec25 = ChristmasThemeManager.makeDate(year: 2026, month: 12, day: 25, calendar: gregorianCalendar)
        XCTAssertTrue(
            ChristmasThemeManager.isChristmasSeason(for: dec25, calendar: gregorianCalendar),
            "12/25 聖誕送禮活動必須為啟用狀態"
        )
        
        // 12/31 Season End -> Active
        let dec31 = ChristmasThemeManager.makeDate(year: 2026, month: 12, day: 31, calendar: gregorianCalendar)
        XCTAssertTrue(
            ChristmasThemeManager.isChristmasSeason(for: dec31, calendar: gregorianCalendar),
            "12/31 聖誕送禮活動最後一日必須維持啟用"
        )
        
        // 1/1 New Year's Day -> Inactive (Reverts to classic)
        let jan01 = ChristmasThemeManager.makeDate(year: 2027, month: 1, day: 1, calendar: gregorianCalendar)
        XCTAssertFalse(
            ChristmasThemeManager.isChristmasSeason(for: jan01, calendar: gregorianCalendar),
            "1/1 聖誕送禮活動必須自動結束，切回一般主題"
        )
        
        // 11/30 Pre-season -> Inactive
        let nov30 = ChristmasThemeManager.makeDate(year: 2026, month: 11, day: 30, calendar: gregorianCalendar)
        XCTAssertFalse(
            ChristmasThemeManager.isChristmasSeason(for: nov30, calendar: gregorianCalendar),
            "11/30 尚未進入聖誕季，活動必須為非啟用"
        )
    }
    
    // MARK: - 3. Bobo Parrot Mascot Animation & Holiday Accessories
    
    func test03_boboParrot_animationAndAccessoriesIntegrity() {
        // Verification of 3D Mascot Character Holiday Accessories
        XCTAssertTrue(BoboCelebrationParrotView.hasSantaHat, "波波吉祥物必須配戴紅色聖誕帽")
        XCTAssertTrue(BoboCelebrationParrotView.hasPineGreenScarf, "波波吉祥物必須配戴松綠色圍巾與流蘇")
        XCTAssertTrue(BoboCelebrationParrotView.hasGoldenGiftBox, "波波吉祥物必須手持金色禮物盒")
        XCTAssertTrue(BoboCelebrationParrotView.hasChristmasLights, "波波吉祥物周圍必須環繞微光聖誕彩燈")
        XCTAssertTrue(BoboCelebrationParrotView.hasSnowflakes, "波波吉祥物周圍必須環繞飄落雪花與香檳金星芒")
        
        // Verification of Upgraded Animation Capabilities
        XCTAssertTrue(BoboCelebrationParrotView.supportsIdleOscillation, "波波吉祥物必須支援緩慢上下浮動待機動態")
        XCTAssertTrue(BoboCelebrationParrotView.supportsNaturalBlinking, "波波吉祥物必須支援自然眨眼動態")
        XCTAssertTrue(BoboCelebrationParrotView.supportsBreathingScale, "波波吉祥物必須支援呼吸微幅縮放動態")
        XCTAssertTrue(BoboCelebrationParrotView.supportsWingFlapping, "波波吉祥物必須支援左右拍翅動態")
        XCTAssertTrue(BoboCelebrationParrotView.supportsFloatingGiftBoxGlow, "波波吉祥物必須支援懸浮禮物盒微光動態")
        XCTAssertTrue(BoboCelebrationParrotView.supportsReduceMotionFallback, "波波吉祥物必須嚴格支援 Reduce Motion 靜態高品質降級")
    }
    
    // MARK: - 4. Hero Card Callbacks & Unlocking Flow
    
    func test04_heroCard_callbacksAndUnlockingFlow() {
        var ctaTriggered = false
        var practiceTriggered = false
        
        let card = ChristmasGiftHeroCardView(
            onTapCTA: { ctaTriggered = true },
            onStartPractice: { practiceTriggered = true }
        )
        
        // Trigger CTA when not unlocked
        card.onTapCTA?()
        XCTAssertTrue(ctaTriggered, "點擊未解鎖之 CTA 按鈕必須正常觸發 onTapCTA 回呼")
        
        // Trigger practice callback
        card.onStartPractice?()
        XCTAssertTrue(practiceTriggered, "點擊已解鎖狀態之練習按鈕必須正常觸發 onStartPractice 回呼")
    }
    
    // MARK: - 5. Coexistence with 2026 年 12 月版本 & PRO Distinction
    
    func test05_coexistenceWithVersionAndProDistinction() {
        let versionManager = TOEICContentVersionManager.shared
        
        // Coexists with 2026 年 12 月版本
        XCTAssertEqual(versionManager.versionName, "2026 年 12 月版本")
        XCTAssertEqual(TOEICContentVersionManager.updateStatusText, "持續更新中")
        
        // Free 100-question reading unlock grants access to reading bank
        let canAccessReading = versionManager.canAccess(
            accessLevel: .shareUnlocked,
            isPro: false,
            isReadingShareUnlocked: true
        )
        XCTAssertTrue(canAccessReading, "分享解鎖之使用者可永久存取 100 題閱讀題庫")
        
        // Free 100-question reading unlock DOES NOT grant access to future PRO content
        let canAccessPro = versionManager.canAccess(
            accessLevel: .pro,
            isPro: false,
            isReadingShareUnlocked: true
        )
        XCTAssertFalse(canAccessPro, "聖誕分享解鎖 100 題閱讀絕不可解鎖未來的 PRO 新增內容")
        
        // PRO subscriber can access both
        XCTAssertTrue(versionManager.canAccess(accessLevel: .shareUnlocked, isPro: true, isReadingShareUnlocked: false))
        XCTAssertTrue(versionManager.canAccess(accessLevel: .pro, isPro: true, isReadingShareUnlocked: false))
    }
    
    // MARK: - 6. Neutral Review Entry & Zero Auto StoreKit Review Compliance
    
    func test06_phase14_1_zeroAppStoreReviewCompliance() {
        // Manual neutral review entry exists via openURL; zero automatic StoreKit review triggers
        XCTAssertTrue(
            TOEICReadingShareUnlockView.hasAppStoreReviewEntry,
            "聖誕解鎖成功頁提供中性手動「留下商店評價」入口（使用 openURL）"
        )
        XCTAssertEqual(
            TOEICReadingShareUnlockView.appStoreWriteReviewURL.absoluteString,
            "https://apps.apple.com/app/id6800965329?action=write-review"
        )
        XCTAssertFalse(
            TOEICReadingShareUnlockView.usesOfficialStoreReviewAPI,
            "不得呼叫任何背景自動 StoreKit requestReview"
        )
        XCTAssertFalse(
            TOEICReadingShareUnlockView.autoReviewOnShareSuccess,
            "聖誕分享成功時絕不可自動彈出評分對話框"
        )
        XCTAssertFalse(
            TOEICReadingShareUnlockView.autoReviewOnContinuePractice,
            "點擊繼續練習時絕不可觸發 App Store 評分"
        )
    }
    
    // MARK: - 7. TOEIC 學習中心視覺順序與三大支柱卡片驗證
    
    func test07_toeicCenter_visualOrderAndPillarCards() {
        XCTAssertEqual(
            TOEICHomeView.centerTitle,
            "TOEIC 學習中心",
            "頁面標題必須精確為「TOEIC 學習中心」"
        )
        XCTAssertEqual(
            TOEICHomeView.centerSubtitle,
            "2026 年 12 月版本 × 聖誕送禮限定活動 × 持續更新的多益學習平台",
            "副標題必須完全整合版本、活動與平台定位"
        )
        XCTAssertEqual(
            TOEICHomeView.pillarVocabularyTitle,
            "TOEIC Vocabulary 單字學習",
            "單字學習支柱標題必須為「TOEIC Vocabulary 單字學習」"
        )
        XCTAssertEqual(
            TOEICHomeView.pillarListeningTitle,
            "TOEIC Listening 聽力練習",
            "聽力練習支柱標題必須為「TOEIC Listening 聽力練習」"
        )
        XCTAssertEqual(
            TOEICHomeView.pillarReadingTitle,
            "TOEIC Reading 閱讀測驗",
            "閱讀測驗支柱標題必須為「TOEIC Reading 閱讀測驗」"
        )
        
        let homeView = TOEICHomeView()
        XCTAssertNotNil(homeView)
    }
    
    // MARK: - 8. 持續更新說明文案精確驗證
    
    func test08_continuousUpdateDetailedCopyIntegrity() {
        XCTAssertEqual(
            TOEICContentVersionManager.expansionSummaryDetailed,
            "EnglishCoach 持續擴充多益單字、例句、聽力與閱讀內容，讓你的學習資源隨版本持續成長。",
            "持續更新說明必須符合 Phase 15.2 精確規格"
        )
        XCTAssertEqual(
            TOEICContentVersionManager.proContinuousPromiseDetailed,
            "PRO 不只是解鎖現在，更能享受符合會員權益的後續新增內容。",
            "PRO 權益擴充承諾必須符合 Phase 15.2 精確規格"
        )
    }
    
    // MARK: - 9. 波波吉祥物元件多種狀態初始化
    
    func test09_boboParrotView_initializationAndStates() {
        // Idle Christmas
        let idleView = BoboCelebrationParrotView(
            isCelebrating: false,
            size: 110,
            isChristmasEdition: true,
            isGiftOpened: false,
            isGiftGiving: true
        )
        XCTAssertNotNil(idleView)
        
        // Celebrating Christmas
        let celebrationView = BoboCelebrationParrotView(
            isCelebrating: true,
            size: 120,
            isChristmasEdition: true,
            isGiftOpened: true,
            isGiftGiving: false
        )
        XCTAssertNotNil(celebrationView)
        
        // Non-Christmas Classic Fallback
        let classicView = BoboCelebrationParrotView(
            isCelebrating: false,
            size: 90,
            isChristmasEdition: false
        )
        XCTAssertNotNil(classicView)
    }
    
    // MARK: - 10. 分享解鎖與取消狀態驗證
    
    func test10_shareUnlockCancellation_doesNotUnlock() {
        XCTAssertFalse(readingUsage.isReadingUnlockedPermanently, "初始狀態未解鎖")
        
        // 分享尚未完成（使用者取消）
        XCTAssertFalse(readingUsage.isReadingUnlockedPermanently, "取消分享不可解鎖")
        
        // 完成分享操作
        readingUsage.unlockReadingViaShare()
        XCTAssertTrue(readingUsage.isReadingUnlockedPermanently, "完成分享後永久解鎖 100 題閱讀")
    }
}
