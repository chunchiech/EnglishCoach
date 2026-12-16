package com.andy.englishcoach.announcement

import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

private class StubAnnouncementDataSource(
    private val items: List<Announcement>
) : AnnouncementDataSource {
    override fun loadAnnouncements(): List<Announcement> = items
}

private class StubRemoteAnnouncementDataSource(
    private val items: List<Announcement>
) : RemoteAnnouncementDataSource {
    override suspend fun fetchAnnouncements(): List<Announcement> = items
}

class AnnouncementManagerTest {

    @Test
    fun initialLocalAnnouncements_haveValidMetadata_realAndroidCtas_andPhotoTranslationWithoutCta() {
        val dec15 = AnnouncementDateHelper.makeTaipeiMillis(2026, 12, 15, 10, 0, 0)
        val manager = AnnouncementManager(
            readStore = InMemoryAnnouncementReadStore(),
            dataSource = LocalAnnouncementProvider(),
            clockMillisProvider = { dec15 }
        )

        val active = manager.activeAnnouncements
        assertEquals(4, active.size)

        // 1. Pinned TOEIC Listening -> toeic_hub
        val listening = active[0]
        assertEquals(LocalAnnouncementProvider.TOEIC_LISTENING_ANNOUNCEMENT_ID, listening.id)
        assertEquals(AnnouncementCategory.NEW_FEATURE, listening.category)
        assertTrue(listening.isPinned)
        assertEquals("開始練習", listening.cta?.title)
        assertEquals(AnnouncementCtaDestination.TOEIC_LISTENING, listening.cta?.destination)

        // 2. Daily Vocabulary -> learning
        val vocab = active[1]
        assertEquals(LocalAnnouncementProvider.DAILY_VOCABULARY_ANNOUNCEMENT_ID, vocab.id)
        assertEquals(AnnouncementCategory.STUDY_RECOMMENDATION, vocab.category)
        assertFalse(vocab.isPinned)
        assertEquals("開始今日學習", vocab.cta?.title)
        assertEquals(AnnouncementCtaDestination.DAILY_VOCABULARY, vocab.cta?.destination)

        // 3. Smart Review SM-2 -> review
        val review = active[2]
        assertEquals(LocalAnnouncementProvider.SMART_REVIEW_ANNOUNCEMENT_ID, review.id)
        assertEquals(AnnouncementCategory.STUDY_RECOMMENDATION, review.category)
        assertFalse(review.isPinned)
        assertEquals("前往複習", review.cta?.title)
        assertEquals(AnnouncementCtaDestination.SMART_REVIEW, review.cta?.destination)

        // 4. Photo Translation & TOEIC Reading live announcement with real CTA
        val photoPreview = active[3]
        assertEquals(LocalAnnouncementProvider.PHOTO_TRANSLATION_PREVIEW_ID, photoPreview.id)
        assertEquals(AnnouncementCategory.VERSION_UPDATE, photoPreview.category)
        assertFalse(photoPreview.isPinned)
        assertEquals("立即體驗照片翻譯", photoPreview.cta?.title)
        assertEquals(AnnouncementCtaDestination.PHOTO_TRANSLATION, photoPreview.cta?.destination)
    }

    @Test
    fun ctaRouter_mapsOnlyApprovedExistingAndroidRoutes() {
        assertEquals(
            setOf(
                AnnouncementCtaDestination.TOEIC_LISTENING,
                AnnouncementCtaDestination.TOEIC_READING,
                AnnouncementCtaDestination.DAILY_VOCABULARY,
                AnnouncementCtaDestination.SMART_REVIEW,
                AnnouncementCtaDestination.PHOTO_TRANSLATION
            ),
            AnnouncementCtaDestination.entries.toSet()
        )
        assertEquals("toeic_hub", AnnouncementCtaRouter.routeFor(AnnouncementCtaDestination.TOEIC_LISTENING))
        assertEquals("toeic_reading", AnnouncementCtaRouter.routeFor(AnnouncementCtaDestination.TOEIC_READING))
        assertEquals("learning", AnnouncementCtaRouter.routeFor(AnnouncementCtaDestination.DAILY_VOCABULARY))
        assertEquals("review", AnnouncementCtaRouter.routeFor(AnnouncementCtaDestination.SMART_REVIEW))
        assertEquals("photo_translation", AnnouncementCtaRouter.routeFor(AnnouncementCtaDestination.PHOTO_TRANSLATION))
    }

