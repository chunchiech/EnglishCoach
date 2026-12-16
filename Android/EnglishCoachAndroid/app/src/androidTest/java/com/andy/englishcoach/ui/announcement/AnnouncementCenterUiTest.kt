package com.andy.englishcoach.ui.announcement

import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.SemanticsMatcher
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import com.andy.englishcoach.announcement.Announcement
import com.andy.englishcoach.announcement.AnnouncementCategory
import com.andy.englishcoach.announcement.AnnouncementCta
import com.andy.englishcoach.announcement.AnnouncementCtaDestination
import com.andy.englishcoach.announcement.AnnouncementDateHelper
import com.andy.englishcoach.announcement.AnnouncementUiState
import com.andy.englishcoach.announcement.LocalAnnouncementProvider
import com.andy.englishcoach.ui.theme.EnglishCoachAndroidTheme
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test

class AnnouncementCenterUiTest {

    @get:Rule
    val composeRule = createComposeRule()

    private val sampleAnnouncements: List<Announcement> = LocalAnnouncementProvider().loadAnnouncements()

    @Test
    fun dashboardAnnouncementCard_displaysUnreadBadgesAndTriggersOpen() {
        var opened = false
        val uiState = AnnouncementUiState(
            activeAnnouncements = sampleAnnouncements,
            readIds = emptySet()
        )

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                DashboardAnnouncementCard(
                    uiState = uiState,
                    onOpenAnnouncementCenter = { opened = true }
                )
            }
        }

        composeRule.onNodeWithText("最新公告").assertIsDisplayed()
        composeRule.onNodeWithText("NEW").assertIsDisplayed()
        composeRule.onNodeWithText("4").assertIsDisplayed()
        composeRule.onNodeWithText("查看全部").assertIsDisplayed()
        composeRule.onNodeWithText("TOEIC 英文聽力，開始練習！").assertIsDisplayed()

        composeRule.onNodeWithText("查看全部").performClick()
        assertTrue(opened)
    }

    @Test
    fun dashboardAnnouncementCard_hidesNewBadgeWhenAllRead() {
        val uiState = AnnouncementUiState(
            activeAnnouncements = sampleAnnouncements,
            readIds = sampleAnnouncements.map { it.id }.toSet()
        )

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                DashboardAnnouncementCard(
                    uiState = uiState,
                    onOpenAnnouncementCenter = {}
                )
            }
        }

        composeRule.onNodeWithText("最新公告").assertIsDisplayed()
        composeRule.onNodeWithText("NEW").assertDoesNotExist()
    }

    @Test
    fun announcementCenterScreen_filtersByCategoryAndMarksAllRead() {
        var markAllCalled = false
        var selectedAnnouncement: Announcement? = null
        val uiState = AnnouncementUiState(
            activeAnnouncements = sampleAnnouncements,
            readIds = emptySet()
        )

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                AnnouncementCenterScreen(
                    uiState = uiState,
                    onNavigateBack = {},
                    onSelectAnnouncement = { selectedAnnouncement = it },
                    onMarkAllAsRead = { markAllCalled = true }
                )
            }
        }

        composeRule.onNodeWithText("公告中心").assertIsDisplayed()
        composeRule.onNodeWithText("全部已讀").performClick()
        assertTrue(markAllCalled)

        composeRule.onNode(
            hasText("版本更新") and SemanticsMatcher.expectValue(SemanticsProperties.Role, Role.Tab)
        ).performClick()
        composeRule.onNodeWithText("照片翻譯與 TOEIC 閱讀正式上線！").assertIsDisplayed()
        composeRule.onNodeWithText("TOEIC 英文聽力，開始練習！").assertDoesNotExist()

        composeRule.onNodeWithText("照片翻譯與 TOEIC 閱讀正式上線！").performClick()
        assertEquals(LocalAnnouncementProvider.PHOTO_TRANSLATION_PREVIEW_ID, selectedAnnouncement?.id)
    }

    @Test
    fun announcementDetailScreen_marksReadAndTriggersValidCta() {
        var markedId: String? = null
        var routedDestination: AnnouncementCtaDestination? = null
        val target = Announcement(
            id = "test_listening",
            category = AnnouncementCategory.NEW_FEATURE,
            title = "TOEIC 英文聽力，開始練習！",
            summary = "摘要",
            content = "完整公告說明",
            publishedAtMillis = AnnouncementDateHelper.makeTaipeiMillis(2026, 12, 1),
            isPinned = true,
            cta = AnnouncementCta("開始練習", AnnouncementCtaDestination.TOEIC_LISTENING)
        )

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                AnnouncementDetailScreen(
                    announcement = target,
                    onNavigateBack = {},
                    onMarkAsRead = { markedId = it },
                    onNavigateCta = { routedDestination = it }
                )
            }
        }

        composeRule.waitForIdle()
        assertEquals("test_listening", markedId)
        composeRule.onNodeWithText("完整公告說明").assertIsDisplayed()
        composeRule.onNodeWithText("開始練習").performClick()
        assertEquals(AnnouncementCtaDestination.TOEIC_LISTENING, routedDestination)
    }

    @Test
    fun announcementDetailScreen_photoTranslationLiveAnnouncementHasValidCtaButton() {
        val photoAnnouncement = sampleAnnouncements.first {
            it.id == LocalAnnouncementProvider.PHOTO_TRANSLATION_PREVIEW_ID
        }
        var routedDestination: AnnouncementCtaDestination? = null

        composeRule.setContent {
            EnglishCoachAndroidTheme {
                AnnouncementDetailScreen(
                    announcement = photoAnnouncement,
                    onNavigateBack = {},
                    onMarkAsRead = {},
                    onNavigateCta = { routedDestination = it }
                )
            }
        }

        composeRule.onNodeWithText("照片翻譯與 TOEIC 閱讀正式上線！").assertIsDisplayed()
        composeRule.onNodeWithText("立即體驗照片翻譯").assertIsDisplayed().performClick()
        assertEquals(AnnouncementCtaDestination.PHOTO_TRANSLATION, routedDestination)
    }
}
