# EnglishCoach iOS — 照片翻譯 (Photo Translation) 功能完整開發與整合報告

**日期**: 2026-11-25  
**專案**: EnglishCoach iOS  
**目標平臺**: iOS 16.0+（Apple Translation 在 iOS 18.0+ 支援本機離線神經網路翻譯，其他版本與模擬器提供智慧對照展示）  
**架構技術**: SwiftUI, Apple Vision (`VNRecognizeTextRequest`), Apple Translation Framework, AVFoundation (`AVSpeechSynthesizer`), SQLite3 / SM-2 間隔重複學習演算法  

---

## 1. 任務目標與安全規範執行摘要

本任務為 EnglishCoach iOS 新增並完整整合「照片翻譯 (Photo Translation)」功能。嚴格恪守專案安全規範：
- **未覆寫或刪除**使用者未提交的既有修改。
- **未重設** SQLite 本地資料庫，多益 3,600 核心單字題庫完好無損。
- **未修改** Android 專案任何檔案。
- **未更動** Bundle ID、StoreKit 商品與 In-App Purchase 邏輯。
- **未呼叫** 任何第三方雲端 AI API（所有辨識與翻譯皆基於 Apple 原生 Vision 與 Translation 框架）。
- **未執行** 自動 Git commit、Git push、或 App Store Connect 上傳發布。

---

## 2. 核心功能實作與架構設計

### 功能一：照片匯入與相機拍攝 (Photo Import & Capture)
1. **相機拍攝組件 (`CameraPickerView`)**:
   - 以 `UIViewControllerRepresentable` 包裝 `UIImagePickerController`（`.camera` 模式）。
   - 整合 `AVCaptureDevice.authorizationStatus(for: .video)` 權限檢查，支援初次請求授權，若遭拒絕或限制則跳出指引彈窗導引使用者前往系統「設定」開啟。
   - 支援拍攝完成、使用者取消選取及模擬器相機不可用之防禦機制。
2. **相簿選取 (`PhotosPicker`)**:
   - 支援選取系統相簿中的一般 JPEG、PNG 與 HEIC 截圖或照片。
   - 支援錯誤防護（格式損毀、取消選取、記憶體異常）。
3. **圖片預覽與操作控制**:
   - 選取或拍攝後顯示圓角與陰影效果的圖片預覽。
   - 提供「重新拍攝」與「更換照片」捷徑按鈕，隨時可切換圖片來源。
4. **Apple 隱私權規範 (`EnglishCoach/Info.plist`)**:
   - 補齊 `NSCameraUsageDescription`:  
     `"需要使用相機拍攝英文考題、文章、菜單或標誌以進行即時文字辨識與翻譯。"`
   - 補齊 `NSPhotoLibraryUsageDescription`:  
     `"需要取用相簿以選取英文照片或截圖進行文字辨識與翻譯。"`

---

### 功能二：高精準度英文 OCR (`ScreenshotOCRService.swift`)
1. **Apple Vision Framework 擴充**:
   - 使用 `VNRecognizeTextRequest`，設定 `recognitionLevel = .accurate`，語言指定 `["en-US"]`，啟用 `usesLanguageCorrection = true`。
   - 提供向下相容之 `recognizeText(from: UIImage)` API 及結構化之 `recognizeDetailedText(from: UIImage)` API。
2. **記憶體防護與圖片動態縮放 (`downscaleIfNeeded`)**:
   - 面對高畫素相機照片（如 iPhone 48MP），先以 `UIGraphicsImageRenderer` 將最大維度縮放至 2,048px，保留足夠 OCR 解析度的同時避免 Vision 產生記憶體突增（OOM）。
3. **還原自然閱讀順序之空間排序 (Reading-Order Spatial Sorting)**:
   - Vision 座標原點在左下角（Y 軸向上為正）。
   - 依照 Y 軸降序（由上至下）排序；當兩行文字 Y 座標差距在行高容差內時，依照 X 軸升序（由左至右）排序，有效避免多行或多欄文字順序錯亂。
4. **智慧段落切割 (Paragraph Segmentation)**:
   - 分析連續文字區塊間的垂直間距，當垂直跨距大於 1.5 倍行高時自動判斷為段落斷點，切分為多個獨立段落。
5. **辨識信心值運算與低信心警示提示 (Confidence Rating & Warning)**:
   - 收集每個文字區塊之 `candidate.confidence`，計算加權平均信心值 `averageConfidence`。
   - 當平均信心值低於 0.55 或低信心區塊佔比過高時，標記 `isLowConfidence = true`。
   - 介面展示警示卡片（`lowConfidenceWarningCard`），明確提醒使用者辨識結果可能含模糊字元，不可作為絕對確定答案。

---

### 功能三：照片英文翻譯與多益單字速記整合 (`ScreenshotTranslationView.swift`)
1. **Apple Translation Framework 雙語對照**:
   - 將 OCR 擷取到的多段落或全文翻譯為繁體中文（English → `zh-TW` / `zh-Hant`）。
   - 支援兩種檢視模式：
     - **段落對照 (Paired Mode)**：將英文段落與繁體中文譯文逐段並列對照，並提供單段獨立朗讀按鈕。
     - **全文對照 (Full Text Mode)**：完整英文原文卡片與完整繁體中文翻譯卡片，支援一鍵複製原文、譯文或全文雙語對照。
2. **語音朗讀整合 (`SoundPlayer.shared`)**:
   - 整合專案現有 `SoundPlayer`，支援全文自然語音發音及段落單獨發音。
   - 具備即時播放狀態監聽（播放中顯示停止按鈕與狀態指示，避免音訊衝突）。
