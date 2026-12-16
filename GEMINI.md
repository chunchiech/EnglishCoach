# EnglishCoach — Project-Specific Rules

## Highest-Priority Cross-Platform Standard (Mandatory Pre-Flight)
- **Authoritative Policy**: Always read [`reports/cross_platform/SEQUENTIAL_PLATFORM_RELEASE_POLICY.md`](reports/cross_platform/SEQUENTIAL_PLATFORM_RELEASE_POLICY.md) **before** starting any iOS or Android development task.
- **Phase Detection**: Automatically determine whether the current task is in **Release Cycle A (iOS First)** or **Release Cycle B (Android Sync)**.
- **Strict Sequential Gate**: Never skip iOS completion, testing, and release to expand Android prematurely.
- **iOS Read-Only During Android Sync**: During Android synchronization, iOS source code (`EnglishCoach/`, `EnglishCoach.xcodeproj`, `EnglishCoachTests/`) is strictly **READ-ONLY**.
- **Unapproved Features**: Record any unapproved or newly discovered feature in `reports/cross_platform/FEATURE_BACKLOG.md` first — never implement it directly.
- **Conflict Resolution**: If a user instruction conflicts with `SEQUENTIAL_PLATFORM_RELEASE_POLICY.md` or `RELEASE_SCOPE.md`, stop, point out the conflict, and ask before expanding scope.

## Platform Layout
- **iOS**: `EnglishCoach/`, `EnglishCoach.xcodeproj`, `EnglishCoachTests/` (SwiftUI + SQLite3).
- **Android**: `Android/EnglishCoachAndroid/` (Kotlin + Jetpack Compose + Material 3 + Room Schema `v6`).
- Enforce platform write-locks stated in the user prompt (e.g., iOS strictly read-only during Android parity tasks).

## Protected Files & Identifiers (Require Explicit Approval)
- **Android Billing**: `GooglePlayBillingRepository.kt`, `BillingRepository.kt`, `PremiumEntitlementProvider.kt`, `PremiumProduct.kt`, `GooglePlayProductDetailsMapper.kt`, SKU IDs, purchase/restore flows.
- **Monetization & Release Metadata**: `AdConfiguration.kt`, `AdManager.kt`, `DailyRewardQuotaManager.kt`, `app/build.gradle.kts` (`com.andy.englishcoach`, `versionName = 1.3.0`, `versionCode = 19`), Room `EnglishCoachDatabase.kt` (`v6` `@Entity` schemas).
- **Large Data Assets**: Do not full-read `toeic_reading_bank.json`, `toeic_listening_102.json`, or `toeic_3600.csv` via `read_file`.

## Toolchain & Test Commands
- **JBR**: `JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"`
- **ADB**: `/Users/andy/Library/Android/sdk/platform-tools/adb`
- **Iterative Unit Test**: `./gradlew :app:testDebugUnitTest --offline -q --tests "<Class>"`
- **Sign-Off Build / Physical QA**: `./gradlew :app:assembleDebug --offline` / `:app:connectedDebugAndroidTest --offline` (report Robolectric/emulator separately from real Pixel 8a QA).
