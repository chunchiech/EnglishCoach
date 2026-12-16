import XCTest
import SwiftUI
@testable import EnglishCoach

private struct StubAnnouncementDataSource: AnnouncementDataSource {
    let items: [Announcement]

    func loadAnnouncements() -> [Announcement] {
        items
    }
}

private struct StubAsyncAnnouncementDataSource: AsyncAnnouncementDataSource {
    let items: [Announcement]

    func fetchAnnouncements() async throws -> [Announcement] {
        items
    }
}

@MainActor
final class AnnouncementCenterTests: XCTestCase {
    private var testSuiteName: String!
    private var testDefaults: UserDefaults!

    override func setUp() {
        super.setUp()
        testSuiteName = "com.andy.EnglishCoach.AnnouncementTests.\(UUID().uuidString)"
        testDefaults = UserDefaults(suiteName: testSuiteName)!
        testDefaults.removePersistentDomain(forName: testSuiteName)
    }

    override func tearDown() {
        if let suiteName = testSuiteName {
            testDefaults?.removePersistentDomain(forName: suiteName)
        }
        testDefaults = nil
        testSuiteName = nil
        super.tearDown()
    }

    // MARK: - 1. Initial Local Announcements & CTAs

    func testInitialLocalAnnouncementsMetadataAndCTAs() {
        let dec15_2026 = AnnouncementDateHelper.makeTaipeiDate(year: 2026, month: 12, day: 15, hour: 10)
        let manager = AnnouncementManager(
            userDefaults: testDefaults,
            dataSource: LocalAnnouncementProvider(),
            dateProvider: { dec15_2026 }
        )

        let active = manager.activeAnnouncements
        XCTAssertEqual(active.count, 3)

        // 公告 1: 聖誕分享活動 (pinned first)
        let christmas = active[0]
        XCTAssertEqual(christmas.id, LocalAnnouncementProvider.christmasShareAnnouncementID)
        XCTAssertEqual(christmas.category, .event)
        XCTAssertTrue(christmas.isPinned)
        XCTAssertEqual(christmas.title, "🎄 聖誕分享活動開跑！免費解鎖 100 題 TOEIC 閱讀題庫")
        XCTAssertTrue(christmas.content.contains("2026/12/31"))
        XCTAssertEqual(christmas.cta?.title, "立即參加")
        XCTAssertEqual(christmas.cta?.destination, .christmasShareUnlock)
        XCTAssertNotNil(christmas.expiresAt)

        // 公告 2: TOEIC 英文聽力
        let listening = active[1]
        XCTAssertEqual(listening.id, LocalAnnouncementProvider.toeicListeningAnnouncementID)
        XCTAssertEqual(listening.category, .newFeature)
        XCTAssertFalse(listening.isPinned)
        XCTAssertEqual(listening.title, "TOEIC 英文聽力，開始練習！")
        XCTAssertEqual(listening.cta?.title, "開始練習")
        XCTAssertEqual(listening.cta?.destination, .toeicListening)

        // 公告 3: 照片截圖即時翻譯
        let photo = active[2]
        XCTAssertEqual(photo.id, LocalAnnouncementProvider.photoTranslationAnnouncementID)
        XCTAssertEqual(photo.category, .studyRecommendation)
        XCTAssertFalse(photo.isPinned)
        XCTAssertEqual(photo.title, "照片截圖也能學英文！")
        XCTAssertEqual(photo.cta?.title, "立即體驗")
        XCTAssertEqual(photo.cta?.destination, .photoTranslation)
    }

    // MARK: - 2. Sorting (Newest Published First)

