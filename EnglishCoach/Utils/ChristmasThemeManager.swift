import Foundation
import Combine
import SwiftUI

/// Christmas Edition theme & seasonal date manager for EnglishCoach iOS Phase 13.
/// Strictly implements the Phase 13 Christmas Season specification:
/// - Uses local device date via Calendar and DateComponents.
/// - Automatically activates from December 1 to December 31 every year.
/// - Automatically reverts to the classic theme on January 1.
/// - Completely server-independent; no app re-release required to switch seasonal UI.
/// - Centralizes date checks across the entire app so other modules never duplicate date logic.
/// - Fully testable across boundary dates (11/30, 12/1, 12/31, 1/1).
/// - Supports optional manual override (e.g. via Settings) for testing and previewing.
@MainActor
public final class ChristmasThemeManager: ObservableObject {
    public static let shared = ChristmasThemeManager()
    
    public static let kChristmasThemeManualOverride = "christmas_edition_theme_manual_override"
    
    // MARK: - Exact Verbatim Marketing Copy Constants
    
    // 1. Home Dashboard Reading Card Badge & Subtitle
    public static let cardBadgeChristmas: String = "🎄 聖誕送禮・免費解鎖"
    public static let readingCardSubtitle: String = "Part 5~7 擬真測驗・即時詳解破題"
    
    // 2. Reading Share Unlock Modal Copy
    public static let passTitle: String = "🎄 聖誕限定禮物：100 題閱讀免費送"
    public static let passSubtitle: String = "送 1 位朋友這份多益聖誕禮，立即為自己永久解鎖 100 題擬真閱讀，全程零廣告！"
    public static let passMainOffer: String = "🎁 分享給 1 位好友，永久免費解鎖 100 題 TOEIC 閱讀！"
    public static let passCTA: String = "🎁 送出聖誕禮物・立刻解鎖"
    public static let passFooter: String = "或升級 PRO 直接解鎖全站功能"
    
    // Native Share Message for LINE / Threads / System Sheet
    public static var christmasShareMessage: String {
        return """
聖誕快樂！🎄
我最近在使用 EnglishCoach 學習多益，想邀請你一起學英文！
如果你也想提升多益單字與英文口說能力，歡迎到 App Store 或 Google Play 搜尋：
🔍 EnglishCoach TOEIC 多益單字口說
年底一起努力，祝你多益考出好成績！
"""
    }
    
    // 3. Share Success Celebration Copy
    public static let successTitle: String = "🎉 聖誕禮物解鎖成功！"
    public static let successContent: String = "100 題多益擬真閱讀已為你永久開放，全程零廣告，祝你年底考上理想分數！"
    public static let successSubtitle: String = successContent
    public static let successButton: String = "繼續練習"
    public static let successWish: String = "祝你聖誕快樂，考上理想分數！💜"
    
    // 4. Paywall Annual Subscription Copy
    public static let annualChristmasBadge: String = "🎄 年底限定・省 58%"
    public static let annualChristmasSubtitle: String = "送自己的年底禮物・每天不到 1.4 元"
    
    // 5. Phase 15.2 Christmas Gift Campaign Hero Constants
    public static let heroCampaignBadge: String = "🎄 聖誕送禮活動"
    public static let heroCampaignMainTitle: String = "送朋友一份多益禮物，免費解鎖 100 題閱讀！"
    public static let heroCampaignSubtitle: String = "分享給 1 位朋友，立即解鎖 Part 5～7 擬真閱讀測驗。"
    public static let heroCampaignCTA: String = "🎁 送出聖誕禮物・立即解鎖"
    public static let heroCampaignPeriod: String = "2026/12/01～2026/12/31"
    public static let heroHighlightQuestions: String = "100 題 TOEIC 閱讀測驗 (Part 5, 6, 7)"
    public static let heroHighlightInstantUnlock: String = "分享完成立即解鎖"
    public static let heroHighlightPermanent: String = "永久使用權限"
    public static let heroHighlightAdFree: String = "100% 零廣告"
    
