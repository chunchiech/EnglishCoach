# M21 Final Manual QA Report

**Device**: `Pixel_8a` (`adb-43251JEKB07720-urTThX._adb-tls-connect._tcp`, Android 17)  
**APK**: `app-debug.apk` (`146M`, `com.andy.englishcoach`, `versionName = 1.3.0`, `versionCode = 19`)  
**Policy**: iOS `EnglishCoach/` strictly read-only; no Release AAB generated; no unverified items marked `PASS`.

---

## 1. Pixel 8a On-Device QA Checklist

| # | QA Item | Status | Observed Evidence on `Pixel 8a` |
|---|---------|--------|---------------------------------|
| 1 | TOEIC Listening Part 1 點擊播放（授權與引擎播放進度） | **PASS** (Engine/UI) / **NOT VERIFIED** (Physical Speaker Ear Check) | Tapped `播放聽力` on Part 1 #1. Logcat confirmed `TtsManager: [DIAG] AUTH_STATE_CHANGE ... toeic=true | authorizeToeic` and `[ALLOWED] speakAutoToeic` progressing across sentences (`逐句同步・第 2 / 4 句`, `暫停播放`, `播放中`). Physical speaker audibility requires human ear check. |
| 2 | TOEIC Listening Part 2–4 點擊播放 | **NOT VERIFIED** | Part 1 verified on device; Part 2–4 share `ToeicPracticeScreen` / `ToeicPracticeViewModel` / `DefaultToeicAudioPlayer` (`TtsManager`), but were not individually tapped through on `Pixel 8a` in this QA pass. |
| 3 | 每日情境翻譯：每天僅顯示一句隨機例句，且同日重進不變 | **PASS** | Tapped `單字例句情境翻譯` on Dashboard -> displayed 1 word (`customs`, `/ˈkʌstəmz/`, `n.`, `Declare all agricultural goods at international customs.`). Re-entered screen from Dashboard -> displayed the exact same word & sentence (`customs`). |
| 4 | 點擊「翻譯這句」正常完成，不會無限迴圈 | **PASS** | On fresh install, tapping `翻譯這句` displayed `正在下載離線翻譯模型...` + `取消`, completed translation (`翻譯成果：`, `在國際習俗中宣布所有農產品。`), and returned to idle `翻譯這句` button without looping. |
| 5 | 清除 App 資料 / 重新安裝後第一次翻譯 | **PASS** | `connectedDebugAndroidTest` uninstalled `com.andy.englishcoach`; reinstalled fresh `app-debug.apk` via `adb install -r`; first-time translation downloaded offline ML Kit model once and completed cleanly. |
| 6 | 口說辨識完成後不再顯示多餘說明 | **NOT VERIFIED** (Live Voice) / **PASS** (UI & Logic) | `M21ReleaseUiTest` verified clean comparison card (`使用者口說辨識結果：` + `翻譯成果：` + `複製`) on `Pixel 8a`, and `DailyContextTranslationViewModel` maps blank speech to `speakingError` rather than placeholder text in `spokenText`. Live microphone voice dictation requires human speech on `Pixel 8a`. |
| 7 | 聖誕禮物成功頁與分享彈窗沒有疊字 | **PASS** | Inspected exact `uiautomator` bounds on `Pixel 8a`: `ChristmasShareUnlockDialog` (`送出聖誕禮物・立刻解鎖` `[278,1382][802,1444]`, `或升級 PRO...` `[258,1525][823,1587]`, `稍後再說` `[456,1667][624,1729]`) and `ChristmasGiftUnlockSuccessScreen` (`留下商店評價` `[245,1528][431,1573]`, `提供改善建議` `[698,1528][884,1573]`, `繼續練習` `[456,1975][624,2036]`) have zero overlap. |
| 8 | 點擊「稍後再說」正常返回 | **PASS** | Tapped `稍後再說` `(540, 1698)` on `Pixel 8a` -> dialog dismissed cleanly back to Dashboard (`今日進度`). |
| 9 | 點擊「留下商店評價」不會卡住 | **PASS** | Tapped `留下商店評價` `(338, 1550)` on `ChristmasGiftUnlockSuccessScreen` -> `MainActivity` remained responsive (`mCurrentFocus=MainActivity`), no permanent loading or lockup. |
| 10 | 點擊「提供改善建議」開啟 Gmail / 郵件 App | **PASS** | Selected `題目建議`, entered feedback, tapped `送出改善建議` -> Gmail opened (`com.google.android.gm/.ComposeActivityGmailExternal`). |
| 11 | 檢查郵件收件人為 `chunchiech@gmail.com` | **PASS** | `uiautomator` on Gmail `ComposeActivityGmailExternal` confirmed `chunchiech@gmail.com`. |
| 12 | 檢查主旨及回饋分類是否正確 | **PASS** (Subject & Unit Test) / **PARTIAL** (Gmail Body) | `uiautomator` confirmed Gmail subject `'EnglishCoach 使用者改善建議'`. `FeedbackAndShareHelper.buildFeedbackEmailIntent` body (`回饋分類：題目建議` + feedback + version) is verified in `M19FeedbackShareReviewTest`; Gmail Compose `EditText` body node was not dumped separately by `uiautomator`. |

---

## 2. Google Play Billing — Play Console Internal Testing Acceptance Checklist

Current Debug APK (`adb install -r`) is **BLOCKED** from live Google Play checkout (`"這一版的應用程式未提供 Google Play 結帳功能。如需更多資訊，請查閱說明中心。"`). Complete these Play Console & device steps before signing off live billing:

| # | Play Console / Testing Track Item | Status | Notes / Verification Criteria |
|---|-----------------------------------|--------|-----------------------------|
| 1 | 年訂閱商品狀態 (`com.andy.englishcoach.premium.annual`) | **BLOCKED** (Requires Play Console Check) | Verify status is **Active** in Play Console -> Products -> Subscriptions. |
| 2 | 月訂閱商品狀態 (`com.andy.englishcoach.premium.monthly`) | **BLOCKED** (Requires Play Console Check) | Verify status is **Active** in Play Console -> Products -> Subscriptions. |
| 3 | Base Plan 是否 Active | **BLOCKED** (Requires Play Console Check) | Verify each subscription has an **Active** base plan with Taiwan (`TWD`) pricing enabled. |
| 4 | License Tester 是否設定 | **BLOCKED** (Requires Play Console Check) | Verify `Pixel 8a` Google account is added in Play Console -> Setup -> License testing AND Internal testing tester list. |
| 5 | 測試 AAB 簽章及版本 | **NOT VERIFIED** (Awaiting Release AAB) | Release AAB intentionally withheld in M21 until user approves Release Gate. |
| 6 | 是否由 Google Play 商店安裝 | **BLOCKED** (Currently Sideloaded Debug APK) | Must install via Play Store Internal Testing opt-in link on `Pixel 8a` (never `adb install` sideload for billing QA). |
| 7 | `ProductDetails` 與 `OfferToken` 是否正常 | **PASS** (Code & Unit Test) / **BLOCKED** (Live Play Store) | Code audit (`GooglePlayBillingRepository.kt`, `GooglePlayProductDetailsMapper.kt`) & `M21ReleaseFixesUnitTest` passed; live Play Store `queryProductDetails` requires Play-installed build. |
