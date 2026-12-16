# M17 — Fix Report

## Modified Files (Android Only)
1. `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/phototranslation/PhotoImageLoader.kt`
   - Fixed `SafePhotoImageLoader.loadNormalizedBitmap()` so `resolver.openInputStream(uri)` (with `openAssetFileDescriptor` fallback) is null-checked independently of `BitmapFactory.decodeStream(..., inJustDecodeBounds = true)`, which always returns `null`.
2. `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/phototranslation/PhotoTranslationViewModel.kt`
   - Added safe staged `M17PhotoDiag` diagnostic logs (`image_selected`, `bitmap_decoded`, `ocr_started`, `ocr_completed`, `translation_started`, `translation_request_completed`, and failure stage/exception logs without private user content or credentials).
3. `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/phototranslation/PhotoTranslationScreen.kt`
   - Added `ui_result_rendered` `LaunchedEffect` diagnostic log for `SUCCESS` / `ERROR` phases.

## Protected Areas & Scope
- iOS `EnglishCoach/`: **0 files modified (read-only)**.
- Google Play Billing, AdMob, Premium entitlement, Room Schema v6, Signing, Version (`1.3.0` / `19`), M13 OCR dependencies, and M16 UI: **Intact**.
- No Release AAB generated; no `git reset`, `clean`, `rebase`, `commit`, or `push` executed.
