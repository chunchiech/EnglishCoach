# M21 Implementation Report

**Platform**: Android (`Android/EnglishCoachAndroid/`)  
**iOS Status**: Strictly Read-Only (`EnglishCoach/` untouched)  
**Build Output**: Debug APK only (`app-debug.apk`, `146M`). No Release AAB generated per M21 instructions.

## 1. Completed Items

### STEP 1 — Christmas Gift Success / Share Dialog Layout Fix
- **[ChristmasShareUnlockDialog.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/christmas/ChristmasShareUnlockDialog.kt)**:
  - Made dialog body scrollable (`verticalScroll(rememberScrollState())`).
  - Moved `"稍後再說"` into the vertical `confirmButton` `Column` (`dismissButton` removed) with `heightIn(min = 40.dp)` and `fillMaxWidth()`, eliminating Material 3 `AlertDialog` `FlowRow` squeezing/overlap with `"或升級 PRO 直接解鎖全站功能"`.
- **[ChristmasGiftUnlockSuccessScreen.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/celebration/ChristmasGiftUnlockSuccessScreen.kt)**:
  - Added `navigationBarsPadding()` to the scrollable `Column`.
  - Updated `WarmReviewInvitationCard` buttons (`"留下商店評價"`, `"提供改善建議"`) to `heightIn(min = 44.dp)` with clean padding so text never clips or overlaps across screen sizes and Light/Dark Mode.

### STEP 2 & STEP 3 — Daily Contextual Translation Loop Fix & Speaking Text Cleanup
- **[MlKitTranslationService.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/translation/engine/MlKitTranslationService.kt)**:
  - Guarded `MlKitContext.initializeIfNeeded(...)` with `runCatching`.
  - Handled `TimeoutCancellationException` explicitly with clear user-facing errors while rethrowing structured `CancellationException` so user cancellation works cleanly.
- **[ContextualSpeakingModels.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/speaking/ContextualSpeakingModels.kt)**:
  - Added `translationStatusMessage: String? = null` and `translationRetryCount: Int = 0` to `WordExampleContextUiState`.
- **[DailyContextTranslationViewModel.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/learning/DailyContextTranslationViewModel.kt)**:
  - Fixed `loadDailyWord()` race condition: fetches `WordProgressDao.getProgress(...)` before updating `_dailyWord` and `_uiState` so background loading never overwrites active translation state.
  - Tracked single `translationJob: Job?` with `MAX_TRANSLATE_RETRIES = 2` (zero infinite automatic retries), `cancelTranslation()`, explicit model download status (`"正在檢查離線翻譯模型..."`, `"正在下載離線翻譯模型..."`, `"正在翻譯中..."`), and clean cancellation on `onScreenDisposed()`.
  - Updated empty speech recognition handling to report `speakingError` instead of injecting placeholder explanation text into `spokenText`.
- **[WordContextPracticeScreen.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/learning/WordContextPracticeScreen.kt)** & **[MainActivity.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/MainActivity.kt)**:
  - Added inline translation progress banner with `"取消"` button (`onCancelTranslation`).

### STEP 4 — Google Play Subscription Billing Audit
- Audited `GooglePlayBillingRepository.kt` (`billing-ktx` `9.1.0`), `GooglePlayProductDetailsMapper.kt`, and `PaywallBottomSheet.kt`.
- Verified `SUBS` product queries (`com.andy.englishcoach.premium.monthly`, `com.andy.englishcoach.premium.annual`), `localizedPrice` (`formattedPrice`), non-trial `offerToken` selection, and `BillingFlowParams` construction are implemented properly in code without modifying protected billing IDs/prices/state machine.

### STEP 5 & STEP 6 — Christmas Success Screen Store Review & Feedback Email
- **[ChristmasGiftUnlockSuccessScreen.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/celebration/ChristmasGiftUnlockSuccessScreen.kt)**:
  - Replaced `context as? Activity` + raw `AppReviewManager.launchInAppReview(...)` with `FeedbackAndShareHelper.launchStoreReview(context)` guarded by `isLaunchingReview` (supports `ContextWrapper` unwrapping, Play Store `market://` / `https://` fallback, and prevents duplicate requests / stuck loading).
  - Replaced the fake in-memory `InAppFeedbackBottomSheet(...)` call with the shared `SettingsFeedbackBottomSheet(onDismiss = { showFeedbackSheet = false })`, using `FeedbackAndShareHelper.buildFeedbackEmailIntent(...)` (`ACTION_SENDTO`, `mailto:chunchiech@gmail.com`, subject `"EnglishCoach 使用者改善建議"`, 4 categories).

## 2. Modified & Created Files
- Modified: `app/src/main/java/com/andy/englishcoach/christmas/ChristmasShareUnlockDialog.kt`
- Modified: `app/src/main/java/com/andy/englishcoach/ui/celebration/ChristmasGiftUnlockSuccessScreen.kt`
- Modified: `app/src/main/java/com/andy/englishcoach/translation/engine/MlKitTranslationService.kt`
- Modified: `app/src/main/java/com/andy/englishcoach/speaking/ContextualSpeakingModels.kt`
- Modified: `app/src/main/java/com/andy/englishcoach/ui/learning/DailyContextTranslationViewModel.kt`
- Modified: `app/src/main/java/com/andy/englishcoach/ui/learning/WordContextPracticeScreen.kt`
- Modified: `app/src/main/java/com/andy/englishcoach/MainActivity.kt`
- Created: `app/src/test/java/com/andy/englishcoach/M21ReleaseFixesUnitTest.kt`
- Created: `app/src/androidTest/java/com/andy/englishcoach/ui/M21ReleaseUiTest.kt`
