import Foundation
import Combine

/// Supported learning units eligible for gentle, one-time PRO recommendation upon completion.
public enum GentleRecommendationUnit: String, CaseIterable, Identifiable {
    case toeicPart5 = "toeic_part5"
    case toeicPart6 = "toeic_part6"
    case toeicPart7 = "toeic_part7"
    case wordLearning = "word_learning"
    case listeningTraining = "listening_training"
    
    public var id: String { rawValue }
    
    public var unitName: String {
        switch self {
        case .toeicPart5: return "TOEIC Part 5 單句填空"
        case .toeicPart6: return "TOEIC Part 6 段落填空"
        case .toeicPart7: return "TOEIC Part 7 閱讀理解"
        case .wordLearning: return "單字學習"
        case .listeningTraining: return "聽力訓練"
        }
    }
    
    public var gentleTitle: String {
        switch self {
        case .toeicPart5:
            return "今天學得很棒！想挑戰更多英文題目嗎？"
        case .toeicPart6:
            return "段落填空完成！英文閱讀力持續提升中"
        case .toeicPart7:
            return "太棒了！又完成一個學習目標！"
        case .wordLearning:
            return "單字學習完成！太棒了！又完成一個學習目標！"
        case .listeningTraining:
            return "聽力訓練完成！耳朵已經漸漸習慣英文語速囉！"
        }
    }
    
    public var gentleMessage: String {
        switch self {
        case .toeicPart5:
            return "解鎖更多練習，讓鸚鵡老師陪你持續進步。"
        case .toeicPart6:
            return "想讓英文學習更完整？可以看看 EnglishCoach PRO。"
        case .toeicPart7:
            return "想練習更多題目嗎？讓我繼續陪你學習！"
        case .wordLearning:
            return "解鎖每日無上限單字學習與深度智慧間隔複習，陪你持續進步。"
        case .listeningTraining:
            return "解鎖更多實戰商務聽力素材與完整雙語解析，讓英聽實力更穩健。"
        }
    }
}

/// Protocol for gentle PRO recommendation contracts
@MainActor
public protocol GentleRecommendationManagerProtocol: AnyObject {
    func shouldShowRecommendation(for unit: GentleRecommendationUnit) -> Bool
    func markRecommendationShown(for unit: GentleRecommendationUnit)
    func dismissRecommendation(for unit: GentleRecommendationUnit)
    func resetForTesting()
}

/// Manages lightweight, gentle PRO recommendations shown at most ONCE per learning unit upon completion.
/// Strictly suppresses recommendations for PRO subscribers and never interrupts mid-session flow.
@MainActor
public final class GentleRecommendationManager: ObservableObject, GentleRecommendationManagerProtocol {
    public static let shared = GentleRecommendationManager()
    
    private let userDefaults: UserDefaults
    private let isPremiumProvider: () -> Bool
    private let kPrefix = "gentle_pro_rec_shown_"
    
    public init(
        userDefaults: UserDefaults = .standard,
        isPremiumProvider: (() -> Bool)? = nil
    ) {
        self.userDefaults = userDefaults
        self.isPremiumProvider = isPremiumProvider ?? { PremiumManager.shared.isPremium }
    }
    
    private func key(for unit: GentleRecommendationUnit) -> String {
        return "\(kPrefix)\(unit.rawValue)"
    }
    
    /// Evaluates whether a gentle recommendation card should be presented for a completed unit.
    /// Returns FALSE if user is already PRO, or if this unit has already been recommended previously.
    public func shouldShowRecommendation(for unit: GentleRecommendationUnit) -> Bool {
        // PRO members never see upgrade recommendations
        if isPremiumProvider() {
            return false
        }
        
        // Has already been shown for this specific unit
        let alreadyShown = userDefaults.bool(forKey: key(for: unit))
        if alreadyShown {
            return false
        }
        
        return true
    }
    
    /// Marks the recommendation as shown for this specific unit so it never interrupts again.
    public func markRecommendationShown(for unit: GentleRecommendationUnit) {
        userDefaults.set(true, forKey: key(for: unit))
        objectWillChange.send()
    }
    
    /// User explicitly dismissed the recommendation; marks as permanently shown so it never interrupts again.
    public func dismissRecommendation(for unit: GentleRecommendationUnit) {
        markRecommendationShown(for: unit)
    }
    
    /// Testing support to reset all shown flags.
    public func resetForTesting() {
        for unit in GentleRecommendationUnit.allCases {
            userDefaults.removeObject(forKey: key(for: unit))
        }
        objectWillChange.send()
    }
}
