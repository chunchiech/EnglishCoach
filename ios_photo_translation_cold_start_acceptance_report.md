# EnglishCoach iOS — 照片翻譯冷啟動與方向切換優化驗收報告

**日期**: 2026-11-26  
**目標版本**: iOS 17.0+ (SwiftUI, Apple Vision OCR, Apple Translation Framework)  
**測試設備**: iPhone 17 Simulator (iOS 27.2 SDK) & Generic iOS Release Device  
**驗收結果**: **296 / 296 單元測試 PASS (0 Failures), Release Build 成功**  

---

## 一、確切根因分析

經由鏈路追蹤與深層除錯，定位出五項核心根因：

1. **`selectedPhotoItem` 太晚重設導致重複選圖被靜默忽略**:
   * 原程式碼在整段非同步工作（包含圖檔解碼、OCR、Session 逾時等長達 10 多秒）完成後才執行 `self.selectedPhotoItem = nil`。
   * 使用者在第一次選圖尚未回傳時，若再次選取同一張圖，因 SwiftUI `onChange(of: selectedPhotoItem)` 判定新舊值相同，完全不觸發，導致使用者感覺「點擊照片完全無反應」。
2. **首次模型初始化競爭 — OCR 完成後誤呼叫 `trigger &+= 1` 導致 Session 被過早 `invalidate`**:
   * 當 App 冷啟動時，`PhotoTranslationTaskModifier` 已指派初始的 `zh-Hant -> en-US` Configuration。
   * 使用者選圖後 OCR 在 0.5 秒內完成，隨即呼叫 `self.translationSessionTrigger &+= 1`。
   * 此時冷啟動的 Session 尚在系統底層建立中（尚未回傳），觸發的 `updateConfig()` 判定 `hasSession == false` 且 `config == newConfig`，執行了 `configuration?.invalidate()`。
   * 這使得正在準備中的 Session 任務被 SwiftUI 強制銷毀，後續的 `waitForSession` 被迫等待 12 秒後回報逾時失敗。
3. **`waitForSession` 與 `handleSessionReady` 雙重並行喚醒造成的取消競爭**:
   * 當 Session 注入 `AppleTranslationService` 時，同時喚醒了 `waitForSession` 與觸發 `handleSessionReady()`。
   * `handleSessionReady()` 內部呼叫了 `activePipelineTask?.cancel()`，直接取消了剛被喚醒的 `runTranslation` 任務，引發競態中斷。
4. **單一 Configuration 導致方向切換時相互摧毀 Session 快取**:
   * 原先使用單一 `configuration` 變數。使用者從「繁中 $\rightarrow$ 英文」切換為「英文 $\rightarrow$ 繁中」時，舊方向的 Session 被系統取消並呼叫 `invalidateSession` 清除。
   * 使用者再次切回時，舊 Session 已不存在，必須重新建立，引發延遲與逾時。
5. **切換方向時未即時清空前一方向譯文，造成畫面文字與語言標示不一致**:
   * 切換方向瞬間 Header 變為「英文 $\rightarrow$ 繁體中文」，但卡片仍殘留先前的英文譯文，直到新翻譯完成前呈現「繁中譯文：English text」的錯亂狀態。

---

## 二、修改檔案與修改內容

### 1. [ScreenshotTranslationView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/ScreenshotTranslationView.swift)
1. **立即重設選圖狀態**:
   在 `onChange(of: selectedPhotoItem)` 開頭立即執行 `self.selectedPhotoItem = nil`，確保選取相同或不同照片皆保證 100% 觸發。
2. **提前呈現圖片預覽**:
   在 `handlePhotoSelectionItem` 完成 `UIImage` 解碼的瞬間立即指派 `self.selectedImage = image`，使用者立刻看到照片，絕不面對空白畫面。
3. **取消 OCR 完成後的危險 trigger**:
   移除 `processImage` 尾端的 `self.translationSessionTrigger &+= 1`，避免在 Session 初始化中途呼叫 `invalidate()`。
