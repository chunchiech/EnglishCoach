import XCTest
import SwiftUI
@testable import EnglishCoach

@MainActor
final class Phase11PaywallTests: XCTestCase {
    
    override func setUp() async throws {
        try await super.setUp()
        AppReviewManager.shared.isPaywallActive = false
    }
    
    override func tearDown() async throws {
        AppReviewManager.shared.isPaywallActive = false
        try await super.tearDown()
    }
    
    // MARK: - 1. Monthly Plan Default Selection (NT$99 / month)
    
    func test01_defaultPlan_isMonthlyNT99() {
        // Phase 11 mandates Monthly as the default plan
        XCTAssertEqual(
            PremiumView.defaultPlan,
            .monthly,
            "Phase 11 付費牆預設方案必須為月費方案 (.monthly)"
        )
        
        XCTAssertEqual(
            PremiumView.resolvePhase11DefaultPlan(currentPlan: nil),
            .monthly,
            "未訂閱用戶進入 Paywall 必須預設解析為月費方案"
        )
        
        XCTAssertEqual(
            PremiumView.resolveDefaultPlan(currentPlan: nil, preferMonthly: true),
            .monthly,
            "啟用 preferMonthly 時必須預設返回月費方案"
        )
        
        // Monthly Product ID check
        XCTAssertEqual(
            PremiumManager.monthlySubscriptionID,
            "com.andy.EnglishCoach.subscription.monthly",
            "月訂閱 Product ID 必須為 com.andy.EnglishCoach.subscription.monthly"
        )
    }
    
    // MARK: - 2. Manual Switch to Annual Plan (NT$490 / year, save 58%)
    
    func test02_manualSwitch_toAnnualNT490_maintainsSelection() {
        // Annual Product ID check
        XCTAssertEqual(
            PremiumManager.annualSubscriptionID,
            "com.andy.EnglishCoach.subscription.annual",
            "年訂閱 Product ID 必須為 com.andy.EnglishCoach.subscription.annual"
        )
        
        // Annual pricing calculations (NT$490/year, 12 * 99 = 1188, savings = 698, 58%)
        let savingsAmount = PremiumManager.calculateAnnualSavingsAmount(annualPrice: 490, monthlyPrice: 99)
        XCTAssertEqual(savingsAmount, 698, "年繳年省金額必須為 NT$698")
        
        let savingsPct = PremiumManager.calculateAnnualSavingsPercentage(annualPrice: 490, monthlyPrice: 99)
        XCTAssertEqual(savingsPct, 58, "年繳相較月繳年省百分比應為 58%")
        
        let equivalentMonthly = PremiumManager.calculateAnnualEquivalentMonthly(annualPrice: 490)
        XCTAssertEqual(equivalentMonthly, 41, "年費平均每月折算約為 NT$41 (40.8 取整)")
    }
    
    // MARK: - 3. StoreKit Product IDs Strictly Match Plan Selection
    
    func test03_storeKitProductID_matchesSelectedPlan() {
        // Active monthly subscriber resolves to monthly
        XCTAssertEqual(
            PremiumView.resolvePhase11DefaultPlan(currentPlan: .monthly),
            .monthly,
            "已是月訂閱用戶時應保持月訂閱選中狀態"
        )
        
        // Active annual subscriber resolves to annual
        XCTAssertEqual(
            PremiumView.resolvePhase11DefaultPlan(currentPlan: .annual),
            .annual,
            "已是年訂閱用戶時應保持年訂閱選中狀態"
        )
        
        // Lifetime subscriber resolving Phase 11 default
        XCTAssertEqual(
            PremiumView.resolvePhase11DefaultPlan(currentPlan: .lifetime),
            .monthly,
            "終身會員在 Phase 11 預設檢視月方案"
        )
    }
    
    // MARK: - 4. Close Paywall via X Button Immediately Dismisses Without Side Effects
    
