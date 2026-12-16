import Foundation
import Combine
import SwiftUI

/// Centralized manager for TOEIC content versions and continuous update architecture.
/// Implements EnglishCoach Phase 15 specification:
/// - Single source of truth for the TOEIC content version (e.g. "2026 年 12 月版本").
/// - Communicates the continuous expansion promise across Vocabulary, Listening, and Reading.
/// - Clarifies PRO benefits: PRO subscribers automatically receive all future PRO content without re-purchase.
/// - Decouples share-unlocked reading pass from future PRO-only content.
/// - Provides centralized version modification for testing and future monthly releases without view hardcoding.
@MainActor
public final class TOEICContentVersionManager: ObservableObject {
    public static let shared = TOEICContentVersionManager()
    
    // MARK: - Default Verbatim Constants
    public static let defaultVersionName: String = "2026 年 12 月版本"
    public static let defaultVersionCode: String = "2026.12"
    public static let defaultReleaseDate: String = "2026-12-01"
    
    public static let updateStatusText: String = "持續更新中"
    public static let continuousExpansionBadge: String = "內容持續擴充"
    public static let expansionSummary: String = "EnglishCoach 持續擴充多益學習內容，包含單字例句、聽力練習、閱讀題庫與詳解，讓你的學習資源隨版本持續成長。"
    
    public static let proContinuousPromiseTitle: String = "PRO 不只是解鎖現在，更是享受持續更新"
    public static let proContinuousPromiseDescription: String = "符合 PRO 權益的後續新增學習內容，也能隨版本更新使用，不必逐項購買。"
    
    // Phase 15.2 Verbatim Continuous Update Copy
    public static let expansionSummaryDetailed: String = "EnglishCoach 持續擴充多益單字、例句、聽力與閱讀內容，讓你的學習資源隨版本持續成長。"
    public static let proContinuousPromiseDetailed: String = "PRO 不只是解鎖現在，更能享受符合會員權益的後續新增內容。"
    
    // Core Pillars
    public static let pillarVocabulary: String = "TOEIC Vocabulary"
    public static let pillarListening: String = "TOEIC Listening"
    public static let pillarReading: String = "TOEIC Reading"
    public static let allPillars: [String] = [pillarVocabulary, pillarListening, pillarReading]
    
    // MARK: - Observable State (Centralized)
    @Published public private(set) var versionName: String
    @Published public private(set) var versionCode: String
    @Published public private(set) var releaseDate: String
    
    public init(
        versionName: String = defaultVersionName,
        versionCode: String = defaultVersionCode,
        releaseDate: String = defaultReleaseDate
    ) {
        self.versionName = versionName
        self.versionCode = versionCode
        self.releaseDate = releaseDate
    }
    
    /// Centralized version update helper (for monthly content bumps or unit testing).
    public func setVersion(name: String, code: String, date: String) {
        self.versionName = name
        self.versionCode = code
        self.releaseDate = date
    }
    
    /// Resets version back to default.
    public func resetToDefault() {
        self.versionName = Self.defaultVersionName
        self.versionCode = Self.defaultVersionCode
        self.releaseDate = Self.defaultReleaseDate
    }
    
    // MARK: - Access Level & Entitlement Evaluation
    
    public enum ContentAccessLevel: String, CaseIterable, Codable {
        case free = "free"
        case shareUnlocked = "share_unlocked"
        case pro = "pro"
    }
    
    public enum ContentCategory: String, CaseIterable, Codable {
        case vocabulary = "vocabulary"
        case listening = "listening"
        case reading = "reading"
        case example = "example"
    }
    
    /// Pure function evaluating whether a user can access a content item based on accessLevel and active entitlements.
    /// Rules:
    /// 1. Free content: Always accessible.
    /// 2. Share-unlocked content (e.g. 100 reading questions): Accessible if user unlocked via share or has active PRO.
    /// 3. PRO content (including current and future PRO additions): Accessible ONLY if user has an active PRO subscription.
    ///    - One-time share unlock DOES NOT grant access to PRO content.
    ///    - Expired subscriptions immediately lose access to PRO content according to standard entitlement rules.
    public func canAccess(
        accessLevel: ContentAccessLevel,
        isPro: Bool,
        isReadingShareUnlocked: Bool
    ) -> Bool {
        switch accessLevel {
        case .free:
            return true
        case .shareUnlocked:
            return isReadingShareUnlocked || isPro
        case .pro:
            return isPro
        }
    }
    
    /// Formatted version banner display string
    public var versionDisplayString: String {
        return "\(versionName) · \(Self.updateStatusText)"
    }
}

// MARK: - Content Item Model

public struct TOEICContentItem: Identifiable, Equatable, Codable {
    public let id: String
    public let title: String
    public let category: TOEICContentVersionManager.ContentCategory
    public let version: String
    public let releaseDate: String
    public let accessLevel: TOEICContentVersionManager.ContentAccessLevel
    public let isNew: Bool
    
    public init(
        id: String,
        title: String,
        category: TOEICContentVersionManager.ContentCategory,
        version: String = TOEICContentVersionManager.defaultVersionCode,
        releaseDate: String = TOEICContentVersionManager.defaultReleaseDate,
        accessLevel: TOEICContentVersionManager.ContentAccessLevel = .free,
        isNew: Bool = false
    ) {
        self.id = id
        self.title = title
        self.category = category
        self.version = version
        self.releaseDate = releaseDate
        self.accessLevel = accessLevel
        self.isNew = isNew
    }
}
