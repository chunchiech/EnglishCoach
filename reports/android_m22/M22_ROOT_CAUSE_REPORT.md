# M22 Root Cause Report

## 1. Settings `"留下商店評價"` No-Op / Inconsistent Behavior
- **Root Cause**: `SettingsScreen.kt` called `FeedbackAndShareHelper.launchStoreReview(context)`, which invoked Google Play In-App Review API (`AppReviewManager.launchInAppReview(...)`). Google Play suppresses or silently completes In-App Review on quota-throttled or sideloaded builds.
- **Fix**: Replaced with `FeedbackAndShareHelper.openPlayStoreListing(context)` using `BuildConfig.APPLICATION_ID` (`market://details?id=...` -> `https://play.google.com/store/apps/details?id=...`), removing In-App Review API from Settings.

## 2. Feedback Email Completion Confirmation Gap
- **Root Cause**: Android `Intent.ACTION_SENDTO` (`mailto:`) hands off to an external mail client without returning a delivery callback (`MFMailComposeResult.sent` on iOS). Previously, `SettingsFeedbackBottomSheet` only displayed an inline notice and never reached an iOS-parity `"郵件已送出"` completion screen.
- **Fix**: Implemented an explicit 3-stage confirmation flow (`COMPOSING` -> `AWAITING_CONFIRMATION` ["我已寄出" / "尚未寄出"] -> `CONFIRMED_SENT`) so `"郵件已送出"` is shown only upon explicit user confirmation.

## 3. TOEIC White Box UI Artifact
- **Root Cause**: `app/src/main/res/drawable/purple_parrot.png` was an opaque `1024x1024 RGB` PNG with a near-white `(253, 253, 253)` square background (no alpha channel). Wherever `purple_parrot.png` was rendered over gradients or dark backgrounds (such as `ToeicReadingFlowScreen.kt` hero card and `ChristmasGiftUnlockSuccessScreen.kt`), it drew an unsightly white square/circle. Additionally, `ToeicPracticeScreen.kt` used `ContentScale.Fit` on Part 1 photos inside an `aspectRatio(1.6f)` bordered frame.
- **Fix**: Converted `purple_parrot.png`'s contiguous outer white background to transparent `RGBA` (`alpha = 0`) and updated Part 1 photo `ContentScale` to `ContentScale.Crop`.

## 4. PRO Paywall Conversion & Value Presentation Gaps
- **Root Cause**: `PaywallBottomSheet.kt` lacked the `EnglishCoach PRO` brand pill, `ProContinuousPromiseCard`, annual monthly-equivalent cost, and real-price annual savings calculation present in iOS `PremiumView.swift`, and `PaywallPresentationMapper` omitted implemented `TOEIC 閱讀 Part 5–7` from the comparison table.
- **Fix**: Upgraded `PaywallPresentationModel.kt` and `PaywallBottomSheet.kt` using real Google Play `ProductDetails.localizedPrice` calculations only.