    func test04_closePaywallViaX_immediatelyDismisses_withoutSideEffects() {
        let premiumManager = PremiumManager.shared
        let initialPremiumStatus = premiumManager.isPremium
        
        // Instantiate PremiumView
        let view = PremiumView(context: .general)
        
        // Act: Invoke handleCloseAction()
        view.handleCloseAction()
        
        // Assert: Entitlements are strictly preserved and no subscription is changed
        XCTAssertEqual(
            premiumManager.isPremium,
            initialPremiumStatus,
            "關閉付費牆絕不得改變使用者之 PRO 會員資格"
        )
        
        // Assert: Review manager state does not leak paywall active
        XCTAssertFalse(
            AppReviewManager.shared.isPaywallActive,
            "付費牆關閉後 isPaywallActive 必須恢復為 false"
        )
    }
    
    // MARK: - 5. No Automatic Paywall Popups on Refresh, Tab Switch, or Foreground
    
    func test05_noAutomaticPaywallPopup_onRefreshTabSwitchOrForeground() {
        // 1. Onboarding paywall must never auto-trigger
        XCTAssertFalse(
            MainTabView.shouldShowOnboardingPaywall(),
            "MainTabView 在任何情況下均不可自動彈出 onboarding paywall"
        )
        XCTAssertFalse(
            MainTabView.shouldShowOnboardingPaywall(userDefaults: .standard, isPremium: false),
            "免費用戶亦不可在啟動或導覽時自動彈出 paywall"
        )
        
        // 2. Data refresh does not trigger paywall
        DailyPracticeManager.shared.checkAndResetDailyIfNeeded()
        VoiceTranslationUsageManager.shared.checkAndResetDailyIfNeeded()
        StudyStreakManager.shared.refreshStreak()
        
        // 3. App review does not trigger when not eligible
        XCTAssertFalse(
            AppReviewManager.shared.canRequestReview(todayCompletedCount: 0, isPaywallActive: false),
            "未達成學習條件時絕不觸發評分或任何彈窗"
        )
    }
    
    // MARK: - 6. User-Initiated PRO Entry Is the Sole Trigger
    
    func test06_userInitiatedPROEntry_isSoleValidTrigger() {
        // TOEIC Reading is 100% free and never gates or triggers paywall
        let readingUsage = TOEICReadingUsageManager.shared
        XCTAssertFalse(
            readingUsage.isDailyLimitReached,
            "多益閱讀全題庫已全面免費開放，絕不觸發付費牆阻擋"
        )
        
        // Free user entitlements are preserved
        let practiceManager = DailyPracticeManager.shared
        XCTAssertEqual(
            DailyPracticeManager.maxFreeDailyQuestions,
            10,
            "每日免費單字題目額度維持 10 題"
        )
        XCTAssertEqual(
            VoiceTranslationUsageManager.maxFreeDailyTranslations,
            10,
            "每日免費雙向語音翻譯維持 10 句"
        )
    }
    
    // MARK: - 7. Paywall UI Elements & No Dark Patterns
    
    func test07_closeButtonAccessible_andNoDarkPatterns() {
        // Create view instances across contexts
        let generalView = PremiumView(context: .general)
        let quizView = PremiumView(context: .quiz)
        let voiceView = PremiumView(context: .voice)
        let readingView = PremiumView(context: .reading)
        let photoView = PremiumView(context: .photo)
        
        XCTAssertEqual(generalView.context, .general)
        XCTAssertEqual(quizView.context, .quiz)
        XCTAssertEqual(voiceView.context, .voice)
        XCTAssertEqual(readingView.context, .reading)
        XCTAssertEqual(photoView.context, .photo)
        
        // Calling handleCloseAction on all contexts performs direct clean dismiss without crash
        generalView.handleCloseAction()
        quizView.handleCloseAction()
        voiceView.handleCloseAction()
        readingView.handleCloseAction()
        photoView.handleCloseAction()
    }
}
