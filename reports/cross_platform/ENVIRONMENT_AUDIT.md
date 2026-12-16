# EnglishCoach Cross-Platform UI Synchronization — Environment Audit

## 1. Git Working Tree Status
- `git status --short` executed prior to any edits; all existing uncommitted changes in the workspace are preserved.
- No `git reset`, `git clean`, `git commit`, or `git push` executed.

## 2. iOS Environment (Read-Only Reference)
- **Project Path**: `/Users/andy/EnglishCoach/EnglishCoach.xcodeproj`
- **Xcode Version**: `Xcode 27.2` (Build `27B52`)
- **Scheme**: `EnglishCoach`
- **Targets**: `EnglishCoach`, `EnglishCoachTests`
- **Bundle ID**: `com.andy.EnglishCoach`
- **Marketing Version / Build**: `1.2.4` / `21`
- **Available iPhone Simulators**:
  - `iPhone 17 Pro` (`AFC5E780-3E1B-49C0-9A1A-CC912914F945`) — Selected reference simulator
  - `iPhone 18 Pro`, `iPhone 18 Pro Max`, `iPhone 17e`, `iPhone Air`, `iPhone 17`, `iPhone 16 Pro Max`, `iPhone Duo`
- **Build Status**: `xcodebuild -project EnglishCoach.xcodeproj -scheme EnglishCoach -destination 'platform=iOS Simulator,id=AFC5E780-3E1B-49C0-9A1A-CC912914F945' build -quiet` — **PASS** (11s, exit code 0).
- **Official UI Reference Views (`EnglishCoach/Views/`)**:
  - `DashboardView.swift` (Dashboard)
  - `DailyLearningView.swift` (Daily Learning)
  - `WordCardView.swift` (`WordCardView` + `WordContextPracticeSheet` lines 288–981)
  - `QuizView.swift` (Quiz)
  - `ReviewView.swift` (Review Center)
  - `VoiceTranslationView.swift` (Voice / Speaking Translation)
  - `ScreenshotTranslationView.swift` (Photo / Screenshot Translation)
  - `LibraryView.swift` (TOEIC Core Vocabulary Library)
  - `PersonalSavedWordsView.swift` (Personal Saved Words)
  - `SettingsView.swift` (Settings)
  - `PremiumView.swift` (Paywall — read-only view, no purchase)
  - `TOEIC/` (TOEIC Listening Hub & Practice)
  - `AnnouncementCenterView.swift`, `LessonCelebrationView.swift`, `Onboarding/`

## 3. Android Environment (Modification Target)
- **Project Path**: `/Users/andy/EnglishCoach/Android/EnglishCoachAndroid`
- **Gradle Version**: `9.6.0` (`gradle-wrapper.properties`)
- **Kotlin Version**: `2.2.10` (`libs.versions.toml`)
- **Jetpack Compose BOM**: `2026.02.01` (`libs.versions.toml`)
- **Application ID**: `com.andy.englishcoach`
- **Version Name / Code**: `1.3.0` / `19` (Protected — unmodified)
- **Available Emulator**: `Pixel_8_API_35` (`emulator-5554`, booted & online)
- **Physical Device**: Pixel 8a connected via wireless ADB (`adb-43251JEKB07720-urTThX._adb-tls-connect._tcp`)
- **Current Build Status**: `:app:assembleDebug --offline` — **PASS**; M15 Unit Tests & Compose UI Tests — **PASS**.
