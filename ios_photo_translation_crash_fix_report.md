# EnglishCoach iOS — 照片翻譯切換英文當機修復與語言支援規格報告

**專案路徑**：`/Users/andy/EnglishCoach`  
**執行日期**：2026-11-26  
**驗收狀態**：✅ **ALL PASS**（單元測試 263/263 通過，Release Build 建置成功）

---

## 一、問題現象與根本原因分析（Root Cause Analysis）

使用者在照片翻譯頁面調整翻譯方向或將自動翻譯目標切換為英文時，App 發生致命當機。經對 `ScreenshotTranslationView.swift`、`TranslationService.swift` 與 Apple Translation Framework 深入稽核，定位出以下 5 項核心根本原因：

```
                    【舊流程 Race Condition & Crash 鏈條】
   
  使用者點擊切換方向 (例如 繁中 → 英文)
                 │
                 ├─► 1. 立即啟動未受控 Task { retranslateCurrentText() }
                 │      (此時 SwiftUI 尚未建立/注入新 TranslationSession)
                 │
                 ├─► 2. runTranslation 內部執行 translationSessionTrigger &+= 1
                 │      (觸發 onChange，在翻譯執行途中強制銷毀重建 Configuration，Active Session 被瞬斷)
                 │
                 ├─► 3. TranslationService 呼叫 group.next()!
                 │      (Session 被取消致使 TaskGroup 返回 nil，強制解包 Crash: Unexpectedly found nil!)
                 │
                 └─► 4. 舊 Task 與新 Task 同時競爭共用單例與 @State
                        (產生 stale 資料覆蓋與競態中斷)
```

### 1. `TranslationService.swift` 中的 Force-Unwrap 致命崩潰
* **原始碼**：`let res = try await group.next()!`
* **原因**：在非同步 TaskGroup 中，當外層 SwiftUI 生命週期變化、Session 被取消或底層逾時，`group.next()` 會安全回傳 `nil`。但舊程式碼使用了 `!` 強制解包，引發 Swift 運行期致命錯誤 `Fatal error: Unexpectedly found nil while unwrapping an Optional value`，造成 App 直接閃退。

### 2. Session 建立延遲與提前呼叫翻譯（Premature Invocation）
* **原因**：當使用者在 UI 點擊語言對調按鈕時，SwiftUI 需透過 `.translationTask(configuration)` 與系統 daemon 非同步協商並建立新的 `TranslationSession`。舊流程在切換狀態的同一毫秒內直接發起 `Task { await retranslateCurrentText() }`，此時新方向的 Session 尚未註冊，而舊 Session 又已被作廢，造成無可用 Session 或配對方向衝突。

### 3. 翻譯中途自增 Trigger 導致 Active Session 自行中斷
* **原因**：舊版 `runTranslation` 內寫有 `translationSessionTrigger &+= 1`。當文字正在翻譯時，此 Trigger 被改變，觸發 `PhotoTranslationTaskModifier` 的 `onChange(of: trigger)`，重新賦值 `configuration = TranslationSession.Configuration(...)`，導致 SwiftUI 當場強制銷毀正在翻譯中的 Session。

### 4. 缺乏非同步任務取消機制（In-flight Task Cancellation）
* **原因**：使用者快速點擊或切換方向時，前一個尚未完成的翻譯 Task 仍在背景執行，並與新 Task 同時存取 `AppleTranslationService.shared` 與修改 `@State pairedParagraphs`，引發資料覆蓋與狀態不一致。

### 5. 相同語言配對（Source == Target）未嚴格阻斷
* **原因**：若 Configuration 傳入相同來源與目標（如 `en -> en`），Apple Translation Framework 會觸發系統級斷言異常。

---

## 二、修正項目與架構防護措施

### 1. `TranslationService.swift` 安全化防護
* **消除強制解包**：將 `let res = try await group.next()!` 替換為安全 `guard let res = try await group.next() else { throw TranslationError.translationFailed(...) }`，並在返回前安全執行 `group.cancelAll()`。
* **雙向 Session 配對暫存與方向守衛**：
  * 在 `AppleTranslationService` 內維護 `sessionsByPair: [String: Any]`，以 `"zh-Hant->en"` 與 `"en->zh-Hant"` 區隔。
  * `registerSession(_:source:target:)` 記錄明確配對。
  * 增加 `hasSession(from:to:)` 與 `waitForSession(from:to:timeoutSeconds:)`，在翻譯發起前安全等待新 Session 就緒（支援逾時與 `Task.isCancelled` 中斷）。
  * 若 Session 目標與請求目標不符，立即安全攔截拋出 `TranslationError.languagePairUnsupported`，絕不進行中翻中或產生垃圾翻譯。

