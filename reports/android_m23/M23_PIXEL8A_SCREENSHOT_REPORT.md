# M23 Pixel 8a Screenshot Report

**Device**: `Pixel_8a` (`adb-43251JEKB07720-urTThX._adb-tls-connect._tcp`, Android 17)  
**APK**: `app-debug.apk` (`146M`)

## Captured On-Device Screenshots (`reports/android_m23/screenshots/`)
1. **[part1_unselected_after.png](file:///Users/andy/EnglishCoach/reports/android_m23/screenshots/part1_unselected_after.png)**:
   - TOEIC Listening Part 1 #1 unselected state: clean light surface cards, subtle borders, A/B/C/D circular badges, zero white box artifacts.
2. **[part1_selected_after.png](file:///Users/andy/EnglishCoach/reports/android_m23/screenshots/part1_selected_after.png)**:
   - Option A selected state: soft lavender background (`Purple.copy(0.11f).compositeOver(Surface)`), crisp purple border, solid purple `A` badge, zero translucent-elevation white/grey rectangle behind text.
3. **[part1_submitted_after.png](file:///Users/andy/EnglishCoach/reports/android_m23/screenshots/part1_submitted_after.png)**:
   - Submitted state: low-saturation mint-green card for correct Option A with green check icon and clean Traditional Chinese translation below, zero white rectangle behind text.

## Note on Before-Fix & Dark Mode Screenshots
- A pre-fix `Pixel 8a` screenshot was not captured before applying the fix because `com.andy.englishcoach` was uninstalled by the prior `connectedDebugAndroidTest` run; the root cause was verified in `ToeicPracticeScreen.kt` (`Card` with `defaultElevation = 1.dp` + translucent `containerColor`).
- Dark Mode 4-state rendering was verified via `M23ToeicOptionUiTest` on `Pixel 8a`.