    func testSortingNewestPublishedFirst() {
        let items = [
            Announcement(
                id: "oldest",
                category: .versionUpdate,
                title: "舊版更新",
                summary: "摘要",
                content: "內容",
                publishedAt: AnnouncementDateHelper.makeTaipeiDate(year: 2026, month: 10, day: 1),
                isPinned: false
            ),
            Announcement(
                id: "newest",
                category: .newFeature,
                title: "最新功能",
                summary: "摘要",
                content: "內容",
                publishedAt: AnnouncementDateHelper.makeTaipeiDate(year: 2026, month: 12, day: 10),
                isPinned: false
            ),
            Announcement(
                id: "middle",
                category: .importantNotice,
                title: "中間公告",
                summary: "摘要",
                content: "內容",
                publishedAt: AnnouncementDateHelper.makeTaipeiDate(year: 2026, month: 11, day: 15),
                isPinned: false
            )
        ]

        let manager = AnnouncementManager(
            userDefaults: testDefaults,
            dataSource: StubAnnouncementDataSource(items: items),
            dateProvider: { AnnouncementDateHelper.makeTaipeiDate(year: 2026, month: 12, day: 15) }
        )

        XCTAssertEqual(manager.activeAnnouncements.map(\.id), ["newest", "middle", "oldest"])
        XCTAssertEqual(manager.latestAnnouncement?.id, "newest")
    }

    // MARK: - 3. Pinned Sorting

    func testPinnedAnnouncementsAlwaysAppearFirst() {
        let items = [
            Announcement(
                id: "unpinned_newest",
                category: .newFeature,
                title: "未置頂最新",
                summary: "摘要",
                content: "內容",
                publishedAt: AnnouncementDateHelper.makeTaipeiDate(year: 2026, month: 12, day: 20),
                isPinned: false
            ),
            Announcement(
                id: "pinned_older",
                category: .event,
                title: "置頂較舊",
                summary: "摘要",
                content: "內容",
                publishedAt: AnnouncementDateHelper.makeTaipeiDate(year: 2026, month: 11, day: 1),
                isPinned: true
            ),
            Announcement(
                id: "pinned_newer",
                category: .importantNotice,
                title: "置頂較新",
                summary: "摘要",
                content: "內容",
                publishedAt: AnnouncementDateHelper.makeTaipeiDate(year: 2026, month: 12, day: 1),
                isPinned: true
            )
        ]

        let manager = AnnouncementManager(
            userDefaults: testDefaults,
            dataSource: StubAnnouncementDataSource(items: items),
            dateProvider: { AnnouncementDateHelper.makeTaipeiDate(year: 2026, month: 12, day: 25) }
        )

        XCTAssertEqual(manager.activeAnnouncements.map(\.id), ["pinned_newer", "pinned_older", "unpinned_newest"])
        XCTAssertEqual(manager.latestAnnouncement?.id, "pinned_newer")
    }

    // MARK: - 4. Unread / Read Status & Unread Count

    func testUnreadAndReadStateAndUnreadCount() {
        let dec10 = AnnouncementDateHelper.makeTaipeiDate(year: 2026, month: 12, day: 10)
        let manager = AnnouncementManager(
            userDefaults: testDefaults,
            dataSource: LocalAnnouncementProvider(),
            dateProvider: { dec10 }
        )

        XCTAssertEqual(manager.unreadCount, 3)
        XCTAssertTrue(manager.hasUnreadAnnouncements)
        XCTAssertFalse(manager.isRead(LocalAnnouncementProvider.christmasShareAnnouncementID))

        manager.markAsRead(LocalAnnouncementProvider.christmasShareAnnouncementID)
        XCTAssertTrue(manager.isRead(LocalAnnouncementProvider.christmasShareAnnouncementID))
        XCTAssertEqual(manager.unreadCount, 2)

        // Marking the same ID again should be idempotent
        manager.markAsRead(LocalAnnouncementProvider.christmasShareAnnouncementID)
        XCTAssertEqual(manager.unreadCount, 2)

        manager.markAllAsRead()
        XCTAssertEqual(manager.unreadCount, 0)
        XCTAssertFalse(manager.hasUnreadAnnouncements)
        for item in manager.activeAnnouncements {
            XCTAssertTrue(manager.isRead(item.id))
            XCTAssertFalse(manager.isUnread(item))
        }
    }

