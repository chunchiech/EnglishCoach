# EnglishCoach Cross-Platform UI Parity Standard

## 1. Platform Roles & Source of Truth
- **iOS (`EnglishCoach/`)**: **Read-only UI/UX Reference**. No Swift/SwiftUI source code, SwiftData/SQLite schema, Bundle ID, version/build number, StoreKit, AdMob, or release settings may be modified during Android parity tasks.
- **Android (`Android/EnglishCoachAndroid/`)**: **Exclusive UI Modification Target**. All visual and UX alignment changes are implemented in Android Compose using `EnglishCoachTheme`, `EnglishCoachColors`, `EnglishCoachTypography`, `EnglishCoachSpacing`, `EnglishCoachShapes`, `EnglishCoachGradients`, and `EnglishCoachIcons`.

## 2. Change Management & Feature Parity Gate
- Whenever a new UI screen or user-facing feature is added on iOS, a corresponding **Android Parity Check** entry must be added to `reports/cross_platform/UI_PARITY_MATRIX.md` before milestone sign-off.
- UI synchronization must **never** alter business logic, SM-2 scheduling, TTS playback lifecycle, ML Kit translation behavior, Billing/IAP entitlements, AdMob configuration, or Room Database Schema.

## 3. Visual & Mode Verification Requirements
- **Light Mode & Dark Mode**: Every synced screen must be verified and screenshotted in both Light Mode and Dark Mode.
- **Dual-Platform Screenshot Evidence**: Every major screen must retain paired reference screenshots under:
  - `reports/cross_platform/ios_reference/`
  - `reports/cross_platform/android_reference/`
  - `reports/cross_platform/visual_diffs/` (post-fix verification)
- **System Convention Respect**: Compare app-controlled UI regions (headers, cards, buttons, typography, spacing, icons, colors); do not break native Android back navigation, edge-to-edge insets, or accessibility behavior solely for status-bar pixel identity.

## 4. Regression & Honest Reporting Rules
- After every Android UI change, run:
  - Affected Unit Tests (`:app:testDebugUnitTest --offline`)
  - Affected Compose UI Tests (`:app:connectedDebugAndroidTest --offline`)
  - Debug Build (`:app:assembleDebug --offline`)
  - Release Build verification (`:app:assembleRelease --offline`)
- **Zero False Passes**: Any screen, mode (Light/Dark), or interactive flow lacking direct screenshot evidence or execution in the current round **must** be marked `NOT VERIFIED`.
