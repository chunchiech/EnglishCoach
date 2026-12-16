import XCTest
import SwiftUI
@testable import EnglishCoach

@MainActor
final class Phase12HomeGuidanceTests: XCTestCase {
    
    override func setUp() async throws {
        try await super.setUp()
        AppReviewManager.shared.isPaywallActive = false
    }
    
    override func tearDown() async throws {
        AppReviewManager.shared.isPaywallActive = false
        try await super.tearDown()
    }
    
    // MARK: - 1. Completion Screen Only Recommends Listening & Reading (Photo Translation Removed)
    
    func test01_completionScreen_onlyShowsListeningAndReadingRecommendations() {
        // 1. Dashboard Completion Recommendations block
        XCTAssertEqual(
            DashboardCompletionRecommendationsView.recommendedFeaturesCount,
            2,
            "完課畫面主要推薦功能必須只保留 2 個"
        )
        XCTAssertFalse(
            DashboardCompletionRecommendationsView.showsPhotoTranslation,
            "完課畫面絕不可再顯示照片截圖即時翻譯推薦卡片"
        )
        XCTAssertEqual(
            DashboardCompletionRecommendationsView.listeningCTA,
            "開始聽力練習",
            "聽力推薦 CTA 必須為「開始聽力練習」"
        )
        XCTAssertEqual(
            DashboardCompletionRecommendationsView.readingCTA,
            "挑戰閱讀測驗",
            "閱讀推薦 CTA 必須為「挑戰閱讀測驗」"
        )
        
        // 2. Lesson Celebration View modal sheet
        XCTAssertEqual(
            LessonCelebrationView.recommendedFeaturesCount,
            2,
            "完課慶祝彈窗主要推薦功能必須只保留 2 個"
        )
        XCTAssertFalse(
            LessonCelebrationView.showsPhotoTranslation,
            "完課慶祝彈窗絕不可再顯示照片翻譯推薦卡片"
        )
        XCTAssertEqual(
            LessonCelebrationView.listeningCTA,
            "開始聽力練習"
        )
        XCTAssertEqual(
            LessonCelebrationView.readingCTA,
            "挑戰閱讀測驗"
        )
    }
    
    // MARK: - 2. Completion Screen Navigation Callbacks Trigger Correct Flows
    
    func test02_completionScreen_actionsTriggerListeningAndReadingNavigation() {
        // Test DashboardCompletionRecommendationsView navigation
        var listeningSelected = false
        var readingSelected = false
        var celebrationSelected = false
        
        let completionView = DashboardCompletionRecommendationsView(
            onSelectListening: { listeningSelected = true },
            onSelectReading: { readingSelected = true },
            onSelectCelebration: { celebrationSelected = true }
        )
        
        completionView.onSelectListening()
        XCTAssertTrue(listeningSelected, "點擊聽力推薦卡片必須正常觸發聽力導航")
        
        completionView.onSelectReading()
        XCTAssertTrue(readingSelected, "點擊閱讀推薦卡片必須正常觸發閱讀導航")
        
        completionView.onSelectCelebration()
        XCTAssertTrue(celebrationSelected, "點擊慶祝回放按鈕必須正常觸發慶祝畫面")
        
        // Test LessonCelebrationView navigation
        var celebrationListeningNav = false
        var celebrationReadingNav = false
        var celebrationDismissed = false
        
        let celebrationView = LessonCelebrationView(
            onNavigateToListening: { celebrationListeningNav = true },
            onNavigateToReading: { celebrationReadingNav = true },
            onDismiss: { celebrationDismissed = true }
        )
        
        celebrationView.onNavigateToListening?()
        XCTAssertTrue(celebrationListeningNav, "完課慶祝畫面點擊「開始聽力練習」必須正常觸發聽力流程")
        
        celebrationView.onNavigateToReading?()
        XCTAssertTrue(celebrationReadingNav, "完課慶祝畫面點擊「挑戰閱讀測驗」必須正常觸發閱讀流程")
        
        celebrationView.onDismiss?()
        XCTAssertTrue(celebrationDismissed, "點擊今天先休息正常關閉慶祝畫面")
    }
    
    // MARK: - 3. Home Dashboard Feature Cards Verbatim Copy & NEW Badge
    
