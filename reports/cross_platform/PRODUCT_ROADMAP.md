# EnglishCoach — Approved Product Roadmap (iOS-First, Android-Following)

**Governance Rule**: iOS (`EnglishCoach/`) is the single source of truth for product specifications, UX, feature definitions, and release scope. Android (`Android/EnglishCoachAndroid/`) synchronizes only after iOS completion and spec approval.

## Current Production Baseline
- **iOS Production**: `1.2.4` (Build `21`), Bundle ID `com.andy.EnglishCoach`
- **Android Production**: `1.3.0` (`versionCode = 19`), Application ID `com.andy.englishcoach`, Room Schema `v6`

## Roadmap Tracks
1. **Core Vocabulary & SM-2 Learning Loop** (Shipped on both platforms)
   - Personalized Onboarding (`550+` / `750+` / `860+`, scenarios, daily reminder)
   - Daily Learning 3D Word Cards + Auto-Play + TTS
   - Word Example & Contextual Translation (`WordContextPracticeSheet` / Android M15 `WordContextPracticeScreen`)
   - Contextual Speaking Practice
   - Daily Quiz & SM-2 Smart Review Center
2. **TOEIC Practice Modules** (Shipped on both platforms)
   - TOEIC Listening Hub & Part 1–4 Intensive Practice
   - TOEIC Reading Part 5–7 Exam & Practice
3. **AI Translation Utilities** (Shipped on both platforms)
   - Voice Translation (`VoiceTranslationView` / `VoiceTranslationScreen`)
   - Photo / Screenshot Translation (`ScreenshotTranslationView` / `PhotoTranslationScreen` + M13 OCR)
4. **Engagement, Campaigns & Monetization** (Protected)
   - Announcement Center, Christmas Gift Campaign, Daily Rewarded Ad Combo, Premium Paywall
5. **Cross-Platform UI Parity & Governance** (Active)
   - `UI_PARITY_STANDARD.md` & `IOS_FIRST_ANDROID_FOLLOWS_POLICY.md`
   - Separated `IOS_PROTECTION_REPORT.md` & `ANDROID_ACCEPTANCE_REPORT.md`