    @Test
    fun sorting_ordersNewestPublishedFirstAmongUnpinned() {
        val items = listOf(
            Announcement(
                id = "oldest",
                category = AnnouncementCategory.VERSION_UPDATE,
                title = "舊版更新",
                summary = "摘要",
                content = "內容",
                publishedAtMillis = AnnouncementDateHelper.makeTaipeiMillis(2026, 10, 1)
            ),
            Announcement(
                id = "newest",
                category = AnnouncementCategory.NEW_FEATURE,
                title = "最新功能",
                summary = "摘要",
                content = "內容",
                publishedAtMillis = AnnouncementDateHelper.makeTaipeiMillis(2026, 12, 10)
            ),
            Announcement(
                id = "middle",
                category = AnnouncementCategory.IMPORTANT_NOTICE,
                title = "中間公告",
                summary = "摘要",
                content = "內容",
                publishedAtMillis = AnnouncementDateHelper.makeTaipeiMillis(2026, 11, 15)
            )
        )

        val manager = AnnouncementManager(
            readStore = InMemoryAnnouncementReadStore(),
            dataSource = StubAnnouncementDataSource(items),
            clockMillisProvider = { AnnouncementDateHelper.makeTaipeiMillis(2026, 12, 20) }
        )

        assertEquals(listOf("newest", "middle", "oldest"), manager.activeAnnouncements.map { it.id })
        assertEquals("newest", manager.latestAnnouncement?.id)
    }

    @Test
    fun sorting_pinnedAnnouncementsAlwaysAppearFirst() {
        val items = listOf(
            Announcement(
                id = "unpinned_newest",
                category = AnnouncementCategory.NEW_FEATURE,
                title = "未置頂最新",
                summary = "摘要",
                content = "內容",
                publishedAtMillis = AnnouncementDateHelper.makeTaipeiMillis(2026, 12, 20),
                isPinned = false
            ),
            Announcement(
                id = "pinned_older",
                category = AnnouncementCategory.EVENT,
                title = "置頂較舊",
                summary = "摘要",
                content = "內容",
                publishedAtMillis = AnnouncementDateHelper.makeTaipeiMillis(2026, 11, 1),
                isPinned = true
            ),
            Announcement(
                id = "pinned_newer",
                category = AnnouncementCategory.IMPORTANT_NOTICE,
                title = "置頂較新",
                summary = "摘要",
                content = "內容",
                publishedAtMillis = AnnouncementDateHelper.makeTaipeiMillis(2026, 12, 1),
                isPinned = true
            )
        )

        val manager = AnnouncementManager(
            readStore = InMemoryAnnouncementReadStore(),
            dataSource = StubAnnouncementDataSource(items),
            clockMillisProvider = { AnnouncementDateHelper.makeTaipeiMillis(2026, 12, 25) }
        )

        assertEquals(
            listOf("pinned_newer", "pinned_older", "unpinned_newest"),
            manager.activeAnnouncements.map { it.id }
        )
        assertEquals("pinned_newer", manager.latestAnnouncement?.id)
    }

