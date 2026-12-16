import Foundation
import SwiftUI

// MARK: - Announcement Category

public enum AnnouncementCategory: String, CaseIterable, Codable, Identifiable, Equatable {
    case event = "活動"
    case newFeature = "新功能"
    case versionUpdate = "版本更新"
    case importantNotice = "重要通知"
    case studyRecommendation = "學習推薦"

    public var id: String { rawValue }

    public var displayName: String { rawValue }

    public var iconName: String {
        switch self {
        case .event:
            return "gift.fill"
        case .newFeature:
            return "sparkles"
        case .versionUpdate:
            return "arrow.triangle.2.circlepath.circle.fill"
        case .importantNotice:
            return "bell.badge.fill"
        case .studyRecommendation:
            return "book.fill"
        }
    }

    public var accentColor: Color {
        switch self {
        case .event:
            return Color(red: 0.86, green: 0.16, blue: 0.20)
        case .newFeature:
            return .purple
        case .versionUpdate:
            return .indigo
        case .importantNotice:
            return .orange
        case .studyRecommendation:
            return .teal
        }
    }
}

// MARK: - Announcement CTA Destination & CTA

/// Real, verified in-app destinations supported by Announcement CTAs.
public enum AnnouncementCTADestination: String, Codable, Equatable, CaseIterable {
    case christmasShareUnlock
    case toeicListening
    case photoTranslation
    case toeicReading
    case toeicCenter
}

public struct AnnouncementCTA: Codable, Equatable {
    public let title: String
    public let destination: AnnouncementCTADestination

    public init(title: String, destination: AnnouncementCTADestination) {
        self.title = title
        self.destination = destination
    }
}

// MARK: - Announcement Model

public struct Announcement: Identifiable, Codable, Equatable {
    public let id: String
    public let category: AnnouncementCategory
    public let title: String
    public let summary: String
    public let content: String
    public let publishedAt: Date
    public let expiresAt: Date?
    public let isPinned: Bool
    public let cta: AnnouncementCTA?
    public let imageAssetName: String?

    public init(
        id: String,
        category: AnnouncementCategory,
        title: String,
        summary: String,
        content: String,
        publishedAt: Date,
        expiresAt: Date? = nil,
        isPinned: Bool = false,
        cta: AnnouncementCTA? = nil,
        imageAssetName: String? = nil
    ) {
        self.id = id
        self.category = category
        self.title = title
        self.summary = summary
        self.content = content
        self.publishedAt = publishedAt
        self.expiresAt = expiresAt
        self.isPinned = isPinned
        self.cta = cta
        self.imageAssetName = imageAssetName
    }

    /// Returns `true` when `expiresAt` is set and `date` is strictly later than `expiresAt`.
    public func isExpired(at date: Date) -> Bool {
        guard let expiresAt = expiresAt else { return false }
        return date > expiresAt
    }

    /// Formatted publish date string in Asia/Taipei timezone (e.g. `2026/12/01`).
    public func formattedPublishedDate(calendar: Calendar = AnnouncementDateHelper.taipeiCalendar) -> String {
        AnnouncementDateHelper.formatShortDate(publishedAt, calendar: calendar)
    }

    /// Formatted expiry date string in Asia/Taipei timezone, if present.
    public func formattedExpiryDate(calendar: Calendar = AnnouncementDateHelper.taipeiCalendar) -> String? {
        guard let expiresAt = expiresAt else { return nil }
        return AnnouncementDateHelper.formatShortDate(expiresAt, calendar: calendar)
    }
}

// MARK: - Date Helper (Asia/Taipei)

public enum AnnouncementDateHelper {
    public static var taipeiCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Taipei") ?? .current
        return calendar
    }

    public static func makeTaipeiDate(
        year: Int,
        month: Int,
        day: Int,
        hour: Int = 0,
        minute: Int = 0,
        second: Int = 0
    ) -> Date {
        let components = DateComponents(
            calendar: taipeiCalendar,
            timeZone: taipeiCalendar.timeZone,
            year: year,
            month: month,
            day: day,
            hour: hour,
            minute: minute,
            second: second
        )
        return taipeiCalendar.date(from: components) ?? Date()
    }

    public static func formatShortDate(_ date: Date, calendar: Calendar = taipeiCalendar) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.locale = Locale(identifier: "zh_Hant_TW")
        formatter.dateFormat = "yyyy/MM/dd"
        return formatter.string(from: date)
    }
}