    // MARK: - 5. Expired Announcement Hiding

    func testExpiredAnnouncementsAreHiddenAndExcludedFromUnreadCount() {
        let items = [
            Announcement(
                id: "expired_event",
                category: .event,
                title: "已結束活動",
                summary: "摘要",
                content: "內容",
                publishedAt: AnnouncementDateHelper.makeTaipeiDate(year: 2026, month: 11, day: 1),
                expiresAt: AnnouncementDateHelper.makeTaipeiDate(year: 2026, month: 11, day: 30, hour: 23, minute: 59, second: 59),
                isPinned: true
            ),
            Announcement(
                id: "active_feature",
                category: .newFeature,
                title: "持續有效功能",
                summary: "摘要",
                content: "內容",
                publishedAt: AnnouncementDateHelper.makeTaipeiDate(year: 2026, month: 11, day: 20),
                expiresAt: nil,
                isPinned: false
            )
        ]

        let dec1 = AnnouncementDateHelper.makeTaipeiDate(year: 2026, month: 12, day: 1, hour: 0, minute: 0, second: 0)
        let manager = AnnouncementManager(
            userDefaults: testDefaults,
            dataSource: StubAnnouncementDataSource(items: items),
            dateProvider: { dec1 }
        )

        XCTAssertEqual(manager.activeAnnouncements.map(\.id), ["active_feature"])
        XCTAssertEqual(manager.latestAnnouncement?.id, "active_feature")
        XCTAssertEqual(manager.unreadCount, 1)
    }

    // MARK: - 6. Christmas Event Expiry (2026/12/31 -> 2027/01/01) & Permanent Unlock Intact

    func testChristmasAnnouncementExpiresOnJan1_2027WithoutRevokingPermanentUnlock() {
        let dec31LastSecond = AnnouncementDateHelper.makeTaipeiDate(year: 2026, month: 12, day: 31, hour: 23, minute: 59, second: 59)
        let jan1_2027 = AnnouncementDateHelper.makeTaipeiDate(year: 2027, month: 1, day: 1, hour: 0, minute: 0, second: 0)

        var currentDate = dec31LastSecond
        let manager = AnnouncementManager(
            userDefaults: testDefaults,
            dataSource: LocalAnnouncementProvider(),
            dateProvider: { currentDate }
        )

        // On 2026-12-31 23:59:59 Asia/Taipei: Christmas event is still visible and pinned first
        XCTAssertEqual(manager.activeAnnouncements.count, 3)
        XCTAssertEqual(manager.latestAnnouncement?.id, LocalAnnouncementProvider.christmasShareAnnouncementID)
        XCTAssertEqual(manager.unreadCount, 3)

        // Simulate user having permanently unlocked 100 reading questions via share unlock
        let readingSuite = "com.andy.EnglishCoach.ReadingUnlockCheck.\(UUID().uuidString)"
        let readingDefaults = UserDefaults(suiteName: readingSuite)!
        defer { readingDefaults.removePersistentDomain(forName: readingSuite) }
        let usageManager = TOEICReadingUsageManager(userDefaults: readingDefaults)
        usageManager.unlockReadingViaShare()
        XCTAssertTrue(usageManager.isReadingUnlockedPermanently)

        // On 2027-01-01 00:00:00 Asia/Taipei: Christmas announcement hides automatically
        currentDate = jan1_2027
        XCTAssertEqual(manager.activeAnnouncements.count, 2)
        XCTAssertFalse(manager.activeAnnouncements.contains { $0.id == LocalAnnouncementProvider.christmasShareAnnouncementID })
        XCTAssertEqual(manager.latestAnnouncement?.id, LocalAnnouncementProvider.toeicListeningAnnouncementID)
        XCTAssertEqual(manager.unreadCount, 2)

        // Permanent unlock status & study access are completely unaffected
        XCTAssertTrue(usageManager.isReadingUnlockedPermanently)
    }

