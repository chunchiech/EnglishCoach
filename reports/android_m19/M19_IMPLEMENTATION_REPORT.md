# M19 Implementation Report — UI Cleanup & Feedback Release

**Platform**: Android (`Android/EnglishCoachAndroid/`)  
**iOS Status**: Strictly Read-Only (`EnglishCoach/` untouched during M19)  
**Version Baseline**: `com.andy.englishcoach`, `versionCode = 19`, `versionName = "1.3.0"`

## 1. Summary of Changes

### STEP 1 — Dashboard Cleanup (`DashboardScreen.kt`)
- Removed the `"TOEIC 核心單字庫"` and `"個人單字收藏"` UI shortcut cards (`DashboardCompactShortcutCard`) from `ActionSection` in [DashboardScreen.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/dashboard/DashboardScreen.kt).
- Removed unused `onLibraryClicked` / `onSavedWordsClicked` parameters from `ActionSection` and the unused `DashboardCompactShortcutCard` composable.
- Preserved `LibraryScreen`, `PersonalSavedWordsScreen`, `SavedWordsStore`, Room v6 entities/DAOs, `MainActivity` routes (`"library"`, `"saved_words"`), and `PhotoTranslationScreen` word-saving calls.

### STEP 2 — Google Play Store Review (`SettingsScreen.kt`, `FeedbackAndShareHelper.kt`)
- Renamed Settings row `"幫我們評分"` to `"留下商店評價"` in [SettingsScreen.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/settings/SettingsScreen.kt).
- Updated `rateApp(context)` to invoke `FeedbackAndShareHelper.launchStoreReview(context)`:
  1. Calls `AppReviewManager.launchInAppReview(activity, ReviewMilestone.USER_INITIATED)`.
  2. Falls back to `market://details?id=com.andy.englishcoach` and then `https://play.google.com/store/apps/details?id=com.andy.englishcoach` when `activity == null` or `launched == false`.
- No fabricated `"評價已成功送出"` confirmation messages are shown.

### STEP 3 — User Feedback Email Flow (`SettingsFeedbackBottomSheet.kt`, `FeedbackAndShareHelper.kt`)
- Created [SettingsFeedbackBottomSheet.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/settings/SettingsFeedbackBottomSheet.kt) isolated from the frozen `InAppFeedbackBottomSheet` in `ChristmasGiftUnlockSuccessScreen.kt`.
- Supports 4 categories: `"功能許願"`, `"題目建議"`, `"學習體驗"`, `"其他回饋"`.
- Launches `Intent.ACTION_SENDTO` (`mailto:chunchiech@gmail.com`) via `FeedbackAndShareHelper.buildFeedbackEmailIntent(...)` with:
  - `EXTRA_SUBJECT = "EnglishCoach 使用者改善建議"`
  - `EXTRA_TEXT` containing subject, category, trimmed user feedback, and `App 版本：$versionName ($versionCode) / Android $androidRelease` (no sensitive data).
- Gracefully handles missing mail apps with inline guidance and copy fallback; never claims `"回饋已成功送達"`.

### STEP 4 — LINE & Android Native Share (`FeedbackAndShareHelper.kt`, `ChristmasThemeManager.kt`, `ChristmasShareUnlockDialog.kt`, `SettingsScreen.kt`)
- Updated `ChristmasThemeManager.CHRISTMAS_SHARE_MESSAGE` in [ChristmasThemeManager.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/christmas/ChristmasThemeManager.kt) to the exact 5-line fixed message:
  ```text
  🎄 聖誕快樂！🎄
  我最近在使用 EnglishCoach 學習多益，想邀請你一起學英文！
  如果你也想提升多益單字與英文口說能力，歡迎到 App Store 或 Google Play 搜尋：
  🔍 EnglishCoach TOEIC 多益單字口說
  年底一起努力，祝你多益考出好成績！
  ```
- Updated `SettingsScreen.kt` (`"分享 APP 給朋友"`) and [ChristmasShareUnlockDialog.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/christmas/ChristmasShareUnlockDialog.kt) to launch `Intent.createChooser(Intent(Intent.ACTION_SEND), ...)` with `type = "text/plain"` via `FeedbackAndShareHelper.launchShareChooser(...)`.
- Kept `LessonCelebrationScreen.kt` untouched to preserve `Stage3JRewardedAdAndPart1ImageTest`.

## 2. Modified & Created Files
- Created: `app/src/main/java/com/andy/englishcoach/util/FeedbackAndShareHelper.kt`
- Created: `app/src/main/java/com/andy/englishcoach/ui/settings/SettingsFeedbackBottomSheet.kt`
- Modified: `app/src/main/java/com/andy/englishcoach/ui/dashboard/DashboardScreen.kt`
- Modified: `app/src/main/java/com/andy/englishcoach/ui/settings/SettingsScreen.kt`
- Modified: `app/src/main/java/com/andy/englishcoach/christmas/ChristmasThemeManager.kt`
- Modified: `app/src/main/java/com/andy/englishcoach/christmas/ChristmasShareUnlockDialog.kt`
- Created: `app/src/test/java/com/andy/englishcoach/util/M19FeedbackShareReviewTest.kt`
- Created: `app/src/androidTest/java/com/andy/englishcoach/ui/M19UiCleanupAndFeedbackTest.kt`

## 3. Protected Modules Verification
- Billing (`BillingRepository.kt`, `GooglePlayBillingRepository.kt`, `PremiumEntitlementProvider.kt`, `PremiumProduct.kt`, `GooglePlayProductDetailsMapper.kt`): Untouched.
- AdMob / Daily Reward Quota / Room Schema v6 (`EnglishCoachDatabase.kt`) / SM-2: Untouched.
- `app/build.gradle.kts` (`versionCode = 19`, `versionName = "1.3.0"`): Untouched by M19.
- `ChristmasGiftUnlockSuccessScreen.kt`: Untouched (deferred to next release).
