package com.andy.englishcoach.announcement

import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/**
 * Categories supported by the EnglishCoach Android Announcement Center.
 * Mirrors iOS 1.2.4 AnnouncementCategory.
 */
enum class AnnouncementCategory(val displayName: String) {
    EVENT("活動"),
    NEW_FEATURE("新功能"),
    VERSION_UPDATE("版本更新"),
    IMPORTANT_NOTICE("重要通知"),
    STUDY_RECOMMENDATION("學習推薦")
}

/**
 * Verified, genuinely existing in-app destinations allowed for M1 Android Announcement CTAs.
 * Strictly restricted to existing implemented modules:
 * - TOEIC Listening ("toeic_hub")
 * - Daily Vocabulary ("learning")
 * - Smart Review ("review")
 * Unimplemented features (e.g., Photo Translation, TOEIC Reading) MUST NOT register CTAs yet.
 */
enum class AnnouncementCtaDestination {
    TOEIC_LISTENING,
    TOEIC_READING,
    DAILY_VOCABULARY,
    SMART_REVIEW,
    PHOTO_TRANSLATION
}

/**
 * Deterministic navigation route resolver for Announcement CTA destinations.
 */
object AnnouncementCtaRouter {
    const val ROUTE_TOEIC_LISTENING = "toeic_hub"
    const val ROUTE_TOEIC_READING = "toeic_reading"
    const val ROUTE_DAILY_VOCABULARY = "learning"
    const val ROUTE_SMART_REVIEW = "review"
    const val ROUTE_PHOTO_TRANSLATION = "photo_translation"

    fun routeFor(destination: AnnouncementCtaDestination): String = when (destination) {
        AnnouncementCtaDestination.TOEIC_LISTENING -> ROUTE_TOEIC_LISTENING
        AnnouncementCtaDestination.TOEIC_READING -> ROUTE_TOEIC_READING
        AnnouncementCtaDestination.DAILY_VOCABULARY -> ROUTE_DAILY_VOCABULARY
        AnnouncementCtaDestination.SMART_REVIEW -> ROUTE_SMART_REVIEW
        AnnouncementCtaDestination.PHOTO_TRANSLATION -> ROUTE_PHOTO_TRANSLATION
    }
}

data class AnnouncementCta(
    val title: String,
    val destination: AnnouncementCtaDestination
)

data class Announcement(
    val id: String,
    val category: AnnouncementCategory,
    val title: String,
    val summary: String,
    val content: String,
    val publishedAtMillis: Long,
    val expiresAtMillis: Long? = null,
    val isPinned: Boolean = false,
    val cta: AnnouncementCta? = null,
    val imageResName: String? = null
) {
    /**
     * Returns true when [expiresAtMillis] is configured and [nowMillis] is strictly later than [expiresAtMillis].
     */
    fun isExpired(nowMillis: Long): Boolean {
        val expiry = expiresAtMillis ?: return false
        return nowMillis > expiry
    }

    fun formattedPublishedDate(timeZone: TimeZone = AnnouncementDateHelper.taipeiTimeZone): String =
        AnnouncementDateHelper.formatShortDate(publishedAtMillis, timeZone)

    fun formattedExpiryDate(timeZone: TimeZone = AnnouncementDateHelper.taipeiTimeZone): String? =
        expiresAtMillis?.let { AnnouncementDateHelper.formatShortDate(it, timeZone) }
}

/**
 * Asia/Taipei calendar & formatting helper matching iOS AnnouncementDateHelper.
 */
object AnnouncementDateHelper {
    val taipeiTimeZone: TimeZone
        get() = TimeZone.getTimeZone("Asia/Taipei")

    fun makeTaipeiMillis(
        year: Int,
        month: Int,
        day: Int,
        hour: Int = 0,
        minute: Int = 0,
        second: Int = 0
    ): Long {
        val cal = Calendar.getInstance(taipeiTimeZone, Locale.TAIWAN).apply {
            clear()
            set(Calendar.YEAR, year)
            set(Calendar.MONTH, month - 1) // Calendar.MONTH is 0-based
            set(Calendar.DAY_OF_MONTH, day)
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, second)
            set(Calendar.MILLISECOND, 0)
        }
        return cal.timeInMillis
    }

    fun formatShortDate(millis: Long, timeZone: TimeZone = taipeiTimeZone): String {
        val formatter = SimpleDateFormat("yyyy/MM/dd", Locale.TAIWAN).apply {
            this.timeZone = timeZone
        }
        return formatter.format(Date(millis))
    }
}

/**
 * Synchronous local announcement source.
 */
interface AnnouncementDataSource {
    fun loadAnnouncements(): List<Announcement>
}

/**
 * Reserved asynchronous interface for future remote announcement API integration.
 */
interface RemoteAnnouncementDataSource {
    suspend fun fetchAnnouncements(): List<Announcement>
}

/**
 * Phase M1 local announcement provider for Android.
 * CTAs strictly target existing implemented screens (TOEIC Listening, Daily Vocabulary, Smart Review).
 * Photo Translation is displayed as an informational preview announcement with NO CTA (`cta = null`).
 */