### 2. `ScreenshotTranslationView.swift` 生命週期與狀態重構
* **支援語言範圍嚴格收斂**：
  * **僅支援兩種語言**：繁體中文（`zh-Hant`）與 英文（`en-US`）。
  * **支援雙向翻譯**：`繁體中文 → 英文` 與 `英文 → 繁體中文`。
  * **徹底移除其他語言選單**：介面不再提供日文、韓文、簡體中文選項。
* **自動偵測流程**：
  * 偵測為繁體中文：來源自動設為 `繁體中文`，目標設為 `英文`（方向：`繁體中文 → 英文`）。
  * 偵測為英文：來源自動設為 `英文`，目標設為 `繁體中文`（方向：`英文 → 繁體中文`）。
  * 若非繁中或英文（例如日文、韓文、簡中或零碎雜訊）：
    * 顯示醒目提示：`「目前僅支援繁體中文與英文，請選擇繁體中文或英文圖片。」`
    * 不執行自動翻譯，不呼叫 Translation API，不寫入歷史資料庫。
* **方向切換按鈕專用化**：
  * 點擊雙向切換鈕（`⇄`）時，僅在「繁體中文 → 英文」與「英文 → 繁體中文」之間精確對調。
  * 介面絕不允許出現 `來源 == 目標` 的無效狀態。
* **非同步任務生命週期管理**：
  * 引入 `@State private var activeTranslationTask: Task<Void, Never>? = nil`。
  * 在重新選圖、切換方向、手動編輯原文或頁面離開（`onDisappear`）時，第一時間呼叫 `activeTranslationTask?.cancel()`，徹底中斷舊任務。
  * 在 `runTranslation` 迴圈每個段落前後嚴格檢查 `if Task.isCancelled { isTranslating = false; return }`。
  * 移除 `runTranslation` 內部的 `translationSessionTrigger &+= 1`，消除中途作廢 Session 的競態根源。
  * 呼叫翻譯前先 `await translationService.waitForSession(...)`，確保 Session 完全注入後才呼叫翻譯。
* **`PhotoTranslationTaskModifier` 防禦性修正**：
  * 在 `updateConfig` 中防護 `srcCode != tgtCode`，來源目標相同時將 `configuration` 設為 `nil`，絕不向系統建立非法 Configuration。

### 3. UI 說明文案與標示優化
* **頂部卡片醒目提示**：
  * `「目前僅支援繁體中文與英文互相翻譯。其他語言暫不支援。」`
* **方向明確標示**：
  * 清楚顯示 `目前方向：繁體中文 → 英文` 或 `目前方向：英文 → 繁體中文`，並於自動偵測時標記「自動偵測中」。
* **英文朗讀按鈕維持完備**：
  * 全文翻譯與段落對照之英文譯文朗讀（`SoundPlayer.shared`、`en-US`、防語音重疊、停止播放）完整運作。

---

## 三、修改程式碼檔案清單

