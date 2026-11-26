# EnglishCoach iOS 照片翻譯規格調整與功能實施報告

**日期**：2026-11-26  
**專案**：EnglishCoach iOS (`/Users/andy/EnglishCoach`)  
**報告類型**：Photo Translation Feature Specification Adjustment & Implementation Report  
**測試狀態**：✅ 23/23 照片翻譯專屬測試全案通過 ｜ 260/260 全專案單元測試全數通過 ｜ iOS Release Build 成功編譯  

---

## 一、調整背景與目標

依據最新規格需求，為提供更簡潔、直覺且專注的使用者體驗，本次針對 iOS 照片翻譯進行了規格精簡與朗讀增強：
1. **移除內文英文單字偵測與 TOEIC 自動比對**：去除照片翻譯結果中的單字晶片、比對與收藏提示，專注於文章翻譯。
2. **英文譯文增加朗讀功能**：在譯文區與全文對照區配置獨立的英文朗讀按鈕，支援停止與防重疊，嚴格使用 `en-US` 語音。
3. **來源語言偵測規則專注繁體中文**：僅自動偵測繁體中文（`zh-Hant`），去除日／韓／簡中等非必要選項，若非繁體中文明確給出友善提示，不擅自切換語言或冒充成功。
4. **介面純粹化**：保留原始圖片、繁體中文原文、英文譯文、英文朗讀按鈕、全文對照排版及翻譯歷史。

---

## 二、功能調整詳細實作說明

### 1. 移除內文英文單字偵測（Specification 1）
* **修改位置**：[ScreenshotTranslationView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/ScreenshotTranslationView.swift)
* **實作內容**：
  * 移除 `vocabularyExtractionSection`（單字過濾器分頁與單字晶片橫向捲動區塊）。
  * 移除 `runTranslation` 中呼叫的 `extractAllWords(...)` 與 `refreshSavedWordIds()`，停止在 OCR 內文比對 TOEIC 3,600 字庫。
  * 移除雙語對照複製文字中附加的 `【精選單字】` 區塊，複製內容還原為純粹的雙語段落。
  * 移除照片翻譯頁面頂部工具列中的單字收藏快捷按鈕，避免混淆。
* **資料與架構保護**：
  * 100% 保留現有 `DatabaseManager` 中的 `saveUserWord`、`removeUserSavedWord` 及獨立 SM-2 間隔重複功能。原有 TOEIC 單字學習與既有個人收藏紀錄完全不受影響。

### 2. 英文譯文朗讀功能（Specification 2）
* **修改位置**：[ScreenshotTranslationView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/ScreenshotTranslationView.swift)
* **實作內容**：
  * **重用既有音訊引擎**：直接調用 [SoundPlayer.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/SoundPlayer.swift) 中的 `SoundPlayer.shared.speak(text, language: "en-US")` 與 `stopSpeaking(...)`，無需也不重複建立新的 TTS 實例。
  * **專用語言代碼**：指定為 `"en-US"` 語音合成。
  * **停止與狀態連動**：朗讀進行時按鈕圖示即時切換為 `stop.fill`（「停止」），再次點擊立即中斷朗讀。
  * **防連續點擊重疊機制**：
    ```swift
    private func toggleTranslatedTextSpeech() {
        let trimmed = translatedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        
        if isSpeakingTranslatedText {
            soundPlayer.stopSpeaking(reason: "User stopped translated text speech")
        } else {
            soundPlayer.stopSpeaking(reason: "Start translated text speech")
            soundPlayer.speak(trimmed, language: "en-US")
        }
    }
    ```
    點擊新朗讀時，先主動呼叫 `stopSpeaking` 清理前一次 utterance 與 AudioQueue 緩衝區，杜絕語音堆疊與爆音。
  * **空譯文防護**：僅在 `!translatedText.isEmpty` 時渲染朗讀按鈕，譯文為空時絕不顯示無效按鈕。

### 3. 全文對照增加英文朗讀功能（Specification 3）
* **修改位置**：[ScreenshotTranslationView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/ScreenshotTranslationView.swift)
* **實作內容**：
  * **全文對照卡片**：在 `fullTextCardsView` 的「英文 翻譯結果」卡片標題列中，新增「朗讀英文」紫色按鈕，點擊後朗讀整篇完整英文譯文。
  * **段落對照卡片**：在 `pairedParagraphsView` 的各個段落英文譯文標題列中，亦配備「朗讀英文」圖示按鈕，點擊後僅朗讀該段落的英文翻譯內容。
  * **防止語言混淆**：移除所有中文原文的英文朗讀觸發點，確保中文原文絕不會被誤送入英文 TTS 引擎。