    @Test
    fun unreadAndReadState_updatesCountAndUiStateAndIsIdempotent() {
        val manager = AnnouncementManager(
            readStore = InMemoryAnnouncementReadStore(),
            dataSource = LocalAnnouncementProvider(),
            clockMillisProvider = { AnnouncementDateHelper.makeTaipeiMillis(2026, 12, 10) }
        )

        assertEquals(4, manager.unreadCount)
        assertTrue(manager.hasUnreadAnnouncements)
        assertEquals(4, manager.uiState.value.unreadCount)

        manager.markAsRead(LocalAnnouncementProvider.TOEIC_LISTENING_ANNOUNCEMENT_ID)
        assertTrue(manager.isRead(LocalAnnouncementProvider.TOEIC_LISTENING_ANNOUNCEMENT_ID))
        assertEquals(3, manager.unreadCount)
        assertEquals(3, manager.uiState.value.unreadCount)

        // Marking same ID again is idempotent
        manager.markAsRead(LocalAnnouncementProvider.TOEIC_LISTENING_ANNOUNCEMENT_ID)
        assertEquals(3, manager.unreadCount)

        manager.markAllAsRead()
        assertEquals(0, manager.unreadCount)
        assertFalse(manager.hasUnreadAnnouncements)
        assertFalse(manager.uiState.value.hasUnreadAnnouncements)
        manager.activeAnnouncements.forEach { item ->
            assertTrue(manager.isRead(item.id))
            assertFalse(manager.isUnread(item))
        }
    }

    @Test
    fun expiredAnnouncements_areHiddenAtBoundaryAndExcludedFromUnreadCount() {
        val dec31LastSecond = AnnouncementDateHelper.makeTaipeiMillis(2026, 12, 31, 23, 59, 59)
        val jan1_2027 = AnnouncementDateHelper.makeTaipeiMillis(2027, 1, 1, 0, 0, 0)

        val items = listOf(
            Announcement(
                id = "time_limited_event",
                category = AnnouncementCategory.EVENT,
                title = "限時活動",
                summary = "活動至 2026/12/31 止",
                content = "活動內容",
                publishedAtMillis = AnnouncementDateHelper.makeTaipeiMillis(2026, 12, 1),
                expiresAtMillis = dec31LastSecond,
                isPinned = true
            ),
            Announcement(
                id = "permanent_feature",
                category = AnnouncementCategory.NEW_FEATURE,
                title = "長期功能",
                summary = "摘要",
                content = "內容",
                publishedAtMillis = AnnouncementDateHelper.makeTaipeiMillis(2026, 11, 28),
                expiresAtMillis = null,
                isPinned = false
            )
        )

        var nowMillis = dec31LastSecond
        val manager = AnnouncementManager(
            readStore = InMemoryAnnouncementReadStore(),
            dataSource = StubAnnouncementDataSource(items),
            clockMillisProvider = { nowMillis }
        )

        // Still active at 2026/12/31 23:59:59 +08:00
        assertEquals(2, manager.activeAnnouncements.size)
        assertEquals("time_limited_event", manager.latestAnnouncement?.id)
        assertEquals(2, manager.unreadCount)

        // Automatically hidden at 2027/01/01 00:00:00 +08:00
        nowMillis = jan1_2027
        manager.refreshActiveWindow()
        assertEquals(1, manager.activeAnnouncements.size)
        assertEquals("permanent_feature", manager.latestAnnouncement?.id)
        assertEquals(1, manager.unreadCount)
        assertEquals(1, manager.uiState.value.unreadCount)
        assertFalse(manager.uiState.value.activeAnnouncements.any { it.id == "time_limited_event" })
    }

    @Test
    fun emptyState_reportsNoAnnouncementsAndZeroUnread() {
        val manager = AnnouncementManager(
            readStore = InMemoryAnnouncementReadStore(),
            dataSource = StubAnnouncementDataSource(emptyList()),
            clockMillisProvider = { AnnouncementDateHelper.makeTaipeiMillis(2026, 12, 10) }
        )

        assertTrue(manager.isEmpty)
        assertTrue(manager.activeAnnouncements.isEmpty())
        assertNull(manager.latestAnnouncement)
        assertEquals(0, manager.unreadCount)
        assertFalse(manager.hasUnreadAnnouncements)
        assertTrue(manager.uiState.value.isEmpty)
    }

