# M18 — Camera Permission Root Cause Analysis

## 1. Actual Camera Architecture Investigated
Searched `Android/EnglishCoachAndroid/app/src/main/` for `CAMERA`, `RequestPermission`, `rememberLauncherForActivityResult`, `TakePicture`, `ACTION_IMAGE_CAPTURE`, and `CameraX`:
- **Architecture Confirmed**: **Architecture A — External Camera App Intent** (`ActivityResultContracts.TakePicture()` backed by `FileProvider` private-cache URI in `PhotoTranslationScreen.kt` + `PhotoTempFileManager`).
- **CameraX / Direct Camera2 API**: Not used anywhere in the project.

## 2. Manifest & Merged Manifest Inspection
- `AndroidManifest.xml`: Declares `INTERNET`, `RECORD_AUDIO`, `POST_NOTIFICATIONS`, `AD_ID`, and `FileProvider` (`${applicationId}.fileprovider`). Does **not** declare `android.permission.CAMERA` (which is **not required** for external `TakePicture` / `ACTION_IMAGE_CAPTURE` Intents).
- Merged Manifest (`app/build/intermediates/merged_manifests/debug/processDebugManifest/AndroidManifest.xml`): Confirmed `android.permission.CAMERA` is absent.

## 3. Root Cause
`PhotoTranslationScreen.kt` (lines 171–211, 234–260) erroneously checked `ContextCompat.checkSelfPermission(context, Manifest.permission.CAMERA)` and called `cameraPermissionLauncher.launch(Manifest.permission.CAMERA)` before invoking `takePictureLauncher.launch(tempUri)`.
Because `android.permission.CAMERA` was not declared in `AndroidManifest.xml`:
1. Android immediately auto-denied `RequestPermission(CAMERA)` without presenting a system prompt.
2. `PhotoTranslationScreen` displayed `"需要相機權限"` → `"前往設定"`.
3. Android's App Permissions Settings page never lists `"相機"` when `CAMERA` is absent from the manifest — permanently blocking camera capture.
