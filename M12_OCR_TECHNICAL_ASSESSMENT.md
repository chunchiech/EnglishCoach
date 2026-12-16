# M12 Chinese Image OCR Technical Assessment

## 1. 評估目標
比較在不修改受保護 `app/build.gradle.kts` 前提下，Android 端實現「中文圖片 OCR（繁中 → 英文）」之技術可行性、離線與線上模型需求、下載與錯誤處理，以及繁體中文辨識品質。

---

## 2. 現況與依賴盤點
- **`gradle/libs.versions.toml` 與 `app/build.gradle.kts`（受保護檔案）**：
  - 目前僅宣告：`mlkit-translate` (`17.0.3`) 與 `mlkit-text-recognition` (`16.0.1`，僅支援 Latin 語系）。
  - **無** `com.google.mlkit:text-recognition-chinese` 或 `com.google.android.gms:play-services-mlkit-text-recognition-chinese` 依賴。
- **Android OS 原生限制**：
  - 與 iOS `Vision`（`VNRecognizeTextRequest` 內建系統多語系 OCR）不同，Android Framework **沒有**內建公開系統級中文 OCR API；CameraX / Bitmap 無法在不引入 ML Kit Chinese（或第三方/雲端 OCR SDK）的情況下執行本機中文文字辨識。

---

## 3. 方案比較

| 方案 | 是否需改 `app/build.gradle.kts` | 離線能力 | APK 體積影響 | 模型下載與錯誤處理 | 繁體中文辨識品質 |
|---|---|---|---|---|---|
| **A. 現有 `mlkit:text-recognition` (Latin)** | 否 | 完全離線 | 0 MB | 無需下載 | **不支援中文**（無法辨識漢字） |
| **B. `com.google.mlkit:text-recognition-chinese:16.0.1`（Bundled）** | **是**（必須新增） | **開箱即完全離線** | **約 +8~12 MB** | 無須額外下載，不會因網路失敗無法 OCR | **高**（支援繁體／簡體中文 + 英文混排，需搭配 `ChineseConverter` 轉繁中） |
| **C. `play-services-mlkit-text-recognition-chinese`（Unbundled）** | **是**（必須新增） | 首次下載後離線 | 約 +300 KB | 依賴 Google Play Services 動態下載模型，需處理無網路／Play Services 過舊失敗 | **高**（與 Bundled 同等級，但低階機／無 GMS 裝置可能失敗） |
| **D. 雲端 OCR API（Cloud Vision / LLM）** | 視 SDK / HTTP 而定 | 無法離線 | 極小 | 依賴網路、需 API Key 與付費計費、有圖片隱私傳輸風險 | 高（但不符本 App「圖片不離機」隱私承諾） |

---

## 4. 結論與受保護檔案變更建議
- **結論**：無法在不修改受保護 `app/build.gradle.kts` 的情況下於本機實作可靠的中文圖片 OCR。M11 已完成雙向翻譯管線（`EN→繁中` / `繁中→EN`）、編輯原文重譯、圖片縮放、額度與隱私授權；**僅圖片中文 OCR 辨識引擎受限於 Gradle 依賴鎖定**。
- **建議核准之最小變更（供後續 Milestone 授權後執行）**：
  - 在 `gradle/libs.versions.toml` 與 `app/build.gradle.kts` 新增 `implementation(libs.mlkit.text.recognition.chinese)`（推薦 **方案 B Bundled `16.0.1`**，確保離線可用且不依賴 GMS 動態下載）。
  - 影響範圍：APK 體積增加約 8–12 MB；`MlKitPhotoOcrService` 依 `TranslationDirection` 切換 Latin / Chinese `TextRecognizer`，並可對齊 iOS「圖片不離機」隱私承諾。
  - **本階段未修改 `app/build.gradle.kts`**，維持受保護檔案完整性。
