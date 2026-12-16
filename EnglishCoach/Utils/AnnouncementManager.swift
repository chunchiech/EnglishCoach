import Foundation
import Combine

/// Manages in-app announcements with local persistence of read state (`UserDefaults`).
/// Separates announcement content (provided by `AnnouncementDataSource` / future `AsyncAnnouncementDataSource`)
/// from user read status, collects zero personal data, and never modifies SQLite or entitlement state.
@MainActor
public final class AnnouncementManager: ObservableObject {
    public static let shared = AnnouncementManager()

    public static let readIDsStorageKey = "englishcoach_announcement_read_ids"

    @Published public private(set) var allAnnouncements: [Announcement] = []
    @Published public private(set) var readAnnouncementIDs: Set<String> = []

    private let userDefaults: UserDefaults
    private let dataSource: AnnouncementDataSource
    private let dateProvider: () -> Date
    public let calendar: Calendar

    public init(
        userDefaults: UserDefaults = .standard,
        dataSource: AnnouncementDataSource = LocalAnnouncementProvider(),
        dateProvider: @escaping () -> Date = { Date() },
        calendar: Calendar = AnnouncementDateHelper.taipeiCalendar
    ) {
        self.userDefaults = userDefaults
        self.dataSource = dataSource
        self.dateProvider = dateProvider
        self.calendar = calendar

        self.readAnnouncementIDs = Self.loadReadIDs(from: userDefaults)
        self.allAnnouncements = dataSource.loadAnnouncements()
    }

    // MARK: - Active Announcements & Sorting

    /// Non-expired announcements sorted by:
    /// 1. Pinned (`isPinned == true`) first
    /// 2. Most recently published (`publishedAt` descending)
    /// 3. Deterministic tie-breaker (`id` ascending)
    public var activeAnnouncements: [Announcement] {
        activeAnnouncements(at: dateProvider())
    }

    public func activeAnnouncements(at date: Date) -> [Announcement] {
        allAnnouncements
            .filter { !$0.isExpired(at: date) }
            .sorted { lhs, rhs in
                if lhs.isPinned != rhs.isPinned {
                    return lhs.isPinned && !rhs.isPinned
                }
                if lhs.publishedAt != rhs.publishedAt {
                    return lhs.publishedAt > rhs.publishedAt
                }
                return lhs.id < rhs.id
            }
    }

    /// Filtered active announcements by optional category.
    public func activeAnnouncements(
        category: AnnouncementCategory?,
        at date: Date? = nil
    ) -> [Announcement] {
        let items = activeAnnouncements(at: date ?? dateProvider())
        guard let category = category else { return items }
        return items.filter { $0.category == category }
    }

    /// Top announcement to preview on the Dashboard card.
    public var latestAnnouncement: Announcement? {
        activeAnnouncements.first
    }

    public var isEmpty: Bool {
        activeAnnouncements.isEmpty
    }

    // MARK: - Unread / Read Status

    public func isRead(_ id: String) -> Bool {
        readAnnouncementIDs.contains(id)
    }

    public func isUnread(_ announcement: Announcement) -> Bool {
        !isRead(announcement.id)
    }

    public var unreadCount: Int {
        unreadCount(at: dateProvider())
    }

    public func unreadCount(at date: Date) -> Int {
        activeAnnouncements(at: date).reduce(0) { count, item in
            count + (readAnnouncementIDs.contains(item.id) ? 0 : 1)
        }
    }

    public var hasUnreadAnnouncements: Bool {
        unreadCount > 0
    }

    public func markAsRead(_ id: String) {
        guard !readAnnouncementIDs.contains(id) else { return }
        readAnnouncementIDs.insert(id)
        persistReadIDs()
    }

    public func markAllAsRead() {
        let activeIDs = activeAnnouncements.map(\.id)
        guard !activeIDs.isEmpty else { return }
        let beforeCount = readAnnouncementIDs.count
        readAnnouncementIDs.formUnion(activeIDs)
        if readAnnouncementIDs.count != beforeCount {
            persistReadIDs()
        }
    }

    // MARK: - Content Reload & Future Remote Expansion

    /// Reloads announcements from the configured local data source while preserving read state.
    public func reloadLocalAnnouncements() {
        allAnnouncements = dataSource.loadAnnouncements()
    }

    /// Replaces in-memory announcements (e.g. after fetching from a future remote API) while preserving read state.
    public func updateAnnouncements(_ announcements: [Announcement]) {
        allAnnouncements = announcements
    }

    /// Reserved hook for future remote announcement fetching.
    public func refresh(using remoteDataSource: AsyncAnnouncementDataSource) async throws {
        let fetched = try await remoteDataSource.fetchAnnouncements()
        allAnnouncements = fetched
    }

    /// Clears read state in `UserDefaults` (useful for unit tests).
    public func resetReadState() {
        readAnnouncementIDs.removeAll()
        userDefaults.removeObject(forKey: Self.readIDsStorageKey)
    }

    // MARK: - Persistence Helpers

    private static func loadReadIDs(from userDefaults: UserDefaults) -> Set<String> {
        let saved = userDefaults.stringArray(forKey: readIDsStorageKey) ?? []
        return Set(saved)
    }

    private func persistReadIDs() {
        userDefaults.set(Array(readAnnouncementIDs).sorted(), forKey: Self.readIDsStorageKey)
    }
}
