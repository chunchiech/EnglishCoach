# EnglishCoach — Approved Release Scope

**Release Freeze Policy**: Only approved features listed below may ship in the current release. No unapproved feature, menu, setting, or monetization change may be introduced on Android.

## Approved Features in Current Release
1. **Onboarding Flow**: Target level, scenarios, placement intro, notification time (`OnboardingScreen.kt`).
2. **Dashboard**: Greeting, `"EnglishCoach"` header, Upgrade capsule, Level segmented selector, Daily Practice Hero Card + Rewarded Ad CTA, Christmas Gift card (seasonal), Learning Stats, Feature Shortcuts (`DashboardScreen.kt`).
3. **Daily Learning & Word Card**: 3D flip card, TTS pronunciation, Auto-Play, `"情境翻譯・口說練習"` entry (`DailyLearningScreen.kt`, `WordCardView.kt`).
4. **Word Example & Contextual Translation (M15)**: `WordContextPracticeScreen.kt` (real word/phonetic/POS/meaning, bidirectional `英 ➔ 中` / `中 ➔ 英`, `TtsManager` playback, `ContextualSpeakingPracticeContent` entry, `MlKitTranslationService` translation, read-only SM-2 status).
5. **Contextual Speaking Practice**: `ContextualSpeakingPracticeContent.kt` + `AndroidSpeechRecognizerManager`.
6. **Daily Quiz & Celebration**: `QuizScreen.kt`, `QuizResultScreen.kt`, `LessonCelebrationScreen.kt`.
7. **Smart Review Center**: `ReviewCenterScreen.kt` (SM-2 due words & review quiz).
8. **TOEIC Listening & Reading**: `ToeicListeningHubScreen.kt`, `ToeicPracticeScreen.kt`, `ToeicReadingFlowScreen.kt`.
9. **Voice & Photo Translation**: `VoiceTranslationScreen.kt`, `PhotoTranslationScreen.kt` (with M13 Chinese OCR).
10. **Settings, Announcements & Paywall**: `SettingsScreen.kt`, `AnnouncementCenterScreen.kt`, `PaywallBottomSheet.kt`.

## Frozen / Protected Invariants
- iOS source code, Bundle ID, version/build number, StoreKit, AdMob/UMP.
- Android `applicationId`, `versionCode`, Google Play Billing, AdMob, Room Schema `v6`.