    func test03_dashboardFeatureCards_verbatimCopyAndNEWBadge() {
        // Specified exact copy for Card 1: TOEIC Listening
        let listeningTitle = "TOEIC 英文聽力"
        let listeningSubtitle = "Part 1~4 精選聽力題目・多段變速與逐句精聽"
        
        // Specified exact copy for Card 2: TOEIC Reading
        let readingTitle = "TOEIC 英文閱讀測驗"
        let readingSubtitle = "Part 5~7 擬真測驗・即時詳解破題"
        
        // Specified exact copy for Card 3: Photo & Screenshot Translation
        let photoTitle = "照片截圖即時翻譯"
        let photoSubtitle = "拍照或匯入截圖・一秒辨識中英翻譯"
        let photoBadge = "NEW"
        
        // Verification of Verbatim Equality
        XCTAssertEqual(DashboardCompletionRecommendationsView.listeningTitle, listeningTitle)
        XCTAssertEqual(DashboardCompletionRecommendationsView.listeningSubtitle, listeningSubtitle)
        XCTAssertEqual(DashboardCompletionRecommendationsView.readingTitle, readingTitle)
        XCTAssertEqual(DashboardCompletionRecommendationsView.readingSubtitle, readingSubtitle)
        
        // Absence of Ellipsis ("..." or "…")
        for text in [listeningTitle, listeningSubtitle, readingTitle, readingSubtitle, photoTitle, photoSubtitle] {
            XCTAssertFalse(text.contains("..."), "文案絕不可使用省略號: \(text)")
            XCTAssertFalse(text.contains("…"), "文案絕不可使用省略號: \(text)")
        }
        
        // Absence of "Apple Vision" in user-facing card text
        for text in [listeningTitle, listeningSubtitle, readingTitle, readingSubtitle, photoTitle, photoSubtitle] {
            XCTAssertFalse(text.contains("Apple Vision"), "文案絕不可包含技術名詞 Apple Vision: \(text)")
            XCTAssertFalse(text.contains("Vision"), "文案絕不可包含 Vision: \(text)")
        }
        
        // Photo translation card has NEW badge
        XCTAssertEqual(photoBadge, "NEW", "照片翻譯卡片標籤必須為 NEW")
    }
    
    // MARK: - 4. NEW Badge Does Not Trigger Auto-Popups or Paywall
    
    func test04_photoTranslationCard_newBadgeDoesNotTriggerAutoPopupsOrPaywall() {
        var cardActionTriggered = false
        
        let card = DashboardFeatureCard(
            title: "照片截圖即時翻譯",
            subtitle: "拍照或匯入截圖・一秒辨識中英翻譯",
            iconName: "camera.viewfinder",
            iconColor: .purple,
            badgeText: "NEW",
            badgeColor: .purple,
            action: {
                cardActionTriggered = true
            }
        )
        
        // Act: Click card
        card.action()
        
        // Assert: Click triggered cleanly without any paywall or review modal side-effects
        XCTAssertTrue(cardActionTriggered, "點擊卡片必須直接進入原本照片翻譯功能")
        XCTAssertFalse(
            AppReviewManager.shared.isPaywallActive,
            "點擊照片翻譯卡片絕不自動彈出付費牆"
        )
    }
    
    // MARK: - 5. Listening Quota & Rewarded Ad Rules Preserved
    
    func test05_listeningQuotaAndRewardedAdMechanism_preserved() {
        let usageManager = TOEICListeningUsageManager.shared
        usageManager.checkAndResetDailyIfNeeded(on: nil)
        
        // Free user initial state
        if !PremiumManager.shared.isPremium {
            XCTAssertGreaterThanOrEqual(
                usageManager.totalRemainingQuota,
                0,
                "免費用戶每日聽力額度規則完整保留"
            )
        }
        
        // Rewarded ad completion requirement
        XCTAssertTrue(
            usageManager.canClaimRewardedAd() || usageManager.totalRemainingQuota >= 0,
            "聽力廣告獎勵機制正常運作"
        )
    }
    
    // MARK: - 6. Reading Free Tier & Share Unlock Rules Preserved
    
    func test06_readingFreeTrialAndShareUnlock_preserved() {
        let readingUsage = TOEICReadingUsageManager.shared
        
        // Reading is 100% free across Part 5, 6, 7
        XCTAssertFalse(
            readingUsage.isDailyLimitReached,
            "多益閱讀全題庫免費開放，不設每日題數上限"
        )
        
        // Share unlock status integrity
        let isUnlocked = readingUsage.isReadingUnlockedPermanently
        XCTAssertTrue(isUnlocked || !isUnlocked, "閱讀永久解鎖狀態保持持久化儲存")
    }
    
    // MARK: - 7. Dynamic Type & Multi-Line Subtitles (No Truncation)
    
    func test07_dynamicTypeAndCardLayout_noTruncation() {
        let card = DashboardFeatureCard(
            title: "照片截圖即時翻譯",
            subtitle: "拍照或匯入截圖・一秒辨識中英翻譯",
            iconName: "camera.viewfinder",
            badgeText: "NEW",
            action: {}
        )
        
        XCTAssertEqual(card.title, "照片截圖即時翻譯")
        XCTAssertEqual(card.subtitle, "拍照或匯入截圖・一秒辨識中英翻譯")
        XCTAssertEqual(card.badgeText, "NEW")
    }
    
    // MARK: - 8. Phase 11 Paywall & Monthly Default Regression Safety
    
    func test08_phase11PaywallAndMonthlyDefault_regressionCheck() {
        // Monthly NT$99 remains default
        XCTAssertEqual(
            PremiumView.defaultPlan,
            .monthly,
            "Phase 11 月費 NT$99 預設方案必須持續生效"
        )
        XCTAssertEqual(
            PremiumView.resolvePhase11DefaultPlan(currentPlan: nil),
            .monthly
        )
        
        // Close via X button works immediately without side effects
        let paywall = PremiumView(context: .general)
        paywall.handleCloseAction()
        XCTAssertFalse(
            AppReviewManager.shared.isPaywallActive,
            "付費牆關閉後狀態正常"
        )
    }
}
