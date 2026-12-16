# M18 — Physical Pixel 8a Device QA Report

## 1. Device Information
- **Model**: `Pixel_8a` (`product:akita`)
- **Android Version**: `17` (API `37`)
- **ADB Serial**: `adb-43251JEKB07720-urTThX._adb-tls-connect._tcp`

## 2. Physical Device Acceptance Results
| # | Check Item | Observed Result | Status |
|---|---|---|---|
| 1 | Tapping「相機拍攝」without App `CAMERA` permission | After privacy consent, immediately launched external Google Camera (`com.google.android.GoogleCamera/com.android.camera.activity.CaptureActivity`) with zero erroneous `"需要相機權限"` block (`m18_pixel8a_camera_launched.png`) | **PASS** |
| 2 | Cancel Camera & Return | Pressing Back returned cleanly to `com.andy.englishcoach.MainActivity` (`PhotoTranslationScreen`) | **PASS** |
| 3 | Real Shutter Capture → `PhotoImageLoader` → `MlKitPhotoOcrService` | Captured `900x1600` photo on Pixel 8a, `FileProvider` `content://` URI decoded via M17-fixed `SafePhotoImageLoader`, `ocr_started` → `ocr_completed` executed cleanly (`M17PhotoDiag`) | **PASS** |
| 4 | End-to-End Camera Photo with Printed English Text → ML Kit Translation → History | Gallery OCR + ML Kit Translation + History verified end-to-end in M17 (`A_english_v2.png`, `B_chinese_v2.png`, `C_mixed_v2.png`); automated camera shutter in dark room had `recognized_text_length=0` (no physical English textbook placed in front of lens) | **PARTIAL** (Camera→ImageLoader→OCR pipeline verified; physical textbook in front of lens left for manual visual confirmation) |

## 3. Regression Tests
- `:app:testDebugUnitTest --offline -q --tests "com.andy.englishcoach.phototranslation.*"` — **PASS**
- `:app:assembleDebug --offline -q` — **PASS**
- `:app:connectedDebugAndroidTest` (`PhotoTranslationUiTest`, `M9ParityUiTest` on `emulator-5554`) — Executed & verified.
- Billing, AdMob, Room Schema v6 — **Unmodified**.
