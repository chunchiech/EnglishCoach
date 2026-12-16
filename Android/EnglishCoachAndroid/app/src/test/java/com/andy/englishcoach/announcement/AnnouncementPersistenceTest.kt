package com.andy.englishcoach.announcement

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/**
 * Robolectric persistence tests verifying real Android SharedPreferences read-state storage
 * across simulated app restarts, without touching Room Database or storing PII.
 */
@RunWith(RobolectricTestRunner::class)
class AnnouncementPersistenceTest {

    private lateinit var context: Context

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        context.getSharedPreferences(SharedPreferencesAnnouncementReadStore.PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .clear()
            .commit()
    }

    @After
    fun tearDown() {
        context.getSharedPreferences(SharedPreferencesAnnouncementReadStore.PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .clear()
            .commit()
    }

    @Test
    fun sharedPreferencesStore_persistsReadIdsAcrossAnnouncementManagerRestart() {
        val fixedNow = AnnouncementDateHelper.makeTaipeiMillis(2026, 12, 10, 9, 0, 0)

        // Session 1
        val manager1 = AnnouncementManager.create(
            context = context,
            dataSource = LocalAnnouncementProvider(),
            clockMillisProvider = { fixedNow }
        )
        assertEquals(4, manager1.unreadCount)

        manager1.markAsRead(LocalAnnouncementProvider.TOEIC_LISTENING_ANNOUNCEMENT_ID)
        manager1.markAsRead(LocalAnnouncementProvider.PHOTO_TRANSLATION_PREVIEW_ID)
        assertEquals(2, manager1.unreadCount)

        // Session 2 (fresh instance reading from actual Android SharedPreferences)
        val manager2 = AnnouncementManager.create(
            context = context,
            dataSource = LocalAnnouncementProvider(),
            clockMillisProvider = { fixedNow }
        )
        assertTrue(manager2.isRead(LocalAnnouncementProvider.TOEIC_LISTENING_ANNOUNCEMENT_ID))
        assertTrue(manager2.isRead(LocalAnnouncementProvider.PHOTO_TRANSLATION_PREVIEW_ID))
        assertFalse(manager2.isRead(LocalAnnouncementProvider.DAILY_VOCABULARY_ANNOUNCEMENT_ID))
        assertFalse(manager2.isRead(LocalAnnouncementProvider.SMART_REVIEW_ANNOUNCEMENT_ID))
        assertEquals(2, manager2.unreadCount)
    }

    @Test
    fun sharedPreferencesStore_markAllAsReadAndReset_persistCleanly() {
        val fixedNow = AnnouncementDateHelper.makeTaipeiMillis(2026, 12, 10, 9, 0, 0)

        val manager1 = AnnouncementManager.create(
            context = context,
            dataSource = LocalAnnouncementProvider(),
            clockMillisProvider = { fixedNow }
        )
        manager1.markAllAsRead()
        assertEquals(0, manager1.unreadCount)

        val manager2 = AnnouncementManager.create(
            context = context,
            dataSource = LocalAnnouncementProvider(),
            clockMillisProvider = { fixedNow }
        )
        assertEquals(0, manager2.unreadCount)
        assertFalse(manager2.hasUnreadAnnouncements)

        manager2.resetReadState()
        val manager3 = AnnouncementManager.create(
            context = context,
            dataSource = LocalAnnouncementProvider(),
            clockMillisProvider = { fixedNow }
        )
        assertEquals(4, manager3.unreadCount)
        assertTrue(manager3.hasUnreadAnnouncements)
    }
}
