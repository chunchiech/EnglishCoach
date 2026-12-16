# M21 Root Cause Report

## 1. Christmas Gift Dialog / Success Screen Overlap & `"稍後再說"`
- **Original Issue**: `"稍後再說"` overlapped or crowded against adjacent buttons/text on `ChristmasShareUnlockDialog`, and `ChristmasGiftUnlockSuccessScreen` lacked `navigationBarsPadding()` and min-height flexibility on `WarmReviewInvitationCard` buttons.
- **Root Cause**: `ChristmasShareUnlockDialog.kt` placed a `fillMaxWidth()` `Column` in `AlertDialog.confirmButton` alongside a separate `dismissButton` (`"稍後再說"`). Material 3 `AlertDialog` lays out `confirmButton` and `dismissButton` inside a shared horizontal `FlowRow`, causing crowding/overlap on narrow screens.

## 2. Daily Contextual Translation Infinite Loop / Reinstall Hang
- **Original Issue**: Clicking `"翻譯這句"` after reinstall or re-entry could spin/fail or lose state.
- **Root Cause**:
  1. `DailyContextTranslationViewModel.loadDailyWord()` set `_dailyWord.value = selected` *before* awaiting `wordProgressDao.getProgress(...)` on `Dispatchers.IO`, and then overwrote `_uiState` with a fresh `WordExampleContextUiState(...)`, clobbering any `isTranslating` / `translatedResult` / `translationRetryCount` triggered concurrently.
  2. `DailyContextTranslationViewModel` had no tracked `Job?`, no `cancelTranslation()`, and no explicit `MAX_TRANSLATE_RETRIES` cap or model download progress message.
  3. `MlKitTranslationService` did not distinguish `TimeoutCancellationException` from structured coroutine `CancellationException` and did not wrap `MlKitContext.initializeIfNeeded` in `runCatching`.

## 3. Daily Contextual Translation Extra Speaking Text
- **Original Issue**: Blank/failed speech recognition populated `spokenText` with `"（未偵測到清晰語音，請重試）"` inside the comparison card.
- **Root Cause**: `DailyContextTranslationViewModel.handleSpeakingPracticeTap` & `finalResult` wrote fallback text into `spokenText` instead of `speakingError`.

## 4. Google Play Subscription Checkout Error (`"這一版的應用程式未提供 Google Play 結帳功能..."`)
- **Code Audit Findings**:
  - `GooglePlayBillingRepository.kt` (`billing-ktx` `9.1.0`) correctly queries `BillingClient.ProductType.SUBS` for `com.andy.englishcoach.premium.monthly` and `com.andy.englishcoach.premium.annual`, extracts non-trial `offerToken` from `subscriptionOfferDetails`, passes `setOfferToken(offerToken)` to `BillingFlowParams.ProductDetailsParams`, and maps `localizedPrice` via `GooglePlayProductDetailsMapper`.
- **Google Play Console / Install Source Root Cause (Non-Code)**:
  - The message `"這一版的應用程式未提供 Google Play 結帳功能。如需更多資訊，請查閱說明中心。"` is returned by the **Google Play Store client**, not by our app code.
  - It occurs when the APK on the test device (`Pixel 8a`) is **sideloaded via `adb install`** (Debug APK), or when the installed `versionCode` / signing certificate / Google account does not match an active **Google Play Console Internal/Closed Testing release** with **License Testers** enabled and **Active** subscription base plans.

## 5. Christmas Success Screen `"留下商店評價"` Stuck/No-Op
- **Original Issue**: Clicking `"留下商店評價"` could do nothing or appear blocked.
- **Root Cause**: `ChristmasGiftUnlockSuccessScreen.kt` used `val activity = context as? Activity` (fails if `context` is a `ContextWrapper`) and called `AppReviewManager.launchInAppReview(...)` directly with **no fallback** (`market://` / `https://`) when Google Play suppresses/fails the In-App Review sheet, and **no duplicate-tap guard**.

## 6. Christmas Success Screen `"提供改善建議"` Not Sending Email
- **Original Issue**: Clicking `"提供改善建議"` on the Christmas Success Screen opened a fake in-memory sheet instead of composing an email like Settings.
- **Root Cause**: `ChristmasGiftUnlockSuccessScreen.kt` still invoked the legacy local `InAppFeedbackBottomSheet`, whose submit handler only set `isSubmitted = true` in memory without launching `Intent.ACTION_SENDTO` (`mailto:chunchiech@gmail.com`).