3. **多益 3,600 核心單字偵測與加入智慧複習 (SM-2 Integration)**:
   - 辨識文字完成後，自動比對 `DatabaseManager.shared.getAllWords()`。
   - 以晶片膠囊（Chips）列出偵測到的多益核心詞彙（例如 `negotiate`, `contract`, `agenda` 等）。
   - 點擊單字可開啟單字詳情卡片（顯示音標、中文釋義與例句）。
   - 提供「加入智慧複習」功能，呼叫 `DatabaseManager.shared.updateWordLearnedState` 與 `updateSM2`，直接將文章中的生詞無縫納入每日間隔重複複習佇列。
4. **模組別名支援**:
   - 提供 `public typealias PhotoTranslationView = ScreenshotTranslationView`，統一對外名稱。

---

### 功能四：導航與功能入口整合
1. **首頁儀表板 (`DashboardView.swift`)**:
   - 在 `DashboardSheet` 新增 `.photoTranslation` 狀態。
   - 在快捷功能區 (`actionSection`) 新增「照片截圖即時翻譯」專屬卡片，配備相機取景圖示、紫藍漸層設計與 `NEW` 徽章。
2. **單字庫頁面 (`LibraryView.swift`)**:
   - 頂部導航列左側新增相機取景圖示按鈕 (`camera.viewfinder`)，點擊即可由單字庫直接開啟照片翻譯功能。

---

## 3. 測試與驗證結果

### 3.1 單元測試驗證 (`PhotoTranslationOCRTests.swift`)
新增專屬單元測試檔案 `EnglishCoachTests/PhotoTranslationOCRTests.swift`，包含 10 項嚴謹測試：
| 測試項目 | 測試內容 | 結果 |
| :--- | :--- | :--- |
| `testOCRTextBlock_initializationAndProperties` | 驗證 OCR 文字區塊座標、文字、信心度與 ID 初始化 | **PASSED** (0.000s) |
| `testOCRRecognitionResult_lowConfidenceDetection` | 驗證低信心值閾值判斷與警示旗標設置 | **PASSED** (0.001s) |
| `testOCRRecognitionResult_highConfidenceDetection` | 驗證清晰高信心度辨識結果判定 | **PASSED** (0.001s) |
| `testOCRError_localizedDescriptions` | 驗證四種 OCR 錯誤之在地化中文說明文字 | **PASSED** (0.001s) |
| `testScreenshotOCRService_downscaleIfNeeded` | 驗證大圖縮放限制（<=2048px）與一般尺寸圖片維持原樣 | **PASSED** (0.064s) |
| `testPairedParagraph_model` | 驗證段落對照資料模型 | **PASSED** (0.001s) |
| `testScreenshotTranslationView_displayModes` | 驗證「段落對照」與「全文對照」顯示模式切換 | **PASSED** (0.001s) |
| `testPhotoTranslationView_typealias` | 驗證 PhotoTranslationView 與 ScreenshotTranslationView 型別一致性 | **PASSED** (0.004s) |
| `testMockTranslation_multiParagraphs` | 驗證多段落模擬翻譯處理流程 | **PASSED** (0.006s) |
| `testDatabase_toeicWordExtractionAndSmartReview` | 驗證多益單字庫比對擷取、標記已學習與 SM-2 複習權重更新 | **PASSED** (0.136s) |

**總結**：`Executed 10 tests, with 0 failures in 0.215 seconds` (**PASSED**)。

### 3.2 既有語音翻譯與翻譯模組回歸驗證 (`SpeechTranslationTests.swift`)
執行既有 19 項語音與即時翻譯單元測試，無任何破壞或衰退：
**總結**：`Executed 19 tests, with 0 failures in 0.564 seconds` (**PASSED**)。

### 3.3 專案建置驗證 (`xcodebuild`)
- `xcodebuild build-for-testing -project EnglishCoach.xcodeproj -scheme EnglishCoach -destination 'platform=iOS Simulator,name=iPhone 17' -quiet`
- **結果**：建置成功（Exit code: 0）。

---

## 4. 影響檔案清單

| 檔案路徑 | 異動類型 | 說明 |
| :--- | :--- | :--- |
| `EnglishCoach/Info.plist` | 修改 | 新增相機與相簿使用權限說明 (`NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`) |
| `EnglishCoach/Services/ScreenshotOCRService.swift` | 修改 | 新增 `OCRTextBlock`, `OCRRecognitionResult`, 智慧空間排序、段落切割、低信心值判定與圖片尺寸降規功能 |
| `EnglishCoach/Views/ScreenshotTranslationView.swift` | 修改 | 支援相機拍照 (`CameraPickerView`) 與相簿匯入、段落對照/全文對照雙模式、SoundPlayer 朗讀、多益單字速記與 SM-2 智慧複習串接 |
| `EnglishCoach/Views/DashboardView.swift` | 修改 | 新增 `DashboardSheet.photoTranslation` 與快捷操作卡片入口 |
| `EnglishCoach/Views/LibraryView.swift` | 修改 | 導航列左側新增相機取景按鈕入口 |
| `EnglishCoachTests/PhotoTranslationOCRTests.swift` | 新增 | 照片翻譯、OCR 排序、信心度、多段落與多益單字庫整合單元測試 |
| `EnglishCoach.xcodeproj/project.pbxproj` | 修改 | 註冊 `PhotoTranslationOCRTests.swift` 測試原始碼與建置規則 |

---

## 5. 安全與上線審查確認

- [x] 未提交 Git commit 或 push。
- [x] 未上傳 App Store Connect 或發布。
- [x] 未引入未經授權的第三方 AI 服務。
- [x] Android 專案保持零異動。
- [x] 多益單字資料庫結構與內容完全不受影響。
