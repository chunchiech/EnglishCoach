# EnglishCoach iOS — 照片翻譯冷啟動與方向切換問題診斷報告

**診斷日期**: 2026-11-26  
**分析模組**: 照片與截圖翻譯（Photo Translation）  
**分析目標**:  
1. 全新安裝後首次進入照片翻譯，第一次選取照片有時無反應，需反覆選取數次。  
2. 同一張照片反覆切換「繁體中文 → 英文」及「英文 → 繁體中文」時偶發狀態不一致或翻譯結果混亂。  

---

## 一、完整執行鏈路追蹤 (Trace Analysis)

追蹤鏈路如下：
`PhotosPicker 選圖` $\rightarrow$ `selectedPhotoItem` $\rightarrow$ `onChange(of: selectedPhotoItem)` $\rightarrow$ `item.loadTransferable(type: Data.self)` $\rightarrow$ `UIImage(data:)` $\rightarrow$ `imagePreviewSection (Image Preview)` $\rightarrow$ `Vision OCR (recognizeDetailedText)` $\rightarrow$ `Language Detection (determineSupportedLanguage)` $\rightarrow$ `TranslationSession 初始化 (PhotoTranslationTaskModifier)` $\rightarrow$ `Apple Translation (runTranslation)` $\rightarrow$ `UI 更新`。

---

## 二、確切根因分析 (Root Causes)

### 根因 1：`selectedPhotoItem` 在整段非同步管線完成前未清空，造成同圖與重複選取被靜默忽略
* **檔案位置**: `EnglishCoach/Views/ScreenshotTranslationView.swift#L792-L801`
* **問題程式碼**:
  ```swift
  .onChange(of: selectedPhotoItem) { newItem in
      guard let newItem = newItem else { return }
      Task {
          await viewModel.handlePhotoSelectionItem(newItem) // 耗時 2~15 秒（包含 load, OCR, waitSession, translate）
          await MainActor.run {
              self.selectedPhotoItem = nil // 太晚重設！
          }
      }
  }
  ```
* **機制說明**:
  1. SwiftUI `onChange(of: selectedPhotoItem)` 只有在 `selectedPhotoItem` 數值變更時才會觸發。
  2. 當使用者選取照片後，`handlePhotoSelectionItem` 內同步 `await` 了完整的照片讀取、OCR 與翻譯工作。在整段流程結束前（若遇 Session 準備逾時可達 12 秒），`selectedPhotoItem` 維持非 `nil`。
  3. 使用者因首次選圖無立即反應而再次開啟相簿選取同一張照片時，`selectedPhotoItem` 舊值與新值完全相同，SwiftUI 判定無變更，**完全不觸發 `onChange`**。
  4. 這正是「第一次選圖沒有反應，必須反覆點擊多次，直到上一次任務逾時結束後才能再次觸發」的核心元凶。

---

### 根因 2：首次啟動競爭條件 — OCR 完成後遞增 trigger，導致正在初始化的 Session 被過早 `invalidate`
* **檔案位置**: `EnglishCoach/Views/ScreenshotTranslationView.swift#L327`, `L1600-L1612`
* **問題程式碼**:
  在 `processImage`:
  ```swift
  self.translationSessionTrigger &+= 1
  await runTranslation(paragraphs: result.paragraphs, fullText: result.fullText, jobId: effectiveJobId)
  ```
  在 `PhotoTranslationTaskModifier.updateConfig()`:
  ```swift
  if AppleTranslationService.shared.hasSession(from: source, to: target) {
      return
  }
  let newConfig = TranslationSession.Configuration(source: source, target: target)
  if configuration == newConfig {
      configuration?.invalidate() // 致命：在 Session 正在建立途中直接銷毀！
  } else {
      configuration = newConfig
  }
  ```
* **機制說明**:
  1. 首次進入畫面時，`onAppear` 已指派預設的 `Configuration(zh-Hant -> en-US)`，系統正非同步建立 `TranslationSession`（冷啟動需 1~3 秒）。
  2. 使用者選取照片，OCR 在 0.5 秒內完成。
  3. `processImage` 隨後執行 `self.translationSessionTrigger &+= 1`，觸發 `onChange(of: trigger)`。
  4. `updateConfig()` 檢查 `hasSession`，此時冷啟動的 Session 尚在建立中（尚未注入，故 `hasSession == false`）。
  5. 由於 `configuration == newConfig`（皆為預設 `zh-Hant -> en-US`），程式碼呼叫了 `configuration?.invalidate()`。
  6. 這直接命令 SwiftUI 中止並銷毀正在建立中的 `translationTask`！後續的 `waitForSession` 被迫等待 12 秒後回報逾時失敗，導致首次選圖看似「完全當住無反應」。

---

### 根因 3：`waitForSession` 與 `handleSessionReady` 雙重並行喚醒造成的任務競爭
* **檔案位置**: `EnglishCoach/Views/ScreenshotTranslationView.swift#L386-L404`, `L457-L471`
* **問題程式碼**:
  在 `handleSessionReady`:
  ```swift
  activePipelineTask?.cancel() // 互相中斷！
  activePipelineTask = nil
  await runTranslation(paragraphs: paras, fullText: full, jobId: jobId)
  ```
