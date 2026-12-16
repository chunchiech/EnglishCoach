# M13 OCR Test Report

## 1. 測試命令與整體結果（皆於 `--offline` 模式執行）
- **Unit Tests + Debug APK Build**：
  ```bash
  cd Android/EnglishCoachAndroid && JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home" ./gradlew :app:testDebugUnitTest :app:assembleDebug --offline -q
  ```
  - **結果**：`Suites = 50`, `Tests = 584`, `Failures = 0`, `Errors = 0`, `Skipped = 0`（PASS）。
- **Compose UI + M13 Offline OCR Instrumented Tests（`Pixel_8_API_35` Emulator `emulator-5554`）**：
  ```bash
  cd Android/EnglishCoachAndroid && JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home" ./gradlew :app:connectedDebugAndroidTest --offline -q
  ```
  - **結果**：`Tests = 43`, `Failures = 0`, `Errors = 0`, `Skipped = 0`（PASS）。

---

## 2. 10 種圖片離線 OCR 實測結果（`ChineseOcrInstrumentedTest`）
> **聲明**：本測試使用程式渲染之**印刷體（Printed Typography）** Bitmap 於裝置端離線執行 ML Kit Bundled Model，**不代表手寫辨識能力**。

| # | 測試案例 | 實測 `M13_OCR_TEST` 辨識內容 | 結果與觀察 |
|---|---|---|---|
| 1 | 繁體中文印刷體 | `多益商務英語學習教練 \| \| 每日核心單字與例句練習` | **PASS**（100% 準確） |
| 2 | 英文印刷體 | `The marketing campaign was aimed \| \| at young professionals.` | **PASS**（100% 準確） |
| 3 | 中英混合段落 | `準備TOEIC Part 7閱請測驗 \| \| 重點是Business ocabulary` | **PASS**（主要詞彙正確；`讀`誤認`請`、`V`漏字，屬實測正常邊界） |
| 4 | 多段落文件 | `\|第一段:會議議程確認 \| \| 第二段:專案進度報告 \| \| 第三段:預算審查結論`（3 blocks） | **PASS**（3 段落完整分離） |
| 5 | 橫式圖片 (1280×480) | `橫式商務文件測試Landscape Test` | **PASS**（100% 準確） |
| 6 | 直式圖片 (600×1200) | `直式文件測試 \| \| Portrait Document` | **PASS**（100% 準確） |
| 7 | 低解析度圖片 (320×160, 22px) | `低解祈測試 LowRes` | **PASS**（可辨識；極小字級 `析`誤認`祈`） |
| 8 | 長圖片 (800×2400) | `長圖片頂部標題 \| \| \|長圖片中段內容 \| \| 長圖片底部結尾`（3 blocks） | **PASS**（頂/中/底 3 區皆成功辨識，無 OOM） |
| 9 | 空白圖片 (400×400) | `''` (`blocks=0`) | **PASS**（正確回傳空白，無閃退） |
| 10 | 隨機雜訊圖片 (400×400) | `''` (`blocks=0`) | **PASS**（安全回傳空結果，無閃退） |

## 3. 回歸確認
- Billing、AdMob、Room Schema v6 單元測試與 42 項既有 Compose UI 測試全數通過。
- 實體 Pixel 8a 相機拍照與相簿實機 QA 仍標記為 **DEVICE QA PENDING**。
