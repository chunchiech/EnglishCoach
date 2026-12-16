# Android Acceptance Report

**Purpose**: Independent Android implementation & acceptance verification report (separate from `IOS_PROTECTION_REPORT.md`).

## 1. Synced Scope & Implementation
- **M15 Word Example & Contextual Translation**: `WordContextPracticeScreen.kt`, `WordExampleContextUiState`, `DailyLearningRepository.getWordProgress`, `DailyLearningViewModel`, `DailyLearningScreen`, `MainActivity`.
- **Dashboard UI Parity**: `EnglishCoachGradients.orangePurple`, `DashboardScreen.kt` (Header `"EnglishCoach"`, gradient `"升級"` capsule, smooth `TargetLevelSelector`, gradient Rewarded Ad CTA, `EnglishCoachIcons.Settings` replacing `⚙️`).

## 2. Verification Results
- **Unit Tests (`:app:testDebugUnitTest --offline`)**: `WordExampleContextViewModelTest`, `ContextualSpeakingViewModelTest`, `DailyLearningAutoSpeakTest` — **28 tests passed, 0 failed**.
- **Compose UI Tests (`:app:connectedDebugAndroidTest --offline` on Pixel 8a)**: `WordContextPracticeUiTest`, `ContextualSpeakingUiTest` — **PASS**.
- **Debug Build (`:app:assembleDebug --offline`)**: **PASS**.
- **Release Build (`:app:assembleRelease --offline`)**: **PASS** (exit code 0; no Play Store AAB generated).
- **Pixel 8a & Emulator (`Pixel_8_API_35`) Light / Dark Mode**:
  - Dashboard (Light & Dark Mode): **PASS** (`visual_diffs/android_dashboard_light_after.png`, `android_dashboard_dark_after.png`).
  - M15 Word Example & Contextual Translation (Light & Dark Mode): **PASS** (`WordContextPracticeUiTest` + Emulator `village` / `valid`).
- **Data & Learning Progress Safety**: SM-2 progress read-only in M15; Room Schema `v6` (`EnglishCoachDatabase.kt`), `applicationId = "com.andy.englishcoach"`, `versionCode = 19`, Google Play Billing & AdMob untouched.

## 3. Unverified / Pending Items
- Live Google Play Billing purchase & live AdMob ad fill (protected; not triggered).
- Dedicated `android_reference/` Light/Dark Mode screenshot pairs for `Quiz`, `Voice Translation`, `Contextual Speaking Practice`, and `Paywall`.