* **機制說明**:
  1. 當 `AppleTranslationService.registerSession` 被呼叫時，它同時透過 `sessionWaiters` 喚醒了正在 `await waitForSession` 的任務。
  2. 同一時間，SwiftUI 的 `translationTask` 回呼觸發 `onSessionReady` $\rightarrow$ `handleSessionReady()`。
  3. `handleSessionReady()` 執行了 `activePipelineTask?.cancel()`，將剛被喚醒的 `runTranslation` 任務標記為取消，並重新發起另一個 `runTranslation`。
  4. 兩者在 MainActor 與背景任務之間產生競爭，使第一次的翻譯任務在 `Task.isCancelled` 檢查時被中途拋棄。

---

### 根因 4：單一 Configuration 導致方向切換時相互銷毀，無法安全重用現有 Session
* **檔案位置**: `EnglishCoach/Views/ScreenshotTranslationView.swift#L1545-L1570`
* **問題程式碼**:
  ```swift
  content
      .translationTask(configuration) { session in
          ...
          do {
              try await Task.sleep(nanoseconds: 86400 * 1_000_000_000)
          } catch {
              // 當切換到另一方向時，SwiftUI 取消舊任務，此處立刻釋放舊 Session！
              AppleTranslationService.shared.invalidateSession(from: source, to: target)
          }
      }
  ```
* **機制說明**:
  1. `PhotoTranslationTaskModifier` 僅持有一個 `configuration` 狀態。
  2. 當使用者從「繁中 $\rightarrow$ 英文」切換到「英文 $\rightarrow$ 繁中」時，舊方向的 `translationTask` 被 SwiftUI 取消，並在 `catch` 區塊無條件呼叫 `invalidateSession` 清除快取。
  3. 當使用者再次切換回「繁中 $\rightarrow$ 英文」時，原有的 Session 已被消滅，必須重新走一遍耗時的 Session 建立流程。
  4. 違反了需求中「不要在每次切換時無條件 invalidate 所有 Session，能安全重用就應重用」的原則。

---

### 根因 5：切換方向時未即時清空前一方向的譯文與標示，且未重用未變更的 OCR 本文
* **檔案位置**: `EnglishCoach/Views/ScreenshotTranslationView.swift#L491-L513`
* **問題程式碼**:
  在 `swapLanguagesAndRetranslate()`:
  ```swift
  let paras = pairedParagraphs.map { $0.original }
  // 未清空 pairedParagraphs[].translation 與 translatedText
  activePipelineTask = Task {
      await runTranslation(...)
  }
  ```
* **機制說明**:
  1. 切換方向瞬間，畫面上的來源/目標語言 Header 立即更新（例如變為「英文 $\rightarrow$ 繁體中文」），但下方卡片仍殘留上一方向的英文譯文與舊段落。
  2. 若新方向的翻譯需要 1~2 秒，使用者在此期間會看到「繁體中文譯文」標籤下方顯示著「英文文字」的嚴重不一致畫面。
  3. 且若舊任務延遲回傳，因欠缺統一的取消與版本隔離，容易造成新舊結果混雜。

---

## 三、優化與解決方案對策 (Phase 2 ~ Phase 4)

1. **首次選圖立即重設 `selectedPhotoItem` 與提早呈現預覽**:
   * 在 `onChange` 的 Task 開頭立即將 `self.selectedPhotoItem = nil`，確保下一次選圖（即使是同一張圖片）必定能觸發 `onChange`。
   * 在 `handlePhotoSelectionItem` 解碼 `UIImage` 成功的瞬間，立即設定 `self.selectedImage = image`，並顯示圖片預覽與「正在辨識文字 (Apple Vision OCR)...」進度卡，絕不讓使用者面對空白畫面。
2. **解除 Session 競爭條件與分離初始化流程**:
   * OCR 處理與 TranslationSession 建立完全非同步分離；OCR 完成時不任意呼叫 `trigger &+= 1` 或 `invalidate()`。
   * 移除 `handleSessionReady` 與 `waitForSession` 的取消衝突；當 `runTranslation` 正在進行時不重複發動。
3. **雙向 Session 雙重持有架構（Dual-Session Architecture）**:
   * 在 `ScreenshotTranslationView` 建立雙 Session 支援（`zh-Hant -> en-US` 與 `en-US -> zh-Hant`）。
   * 雙向各自持有專屬 Session，登錄至 `sessionsByPair`。
   * 首次進入時啟動，切換方向時 0 秒無縫重用，不彼此銷毀，徹底杜絕反覆切換方向時的 Session 重新建立延遲。
4. **切換方向任務隔離與 UI 即時清空**:
   * 對調語言方向時，立即重設譯文為空白並標記「翻譯中...」，確保 UI 狀態與語言標示一致。
   * 指派全新 `UUID` jobId，並安全取消舊 Task，嚴格限制只有最新 `jobId` 能更新 UI 與寫入歷史。
