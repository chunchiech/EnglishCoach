# M13 OCR Implementation Report

## 1. 實際修改檔案與安全邊界
- **依賴設定（經使用者明確批准）**：
  - `Android/EnglishCoachAndroid/gradle/libs.versions.toml`：新增 `mlkit-text-recognition-chinese` (`16.0.1`)。
  - `Android/EnglishCoachAndroid/app/build.gradle.kts`：新增 `implementation(libs.mlkit.text.recognition.chinese)`（未修改 `applicationId`、`versionCode = 19`、`versionName = "1.3.0"`、Billing、AdMob、Signing 或 Room v6）。
- **OCR 與 UI 實作檔案**：
  - `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/phototranslation/PhotoOcrService.kt`：
    - 保留既有的 Latin `TextRecognizerOptions.DEFAULT_OPTIONS`（`ENGLISH_TO_CHINESE`）。
    - 新增 Bundled Chinese `ChineseTextRecognizerOptions.Builder().build()`（`CHINESE_TO_ENGLISH`），支援繁體中文與中英混排，並透過 `ChineseConverter.toTraditional()` 正規化為台灣繁體中文。
    - `close()` 同步安全釋放 `latinRecognizer` 與 `chineseRecognizer`。
  - `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/phototranslation/PhotoTranslationViewModel.kt`：
    - `processImageUri()` 依 `activeDirection` 呼叫 `ocrService.recognizeFromBitmap(bitmap, activeDirection)`。
    - `toggleDirection()` 若已載入圖片則自動以新語系重新執行 OCR 與翻譯。
  - `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/phototranslation/PhotoTranslationScreen.kt`：
    - 於全文對照與段落對照結果區塊包覆 `SelectionContainer`，支援辨識結果與譯文之部分文字選取複製；保留雙指縮放預覽、相機／相簿匯入與偵測單字收藏。
- **測試檔案**：
  - `Android/EnglishCoachAndroid/app/src/androidTest/java/com/andy/englishcoach/phototranslation/ChineseOcrInstrumentedTest.kt`：新增 10 種圖片離線 OCR 實測案例。

## 2. 依賴下載與 APK 大小變化
- **下載結果**：首次執行 `./gradlew :app:compileDebugKotlin -q` 成功下載 `com.google.mlkit:text-recognition-chinese:16.0.1` 至 `~/.gradle/caches/modules-2/files-2.1/com.google.mlkit/text-recognition-chinese/16.0.1/`，後續建置與測試皆恢復 `--offline`。
- **APK 大小變化**：`app-debug.apk` 由 `145 MB` 變為 `146 MB`（實測增量 `+1 MB`）。
