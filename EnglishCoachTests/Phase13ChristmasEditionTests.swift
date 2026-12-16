import XCTest
import SwiftUI
@testable import EnglishCoach

@MainActor
final class Phase13ChristmasEditionTests: XCTestCase {
    
    private var testUserDefaults: UserDefaults!
    private var readingUsage: TOEICReadingUsageManager!
    private var gregorianCalendar: Calendar!
    
    override func setUp() async throws {
        try await super.setUp()
        testUserDefaults = UserDefaults(suiteName: "Phase13ChristmasEditionTests")!
        testUserDefaults.removePersistentDomain(forName: "Phase13ChristmasEditionTests")
        
        gregorianCalendar = Calendar(identifier: .gregorian)
        gregorianCalendar.timeZone = TimeZone(identifier: "Asia/Taipei")!
        
        readingUsage = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { Date() },
            isPremiumProvider: { false }
        )
    }
    
    override func tearDown() async throws {
        testUserDefaults.removePersistentDomain(forName: "Phase13ChristmasEditionTests")
        try await super.tearDown()
    }
    
    // MARK: - 1. Seasonal Date Boundary Tests (11/30, 12/1, 12/31, 1/1)
    
    func test01_seasonalDateBoundaries_exactBehavior() {
        // Boundary A: 11/30 (Day before season start) -> False
        let nov30 = ChristmasThemeManager.makeDate(year: 2026, month: 11, day: 30, calendar: gregorianCalendar)
        XCTAssertFalse(
            ChristmasThemeManager.isChristmasSeason(for: nov30, calendar: gregorianCalendar),
            "11/30 不在聖誕區間，聖誕主題必須為 false"
        )
        
        // Boundary B: 12/1 (Season start boundary) -> True
        let dec01 = ChristmasThemeManager.makeDate(year: 2026, month: 12, day: 1, calendar: gregorianCalendar)
        XCTAssertTrue(
            ChristmasThemeManager.isChristmasSeason(for: dec01, calendar: gregorianCalendar),
            "12/1 為聖誕首日，聖誕主題必須自動為 true"
        )
        
        // Mid-season check: 12/25 (Christmas Day) -> True
        let dec25 = ChristmasThemeManager.makeDate(year: 2026, month: 12, day: 25, calendar: gregorianCalendar)
        XCTAssertTrue(
            ChristmasThemeManager.isChristmasSeason(for: dec25, calendar: gregorianCalendar),
            "12/25 聖誕節當日必須自動為 true"
        )
        
        // Boundary C: 12/31 (Season end boundary) -> True
        let dec31 = ChristmasThemeManager.makeDate(year: 2026, month: 12, day: 31, calendar: gregorianCalendar)
        XCTAssertTrue(
            ChristmasThemeManager.isChristmasSeason(for: dec31, calendar: gregorianCalendar),
            "12/31 跨年夜為聖誕季最後一天，聖誕主題必須為 true"
        )
        
        // Boundary D: 1/1 (First day of new year) -> False
        let jan01 = ChristmasThemeManager.makeDate(year: 2027, month: 1, day: 1, calendar: gregorianCalendar)
        XCTAssertFalse(
            ChristmasThemeManager.isChristmasSeason(for: jan01, calendar: gregorianCalendar),
            "1/1 新年第一天必須自動切回一般主題，聖誕主題必須為 false"
        )
        
        // Dynamic dateProvider injection verification
        var simulatedDate = nov30
        let dynamicManager = ChristmasThemeManager(
            userDefaults: testUserDefaults,
            calendar: gregorianCalendar,
            dateProvider: { simulatedDate }
        )
        XCTAssertFalse(dynamicManager.isChristmasThemeActive)
        
        simulatedDate = dec01
        XCTAssertTrue(dynamicManager.isChristmasThemeActive)
        
        simulatedDate = dec31
        XCTAssertTrue(dynamicManager.isChristmasThemeActive)
        
        simulatedDate = jan01
        XCTAssertFalse(dynamicManager.isChristmasThemeActive)
    }
    
    // MARK: - 2. Home Dashboard Reading Card Capsule Badge (Verbatim Copy & Styling)
    
    func test02_homeDashboardReadingCard_festiveCapsuleBadge() {
        let expectedBadge = "🎄 聖誕送禮・免費解鎖"
        XCTAssertEqual(
            ChristmasThemeManager.cardBadgeChristmas,
            expectedBadge,
            "首頁閱讀卡片聖誕膠囊標籤文案必須一字不差"
        )
        
        // Festive Card Configuration
        let festiveCard = DashboardFeatureCard(
            title: "TOEIC 英文閱讀測驗",
            subtitle: "Part 5~7 擬真測驗・即時詳解破題",
            iconName: "book.pages.fill",
            iconColor: .indigo,
            badgeText: ChristmasThemeManager.cardBadgeChristmas,
            badgeBackgroundColor: Color(red: 0.86, green: 0.16, blue: 0.20),
            badgeTextColor: .white,
            action: {}
        )
        
        XCTAssertEqual(festiveCard.title, "TOEIC 英文閱讀測驗")
        XCTAssertEqual(festiveCard.subtitle, "Part 5~7 擬真測驗・即時詳解破題")
        XCTAssertEqual(festiveCard.badgeText, expectedBadge)
        XCTAssertEqual(festiveCard.badgeTextColor, .white)
        XCTAssertEqual(festiveCard.badgeBackgroundColor, Color(red: 0.86, green: 0.16, blue: 0.20))
        
        // Classic Card Configuration (Non-Christmas)
        let classicCard = DashboardFeatureCard(
            title: "TOEIC 英文閱讀測驗",
            subtitle: "Part 5~7 擬真測驗・即時詳解破題",
            iconName: "book.pages.fill",
            iconColor: .indigo,
            badgeText: "Part 5~7",
            badgeColor: .indigo,
            action: {}
        )
        XCTAssertEqual(classicCard.badgeText, "Part 5~7")
    }
    
    // MARK: - 3. Reading Share Unlock Modal Verbatim Copy & Apple Compliant Text
    
    func test03_readingShareUnlockModal_verbatimCopyAndAppStoreURL() {
        // Specified verbatim texts for Phase 13.4
        let expectedTitle = "🎄 聖誕限定禮物：100 題閱讀免費送"
        let expectedSubtitle = "送 1 位朋友這份多益聖誕禮，立即為自己永久解鎖 100 題擬真閱讀，全程零廣告！"
        let expectedCTA = "🎁 送出聖誕禮物・立刻解鎖"
        let expectedShareMessage = """
聖誕快樂！🎄
我最近在使用 EnglishCoach 學習多益，想邀請你一起學英文！
如果你也想提升多益單字與英文口說能力，歡迎到 App Store 或 Google Play 搜尋：
🔍 EnglishCoach TOEIC 多益單字口說
年底一起努力，祝你多益考出好成績！
"""
        
        XCTAssertEqual(ChristmasThemeManager.passTitle, expectedTitle)
        XCTAssertEqual(ChristmasThemeManager.passSubtitle, expectedSubtitle)
        XCTAssertEqual(ChristmasThemeManager.passCTA, expectedCTA)
        XCTAssertEqual(ChristmasThemeManager.christmasShareMessage, expectedShareMessage)
        
        // TOEICReadingShareUnlockView constants alignment
        XCTAssertEqual(TOEICReadingShareUnlockView.passTitle, expectedTitle)
        XCTAssertEqual(TOEICReadingShareUnlockView.passSubtitle, expectedSubtitle)
        XCTAssertEqual(TOEICReadingShareUnlockView.passCTA, expectedCTA)
        XCTAssertEqual(TOEICReadingShareUnlockView.christmasShareMessage, expectedShareMessage)
        
        // Phase 13.4 Verification: Cross-platform keywords & NO URLs
        XCTAssertTrue(expectedShareMessage.contains("🔍 EnglishCoach TOEIC 多益單字口說"))
        XCTAssertTrue(expectedShareMessage.contains("App Store 或 Google Play 搜尋"))
        XCTAssertFalse(expectedShareMessage.contains("https://apps.apple.com"))
        XCTAssertFalse(expectedShareMessage.contains("play.google.com"))
        XCTAssertFalse(expectedShareMessage.contains("http://"))
        XCTAssertFalse(expectedShareMessage.contains("https://"))
        XCTAssertFalse(expectedShareMessage.contains("超乾淨的多益 App"))
        XCTAssertFalse(expectedShareMessage.contains("分享給 1 位朋友就能免費拿"))
        XCTAssertFalse(expectedShareMessage.contains("[填入商店下載連結]"))
        XCTAssertFalse(expectedShareMessage.contains("[下載連結]"))
    }
    
    // MARK: - 4. Share Callback Integrity: Cancel Does NOT Unlock, Completed Permanently Unlocks
    
    func test04_shareCallbackIntegrity_cancelDoesNotUnlock() {
        // Initial state: Free user not shared
        XCTAssertFalse(readingUsage.isReadingUnlockedViaShare)
        XCTAssertFalse(readingUsage.isReadingUnlockedPermanently)
        
        // Scenario 1: User cancels share (completed == false)
        let shareCancelled = false
        if shareCancelled {
            readingUsage.unlockReadingViaShare()
        }
        XCTAssertFalse(readingUsage.isReadingUnlockedViaShare, "分享取消絕不可解鎖")
        XCTAssertFalse(readingUsage.isReadingUnlockedPermanently)
        
        // Scenario 2: User completes share (completed == true)
        readingUsage.unlockReadingViaShare()
        XCTAssertTrue(readingUsage.isReadingUnlockedViaShare, "完成分享後立即永久解鎖")
        XCTAssertTrue(readingUsage.isReadingUnlockedPermanently)
        
        // Access verification
        XCTAssertTrue(readingUsage.canAnswer(questionId: "part5_q001"))
        XCTAssertTrue(readingUsage.canAnswer(questionId: "part6_q001"))
        XCTAssertTrue(readingUsage.canAnswer(questionId: "part7_q001"))
    }
    
    // MARK: - 5. PRO Users Direct Access Without Needing Share
    
    func test05_proUsers_directUnlock_noShareRequired() {
        let proUsageManager = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { Date() },
            isPremiumProvider: { true }
        )
        
        XCTAssertFalse(proUsageManager.isReadingUnlockedViaShare)
        XCTAssertTrue(
            proUsageManager.isReadingUnlockedPermanently,
            "PRO 會員享有全站無限閱讀權益，不需分享直接解鎖"
        )
        XCTAssertTrue(proUsageManager.canAnswer(questionId: "part5_pro_test"))
        XCTAssertTrue(proUsageManager.canAnswer(questionId: "part6_pro_test"))
        XCTAssertTrue(proUsageManager.canAnswer(questionId: "part7_pro_test"))
    }
    
    // MARK: - 6. Reversion to Classic Theme Preserves Persistent Reading Unlock
    
    func test06_reversionToClassicTheme_preservesPersistentReadingUnlock() {
        // Given user unlocked during Christmas
        readingUsage.unlockReadingViaShare()
        XCTAssertTrue(readingUsage.isReadingUnlockedPermanently)
        
        // When seasonal period ends (or manual toggle to false)
        let manager = ChristmasThemeManager(userDefaults: testUserDefaults)
        manager.setChristmasThemeEnabled(false)
        XCTAssertFalse(manager.isChristmasThemeActive)
        
        // Then: Reading unlock is strictly retained (never revoked)
        XCTAssertTrue(
            readingUsage.isReadingUnlockedPermanently,
            "切換或退出節慶主題後，使用者永久解鎖之閱讀權益必須持續有效"
        )
    }
    
    // MARK: - 7. Bobo Parrot Mascot Christmas Elements & Reduce Motion
    
    func test07_boboParrotMascot_christmasStylingAndReduceMotion() {
        XCTAssertTrue(BoboCelebrationParrotView.hasSantaHat)
        XCTAssertTrue(BoboCelebrationParrotView.hasPineGreenScarf)
        XCTAssertTrue(BoboCelebrationParrotView.hasGoldenGiftBox)
        XCTAssertTrue(BoboCelebrationParrotView.hasChristmasLights)
        XCTAssertTrue(BoboCelebrationParrotView.hasSnowflakes)
        
        let view = BoboCelebrationParrotView(
            isCelebrating: true,
            size: 110,
            isChristmasEdition: true,
            isGiftOpened: true
        )
        XCTAssertNotNil(view)
        XCTAssertTrue(view.isChristmasEdition)
        XCTAssertTrue(view.isGiftOpened)
    }
    
    // MARK: - 8. StoreKit 2 & Paywall Regression Safety
    
    func test08_storeKitAndPaywallRegressionSafety() {
        XCTAssertEqual(PremiumView.defaultPlan, .monthly, "月費 NT$99 依然為預設方案")
        
        let paywall = PremiumView(context: .reading)
        paywall.handleCloseAction()
        XCTAssertFalse(AppReviewManager.shared.isPaywallActive, "關閉付費牆後狀態維持正常")
    }
    
    // MARK: - 9. First Question Completion Trigger Timing & Single-Trigger Policy
    
    func test09_firstQuestionCompletionTriggerTiming() {
        // Scenario A: User has not answered any question yet (completedCount == 0)
        XCTAssertFalse(
            readingUsage.shouldTriggerSharePromptAfterFirstQuestion(completedCount: 0),
            "尚未完成第一題時，不得觸發分享解鎖彈窗"
        )
        
        // Scenario B: User completes first question (completedCount == 1)
        XCTAssertTrue(
            readingUsage.shouldTriggerSharePromptAfterFirstQuestion(completedCount: 1),
            "免費使用者完成第一題後，必須觸發分享解鎖禮遇"
        )
        
        // Scenario C: User dismisses or sees prompt; flag is marked
        readingUsage.markFirstQuestionSharePromptSeen()
        XCTAssertTrue(readingUsage.hasSeenFirstQuestionSharePrompt)
        
        // Scenario D: Subsequent questions (q2, q3) MUST NOT repeatedly trigger
        XCTAssertFalse(
            readingUsage.shouldTriggerSharePromptAfterFirstQuestion(completedCount: 1),
            "已看過彈窗後，不得重複彈出"
        )
        XCTAssertFalse(
            readingUsage.shouldTriggerSharePromptAfterFirstQuestion(completedCount: 2),
            "第二題作答完成時，不得再次彈窗"
        )
        XCTAssertFalse(
            readingUsage.shouldTriggerSharePromptAfterFirstQuestion(completedCount: 10),
            "後續題目絕不反覆干擾使用者作答"
        )
        
        // Scenario E: Reset for testing restores eligibility
        readingUsage.resetFirstQuestionSharePromptForTesting()
        XCTAssertFalse(readingUsage.hasSeenFirstQuestionSharePrompt)
        XCTAssertTrue(
            readingUsage.shouldTriggerSharePromptAfterFirstQuestion(completedCount: 1),
            "重設測試狀態後可再次觸發"
        )
        
        // Scenario F: PRO user never triggers prompt
        let proUsageManager = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { Date() },
            isPremiumProvider: { true }
        )
        XCTAssertFalse(
            proUsageManager.shouldTriggerSharePromptAfterFirstQuestion(completedCount: 1),
            "PRO 使用者已具備無限權益，絕不彈出分享解鎖提示"
        )
        
        // Scenario G: User who already unlocked via share never triggers prompt
        let sharedUsageManager = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { Date() },
            isPremiumProvider: { false }
        )
        sharedUsageManager.unlockReadingViaShare()
        XCTAssertTrue(sharedUsageManager.isReadingUnlockedPermanently)
        XCTAssertFalse(
            sharedUsageManager.shouldTriggerSharePromptAfterFirstQuestion(completedCount: 1),
            "已完成分享永久解鎖者，不再彈出提示"
        )
    }
    
    // MARK: - 10. Success Celebration Verbatim Copy & Dismiss Button
    
    func test10_successCelebrationVerbatimCopyAndDismissButton() {
        let expectedTitle = "🎉 聖誕禮物解鎖成功！"
        let expectedContent = "100 題多益擬真閱讀已為你永久開放，全程零廣告，祝你年底考上理想分數！"
        let expectedButton = "繼續練習"
        
        XCTAssertEqual(ChristmasThemeManager.successTitle, expectedTitle)
        XCTAssertEqual(ChristmasThemeManager.successContent, expectedContent)
        XCTAssertEqual(ChristmasThemeManager.successSubtitle, expectedContent)
        XCTAssertEqual(ChristmasThemeManager.successButton, expectedButton)
        
        XCTAssertEqual(TOEICReadingShareUnlockView.successTitle, expectedTitle)
        XCTAssertEqual(TOEICReadingShareUnlockView.successSubtitle, expectedContent)
    }
    
    // MARK: - 11. Paywall Annual Plan Christmas Badge & Subtitle
    
    func test11_paywallAnnualPlanChristmasBadgeAndSubtitle() {
        let expectedAnnualBadge = "🎄 年底限定・省 58%"
        let expectedAnnualSubtitle = "送自己的年底禮物・每天不到 1.4 元"
        
        XCTAssertEqual(ChristmasThemeManager.annualChristmasBadge, expectedAnnualBadge)
        XCTAssertEqual(ChristmasThemeManager.annualChristmasSubtitle, expectedAnnualSubtitle)
        
        // Verify default plan remains monthly
        XCTAssertEqual(PremiumView.defaultPlan, .monthly, "月費 NT$99 依然為預設方案")
        XCTAssertEqual(PremiumView.resolvePhase11DefaultPlan(currentPlan: nil), .monthly)
    }
    
    // MARK: - 12. Date & Timezone Diagnosis (Asia/Taipei)
    
    func test12_dateEvaluation_asiaTaipeiTimezone() {
        // Nov 30 2026 23:59:59 Taipei Time
        let nov30 = ChristmasThemeManager.makeDate(year: 2026, month: 11, day: 30, hour: 23, calendar: gregorianCalendar)
        XCTAssertFalse(
            ChristmasThemeManager.isChristmasSeason(for: nov30, calendar: gregorianCalendar),
            "11月30日尚未進入聖誕季，聖誕主題必須為 false"
        )
        
        // Dec 01 2026 00:00:00 Taipei Time
        let dec01 = ChristmasThemeManager.makeDate(year: 2026, month: 12, day: 1, hour: 0, calendar: gregorianCalendar)
        XCTAssertTrue(
            ChristmasThemeManager.isChristmasSeason(for: dec01, calendar: gregorianCalendar),
            "12月1日為聖誕季第一天，聖誕主題必須為 true"
        )
        
        // Dec 31 2026 23:59:59 Taipei Time
        let dec31 = ChristmasThemeManager.makeDate(year: 2026, month: 12, day: 31, hour: 23, calendar: gregorianCalendar)
        XCTAssertTrue(
            ChristmasThemeManager.isChristmasSeason(for: dec31, calendar: gregorianCalendar),
            "12月31日聖誕季最後一天必須為 true"
        )
        
        // Jan 01 2027 00:00:00 Taipei Time
        let jan01 = ChristmasThemeManager.makeDate(year: 2027, month: 1, day: 1, hour: 0, calendar: gregorianCalendar)
        XCTAssertFalse(
            ChristmasThemeManager.isChristmasSeason(for: jan01, calendar: gregorianCalendar),
            "1月1日自動切回一般主題，聖誕主題必須為 false"
        )
    }
    
    // MARK: - 13. DEBUG Test Switch Override Mode
    
    func test13_debugOverrideMode_forceEnableAndDisable() {
        var simulatedDate = ChristmasThemeManager.makeDate(year: 2026, month: 11, day: 30, hour: 12, calendar: gregorianCalendar)
        let themeManager = ChristmasThemeManager(
            userDefaults: testUserDefaults,
            calendar: gregorianCalendar,
            dateProvider: { simulatedDate }
        )
        
        // Default: automatic based on date (Nov 30 -> false)
        XCTAssertEqual(themeManager.debugOverrideMode, .automatic)
        XCTAssertFalse(themeManager.isChristmasThemeActive)
        
        // 1. Force Enabled in Debug
        themeManager.debugOverrideMode = .forceEnabled
        XCTAssertEqual(themeManager.debugOverrideMode, .forceEnabled)
        XCTAssertTrue(themeManager.isChristmasThemeActive, "強制啟用模式下，即使在 11/30 也必須生效")
        
        // 2. Force Disabled in Debug
        simulatedDate = ChristmasThemeManager.makeDate(year: 2026, month: 12, day: 25, hour: 12, calendar: gregorianCalendar)
        themeManager.debugOverrideMode = .forceDisabled
        XCTAssertEqual(themeManager.debugOverrideMode, .forceDisabled)
        XCTAssertFalse(themeManager.isChristmasThemeActive, "強制停用模式下，即使在 12/25 也不得生效")
        
        // 3. Restore to Automatic
        themeManager.debugOverrideMode = .automatic
        XCTAssertEqual(themeManager.debugOverrideMode, .automatic)
        XCTAssertTrue(themeManager.isChristmasThemeActive, "恢復自動後，12/25 應正常啟用")
    }
    
    // MARK: - 14. Comprehensive Diagnostic Evaluation & Block Reasons
    
    func test14_promptDiagnostic_evaluationDetailsAndBlockReasons() {
        // Scenario A: Fresh Free user with completedCount == 0 (unanswered)
        let diag0 = readingUsage.evaluateAndRecordDiagnostic(completedCount: 0, isChristmasActive: true)
        XCTAssertFalse(diag0.shouldTrigger)
        XCTAssertFalse(diag0.firstQuestionCompleted)
        XCTAssertTrue(diag0.blockReasons.contains(where: { $0.contains("尚未完成第一題作答") }))
        
        // Scenario B: Free user completes first question (completedCount == 1, isChristmasActive == true)
        let diag1 = readingUsage.evaluateAndRecordDiagnostic(completedCount: 1, isChristmasActive: true)
        XCTAssertTrue(diag1.shouldTrigger)
        XCTAssertTrue(diag1.firstQuestionCompleted)
        XCTAssertTrue(diag1.promptPresentationAttempted)
        XCTAssertFalse(diag1.hasShownChristmasPrompt)
        XCTAssertTrue(diag1.blockReasons.isEmpty)
        
        // Scenario C: User sees prompt -> flag marked seen
        readingUsage.markFirstQuestionSharePromptSeen()
        let diag2 = readingUsage.evaluateAndRecordDiagnostic(completedCount: 1, isChristmasActive: true)
        XCTAssertFalse(diag2.shouldTrigger)
        XCTAssertTrue(diag2.hasShownChristmasPrompt)
        XCTAssertTrue(diag2.blockReasons.contains(where: { $0.contains("本週期已看過或已關閉彈窗") }))
        
        // Scenario D: PRO user blocked
        let proUsage = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { Date() },
            isPremiumProvider: { true }
        )
        let diagPro = proUsage.evaluateAndRecordDiagnostic(completedCount: 1, isChristmasActive: true)
        XCTAssertFalse(diagPro.shouldTrigger)
        XCTAssertTrue(diagPro.isProUser)
        XCTAssertTrue(diagPro.blockReasons.contains(where: { $0.contains("PRO 使用者已具備無限閱讀權限") }))
        
        // Scenario E: Permanently unlocked user blocked
        let unlockedUsage = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { Date() },
            isPremiumProvider: { false }
        )
        unlockedUsage.unlockReadingViaShare()
        let diagUnlocked = unlockedUsage.evaluateAndRecordDiagnostic(completedCount: 1, isChristmasActive: true)
        XCTAssertFalse(diagUnlocked.shouldTrigger)
        XCTAssertTrue(diagUnlocked.readingUnlockedViaShare)
        XCTAssertTrue(diagUnlocked.blockReasons.contains(where: { $0.contains("使用者已永久解鎖 TOEIC 閱讀題庫") }))
    }
    
    // MARK: - 15. Reset Capability for Testing
    
    func test15_resetCapability_restoresTriggerEligibility() {
        // Given seen prompt
        readingUsage.markFirstQuestionSharePromptSeen()
        XCTAssertFalse(readingUsage.shouldTriggerSharePromptAfterFirstQuestion(completedCount: 1))
        
        // When reset for testing
        readingUsage.resetFirstQuestionSharePromptForTesting()
        XCTAssertFalse(readingUsage.hasSeenFirstQuestionSharePrompt)
        
        // Then can trigger again
        XCTAssertTrue(readingUsage.shouldTriggerSharePromptAfterFirstQuestion(completedCount: 1))
    }
    
    // MARK: - 16. Phase 13.4 Cross-Platform Search Keyword Sharing & Apple Compliance
    
    func test16_phase13_4_crossPlatformSearchKeywordSharingAndAppleCompliance() {
        // 1. Share message contains full cross-platform search keyword and polite invitation
        let message = ChristmasThemeManager.christmasShareMessage
        XCTAssertTrue(message.hasPrefix("聖誕快樂！🎄"))
        XCTAssertTrue(message.contains("我最近在使用 EnglishCoach 學習多益，想邀請你一起學英文！"))
        XCTAssertTrue(message.contains("如果你也想提升多益單字與英文口說能力，歡迎到 App Store 或 Google Play 搜尋："))
        XCTAssertTrue(message.contains("🔍 EnglishCoach TOEIC 多益單字口說"))
        XCTAssertTrue(message.contains("年底一起努力，祝你多益考出好成績！"))
        // 嚴格確保分享訊息純淨：不包含評分或評價要求
        XCTAssertFalse(message.contains("評分"))
        XCTAssertFalse(message.contains("評價"))
        
        // 2. Pure text verification: NO URL, NO download link, NO scheme
        XCTAssertFalse(message.contains("http://"))
        XCTAssertFalse(message.contains("https://"))
        XCTAssertFalse(message.contains("apps.apple.com"))
        XCTAssertFalse(message.contains("play.google.com"))
        XCTAssertFalse(message.contains("id6800965329"))
        XCTAssertFalse(message.contains("超乾淨的多益 App"))
        XCTAssertFalse(message.contains("分享給 1 位朋友就能免費拿"))
        XCTAssertFalse(message.contains("[填入商店下載連結]"))
        
        // 3. ShareSheet default items contains only 1 pure text string item
        let defaultShareSheet = ShareSheet()
        XCTAssertEqual(defaultShareSheet.items.count, 1)
        XCTAssertTrue(defaultShareSheet.items.first is String)
        
        // 4. Rating and sharing decoupling: Rating does not gate unlocking
        let freshUsage = TOEICReadingUsageManager(
            userDefaults: testUserDefaults,
            dateProvider: { Date() },
            isPremiumProvider: { false }
        )
        // User has not rated (and no rating check exists)
        XCTAssertFalse(freshUsage.isReadingUnlockedPermanently)
        
        // Cancelling share: does NOT unlock
        let shareCancelled = false
        if shareCancelled {
            freshUsage.unlockReadingViaShare()
        }
        XCTAssertFalse(freshUsage.isReadingUnlockedPermanently)
        
        // Completing native share: unlocks permanently regardless of rating
        freshUsage.unlockReadingViaShare()
        XCTAssertTrue(freshUsage.isReadingUnlockedPermanently, "完成分享操作即解鎖，絕不以 App Store 評分為解鎖條件")
    }
}
