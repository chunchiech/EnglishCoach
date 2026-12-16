# M23 Implementation Report — TOEIC Listening & Reading Answer Option UI Polish

**Platform**: Android (`Android/EnglishCoachAndroid/`)  
**iOS Status**: Strictly Read-Only (`EnglishCoach/` untouched)  
**Build Output**: Debug APK only (`app-debug.apk`, `146M`). No Release AAB generated.

## 1. Root Cause of the White Rectangle Artifact
- In `ToeicPracticeScreen.kt`, `OptionCard` previously used Material 3 `Card(..., elevation = CardDefaults.cardElevation(defaultElevation = 1.dp))` combined with a **semi-transparent** `containerColor` (`Purple.copy(alpha = 0.12f)`, `Green.copy(alpha = 0.15f)`, `Orange.copy(alpha = 0.15f)`).
- Material 3 `Card` draws its elevation shadow/tonal surface layer underneath translucent fills, creating an unnatural white/grey rectangular box inside the option card.
- Additionally, Listening Part 1–4 (`ToeicPracticeScreen.kt`), Reading Practice Part 5–7 (`ReadingPracticeScreens.kt`), and Reading Exam Part 5–7 (`ReadingExamScreen.kt`) each used three inconsistent option layouts.

## 2. Unified Solution (`ToeicOptionCard.kt`)
- Created [ToeicOptionCard.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/components/ToeicOptionCard.kt) as the single shared option card for **TOEIC Listening Part 1–4** and **TOEIC Reading Part 5–7**.
- Replaced translucent `Card(elevation = 1.dp)` with `Row` + opaque compositing (`tint.copy(alpha = ...).compositeOver(EnglishCoachColors.Surface)`), `tween(180)` `animateColorAsState` transitions, `14.dp` rounded corners, and `30.dp` circular letter/icon badges.
- Updated:
  - [ToeicPracticeScreen.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/toeic/ToeicPracticeScreen.kt) (`OptionCard` -> `ToeicOptionCard`)
  - [ReadingPracticeScreens.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/reading/ReadingPracticeScreens.kt) (Part 5–7 practice options -> `ToeicOptionCard`)
  - [ReadingExamScreen.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/reading/ReadingExamScreen.kt) (Part 5–7 exam options -> `ToeicOptionCard` with `isSubmitted = false`)

## 3. Protected Scope Preserved
- Question banks, answer grading, scoring, TTS/audio playback, Room Schema v6, SM-2, Billing, AdMob, and iOS `EnglishCoach/`: **100% Untouched**.