| 檔案路徑 | 修改摘要 |
|---|---|
| [TranslationService.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Services/TranslationService.swift) | 1. 消除 `group.next()!` Force-Unwrap<br>2. 增加 `waitForSession` 與 `hasSession`<br>3. 實作以語言配對區隔的 Session 註冊與方向嚴格驗證 |
| [ScreenshotTranslationView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/ScreenshotTranslationView.swift) | 1. 語言支援限制為 `zh-Hant` ↔ `en-US`<br>2. 實作 `determineSupportedLanguage`<br>3. 不支援語言提示：「目前僅支援繁體中文與英文，請選擇繁體中文或英文圖片。」<br>4. 導入 `activeTranslationTask` 任務取消與 Session 等待<br>5. 移除內部 Trigger 自增，防止 Session 中途失效<br>6. 介面頂部醒目標註與方向專用切換鈕 |
| [PhotoTranslationOCRAccuracyTests.swift](file:///Users/andy/EnglishCoach/EnglishCoachTests/PhotoTranslationOCRAccuracyTests.swift) | 新增繁中/英文雙向自動配對、不支援語言警示、Session 建立等待、快速切換任務取消、翻譯失敗安全攔截等 5 項測試 |

---

## 四、自動化測試與驗證結果

### 1. 照片翻譯專用測試（PhotoTranslationOCRAccuracyTests）
執行指令：
```bash
xcodebuild test -project EnglishCoach.xcodeproj -scheme EnglishCoach \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -only-testing:EnglishCoachTests/PhotoTranslationOCRAccuracyTests
```
**測試結果**：**26 / 26 PASSED**（100% 通過，0 失敗）

關鍵測試項目覆蓋：
* `testLanguageDetection_bidirectionalSupport_zhHantAndEn`：繁中自動設英文目標、英文自動設繁中目標、日/韓/簡中不支援驗證 ✅
* `testSessionLifecycle_recreatingSession_waitsBeforeTranslating`：Session 重建等待防護驗證 ✅
* `testRapidDirectionSwitching_taskCancellation_preventsStaleResults`：快速切換任務取消、不覆蓋過期結果驗證 ✅
* `testTranslationService_safeErrorHandling_zeroCrash_zeroFakeHistory`：異常安全拋出、零 Crash、零假譯文驗證 ✅
* `testTranslationDirection_traditionalChineseToEnglish`：繁體中文翻為英文驗證 ✅
* `testTranslationDirection_englishToTraditionalChinese`：英文翻為繁體中文驗證 ✅
* `testTranslationDirection_manualSwap_updatesDirectionAndRetranslates`：手動雙向切換驗證 ✅
* `testEnglishTranslationSpeech_soundPlayerIntegration_andStopSpeaking`：英文語音朗讀與停止驗證 ✅
* `testRapidClicks_speechOverlapPrevention`：連續快速點擊防重疊驗證 ✅
* `testRealThreadsScreenshot_IMG_0415_ifPresent`：真實圖片 OCR 去噪與文字解析驗證 ✅

### 2. 全專案整合單元測試（EnglishCoachTests）
執行指令：
```bash
xcodebuild test -project EnglishCoach.xcodeproj -scheme EnglishCoach \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```
**測試結果**：**263 / 263 PASSED**（100% 通過，0 失敗）
* TOEIC Listening (Part 1, 2, 3, 4) 測試全部通過
* SM-2 間隔重複演算法全部通過
* PersonalSavedWords 個人收藏完整保留
* Voice Translation 額度管理與隱私同意全部通過

### 3. iOS Device Release Build 編譯驗證
執行指令：
```bash
xcodebuild build -project EnglishCoach.xcodeproj -scheme EnglishCoach \
  -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO
```
**建置結果**：**BUILD SUCCEEDED**（Release 無任何編譯警告與錯誤）

---

## 五、安全規範落實確認

* [x] **未修改 Android 專案**：Android 相關檔案完全未受影響。
* [x] **未修改 StoreKit、AdMob、UMP 邏輯**：付費機制、廣告及隱私政策完全保留。
* [x] **未引入第三方 AI API**：完全依賴 Apple 系統原生 Vision 與 Translation Framework。
* [x] **TOEIC 3,600 核心詞庫與 SM-2 資料庫隔離無損**：所有資料庫讀寫通過完整回歸測試。
* [x] **未執行 Git Push**：所有變更均保留在本地工作區。

---

## 六、實機操作說明（iPhone 驗收流程）

1. **開啟 App** 進入「照片與截圖翻譯」功能。
2. **頂部標示檢查**：確認顯示「目前僅支援繁體中文與英文互相翻譯。其他語言暫不支援。」以及「目前方向：繁體中文 → 英文」。
3. **繁中截圖實測**：
   * 匯入繁體中文照片（如 Threads 貼文）。
   * 來源自動鎖定為「繁體中文」，目標自動鎖定為「英文」。
   * 譯文產生標準英文，點擊「朗讀英文」可正常播放發音，點擊「停止」可中途停止。
4. **英文截圖實測**：
   * 匯入英文照片（如考卷或書籍截圖）。
   * 來源自動鎖定為「英文」，目標自動鎖定為「繁體中文」。
   * 譯文產生正確繁體中文。
5. **雙向切換實測（防止當機驗證）**：
   * 連續點擊中央雙向切換鈕（`🇹🇼 繁體中文 ⇄ 🇺🇸 英文`）。
   * 確認畫面切換流暢、無任何卡頓或閃退，舊任務即時取消，新翻譯安全重算。
6. **不支援語言實測**：
   * 匯入日文、韓文或純簡體中文圖片。
   * 系統顯示提示：「目前僅支援繁體中文與英文，請選擇繁體中文或英文圖片。」且不發起翻譯。