class LocalAnnouncementProvider(
    private val includeChristmasEvent: Boolean = false
) : AnnouncementDataSource {
    companion object {
        const val CHRISTMAS_SHARE_ANNOUNCEMENT_ID = "christmas_share_2026"
        const val TOEIC_LISTENING_ANNOUNCEMENT_ID = "android_toeic_listening_2026"
        const val DAILY_VOCABULARY_ANNOUNCEMENT_ID = "android_daily_vocabulary_2026"
        const val SMART_REVIEW_ANNOUNCEMENT_ID = "android_smart_review_sm2_2026"
        const val PHOTO_TRANSLATION_PREVIEW_ID = "android_photo_translation_preview_2026"
    }

    override fun loadAnnouncements(): List<Announcement> = buildList {
        if (includeChristmasEvent) {
            add(
                Announcement(
                    id = CHRISTMAS_SHARE_ANNOUNCEMENT_ID,
                    category = AnnouncementCategory.EVENT,
                    title = "🎄 聖誕限定禮物：100 題 TOEIC 閱讀免費送",
                    summary = "分享給 1 位好友，立即為自己永久解鎖 Part 5~7 擬真閱讀測驗，全程零廣告。",
                    content = "2026/12/01～2026/12/31 期間，只要將 EnglishCoach 分享給 1 位好友，即可永久解鎖 100 題 TOEIC 閱讀測驗（含 Part 5、Part 6、Part 7 與完整解析），全程零廣告！",
                    publishedAtMillis = AnnouncementDateHelper.makeTaipeiMillis(2026, 12, 1, 0, 0, 0),
                    expiresAtMillis = AnnouncementDateHelper.makeTaipeiMillis(2026, 12, 31, 23, 59, 59),
                    isPinned = true,
                    cta = AnnouncementCta(
                        title = "立即前往領取",
                        destination = AnnouncementCtaDestination.TOEIC_READING
                    )
                )
            )
        }
        addAll(
            listOf(
                Announcement(
                    id = TOEIC_LISTENING_ANNOUNCEMENT_ID,
            category = AnnouncementCategory.NEW_FEATURE,
            title = "TOEIC 英文聽力，開始練習！",
            summary = "Part 1～4 共 102 題原創聽力題庫上線，支援五段變速與逐句中英翻譯解析。",
            content = "EnglishCoach 現已提供 TOEIC Part 1～4 英文聽力練習！涵蓋照片描述、應答問題、簡短對話與獨白，支援 0.5x～1.5x 五段語速調整、完整中英對照腳本與詳解破題，幫助你穩定提升商務聽力與實戰作答速度。",
            publishedAtMillis = AnnouncementDateHelper.makeTaipeiMillis(2026, 12, 1, 0, 0, 0),
            expiresAtMillis = null,
            isPinned = true,
            cta = AnnouncementCta(
                title = "開始練習",
                destination = AnnouncementCtaDestination.TOEIC_LISTENING
            )
        ),
        Announcement(
            id = DAILY_VOCABULARY_ANNOUNCEMENT_ID,
            category = AnnouncementCategory.STUDY_RECOMMENDATION,
            title = "每日核心多益單字，建立穩定學習節奏",
            summary = "從 550+ 基礎、750+ 進階到 860+ 金證，共 3,600 個核心字彙搭配例句發音。",
            content = "每天花 5 分鐘完成今日單字卡片學習與隨堂測驗，透過道地商務例句與標準發音打好字彙基礎，循序漸進邁向多益理想分數。",
            publishedAtMillis = AnnouncementDateHelper.makeTaipeiMillis(2026, 11, 28, 12, 0, 0),
            expiresAtMillis = null,
            isPinned = false,
            cta = AnnouncementCta(
                title = "開始今日學習",
                destination = AnnouncementCtaDestination.DAILY_VOCABULARY
            )
        ),
        Announcement(
            id = SMART_REVIEW_ANNOUNCEMENT_ID,
            category = AnnouncementCategory.STUDY_RECOMMENDATION,
            title = "用 SM-2 智慧複習高效記憶多益單字",
            summary = "搭配科學間隔重複排程，精準鎖定容易遺忘的 TOEIC 核心單字。",
            content = "每天完成單字學習與測驗後，系統會依據 SM-2 間隔重複演算法自動安排複習時間，幫助你在最佳記憶點鞏固 3,600 個多益核心單字，大幅提升長期留存率。",
            publishedAtMillis = AnnouncementDateHelper.makeTaipeiMillis(2026, 11, 25, 12, 0, 0),
            expiresAtMillis = null,
            isPinned = false,
            cta = AnnouncementCta(
                title = "前往複習",
                destination = AnnouncementCtaDestination.SMART_REVIEW
            )
        ),
        Announcement(
            id = PHOTO_TRANSLATION_PREVIEW_ID,
            category = AnnouncementCategory.VERSION_UPDATE,
            title = "照片翻譯與 TOEIC 閱讀正式上線！",
            summary = "拍照或匯入英文截圖即可本機 OCR 翻譯成繁中，TOEIC 閱讀 Part 5–7 共 286 題同步免費開放。",
            content = "EnglishCoach Android 正式上線「照片翻譯」與「TOEIC 閱讀 Part 5–7」！只需拍照或從相簿匯入英文圖片，即可本機離線 OCR 辨識、朗讀發音與翻譯成繁體中文；並可搭配 286 題原創閱讀與限時模擬測驗全面強化實戰力。",
            publishedAtMillis = AnnouncementDateHelper.makeTaipeiMillis(2026, 11, 22, 12, 0, 0),
            expiresAtMillis = null,
            isPinned = false,
            cta = AnnouncementCta(
                title = "立即體驗照片翻譯",
                destination = AnnouncementCtaDestination.PHOTO_TRANSLATION
            )
        )
            )
        )
    }
}
