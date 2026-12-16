import Foundation

/// Defines the operating mode for TOEIC Reading comprehension (Part 5, Part 6, Part 7).
public enum TOEICReadingMode: String, CaseIterable, Identifiable {
    case learn = "learn"
    case test = "test"
    
    public var id: String { rawValue }
    
    public var title: String {
        switch self {
        case .learn: return "學習模式"
        case .test: return "測驗模式"
        }
    }
    
    public var subtitle: String {
        switch self {
        case .learn: return "即時批改・解析技巧・邊做邊學"
        case .test: return "模擬實戰・交卷結算・統一批改"
        }
    }
    
    public var icon: String {
        switch self {
        case .learn: return "book.fill"
        case .test: return "timer"
        }
    }
}

/// Persistent preference helper for preserving the user's last selected reading mode.
public struct TOEICReadingModePreferences {
    private static let kModePrefix = "toeic_reading_mode_"
    
    /// Returns the last selected mode for the given part, defaulting strictly to `.learn` (學習模式).
    public static func getSavedMode(for part: TOEICReadingPart) -> TOEICReadingMode {
        guard let raw = UserDefaults.standard.string(forKey: "\(kModePrefix)\(part.rawValue)"),
              let mode = TOEICReadingMode(rawValue: raw) else {
            return .learn // 預設學習模式
        }
        return mode
    }
    
    /// Persists the user's chosen mode for the given part without deleting reading history.
    public static func saveMode(_ mode: TOEICReadingMode, for part: TOEICReadingPart) {
        UserDefaults.standard.set(mode.rawValue, forKey: "\(kModePrefix)\(part.rawValue)")
    }
}