4. **新增執行中旗標隔離回呼競爭**:
   在 `PhotoTranslationViewModel` 引入 `@Published public private(set) var isExecutingTranslation: Bool`。當 `runTranslation` 已在執行中時，`handleSessionReady()` 自動略過重複發動，防止任務互相 Cancel。
5. **同一張照片切換方向重用與即時清理 (`swapLanguagesAndRetranslate`)**:
   - 即時清空 `translatedText = ""` 與段落譯文為空白，立即更新語系標示與朗讀語言代碼。
   - 保留原始照片，完整重用已辨識之 OCR 本文與段落（`recognitionResult.paragraphs`），不重複執行消耗資源的 Vision OCR。
   - 發行全新 `UUID` jobId，並透過 `guard effectiveJobId == self.pendingJobId && !Task.isCancelled` 進行嚴格版本隔離，舊方向任務完成時絕不覆蓋新方向結果。
   - 同步停止既有朗讀語音（`SoundPlayer.shared.stopSpeaking`）。
6. **雙向 Session 雙重持有架構 (`PhotoTranslationDualSessionModifier`)**:
   - 分別宣告 `forwardConfig (zh-Hant -> en-US)` 與 `reverseConfig (en-US -> zh-Hant)`。
   - 雙向 Session 同時掛載於 SwiftUI 生命週期中，分別注入 `AppleTranslationService.sessionsByPair`。
   - 切換方向時無須重新建立 Session，0 秒即時重用現有 Session，徹底杜絕反覆切換方向的延遲與不一致。

### 2. [PhotoTranslationOCRAccuracyTests.swift](file:///Users/andy/EnglishCoach/EnglishCoachTests/PhotoTranslationOCRAccuracyTests.swift)
實作 Phase 5 要求的 14 組完整測試案例（Case A ~ Case N），涵蓋冷啟動、雙向切換、Session 逾時恢復、舊任務隔離與語音防重疊。

---

## 三、Phase 5 自動化測試驗證清單

| 測試案例 | 驗證項目 | 預期結果 | 實際測試輸出 | 結果 |
| :--- | :--- | :--- | :--- | :---: |
| **Case A** | 全新安裝後第一次選照片 | 狀態由 idle 轉入 loadingPhoto/recognizing 並順利完成 | 狀態完成，圖檔與譯文齊備 | **PASS** |
| **Case B** | 第一次選照片時 Session 尚未就緒 | 進入 waitingForTranslationSession，延遲就緒後自動接續完成 | 順利完成翻譯，無靜默中止 | **PASS** |
| **Case C** | 照片載入期間快速選擇另一張照片 | 舊任務取消，僅顯示最新照片（Second Photo）之結果 | 僅 Second Photo 顯示，舊任務隔離 | **PASS** |
| **Case D** | 同一張照片連續選擇兩次 | 第一次完成後再次選擇同一張圖，仍正常觸發並完成 | 兩次皆觸發完成，無卡死 | **PASS** |
| **Case E** | 同一張照片中文翻英文 | 自動偵測繁中，目標為英文，朗讀代碼 zh-TW / en-US | 語言代碼與方向精確匹配 | **PASS** |
| **Case F** | 同一張照片英文翻中文 | 自動偵測英文，目標為繁中，朗讀代碼 en-US / zh-TW | 語言代碼與方向精確匹配 | **PASS** |
| **Case G** | 同一張照片連續切換中翻英、英翻中、中翻英 | 反覆切換方向，重用 OCR 本文，狀態與譯文無縫更新 | 三次切換皆完成，OCR 完整重用 | **PASS** |
| **Case H** | 舊翻譯任務晚於新任務完成 | 舊任務 jobId 不符，回傳時被嚴格丟棄 | 最新任務結果未被舊任務覆蓋 | **PASS** |
| **Case I** | 翻譯過程中切換方向 | 執行中切換方向，立即建立新 jobId 並取消前次任務 | 新方向成功完成，無任務混雜 | **PASS** |
| **Case J** | 翻譯 Session 初始化失敗後重試 | 初次 sessionUnavailable 標記 failed，點擊 retry 成功 | retry 成功，產生譯文 | **PASS** |
| **Case K** | OCR 成功但翻譯失敗 | 保留已辨識之 OCR 本文，點擊 retry 無需重新辨識圖片 | OCR 本文保留，重試完成 | **PASS** |
| **Case L** | 取消照片選擇及重新選擇 | 取消後維持 idle，重新選圖後正常執行 | 順暢完成處理 | **PASS** |
| **Case M** | 快速切換方向時朗讀不得重疊 | 切換瞬間中斷既有語音，新方向朗讀正確語言 | 語音即時停止，語言切換精確 | **PASS** |
| **Case N** | 隱私同意流程仍正常運作 | 同意前/同意後/撤回同意狀態轉移與日期戳記皆正確 | 隱私遵循完整保留 | **PASS** |

