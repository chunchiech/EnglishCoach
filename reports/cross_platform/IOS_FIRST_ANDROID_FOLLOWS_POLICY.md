# EnglishCoach — iOS First, Android Follows (Permanent Cross-Platform Policy)

**Effective**: Permanent project policy. Do not alter without explicit owner approval.
**Acceptance Model**: Separated platform responsibilities (**no joint dual-platform acceptance**).

## 1. Development Order
1. **STEP 1 — iOS First**:
   - Develop new features on iOS (`EnglishCoach/`) first (UI, UX, business logic, data flow).
   - Verify existing iOS functionality and Build status; capture UI screenshots and write Android sync specification in `cross_platform/specs/`.
2. **STEP 2 — Android Sync (iOS Strictly Read-Only)**:
   - Audit iOS in read-only mode; implement equivalent UI and full functional logic on Android (`Android/EnglishCoachAndroid/`) using Kotlin & Jetpack Compose.
   - Complete full Android verification before marking the feature **Android Sync Complete**.

## 2. iOS Responsibility: Protect Production Release
During Android sync, iOS (`EnglishCoach/`, `EnglishCoach.xcodeproj`, `EnglishCoachTests/`) is **strictly read-only**:
- Never modify Swift/SwiftUI, iOS ViewModels, SwiftData/SQLite schema, Bundle ID, App Icon, version/build numbers, StoreKit, IAP, AdMob, or UMP.
- Never modify iOS to accommodate Android. If an iOS change appears needed, stop and report.
- iOS verification has one purpose only: **confirm existing iOS production code and build are unbroken**.

## 3. Android Responsibility: Full Feature Sync & Acceptance
Android is the sole platform executing sync implementation and full feature acceptance. Every sync must verify:
- UI implementation & full functional logic implementation
- Unit Tests & Compose UI Tests
- Debug Build & Release Build
- Physical Pixel device test (when available)
- Light Mode & Dark Mode + screenshot inspection
- Data & learning progress safety (SM-2, TTS, ML Kit Translation intact)
- Billing / AdMob regression check (verification only; never execute purchases)
- Protected invariants: never modify `applicationId`, `versionCode`, Google Play Billing, or Room Schema (`EnglishCoachDatabase.kt`).

## 4. Separated Acceptance Reports (Mandatory)
Every feature sync must produce **two separate reports** (never merged into a joint "dual-platform acceptance" report):
1. **`IOS_PROTECTION_REPORT.md`**:
   - iOS source code unmodified confirmation
   - Official settings unmodified confirmation
   - Existing iOS functionality intact
   - iOS read-only Build / launch verification
   - Git change audit
2. **`ANDROID_ACCEPTANCE_REPORT.md`**:
   - Android feature implementation results
   - Unit Tests, Compose UI Tests, Debug Build, Release Build
   - Pixel physical device test, Light / Dark Mode, UI & functional acceptance
   - Unverified / remaining items
   - Only when Android passes all acceptance criteria may the feature be marked **Android Sync Complete**.

## 5. Git Protection
- Check `git status --short` before starting work; preserve all existing uncommitted changes.
- Never run `git reset`, `git clean`, `git commit`, or `git push` without explicit user instruction.