    // MARK: - 7. CTA Routing Verification

    func testCTADestinationMapsToValidDashboardSheets() {
        XCTAssertEqual(
            DashboardView.DashboardSheet.from(announcementDestination: .christmasShareUnlock),
            .christmasShareUnlock
        )
        XCTAssertEqual(
            DashboardView.DashboardSheet.from(announcementDestination: .toeicListening),
            .toeicListening
        )
        XCTAssertEqual(
            DashboardView.DashboardSheet.from(announcementDestination: .photoTranslation),
            .photoTranslation
        )
        XCTAssertEqual(
            DashboardView.DashboardSheet.from(announcementDestination: .toeicReading),
            .toeicReading
        )
        XCTAssertEqual(
            DashboardView.DashboardSheet.from(announcementDestination: .toeicCenter),
            .toeicCenter
        )
    }

    // MARK: - 8. Empty State

    func testEmptyAnnouncementsState() {
        let manager = AnnouncementManager(
            userDefaults: testDefaults,
            dataSource: StubAnnouncementDataSource(items: []),
            dateProvider: { Date() }
        )

        XCTAssertTrue(manager.activeAnnouncements.isEmpty)
        XCTAssertTrue(manager.isEmpty)
        XCTAssertNil(manager.latestAnnouncement)
        XCTAssertEqual(manager.unreadCount, 0)
        XCTAssertFalse(manager.hasUnreadAnnouncements)
    }

    // MARK: - 9. Read State Persistence Across App Restart

    func testReadStatePersistsAcrossAppRestart() {
        let dec10 = AnnouncementDateHelper.makeTaipeiDate(year: 2026, month: 12, day: 10)

        // Launch 1
        let firstSession = AnnouncementManager(
            userDefaults: testDefaults,
            dataSource: LocalAnnouncementProvider(),
            dateProvider: { dec10 }
        )
        XCTAssertEqual(firstSession.unreadCount, 3)

        firstSession.markAsRead(LocalAnnouncementProvider.christmasShareAnnouncementID)
        firstSession.markAsRead(LocalAnnouncementProvider.photoTranslationAnnouncementID)
        XCTAssertEqual(firstSession.unreadCount, 1)

        // Launch 2 (fresh manager reading the same UserDefaults)
        let restartedSession = AnnouncementManager(
            userDefaults: testDefaults,
            dataSource: LocalAnnouncementProvider(),
            dateProvider: { dec10 }
        )
        XCTAssertTrue(restartedSession.isRead(LocalAnnouncementProvider.christmasShareAnnouncementID))
        XCTAssertTrue(restartedSession.isRead(LocalAnnouncementProvider.photoTranslationAnnouncementID))
        XCTAssertFalse(restartedSession.isRead(LocalAnnouncementProvider.toeicListeningAnnouncementID))
        XCTAssertEqual(restartedSession.unreadCount, 1)
    }

    // MARK: - 10. Category Filter & Future Remote Refresh