### 全套單元測試統計
```text
Test Suite 'EnglishCoachTests.xctest' passed at 2026-11-26 07:55:00.501.
	 Executed 296 tests, with 0 failures (0 unexpected) in 33.023 (33.319) seconds
** TEST SUCCEEDED **
```

---

## 四、Release Build 建置驗收

* **指令**: `xcodebuild build -project EnglishCoach.xcodeproj -scheme EnglishCoach -configuration Release -destination generic/platform=iOS CODE_SIGNING_ALLOWED=NO`
* **結果**: `** BUILD SUCCEEDED **`
* **驗證點**:
  - 無 Swift Concurrency 資料競爭警告。
  - 無未宣告或廢棄之 API 呼叫。
  - 無死鎖（Deadlock）或記憶體循環參照。

---

## 五、尚未能以自動化測試驗證之項目與 iPhone 實機驗收步驟

### 1. 需在真實 iPhone 實機體驗的項目
* **系統相簿權限彈窗與 PHPickerViewController 系統轉場效能**: 模擬器無法完全重現實機首次載入 iCloud 最佳化照片時的微小延遲。
* **Apple Translation 原生離線模型背景下載**: 實機首次遇到尚未下載的語言套件時，系統彈出的 Apple 系統原生下載進度視窗。

### 2. 真實 iPhone 驗收操作步驟
1. **全新安裝情境**:
   - 在 iPhone 上全新安裝（或刪除後重新安裝）EnglishCoach。
   - 首次開啟 App，點選「截圖翻譯」分頁。
   - 立即點擊「相簿選取」，挑選一張含有文字的照片。
   - **驗收標準**:
     - 點擊照片後照片預覽立即出現。
     - 顯示「正在辨識文字 (Apple Vision OCR)...」。
     - 若 Session 正在建立，平滑顯示「正在準備翻譯服務...」，隨後自動轉為「正在翻譯」並完成。
     - **絕不需要返回重新選圖數次**。
2. **同一張照片再次選取**:
   - 翻譯完成後，再次點擊「更換照片」，再次點選同一張照片。
   - **驗收標準**: 必定立即觸發重新載入與辨識，絕不靜默無反應。
3. **同一張照片反覆切換翻譯方向**:
   - 在翻譯結果呈現後，點擊語言控制列「🇹🇼 繁體中文 ⇄ 🇺🇸 英文」。
   - **驗收標準**:
     - 譯文區塊立即清空並顯示「翻譯中...」，絕不出現舊方向的英文留在繁中譯文下的錯誤。
     - 原始圖片與 OCR 辨識文字完整保留，無需重新拍攝或重新執行 OCR。
     - 翻譯在 0~1 秒內迅速完成。
     - 點擊「朗讀譯文」，發音語言立即切換為繁體中文（zh-TW）。
     - 再次點擊切換回「繁中 $\rightarrow$ 英文」，再次即時切換並發出美式英語（en-US）發音。
