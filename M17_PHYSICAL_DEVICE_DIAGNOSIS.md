# M17 — Physical Android Device Photo Translation Diagnosis

## 1. Physical Device Verified via `adb devices -l`
- **Model**: `Pixel_8a` (`product:akita`, `device:akita`)
- **Android Version**: `17` (API `37`)
- **ADB Serial**: `adb-43251JEKB07720-urTThX._adb-tls-connect._tcp`
- **Network Connectivity**: `NETWORK_OK` (`ping -c 1 8.8.8.8` succeeded)
- **Tested APK**: `Android/EnglishCoachAndroid/app/build/outputs/apk/debug/app-debug.apk` (`1.3.0`, `versionCode = 19`)

## 2. Translation & OCR Engine Confirmed
- **OCR Engine**: On-device Google ML Kit Text Recognition v2 (`MlKitPhotoOcrService` — Bundled Latin + Chinese recognizers + `ChineseConverter.toTraditional()`).
- **Translation Engine**: On-device Google ML Kit Translate (`MlKitTranslationService` — `TranslateLanguage.ENGLISH` ↔ `TranslateLanguage.CHINESE` + `ChineseConverter.toTraditional()`).
- **Permissions**: `INTERNET` present; `CAMERA` granted; Android Photo Picker (`PickVisualMedia`) requires no storage permission.

## 3. Pre-Fix Staged Logcat Diagnosis (`M17PhotoDiag`)
```
12-09 04:31:31.202 17008 17008 I M17PhotoDiag: stage=image_selected direction=ENGLISH_TO_CHINESE uriScheme=content
12-09 04:31:31.285 17008 17008 E M17PhotoDiag: stage=bitmap_decoded_failed exception=IOException message=無法開啟所選圖片
12-09 04:31:31.315 17008 17008 I M17PhotoDiag: stage=ui_result_rendered phase=ERROR translated_length=0 error=無法開啟所選圖片
```
The pipeline failed immediately at `bitmap_decoded` before ever reaching OCR or ML Kit Translation.
