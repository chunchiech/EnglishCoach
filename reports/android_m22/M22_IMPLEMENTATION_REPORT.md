# M22 Implementation Report — Store Review, Feedback, TOEIC White Box & PRO Paywall Upgrade

**Platform**: Android (`Android/EnglishCoachAndroid/`)  
**iOS Status**: Strictly Read-Only (`EnglishCoach/` untouched)  
**Build Output**: Debug APK only (`app-debug.apk`, `146M`). No Release AAB generated per M22 instructions.

## 1. Summary of Changes

### STEP 1 — Store Review Direct Google Play Intent (`FeedbackAndShareHelper.kt`, `SettingsScreen.kt`)
- Added `FeedbackAndShareHelper.openPlayStoreListing(context)` in [FeedbackAndShareHelper.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/util/FeedbackAndShareHelper.kt) using `BuildConfig.APPLICATION_ID` (`com.andy.englishcoach`).
- Prioritizes `market://details?id=${BuildConfig.APPLICATION_ID}`, falling back to `https://play.google.com/store/apps/details?id=${BuildConfig.APPLICATION_ID}` on `ActivityNotFoundException`/failure without crashing.
- Updated `rateApp(context)` in [SettingsScreen.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/settings/SettingsScreen.kt) to call `FeedbackAndShareHelper.openPlayStoreListing(context)` directly (no Google Play In-App Review API).

### STEP 2 — Trustworthy Feedback Send Confirmation Flow (`SettingsFeedbackBottomSheet.kt`)
- Updated [SettingsFeedbackBottomSheet.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/settings/SettingsFeedbackBottomSheet.kt) with a 3-stage state machine (`FeedbackComposerStage`):
  1. `COMPOSING`: Selects category (`功能許願`, `題目建議`, `學習體驗`, `其他回饋`), enters text, taps `"送出改善建議"`, and launches `ACTION_SENDTO` (`mailto:chunchiech@gmail.com`, subject `"EnglishCoach 使用者改善建議"`).
  2. `AWAITING_CONFIRMATION`: Shown after opening the external mail app — explicitly asks the user to tap `"我已寄出"` or `"尚未寄出"` (never fabricates send completion).
  3. `CONFIRMED_SENT`: Shown only after explicit `"我已寄出"` tap — renders iOS-parity green check icon, `"郵件已送出"`, `"感謝你主動寄送意見給我們！團隊收到郵件後會仔細閱讀每一則建議。"`, and `"完成"` button.

### STEP 3 — TOEIC White Box UI Fix (`purple_parrot.png`, `ToeicPracticeScreen.kt`)
- Converted [purple_parrot.png](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/res/drawable/purple_parrot.png) outer contiguous near-white background (`RGB >= 238`) to true transparent `RGBA (1024x1024)` while preserving Bobo the Purple Parrot intact.
- Updated Part 1 photograph rendering in [ToeicPracticeScreen.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/toeic/ToeicPracticeScreen.kt) from `ContentScale.Fit` to `ContentScale.Crop` inside the rounded bordered frame.

### STEP 4 — PRO Paywall Upgrade (`PaywallPresentationModel.kt`, `PaywallBottomSheet.kt`)
- Upgraded [PaywallPresentationModel.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/paywall/PaywallPresentationModel.kt) and [PaywallBottomSheet.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/paywall/PaywallBottomSheet.kt) referencing iOS `PremiumView.swift` (read-only):
  - Added `EnglishCoach PRO` brand badge + gradient crown header + explicit `X` close button.
  - Updated Free vs PRO comparison table to cover all implemented Android features (`TOEIC 聽力 Part 1–4`, `3,600 核心商務多益單字庫`, `照片翻譯與雙向語音翻譯`, `TOEIC 閱讀 Part 5–7`, `智慧複習（SM-2）與口說練習`, `廣告體驗與專屬特權`).
  - Added `ProContinuousPromiseCard`.
  - Computed `equivalentMonthlyText`, `savingsDetailText`, and `badgeText` dynamically from real Google Play `ProductDetails.localizedPrice` (zero hardcoded prices).

## 2. Modified & Created Files
- Modified: `app/src/main/java/com/andy/englishcoach/util/FeedbackAndShareHelper.kt`
- Modified: `app/src/main/java/com/andy/englishcoach/ui/settings/SettingsScreen.kt`
- Modified: `app/src/main/java/com/andy/englishcoach/ui/settings/SettingsFeedbackBottomSheet.kt`
- Modified: `app/src/main/res/drawable/purple_parrot.png`
- Modified: `app/src/main/java/com/andy/englishcoach/ui/toeic/ToeicPracticeScreen.kt`
- Modified: `app/src/main/java/com/andy/englishcoach/ui/paywall/PaywallPresentationModel.kt`
- Modified: `app/src/main/java/com/andy/englishcoach/ui/paywall/PaywallBottomSheet.kt`
- Modified: `app/src/test/java/com/andy/englishcoach/ui/paywall/PaywallPresentationAndUxTest.kt`
- Created: `app/src/test/java/com/andy/englishcoach/M22UpgradeAndFixesUnitTest.kt`
- Created: `app/src/androidTest/java/com/andy/englishcoach/ui/M22UpgradeAndFixesUiTest.kt`

## 3. Protected Modules Status
- `GooglePlayBillingRepository.kt`, `BillingRepository.kt`, `PremiumEntitlementProvider.kt`, `PremiumProduct.kt`, `GooglePlayProductDetailsMapper.kt`, Room Schema v6, SM-2 core, and `EnglishCoach/` (iOS): **100% Untouched**.
