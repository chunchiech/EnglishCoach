package com.andy.englishcoach.data.preference

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.time.Clock
import java.time.Instant
import java.time.ZoneId

@RunWith(RobolectricTestRunner::class)
class StudyStreakManagerTest {

    private lateinit var context: Context
    private val taipei = ZoneId.of(StudyStreakManager.TIME_ZONE_ID)

    @Before
    fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        context.getSharedPreferences("test_study_streak", Context.MODE_PRIVATE).edit().clear().commit()
    }

    @Test
    fun testStreakProgressionIdempotencyAndResetAcrossDays() {
        val prefs = context.getSharedPreferences("test_study_streak", Context.MODE_PRIVATE)
        var currentInstant = Instant.parse("2026-12-01T14:00:00Z") // 2026-12-01 22:00 Asia/Taipei
        val mutableClock = object : Clock() {
            override fun getZone(): ZoneId = taipei
            override fun withZone(zone: ZoneId?): Clock = this
            override fun instant(): Instant = currentInstant
        }

        val manager = StudyStreakManager(prefs, mutableClock)
        assertEquals(0, manager.currentStreak.value)

        // Day 1: first activity -> streak = 1
        assertEquals(1, manager.recordStudyActivity())
        assertEquals(1, manager.currentStreak.value)
        assertEquals(1, manager.longestStreak.value)

        // Same day repeat -> idempotent (still 1)
        assertEquals(1, manager.recordStudyActivity())
        assertEquals(1, manager.currentStreak.value)

        // Day 2 (2026-12-02 00:30 Asia/Taipei = 2026-12-01 16:30 UTC) -> consecutive day increments to 2
        currentInstant = Instant.parse("2026-12-01T16:30:00Z")
        assertEquals(1, manager.refreshCurrentStreak()) // Still alive on Day 2 before activity
        assertEquals(2, manager.recordStudyActivity())
        assertEquals(2, manager.currentStreak.value)
        assertEquals(2, manager.longestStreak.value)

        // Skip Day 3 -> on Day 4, refresh drops currentStreak to 0, longest remains 2
        currentInstant = Instant.parse("2026-12-04T02:00:00Z")
        assertEquals(0, manager.refreshCurrentStreak())
        assertEquals(2, manager.longestStreak.value)

        // Activity on Day 4 restarts streak at 1 while preserving longestStreak = 2
        assertEquals(1, manager.recordStudyActivity())
        assertEquals(1, manager.currentStreak.value)
        assertEquals(2, manager.longestStreak.value)
    }
}
