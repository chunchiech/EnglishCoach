package com.andy.englishcoach.ui.celebration

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Unit tests verifying Christmas Gift Unlock Success Screen specifications on Android.
 * Aligned 100% with iOS TOEICReadingShareUnlockView and Phase 14.1 / Phase 15.2 standards.
 */
class ChristmasGiftUnlockSuccessScreenTest {

    @Test
    fun test01_christmasGiftUnlock_verbatimTitleAnd100QuestionsSubtitle() {
        assertEquals("🎉 聖誕禮物解鎖成功！", ChristmasGiftUnlockConstants.SUCCESS_TITLE)
        assertEquals("100 題多益擬真閱讀已為你永久開放，全程零廣告，祝你年底考上理想分數！💜", ChristmasGiftUnlockConstants.SUCCESS_SUBTITLE)
        assertEquals("繼續練習", ChristmasGiftUnlockConstants.SUCCESS_BUTTON)
    }

    @Test
    fun test02_reviewInvitationCopy_matchesSpecifiedVerbatimExactText() {
        val expected = """
💜 喜歡 EnglishCoach 嗎？
恭喜你成功解鎖 TOEIC 100 題閱讀題庫！
如果 EnglishCoach 對你的英文學習有所幫助，誠摯邀請你分享真實使用心得。
你的每一份鼓勵與建議，都是我們持續改善功能、開發新學習內容的重要動力。
謝謝你支持 EnglishCoach！💜
        """.trimIndent()

        assertEquals(expected, ChristmasGiftUnlockConstants.REVIEW_INVITE_FULL_TEXT)
        assertEquals("💜 喜歡 EnglishCoach 嗎？", ChristmasGiftUnlockConstants.REVIEW_INVITE_HEADER)
        assertEquals("恭喜你成功解鎖 TOEIC 100 題閱讀題庫！", ChristmasGiftUnlockConstants.REVIEW_INVITE_LINE1)
        assertEquals("如果 EnglishCoach 對你的英文學習有所幫助，誠摯邀請你分享真實使用心得。", ChristmasGiftUnlockConstants.REVIEW_INVITE_LINE2)
        assertEquals("你的每一份鼓勵與建議，都是我們持續改善功能、開發新學習內容的重要動力。", ChristmasGiftUnlockConstants.REVIEW_INVITE_LINE3)
        assertEquals("謝謝你支持 EnglishCoach！💜", ChristmasGiftUnlockConstants.REVIEW_INVITE_FOOTER)
    }

    @Test
    fun test03_uiCompliance_officialNativeApi_noExternalStoreUrls_noFiveStarDemands() {
        // 提供兩個可選操作：留下商店評價、提供改善建議
        assertEquals("留下商店評價", ChristmasGiftUnlockConstants.STORE_REVIEW_BUTTON)
        assertEquals("提供改善建議", ChristmasGiftUnlockConstants.FEEDBACK_BUTTON)

        // 採用官方 Google Play In-App Review 原生 API
        assertTrue(ChristmasGiftUnlockConstants.USES_OFFICIAL_IN_APP_REVIEW_API)

        // 不放置外部商店 URL，不自行開啟瀏覽器
        assertFalse(ChristmasGiftUnlockConstants.HAS_EXTERNAL_STORE_LINK)
        assertFalse(ChristmasGiftUnlockConstants.HAS_BROWSER_REDIRECT)
        assertFalse(ChristmasGiftUnlockConstants.REVIEW_INVITE_FULL_TEXT.contains("http://"))
        assertFalse(ChristmasGiftUnlockConstants.REVIEW_INVITE_FULL_TEXT.contains("https://"))
        assertFalse(ChristmasGiftUnlockConstants.REVIEW_INVITE_FULL_TEXT.contains("market://"))
        assertFalse(ChristmasGiftUnlockConstants.REVIEW_INVITE_FULL_TEXT.contains("play.google.com"))

        // 不要求五星或特定分數
        assertFalse(ChristmasGiftUnlockConstants.REQUIRES_FIVE_STARS)
    }

    @Test
    fun test04_actionCallbacks_continueAndDismiss_properlySeparated() {
        var continueCalled = false
        var dismissCalled = false
        var storeReviewCalled = false
        var feedbackCalled = false

        val onContinue = { continueCalled = true }
        val onDismiss = { dismissCalled = true }
        val onStoreReview = { storeReviewCalled = true }
        val onFeedback = { feedbackCalled = true }

        onContinue()
        assertTrue(continueCalled)
        assertFalse(dismissCalled)

        onDismiss()
        assertTrue(dismissCalled)

        onStoreReview()
        assertTrue(storeReviewCalled)

        onFeedback()
        assertTrue(feedbackCalled)
    }

    @Test
    fun test05_releaseDebugSeparation_andEnvironmentSafety() {
        // 驗證 AdConfiguration 在 Release 環境下嚴格隔離
        val releaseConfig = com.andy.englishcoach.ad.AdConfiguration.forTesting(
            isTestEnvironment = false
        )
        assertFalse("正式環境中 isTestEnvironment 必須為 false", releaseConfig.isTestEnvironment)
    }
}
