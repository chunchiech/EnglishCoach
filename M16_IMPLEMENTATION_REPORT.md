# M16 — Photo & Screenshot Translation Implementation Report

## 1. Summary
Synchronized Android's **Dashboard Translation Tools Section** and **Photo & Screenshot Translation** screen with iOS (`DashboardView.swift` L718–785, `ScreenshotTranslationView.swift` L775–1085, `PhotoTranslationHistoryView.swift`) while preserving M13 bundled Latin + Chinese OCR, `MlKitTranslationService`, `ChineseConverter.toTraditional()`, `PhotoTranslationUsageManager`, Room Schema v6, Billing, and AdMob.

## 2. Modified Android Files
1. `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/theme/EnglishCoachIcons.kt`
   - Added formal vector icons: `Sparkles`, `ChatBubble`, `AddPhoto`, `PlayCircle`, `Delete`.
2. `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/dashboard/DashboardScreen.kt`
   - Added `"英文翻譯工具"` section header with `Sparkles` icon and `"口說・截圖・例句"` badge.
   - Added `DashboardTranslationToolCard` for:
     - Card 1: `"照片截圖即時翻譯"` + `"推薦"` badge + iOS description -> `onPhotoTranslationClicked`
     - Card 2: `"雙向語音即時翻譯"` + iOS description -> `onTranslationClicked`
     - Card 3: `"單字例句情境翻譯"` + iOS description -> `onStartSpeakingPractice`
3. `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/phototranslation/PhotoTranslationModels.kt`
   - Added `freeRemainingCount`, `bonusQuota`, `isAutoDetectLanguage` to `PhotoTranslationUiState`.
4. `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/phototranslation/PhotoTranslationViewModel.kt`
   - Updated `refreshQuota()` to compute `freeRemainingCount` and `bonusQuota` directly from `PhotoTranslationUsageManager`.
5. `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/phototranslation/PhotoTranslationScreen.kt`
   - Implemented `CenterAlignedTopAppBar` (`"關閉"`, `"照片與截圖翻譯"`, History icon, `"PRO"` crown pill).
   - Implemented `PhotoHeaderInfoCard` (camera gradient circle, language policy note, `"目前方向：..."` toggle + `"自動偵測中"` badge, `"今日免費翻譯：X / 10"` + `"觀看廣告・增加 10 次"`).
   - Implemented dashed purple `EmptyPhotoTranslationCard` with side-by-side `"相機拍攝"` (gradient) and `"相簿選取"` buttons.
   - Upgraded History dialog to support tapping rows to inspect full original & translated text and copy either.
6. `Android/EnglishCoachAndroid/app/src/androidTest/java/com/andy/englishcoach/ui/phototranslation/PhotoTranslationUiTest.kt`
   - Updated UI assertions to verify all 3 Dashboard Translation Tool cards and M16 Photo Translation header/quota/direction/picker labels.

## 3. Build Output
- **Debug APK**: `Android/EnglishCoachAndroid/app/build/outputs/apk/debug/app-debug.apk` (**146 MB**).
- **Release AAB / Google Play**: Not generated.