    // MARK: - Date & Calendar Providers
    public var dateProvider: () -> Date
    public var calendar: Calendar
    private let userDefaults: UserDefaults
    
    @Published public private(set) var manualOverride: Bool?
    
    nonisolated public static var defaultCalendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Taipei") ?? .current
        return cal
    }
    
    public enum DebugOverrideMode: String, CaseIterable, Identifiable {
        case automatic = "自動 (依照本機日期)"
        case forceEnabled = "強制啟用聖誕主題"
        case forceDisabled = "強制停用聖誕主題"
        
        public var id: String { rawValue }
    }
    
    public var debugOverrideMode: DebugOverrideMode {
        get {
            guard let override = manualOverride else { return .automatic }
            return override ? .forceEnabled : .forceDisabled
        }
        set {
            switch newValue {
            case .automatic:
                setManualOverride(nil)
            case .forceEnabled:
                setManualOverride(true)
            case .forceDisabled:
                setManualOverride(false)
            }
        }
    }
    
    public func formattedCurrentTaipeiDate() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        formatter.timeZone = TimeZone(identifier: "Asia/Taipei") ?? .current
        return formatter.string(from: dateProvider())
    }
    
    public init(
        userDefaults: UserDefaults = .standard,
        calendar: Calendar = ChristmasThemeManager.defaultCalendar,
        dateProvider: @escaping () -> Date = { Date() }
    ) {
        self.userDefaults = userDefaults
        self.calendar = calendar
        self.dateProvider = dateProvider
        
        if userDefaults.object(forKey: Self.kChristmasThemeManualOverride) != nil {
            self.manualOverride = userDefaults.bool(forKey: Self.kChristmasThemeManualOverride)
        } else {
            self.manualOverride = nil
        }
    }
    
    // MARK: - Seasonal Date Evaluation (12/1 ~ 12/31 Active, 1/1 Reverts)
    
    /// Pure function using Calendar and DateComponents to evaluate if a given date falls within
    /// the Christmas season (December 1 through December 31).
    nonisolated public static func isChristmasSeason(for date: Date, calendar: Calendar = ChristmasThemeManager.defaultCalendar) -> Bool {
        let components = calendar.dateComponents([.month, .day], from: date)
        guard let month = components.month, let day = components.day else { return false }
        // 每年 12 月 1 日至 12 月 31 日啟用聖誕主題；1 月 1 日自動切回一般主題
        return month == 12 && day >= 1 && day <= 31
    }
    
    /// Helper to construct dates with year, month, day for deterministic boundary testing.
    nonisolated public static func makeDate(year: Int = 2026, month: Int, day: Int, hour: Int = 12, calendar: Calendar = Calendar(identifier: .gregorian)) -> Date {
        var comps = DateComponents()
        comps.year = year
        comps.month = month
        comps.day = day
        comps.hour = hour
        return calendar.date(from: comps) ?? Date()
    }
    
    /// Active state evaluated from manual override (if set in DEBUG) or device local date.
    public var isChristmasThemeActive: Bool {
        #if DEBUG
        if let override = manualOverride {
            return override
        }
        #endif
        return Self.isChristmasSeason(for: dateProvider(), calendar: calendar)
    }
    
    // MARK: - Override Controls (Settings / Testing)
    
    public func setManualOverride(_ override: Bool?) {
        manualOverride = override
        if let override = override {
            userDefaults.set(override, forKey: Self.kChristmasThemeManualOverride)
        } else {
            userDefaults.removeObject(forKey: Self.kChristmasThemeManualOverride)
        }
    }
    
    public func setChristmasThemeEnabled(_ enabled: Bool) {
        setManualOverride(enabled)
    }
    
    public func toggleChristmasTheme() {
        setManualOverride(!isChristmasThemeActive)
    }
    
    public func resetToAutomatic() {
        setManualOverride(nil)
    }
}