    @Test
    fun readState_persistsAcrossAppRestartUsingSameStore() {
        val sharedStore = InMemoryAnnouncementReadStore()
        val dec10 = AnnouncementDateHelper.makeTaipeiMillis(2026, 12, 10)

        // First launch
        val session1 = AnnouncementManager(
            readStore = sharedStore,
            dataSource = LocalAnnouncementProvider(),
            clockMillisProvider = { dec10 }
        )
        assertEquals(4, session1.unreadCount)
        session1.markAsRead(LocalAnnouncementProvider.TOEIC_LISTENING_ANNOUNCEMENT_ID)
        session1.markAsRead(LocalAnnouncementProvider.SMART_REVIEW_ANNOUNCEMENT_ID)
        assertEquals(2, session1.unreadCount)

        // Simulated restart with fresh AnnouncementManager instance
        val session2 = AnnouncementManager(
            readStore = sharedStore,
            dataSource = LocalAnnouncementProvider(),
            clockMillisProvider = { dec10 }
        )
        assertTrue(session2.isRead(LocalAnnouncementProvider.TOEIC_LISTENING_ANNOUNCEMENT_ID))
        assertTrue(session2.isRead(LocalAnnouncementProvider.SMART_REVIEW_ANNOUNCEMENT_ID))
        assertFalse(session2.isRead(LocalAnnouncementProvider.DAILY_VOCABULARY_ANNOUNCEMENT_ID))
        assertFalse(session2.isRead(LocalAnnouncementProvider.PHOTO_TRANSLATION_PREVIEW_ID))
        assertEquals(2, session2.unreadCount)
    }

    @Test
    fun categoryFilter_andFutureRemoteRefresh_preserveReadState() = runBlocking {
        val manager = AnnouncementManager(
            readStore = InMemoryAnnouncementReadStore(),
            dataSource = LocalAnnouncementProvider(),
            clockMillisProvider = { AnnouncementDateHelper.makeTaipeiMillis(2026, 12, 10) }
        )

        assertEquals(1, manager.activeAnnouncements(AnnouncementCategory.NEW_FEATURE).size)
        assertEquals(2, manager.activeAnnouncements(AnnouncementCategory.STUDY_RECOMMENDATION).size)
        assertEquals(1, manager.activeAnnouncements(AnnouncementCategory.VERSION_UPDATE).size)
        assertEquals(0, manager.activeAnnouncements(AnnouncementCategory.EVENT).size)

        manager.markAsRead(LocalAnnouncementProvider.TOEIC_LISTENING_ANNOUNCEMENT_ID)

        val remote = StubRemoteAnnouncementDataSource(
            items = listOf(
                Announcement(
                    id = LocalAnnouncementProvider.TOEIC_LISTENING_ANNOUNCEMENT_ID,
                    category = AnnouncementCategory.NEW_FEATURE,
                    title = "TOEIC 英文聽力，開始練習！",
                    summary = "摘要",
                    content = "內容",
                    publishedAtMillis = AnnouncementDateHelper.makeTaipeiMillis(2026, 12, 1)
                ),
                Announcement(
                    id = "remote_v1_4_update",
                    category = AnnouncementCategory.VERSION_UPDATE,
                    title = "EnglishCoach Android 1.4 更新",
                    summary = "新增更多學習功能",
                    content = "完整更新內容",
                    publishedAtMillis = AnnouncementDateHelper.makeTaipeiMillis(2026, 12, 12)
                )
            )
        )

        manager.refreshFromRemote(remote)

        assertEquals(2, manager.activeAnnouncements.size)
        assertTrue(manager.isRead(LocalAnnouncementProvider.TOEIC_LISTENING_ANNOUNCEMENT_ID))
        assertFalse(manager.isRead("remote_v1_4_update"))
        assertEquals(1, manager.unreadCount)
    }

    @Test
    fun dateFormatting_usesAsiaTaipeiTimezone() {
        val millis = AnnouncementDateHelper.makeTaipeiMillis(2026, 12, 1, 0, 30, 0)
        assertEquals("2026/12/01", AnnouncementDateHelper.formatShortDate(millis))
    }
}
