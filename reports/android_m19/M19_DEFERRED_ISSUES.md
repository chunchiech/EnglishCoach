# M19 Deferred Issues

**Status**: `DEFERRED — NEXT RELEASE`

## 1. `ChristmasGiftUnlockSuccessScreen.kt` UI Overlap & Feedback Sheet Coupling
- **File**: [ChristmasGiftUnlockSuccessScreen.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/celebration/ChristmasGiftUnlockSuccessScreen.kt)
- **Classification**: `DEFERRED — NEXT RELEASE` (Explicitly frozen in M19)
- **Observed Details**:
  - `ChristmasGiftUnlockSuccessScreen.kt` was kept 100% unmodified in M19 per release scope rules.
  - Known UI overlap / `"稍後再說"` layout issues in the Christmas unlock success screen are deferred to the next release cycle.
  - `InAppFeedbackBottomSheet` remains inside `ChristmasGiftUnlockSuccessScreen.kt`; Settings feedback was isolated into `SettingsFeedbackBottomSheet.kt` to avoid touching `ChristmasGiftUnlockSuccessScreen.kt` during M19.
