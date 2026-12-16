import Foundation
import SwiftUI

/// App 評價提示管理員（已全面停用所有主動評價觸發）
///
/// 產品決策：
/// - 為避免評價提示干擾學習流程與聖誕禮物解鎖體驗，已全面停用 App 內主動邀請評價功能。
/// - 已完全移除 `AppStore.requestReview()`、`SKStoreReviewController.requestReview()` 與外部商店撰寫評論導向。
/// - 保留最小相容介面（如 `isPaywallActive`）以維持既有付費牆與歷史測試相容，所有評價請求方法均為安全的 no-op。
@MainActor
public final class AppReviewManager: ObservableObject {
    public static let shared = AppReviewManager()
    
    // MARK: - Disabled Policy Flags
    public nonisolated static let isActiveReviewPromptEnabled: Bool = false
    public nonisolated static let minimumDaysBetweenRequests: Int = 30
    public nonisolated static let targetDailyQuestions: Int = 10
    
    // MARK: - Legacy Milestone Enum (Disabled)
    public enum ReviewMilestone: String, CaseIterable {
        case dailyGoalCompleted = "daily_goal_completed"
        case toeicReadingUnlocked = "toeic_reading_unlocked"
        case toeicPracticeCompleted = "toeic_practice_completed"
        case userInitiated = "user_initiated"
    }
    
    private let kLastReviewRequestDate = "app_review_last_request_date"
    private let kLastReviewRequestVersion = "app_review_last_request_version"
    
    private let userDefaults: UserDefaults
    private let bundle: Bundle
    
    /// 追蹤目前是否有 Premium 付費牆正在呈現（保留供既有付費牆狀態驗證與測試相容）
    @Published public var isPaywallActive: Bool = false
    
    // MARK: - Initializer
    public init(userDefaults: UserDefaults = .standard, bundle: Bundle = .main) {
        self.userDefaults = userDefaults
        self.bundle = bundle
        self.isPaywallActive = false
    }
    
    // MARK: - State Properties
    public var lastRequestDate: Date? {
        userDefaults.object(forKey: kLastReviewRequestDate) as? Date
    }
    
    public var lastRequestVersion: String? {
        userDefaults.string(forKey: kLastReviewRequestVersion)
    }
    
    public var currentVersion: String {
        bundle.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }
    
    // MARK: - Qualification (Always Disabled)
    
    /// 所有主動評價觸發已全面停用，恆回傳 false。
    public func canRequestReview(
        todayCompletedCount: Int? = nil,
        isPaywallActive: Bool? = nil,
        currentDate: Date = Date()
    ) -> Bool {
        return false
    }
    
    /// 所有里程碑評價觸發已全面停用，恆回傳 false。
    public func canRequestMilestoneReview(
        milestone: ReviewMilestone,
        currentDate: Date = Date()
    ) -> Bool {
        return false
    }
    
    // MARK: - Disabled No-Op Actions
    
    /// 主動評價已停用：安全 no-op，絕不觸發 StoreKit 評價、絕不寫入請求紀錄。
    public func requestReviewIfAppropriate(
        customAction: (() -> Void)? = nil,
        todayCompletedCount: Int? = nil,
        isPaywallActive: Bool? = nil,
        currentDate: Date = Date()
    ) {
        // Intentionally disabled: active app review prompts have been completely removed.
    }
    
    /// 主動評價已停用：安全 no-op。
    public func requestReview(todayCompletedCount: Int? = nil, isPaywallActive: Bool? = nil) {
        // Intentionally disabled.
    }
    
    /// 主動評價已停用：安全 no-op。
    public func requestOfficialStoreReview(
        milestone: ReviewMilestone = .userInitiated,
        customAction: (() -> Void)? = nil
    ) {
        // Intentionally disabled.
    }
    
    /// 清除狀態（供單元測試重置使用）
    public func resetForTesting() {
        userDefaults.removeObject(forKey: kLastReviewRequestDate)
        userDefaults.removeObject(forKey: kLastReviewRequestVersion)
        isPaywallActive = false
    }
}