// MARK: - Data Source Abstraction (Local Now, Remote-Ready Later)

/// Synchronous local data source protocol for announcements.
public protocol AnnouncementDataSource {
    func loadAnnouncements() -> [Announcement]
}

/// Asynchronous data source protocol reserved for future remote announcement API integration.
public protocol AsyncAnnouncementDataSource {
    func fetchAnnouncements() async throws -> [Announcement]
}

// MARK: - Phase 1 Local Announcement Provider

public struct LocalAnnouncementProvider: AnnouncementDataSource {
    public static let christmasShareAnnouncementID = "christmas_share_2026"
    public static let toeicListeningAnnouncementID = "toeic_listening_2026"
    public static let photoTranslationAnnouncementID = "photo_translation_2026"

    public init() {}

    public func loadAnnouncements() -> [Announcement] {
        [
            Announcement(
                id: Self.christmasShareAnnouncementID,
                category: .event,
                title: "🎄 聖誕分享活動開跑！免費解鎖 100 題 TOEIC 閱讀題庫",
                summary: "分享 EnglishCoach 給好友，完成活動規則即可永久解鎖 100 題 TOEIC 閱讀題庫（至 2026/12/31 止）。",
                content: "分享 EnglishCoach 給好友，依照活動規則完成分享，即可永久解鎖 100 題 TOEIC 閱讀題庫。活動至 2026/12/31 止。",
                publishedAt: AnnouncementDateHelper.makeTaipeiDate(year: 2026, month: 12, day: 1, hour: 0, minute: 0, second: 0),
                expiresAt: AnnouncementDateHelper.makeTaipeiDate(year: 2026, month: 12, day: 31, hour: 23, minute: 59, second: 59),
                isPinned: true,
                cta: AnnouncementCTA(title: "立即參加", destination: .christmasShareUnlock),
                imageAssetName: nil
            ),
            Announcement(
                id: Self.toeicListeningAnnouncementID,
                category: .newFeature,
                title: "TOEIC 英文聽力，開始練習！",
                summary: "Part 1～4 擬真聽力練習現已上線，支援多段變速播放與逐句精聽解析。",
                content: "EnglishCoach 現已提供 TOEIC Part 1～4 英文聽力練習！從照片描述、應答問題到簡短對話與獨白，支援多段語速調整、逐句重複精聽與重點解析，陪你穩定累積實戰聽力實力。",
                publishedAt: AnnouncementDateHelper.makeTaipeiDate(year: 2026, month: 11, day: 28, hour: 12, minute: 0, second: 0),
                expiresAt: nil,
                isPinned: false,
                cta: AnnouncementCTA(title: "開始練習", destination: .toeicListening),
                imageAssetName: nil
            ),
            Announcement(
                id: Self.photoTranslationAnnouncementID,
                category: .studyRecommendation,
                title: "照片截圖也能學英文！",
                summary: "拍照或匯入截圖即時辨識翻譯，還能將重要單字加入複習清單。",
                content: "看到英文網頁、文件、看板或題目截圖想立刻理解嗎？打開「照片截圖即時翻譯」，拍照或匯入相簿截圖即可快速辨識英文內容並翻譯成繁體中文，還能將重要單字一鍵加入複習，把日常素材變成你的英文教材。",
                publishedAt: AnnouncementDateHelper.makeTaipeiDate(year: 2026, month: 11, day: 25, hour: 12, minute: 0, second: 0),
                expiresAt: nil,
                isPinned: false,
                cta: AnnouncementCTA(title: "立即體驗", destination: .photoTranslation),
                imageAssetName: nil
            )
        ]
    }
}
