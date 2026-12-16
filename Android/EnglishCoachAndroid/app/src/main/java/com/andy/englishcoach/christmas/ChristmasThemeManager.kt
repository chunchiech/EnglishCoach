package com.andy.englishcoach.christmas

import android.content.Context
import android.content.SharedPreferences
import java.time.Clock
import java.time.LocalDate
import java.time.Month
import java.time.ZoneId
import java.time.format.DateTimeFormatter

/**
 * Christmas Edition theme & seasonal date manager for EnglishCoach Android.
 * Source of truth: iOS ChristmasThemeManager.swift.
 * - Automatically activates from December 1 to December 31 every year (Asia/Taipei).
 * - Automatically reverts to the classic theme on January 1.
 * - Completely server-independent; supports optional manual override for testing.
 */
class ChristmasThemeManager(
    private val prefs: SharedPreferences? = null,
    private val clock: Clock = Clock.system(ZoneId.of("Asia/Taipei"))
) {
    companion object {
        const val PREFS_NAME = "englishcoach_christmas_prefs"
        const val KEY_MANUAL_OVERRIDE = "christmas_edition_theme_manual_override"
        const val KEY_READING_UNLOCKED_PERMANENTLY = "toeic_reading_unlocked_via_share"

        const val CARD_BADGE_CHRISTMAS = "🎄 聖誕送禮・免費解鎖"
        const val READING_CARD_SUBTITLE = "Part 5~7 擬真測驗・即時詳解破題"

        const val PASS_TITLE = "🎄 聖誕限定禮物：100 題閱讀免費送"
        const val PASS_SUBTITLE = "送 1 位朋友這份多益聖誕禮，立即為自己永久解鎖 100 題擬真閱讀，全程零廣告！"
        const val PASS_MAIN_OFFER = "🎁 分享給 1 位好友，永久免費解鎖 100 題 TOEIC 閱讀！"
        const val PASS_CTA = "🎁 送出聖誕禮物・立刻解鎖"
        const val PASS_FOOTER = "或升級 PRO 直接解鎖全站功能"

        val CHRISTMAS_SHARE_MESSAGE = """
            🎄 聖誕快樂！🎄
            我最近在使用 EnglishCoach 學習多益，想邀請你一起學英文！
            如果你也想提升多益單字與英文口說能力，歡迎到 App Store 或 Google Play 搜尋：
            🔍 EnglishCoach TOEIC 多益單字口說
            年底一起努力，祝你多益考出好成績！
        """.trimIndent()

        const val SUCCESS_TITLE = "🎉 聖誕禮物解鎖成功！"
        const val SUCCESS_CONTENT = "100 題多益擬真閱讀已為你永久開放，全程零廣告，祝你年底考上理想分數！"
        const val SUCCESS_BUTTON = "繼續練習"
        const val SUCCESS_WISH = "祝你聖誕快樂，考上理想分數！💜"

        const val HERO_CAMPAIGN_BADGE = "🎄 聖誕送禮活動"
        const val HERO_CAMPAIGN_MAIN_TITLE = "送朋友一份多益禮物，免費解鎖 100 題閱讀！"
        const val HERO_CAMPAIGN_SUBTITLE = "分享給 1 位朋友，立即解鎖 Part 5～7 擬真閱讀測驗。"
        const val HERO_CAMPAIGN_CTA = "🎁 送出聖誕禮物・立即解鎖"
        const val HERO_CAMPAIGN_PERIOD = "2026/12/01～2026/12/31"
        const val HERO_HIGHLIGHT_QUESTIONS = "100 題 TOEIC 閱讀測驗 (Part 5, 6, 7)"
        const val HERO_HIGHLIGHT_INSTANT_UNLOCK = "分享完成立即解鎖"
        const val HERO_HIGHLIGHT_PERMANENT = "永久使用權限"
        const val HERO_HIGHLIGHT_AD_FREE = "100% 零廣告"

        fun create(context: Context): ChristmasThemeManager {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            return ChristmasThemeManager(prefs = prefs)
        }
    }

    val isChristmasSeason: Boolean
        get() {
            val override = getManualOverride()
            if (override != null) return override
            val today = LocalDate.now(clock)
            return today.month == Month.DECEMBER
        }

    fun getManualOverride(): Boolean? {
        val p = prefs ?: return null
        if (!p.contains(KEY_MANUAL_OVERRIDE)) return null
        return p.getBoolean(KEY_MANUAL_OVERRIDE, false)
    }

    fun setManualOverride(value: Boolean?) {
        val p = prefs ?: return
        if (value == null) {
            p.edit().remove(KEY_MANUAL_OVERRIDE).apply()
        } else {
            p.edit().putBoolean(KEY_MANUAL_OVERRIDE, value).apply()
        }
    }

    fun isReadingUnlockedPermanently(): Boolean {
        return prefs?.getBoolean(KEY_READING_UNLOCKED_PERMANENTLY, false) ?: false
    }

    fun unlockReadingViaShare() {
        prefs?.edit()?.putBoolean(KEY_READING_UNLOCKED_PERMANENTLY, true)?.apply()
    }

    fun formattedCurrentTaipeiDate(): String {
        val today = LocalDate.now(clock)
        return today.format(DateTimeFormatter.ISO_LOCAL_DATE)
    }
}