### 4. 來源語言偵測與規則精簡（Specification 4 & 5）
* **修改位置**：[ScreenshotTranslationView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/ScreenshotTranslationView.swift)
* **實作內容**：
  * **只支援繁體中文 ⇄ 英文**：將語言清單精簡為 `photoTranslationLanguages = [.traditionalChinese, .english]`，徹底移除介面上日文、韓文、簡體中文等選單與選項。
  * **自動偵測規則鎖定繁中**：
    ```swift
    if isAutoDetectLanguage {
        let isTrad = isConfirmedTraditionalChinese(result: result, text: result.fullText)
        if isTrad {
            self.detectedSourceLanguage = .traditionalChinese
            self.selectedSourceLanguage = .traditionalChinese
            self.selectedTargetLanguage = .english
        } else {
            self.errorMessage = "目前照片翻譯僅支援自動辨識繁體中文並翻譯為英文。系統無法確認此圖片為繁體中文，暫不支援自動辨識該來源語言。"
            self.isTranslating = false
            self.translatedText = ""
            self.pairedParagraphs = []
            return
        }
    }
    ```
  * **非繁中圖片防冒充**：若輸入純英文、純日文、純韓文或簡體中文圖片，自動偵測絕不擅自將來源切換為該語言，而是跳出明確的「處理提示」橫幅，告知使用者目前僅支援自動辨識繁體中文。
  * **保留使用者自訂方向**：若使用者點擊「`⇄`」對調方向為「英文 ➔ 繁體中文」，系統將 `isAutoDetectLanguage` 設為 `false`，自動偵測不會擅自覆寫使用者的手動選擇。

---

## 三、修改檔案清單與 Git 異動

1. **[ScreenshotTranslationView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/ScreenshotTranslationView.swift)**
   - 移除單字晶片、過濾器、收藏 Sheet 與單字比對邏輯。
   - 精簡語言選單為繁中與英文。
   - 增加英文譯文卡片與全文對照區的 `en-US` 朗讀按鈕。
   - 實作 `isConfirmedTraditionalChinese` 與專屬非繁中防護提示。
2. **[PhotoTranslationOCRAccuracyTests.swift](file:///Users/andy/EnglishCoach/EnglishCoachTests/PhotoTranslationOCRAccuracyTests.swift)**
   - 增加 4 大新功能單元測試（測試 20 ～ 測試 23）。

---

## 四、測試驗收結果

### 1. 照片翻譯準確度與新規格測試（PhotoTranslationOCRAccuracyTests）
```bash
xcodebuild test -project EnglishCoach.xcodeproj -scheme EnglishCoach \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -only-testing:EnglishCoachTests/PhotoTranslationOCRAccuracyTests
```
* **執行結果**：`Executed 23 tests, with 0 failures (0 unexpected) in 9.354 seconds`（**TEST SUCCEEDED**）
* **新驗證項目清單**：
  * ✅ `testEnglishTranslationSpeech_soundPlayerIntegration_andStopSpeaking`：英文譯文以 en-US 語音朗讀，且停止朗讀重設狀態。
  * ✅ `testRapidClicks_speechOverlapPrevention`：快速連續點擊正確中斷前次播放，不發生重疊。
  * ✅ `testNonTraditionalChineseSource_showsUnsupportedNotice_doesNotAutoSwitchLanguage`：非繁體中文不自動切換，維持繁中/英文設定並提供未支援提示。
  * ✅ `testPhotoTranslation_noVocabularyExtraction_preservesTOEICAndHistory`：照片翻譯不含單字抽詞，TOEIC 3,600 題庫與翻譯歷史保存完整。

### 2. 全專案回歸測試
```bash
xcodebuild test -project EnglishCoach.xcodeproj -scheme EnglishCoach \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -only-testing:EnglishCoachTests
```
* **執行結果**：`Executed 260 tests, with 0 failures (0 unexpected) in 25.102 seconds`（**全數通過**）

### 3. iOS 正式發行版本編譯（Release Build）
```bash
xcodebuild build -project EnglishCoach.xcodeproj -scheme EnglishCoach \
  -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO
```
* **執行結果**：`** BUILD SUCCEEDED **`（零編譯警告、零架構錯誤）

---

## 五、規範遵循與安全檢查

1. **Android 專案零變動**：未修改任何 `Android/` 目錄檔案。
2. **商業化邏輯完整隔離**：未修改 StoreKit 內購、AdMob 廣告單元或 Google UMP 隱私同意流程。
3. **資料庫與演算法零影響**：TOEIC 3,600 字原始詞庫與 SM-2 排程完整保留。
4. **現有架構重用**：音訊播放完全重用 [SoundPlayer.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/SoundPlayer.swift)，零第三方 API 依賴。
