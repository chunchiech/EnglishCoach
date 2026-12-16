# M13 Traditional Chinese OCR Dependency Review & Modification Plan

> **目前狀態**：**已獲使用者明確批准並完成 Phase 3–4 實作與驗證**。`com.google.mlkit:text-recognition-chinese:16.0.1` 已下載至本機快取並以 `--offline` 完成編譯與離線 OCR 實測；實測 `app-debug.apk` 由 `145 MB` 增至 `146 MB`（僅 `+1 MB`，因共用既有的 `text-recognition-bundled-common:17.0.0`）。

---

## Phase 1 — 相容性評估

| 檢查項目 | 實測結果 | 結論 |
|---|---|---|
| **現有 ML Kit Latin v2 版本** | `libs.mlkit.text.recognition` = `16.0.1`（`com.google.mlkit:text-recognition:16.0.1`） | 相容 |
| **候選 Chinese OCR 版本** | `com.google.mlkit:text-recognition-chinese:16.0.1` | 與 Latin `16.0.1` 同代版本 |
| **Android `minSdk` / `compileSdk` / `targetSdk`** | `minSdk = 24`、`compileSdk = 37`、`targetSdk = 37`（ML Kit 要求 `minSdk >= 21`） | 100% 相容 |
| **Kotlin / Gradle / AGP** | `AGP = 9.4.1`、`Kotlin = 2.2.10`、`KSP = 2.2.10-2.0.2` | 相容 |
| **重複依賴檢查** | `~/.gradle/caches` 顯示 Latin v2 已依賴 `text-recognition-bundled-common:17.0.0`、`vision-common:17.3.0`、`vision-interfaces:16.3.0`、`common:18.11.0`；`text-recognition-chinese:16.0.1` 共用同一套 `bundled-common:17.0.0` 與 `vision-common`，無重複或衝突 | 無衝突 |
| **Bundled Model 離線能力** | 模型隨 AAR 打包於 APK 內，裝置端**完全離線可用**，不依賴 Google Play Services 動態下載 | 完全離線 |
| **Gradle 本機快取狀態** | 目前 `~/.gradle/caches/.../com.google.mlkit/` **尚未快取** `text-recognition-chinese`；批准後首次建置需暫時連網下載依賴，下載完成後即可恢復 `--offline` | 需首次連網下載 |
| **APK 大小增量預估** | 目前 `app-debug.apk` 約 `145 MB`；加入 Bundled Chinese OCR 約增加 **+8–12 MB**（Play Store AAB 分發實際每裝置下載增量約 4–6 MB） | 可接受 |

---

## Phase 2 — 修改計畫（待核准）

### 1. 預計修改檔案
1. `Android/EnglishCoachAndroid/gradle/libs.versions.toml`
   - 新增：`mlkit-text-recognition-chinese = { group = "com.google.mlkit", name = "text-recognition-chinese", version.ref = "mlkitTextRecognition" }`
2. `Android/EnglishCoachAndroid/app/build.gradle.kts`（**受保護檔案，需明確批准**）
   - 在 `dependencies` 新增：`implementation(libs.mlkit.text.recognition.chinese)`
   - **不更動** `applicationId`、`versionCode = 19`、`versionName = "1.3.0"`、Billing、AdMob、Signing 或 Room Schema。
3. `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/phototranslation/PhotoOcrService.kt`
   - `PhotoOcrService.recognizeFromBitmap(bitmap, direction)` 依 `TranslationDirection` 選擇 Latin `TextRecognizerOptions.DEFAULT_OPTIONS` 或 `ChineseTextRecognizerOptions.Builder().build()`，同時保留既有的單參數預設呼叫相容性與 `close()` 雙引擎資源釋放。
4. `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/phototranslation/PhotoTranslationViewModel.kt` & `PhotoTranslationScreen.kt`
   - 將目前選擇的 `direction` 傳入 `ocrService.recognizeFromBitmap(bitmap, activeDirection)`。
   - 若選擇 `CHINESE_TO_ENGLISH` 辨識出簡體字元，透過既有 `ChineseConverter` 輔助正規化，並支援中英混排段落辨識、文字選取、翻譯、單字提取收藏與錯誤處理。
5. 單元測試與測試素材（`app/src/test/...`）
   - 新增中文／中英混排／多段落／直式橫式／低解析度／長圖 OCR 測試（區分印刷體測試與單元測試，不將印刷體宣稱為手寫辨識）。

### 2. 測試項目
- `./gradlew :app:testDebugUnitTest :app:assembleDebug --offline -q`（下載依賴後）
- `./gradlew :app:connectedDebugAndroidTest --offline -q`
- Emulator 上實測繁體中文印刷體、中英混合、多段落、直式／橫式、低解析度與長圖片辨識。

### 3. 回復方案（Rollback Plan）
- 若新增依賴導致 APK 超出預期或編譯異常，僅需移除 `app/build.gradle.kts` 與 `libs.versions.toml` 中新增的 `mlkit-text-recognition-chinese` 一行，並將 `PhotoOcrService.kt` 還原為單一 Latin recognizer 即可立即回復至 M12 穩定狀態，完全不影響 Billing、AdMob 或 Room v6 資料。
