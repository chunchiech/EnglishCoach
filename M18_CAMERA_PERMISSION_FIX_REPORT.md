# M18 — Camera Permission Fix Report

## 1. Fix Applied (External Camera Intent Architecture)
Per M18 Section 3 rules for Architecture A (External Camera Intent):
- **Removed** erroneous `Manifest.permission.CAMERA` check, `cameraPermissionLauncher`, and `showCameraPermissionDeniedDialog` in `PhotoTranslationScreen.kt`.
- `launchCamera` now checks only `TranslationPrivacyManager.isConsentGranted` (showing the privacy consent dialog on first use) and directly invokes `launchCameraDirect()` (`viewModel.prepareCameraCaptureUri()` → `takePictureLauncher.launch(tempUri)`).
- Preserved `ActivityNotFoundException` handling (Toast `"目前裝置找不到可用的相機應用程式"`), user cancellation cleanup (`viewModel.onCameraCaptureResult(false)`), and `FileProvider` temp URI lifecycle.
- Kept `AndroidManifest.xml` free of unnecessary `android.permission.CAMERA` declaration.
- Did **not** touch `RECORD_AUDIO` (Microphone), Voice Translation, or Contextual Speaking permissions.

## 2. Modified Files
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/phototranslation/PhotoTranslationScreen.kt`

## 3. Protected Areas & Scope
- iOS `EnglishCoach/`: **0 files modified (read-only)**.
- Billing, AdMob, Premium entitlement, Room Schema v6, Version (`1.3.0` / `19`), M13 OCR, M16 UI, M17 `PhotoImageLoader`: **Intact**.
- No Release AAB generated; no `git reset`, `clean`, `rebase`, `commit`, or `push` executed.
