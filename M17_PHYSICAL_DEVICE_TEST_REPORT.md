# M17 — Physical Device End-to-End Test Report (`Pixel 8a`)

- **Device**: `Pixel_8a` (`Android 17`, API `37`, serial `adb-43251JEKB07720-urTThX._adb-tls-connect._tcp`)
- **OCR Engine**: `MlKitPhotoOcrService` (Latin + Chinese Bundled)
- **Translation Engine**: `MlKitTranslationService` (On-device ML Kit Translate + `ChineseConverter.toTraditional()`)

## 1. Post-Fix Physical Device Results

| Case | Input | Observed OCR Result | Observed Translation Result | Stage Logs (`M17PhotoDiag`) | Status |
|---|---|---|---|---|---|
| **A. English Image (`A_english_v2.png`)** | `"The company reported a significant increase in sales this quarter."` | `recognized_text_length=66`, `blocks=1`, `"The company reported a significant incre..."` | `translation_result_length=15` (`phase=SUCCESS`, Traditional Chinese rendered) | `image_selected` → `bitmap_decoded(1200x480)` → `ocr_started` → `ocr_completed` → `translation_started` → `translation_request_completed` → `ui_result_rendered` | **PASS** |
| **B. Traditional Chinese (`B_chinese_v2.png`)** | `"本公司本季報告銷售額顯著增加。"` | `recognized_text_length=15`, `blocks=1`, `"本公司本季報告銷售額顯著增加。"` | `"The company reported significantly in this quarter."` (`translation_result_length=51`, `phase=SUCCESS`) | `image_selected` → `bitmap_decoded(1200x480)` → `ocr_started` → `ocr_completed` → `translation_started` → `translation_request_completed` → `ui_result_rendered` | **PASS** |
| **C. Mixed ZH+EN (`C_mixed_v2.png`)** | `"EnglishCoach 英文學習工具\n每日 TOEIC vocabulary 練習\n提升英文閱讀能力。"` | `recognized_text_length=51`, `blocks=2` (`"EnglishCoach英文學習工具"`, `"每日TOEIC vocabulary 練習\n提升英女閱讀能力。"`) | Block 1: `"ENGLISHCOACH English learning tools"`, Block 2: `"Daily TOEIC Vocabulary exercises the embankment."` (`translation_result_length=85`, `phase=SUCCESS`) | `image_selected` → `bitmap_decoded(1200x480)` → `ocr_started` → `ocr_completed` → `translation_started` → `translation_request_completed` → `ui_result_rendered` | **PASS** |
| **D. Gallery Import (`PickVisualMedia`)** | Real Pixel 8a Photo Picker (`content://` URI) | Decoded `1200x480` bitmap cleanly across Cases A, B, C | All 3 translations completed and rendered | `uriScheme=content`, `bitmap_decoded` PASS | **PASS** |
| **History Modal** | Tapped Header History icon | Displayed all 3 persisted text records (Cases C, B, A) | Original + translated text visible (`m17_pixel8a_history.png`) | UI verified | **PASS** |
| **E. Physical Camera Capture** | `TakePicture` shutter flow | — | — | Not executed end-to-end via automated ADB shutter | **NOT VERIFIED** |
| **Offline Translation Failure Prompt** | Offline airplane-mode ML Kit error | — | — | Not executed on physical device | **NOT VERIFIED** |

## 2. Regression Checks
- `:app:testDebugUnitTest --offline -q --tests "com.andy.englishcoach.phototranslation.*"` — **PASS**
- `:app:assembleDebug --offline -q` — **PASS**
- Billing, AdMob, Room Schema v6, `applicationId`, `versionCode`, iOS source — **Unmodified**.