    func testCategoryFilteringAndFutureRemoteRefreshPreservesReadState() async throws {
        let dec10 = AnnouncementDateHelper.makeTaipeiDate(year: 2026, month: 12, day: 10)
        let manager = AnnouncementManager(
            userDefaults: testDefaults,
            dataSource: LocalAnnouncementProvider(),
            dateProvider: { dec10 }
        )

        XCTAssertEqual(manager.activeAnnouncements(category: .event).count, 1)
        XCTAssertEqual(manager.activeAnnouncements(category: .newFeature).count, 1)
        XCTAssertEqual(manager.activeAnnouncements(category: .studyRecommendation).count, 1)
        XCTAssertEqual(manager.activeAnnouncements(category: .versionUpdate).count, 0)

        manager.markAsRead(LocalAnnouncementProvider.toeicListeningAnnouncementID)

        let remoteSource = StubAsyncAnnouncementDataSource(items: [
            Announcement(
                id: LocalAnnouncementProvider.toeicListeningAnnouncementID,
                category: .newFeature,
                title: "TOEIC 英文聽力，開始練習！",
                summary: "摘要",
                content: "內容",
                publishedAt: AnnouncementDateHelper.makeTaipeiDate(year: 2026, month: 11, day: 28)
            ),
            Announcement(
                id: "remote_version_1_3",
                category: .versionUpdate,
                title: "EnglishCoach 1.3 版本更新",
                summary: "新增更多閱讀與聽力題組",
                content: "完整更新說明",
                publishedAt: AnnouncementDateHelper.makeTaipeiDate(year: 2026, month: 12, day: 12)
            )
        ])

        try await manager.refresh(using: remoteSource)

        XCTAssertEqual(manager.activeAnnouncements.count, 2)
        XCTAssertTrue(manager.isRead(LocalAnnouncementProvider.toeicListeningAnnouncementID))
        XCTAssertFalse(manager.isRead("remote_version_1_3"))
        XCTAssertEqual(manager.unreadCount, 1)
    }

    // MARK: - 11. View Instantiation Smoke Test

    func testViewsInstantiateCleanly() {
        let dec10 = AnnouncementDateHelper.makeTaipeiDate(year: 2026, month: 12, day: 10)
        let manager = AnnouncementManager(
            userDefaults: testDefaults,
            dataSource: LocalAnnouncementProvider(),
            dateProvider: { dec10 }
        )

        let cardView = DashboardAnnouncementCardView(manager: manager, onOpenAnnouncementCenter: {})
        XCTAssertNotNil(cardView.body)

        let centerView = AnnouncementCenterView(manager: manager, onNavigate: { _ in })
        XCTAssertNotNil(centerView.body)

        if let first = manager.latestAnnouncement {
            let detailView = AnnouncementDetailView(announcement: first, manager: manager, onSelectDestination: { _ in })
            XCTAssertNotNil(detailView.body)
        } else {
            XCTFail("Expected initial announcement for detail view test")
        }
    }

    func testLayoutFitsIPhone16ProMaxWidthWithoutClipping() {
        let width: CGFloat = 440 // iPhone 16 Pro Max logical width
        let dec15 = AnnouncementDateHelper.makeTaipeiDate(year: 2026, month: 12, day: 15, hour: 10)
        let manager = AnnouncementManager(
            userDefaults: testDefaults,
            dataSource: LocalAnnouncementProvider(),
            dateProvider: { dec15 }
        )

        let cardHost = UIHostingController(
            rootView: DashboardAnnouncementCardView(manager: manager, onOpenAnnouncementCenter: {})
                .padding(.horizontal, 24)
        )
        let cardSize = cardHost.sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude))
        // Multi-line title + summary card must expand comfortably beyond a 1-line collapsed height
        XCTAssertGreaterThan(cardSize.height, 140)
        XCTAssertLessThanOrEqual(cardSize.width, width + 1)

        let centerHost = UIHostingController(rootView: AnnouncementCenterView(manager: manager, onNavigate: { _ in }))
        let centerSize = centerHost.sizeThatFits(in: CGSize(width: width, height: 956))
        XCTAssertGreaterThan(centerSize.height, 0)

        if let first = manager.latestAnnouncement {
            let detailHost = UIHostingController(
                rootView: AnnouncementDetailView(announcement: first, manager: manager, onSelectDestination: { _ in })
            )
            let detailSize = detailHost.sizeThatFits(in: CGSize(width: width, height: 956))
            XCTAssertGreaterThan(detailSize.height, 0)
        } else {
            XCTFail("Expected initial announcement for layout test")
        }
    }
}
