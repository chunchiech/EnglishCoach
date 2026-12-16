# Android Feature Scope Audit (Read-Only)

**Audit Policy**: Read-only inspection of `Android/EnglishCoachAndroid/` against `EnglishCoach/` (iOS single source of truth). No code was modified or hidden during this audit.

## Classification Legend
- **A — Approved for Current Release**: Keep enabled.
- **B — Approved for Future Release**: Preserve implementation; hide entry point until designated release.
- **C — Not Approved**: Disable exposure and report for review.
- **D — Redundant / Obsolete**: Evaluate removal after dependency analysis.
- **E — Required Android-Specific Implementation**: Retain with technical justification.

## Inventory & Classification Table

| # | Android Feature / Screen / Component | iOS Counterpart | Class | Technical / Product Justification | Proposed Action |
|---|---|---|---|---|---|
| 1 | `onboarding` (`OnboardingScreen.kt`) | `PersonalizedOnboardingView` + `NotificationOnboardingView` | **A** | Core onboarding parity | Keep enabled |
| 2 | `dashboard` (`DashboardScreen.kt`) | `DashboardView.swift` | **A** | Core home screen (synced in Round 1) | Keep enabled |
| 3 | `learning` (`DailyLearningScreen.kt`, `WordCardView.kt`) | `DailyLearningView.swift`, `WordCardView.swift` | **A** | Core vocabulary card loop | Keep enabled |
| 4 | `WordContextPracticeScreen.kt` (M15) | `WordContextPracticeSheet` (`WordCardView.swift` L288–981) | **A** | M15 iOS-parity Word Example & Contextual Translation | Keep enabled |
| 5 | `ContextualSpeakingPracticeContent.kt` | `WordContextPracticeSheet` speaking flow | **A** | Reused by M15 & Daily Learning | Keep enabled |
| 6 | `quiz` (`QuizScreen.kt`, `QuizResultScreen.kt`) | `QuizView.swift` | **A** | Core daily quiz & SM-2 update | Keep enabled |
| 7 | `review` (`ReviewCenterScreen.kt`) | `ReviewView.swift` | **A** | Core SM-2 Smart Review | Keep enabled |
| 8 | `toeic_hub`, `toeic_practice`, `toeic_reading` | `TOEIC/` views | **A** | Core TOEIC Listening & Reading modules | Keep enabled |
| 9 | `translation`, `photo_translation` | `VoiceTranslationView.swift`, `ScreenshotTranslationView.swift` | **A** | Core translation utilities | Keep enabled |
| 10 | `library`, `saved_words` (`LibraryScreen.kt`, `PersonalSavedWordsScreen.kt`) | `LibraryView.swift`, `PersonalSavedWordsView.swift` | **A** | Both views exist in iOS `EnglishCoach/Views/` | Keep enabled (verify iOS entry parity if needed) |
| 11 | `announcements`, `announcement_detail`, `celebration`, `christmas_unlock_success` | `AnnouncementCenterView.swift`, `LessonCelebrationView.swift`, `ChristmasGiftHeroCardView.swift` | **A** | Seasonal & engagement parity | Keep enabled |
| 12 | `settings`, `PaywallBottomSheet` | `SettingsView.swift`, `PremiumView.swift` | **A** | Protected settings & monetization | Keep enabled (protected) |
| 13 | Dashboard `單字例句情境翻譯` shortcut routing to `onStartLearning` | `DashboardView.swift` L775 opens `WordContextPracticeSheet(firstWord)` | **A / Gap** | Minor UX routing difference | Propose aligning to open `WordContextPracticeScreen` for `todayWords.first` if approved |
| 14 | `MlKitPhotoOcrService` / `OcrBlockOrdering` (M13) | Apple Vision OCR | **E** | Android has no Apple Vision; requires ML Kit OCR | Retain (required Android-specific) |
| 15 | `MlKitTranslationService` + `ChineseConverter` | Apple Translation | **E** | Android has no Apple Translation; requires ML Kit + Traditional Chinese conversion | Retain (required Android-specific) |
| 16 | `AndroidSpeechRecognizerManager` | `SpeechRecognizerManager` (`SFSpeechRecognizer`) | **E** | Android native speech recognition API | Retain (required Android-specific) |
| 17 | `GooglePlayBillingRepository` | `StoreKit` (`PremiumManager`) | **E** | Google Play Billing v7+ required on Android | Retain (protected) |
