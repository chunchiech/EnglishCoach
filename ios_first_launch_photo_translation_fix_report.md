# EnglishCoach iOS — 首次安裝後立即選圖無反應修復與狀態機重構報告

## 一、執行摘要

本次修復針對真實 iPhone 設備全新安裝後的核心體驗問題：
> **「全新安裝 EnglishCoach，第一次開啟 App，立即進入『照片與截圖翻譯』並選取照片，畫面完全沒有反應，沒有 OCR 結果，也沒有翻譯結果。」**

經由全鏈路深度排查，定位出導致首次選圖靜默無反應的三重關鍵障礙，重構推出全新的 `PhotoTranslationState` 7 階段狀態機與 `PhotoTranslationViewModel` 非同步管線架構。確保使用者選圖後立即保存 `pendingPhoto`，圖片載入與 Vision OCR 優先離線執行，Session 未就緒時顯示友善進度並在就緒時自動接續翻譯，全流程提供任務取消隔離、錯誤提示與免重新選圖之重試機制。

### 驗證成果
- **PhotoTranslationOCRAccuracyTests**: **37 / 37 PASS** (100% 通過，包含新增 Cases A ~ I)
- **全專案 iOS 單元測試**: **274 / 274 PASS** (0 failures, 0 unexpected)
- **iOS Release Build (`generic/platform=iOS`, `Release`)**: **BUILD SUCCEEDED**
- **合規性與安全性防護**: SQLite 資料庫、TOEIC 3,600 字庫、SM-2 演算法、StoreKit、AdMob、UMP、Android 程式碼零變更，不記錄任何照片隱私文字。

---

## 二、首次安裝立即選圖無反應根本原因剖析 (Root Cause Analysis)

### 1. 隱私授權防禦閘門過度攔截且時序衝突 (Primary Root Cause)
- **舊有程式碼問題**：在 `ScreenshotTranslationView.swift` 的 `handlePhotoSelection` 與 `processImage` 最前段，存在以下檢查：
  ```swift
  guard TranslationPrivacyManager.shared.isConsentGranted else {
      showPrivacyConsentSheet = true
      return
  }
  ```
- **全新安裝的行為**：全新安裝時 `isConsentGranted` 預設為 `false`。
- **SwiftUI Sheet 衝突與靜默丟棄**：使用者在 `PhotosPicker` 點選照片時，系統相簿正處於 Dismiss 動畫過渡階段。此時立即設定 `@State private var showPrivacyConsentSheet = true`，iOS SwiftUI 會直接拒絕或忽略第二個 Modal 的呈現，使用者完全看不到隱私說明視窗。
- **資料未保存**：即使彈窗顯示，由於在檢查前尚未執行 `loadTransferable`，`selectedImage` 為 `nil`，使用者即使點擊「同意」，`onConsentGranted` 亦因找不到圖片而無任何動作，導致畫面**徹底靜默、毫無反應**。

### 2. `PhotosPickerItem` 未重置導致重複選取同一張照片無法觸發
- SwiftUI 的 `.onChange(of: selectedPhotoItem)` 僅在值改變時觸發。當首次讀取受阻後，若使用者再次開啟相簿並點選同一張照片，`selectedPhotoItem` 因指向同一項目而不改變，造成後續再次點擊相簿完全無效。

### 3. Session 重新觸發時誤呼叫 `invalidate()` 摧毀工作階段
- 舊有 `PhotoTranslationTaskModifier.updateConfig()` 在已存在 `Configuration` 時直接執行 `configuration?.invalidate()`，導致即使底層正在初始化 Session，也會被強行中斷並清除 Session，使後續翻譯任務永遠等不到可用 Session。

---

## 三、架構重構與關鍵修復實作

### 1. 7 階段嚴謹狀態機 (`PhotoTranslationState`)
在 [ScreenshotTranslationView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/ScreenshotTranslationView.swift#L24-L52) 建立清晰的狀態機，杜絕無限 Loading 與未捕獲錯誤：
```swift
public enum PhotoTranslationState: Equatable, CustomStringConvertible {
    case idle                         // 初始閒置狀態，顯示選圖引導
    case loadingPhoto                 // 正在解碼並載入選取之圖片資料
    case recognizingText              // 正在執行 Apple Vision 多語言離線 OCR
    case waitingForTranslationSession // OCR 完成，離線神經網路模型準備中
    case translating                  // 雙向翻譯執行中 (Apple Translation)
    case completed                    // 原文、譯文、英文朗讀與對照就緒
    case failed(String)               // 明確錯誤狀態，提供重試按鈕
}
```

每個狀態皆在 UI 上提供對應卡片提示：
- `loadingPhoto`: 「正在讀取選取之圖片...」
- `recognizingText`: 「正在辨識圖片文字 (Apple Vision OCR)...」
- `waitingForTranslationSession`: 「正在準備 Apple 翻譯服務 (繁體中文 → 英文)... 離線神經網路模型初始化中，請稍候...」
- `translating`: 「正在進行雙語翻譯 (Apple Translation)...」
- `failed`: 呈現錯誤原因，並顯示「重試處理」按鈕。

### 2. 正確的首次啟動管線流程 (Pipeline)
1. **立即保存 `pendingPhoto`**：使用者選圖後立即保留圖片物件，不因任何前置條件延誤。
2. **優先本機離線 OCR**：圖片載入完成後直接啟動 Apple Vision OCR 辨識，不依賴 TranslationSession 是否就緒。
3. **Session 異步解耦**：OCR 完成後保存辨識文字與語言判斷。若此時 Session 尚未就緒，狀態轉為 `waitingForTranslationSession`。
4. **自動接續翻譯**：當 SwiftUI `.translationTask` 完成 Session 建立時，自動回調 `handleSessionReady()`，系統自動恢復排隊中的翻譯任務，**使用者完全不必重新選圖**。
5. **重選時取消舊任務**：每個任務均配置專屬 `jobId: UUID`，重新選圖或更換照片時自動取消舊任務，舊照片結果絕不覆蓋新照片。
6. **重置 `selectedPhotoItem`**：載入圖片後在 MainActor 上重置 `selectedPhotoItem = nil`，確保使用者即使立刻再次選取同一張照片，依然能正常觸發。

### 3. Session 保持常態活躍與防誤釋放
在 `PhotoTranslationTaskModifier` 中，若已存在可用 Session，維持目前 Configuration 不予中斷：
```swift
if AppleTranslationService.shared.hasSession(from: source, to: target) {
    print("[DEBUG Translation] Session 已存在，保持目前 Configuration: source = \(srcStr), target = \(tgtStr)")
    return
}
```

### 4. 結構化除錯日誌 (嚴格隱私保護)
在所有關鍵節點輸出 `[PhotoTranslation]` 標準日誌，**絕不印出任何使用者照片之原文或譯文**：
- `[PhotoTranslation] View appeared`
- `[PhotoTranslation] Photo picker selection changed`
- `[PhotoTranslation] Photo loading started / completed / failed`
- `[PhotoTranslation] OCR started / completed / failed`
- `[PhotoTranslation] Translation session waiting / ready`
- `[PhotoTranslation] Pending translation resumed`
- `[PhotoTranslation] Translation completed / failed`
- `[PhotoTranslation] Task cancelled`

---

## 四、測試驗證數據與情境對應 (Cases A ~ I)

在 [PhotoTranslationOCRAccuracyTests.swift](file:///Users/andy/EnglishCoach/EnglishCoachTests/PhotoTranslationOCRAccuracyTests.swift#L725-L950) 新增 9 項針對性非同步時序與生命週期測試，全部通過：

| 測試編號 | 測試方法名 | 驗證場景與防禦重點 | 測試結果 |
| :--- | :--- | :--- | :--- |
| **Case A** | `testCaseA_freshInstall_selectPhotoImmediately_processesOCRAndTranslatesWithoutSilentDrop` | 全新安裝 (`isConsentGranted = false`)，首次進入立即選圖，驗證圖片能正常讀取、OCR 辨識與翻譯，零靜默中斷。 | **PASSED** (0.015s) |
| **Case B** | `testCaseB_sessionNotReadyWhenSelectingPhoto_entersWaitingState_resumesWhenReady` | 選圖時 Session 尚未就緒，驗證進入 `waitingForTranslationSession`，Session 延遲建立後自動接續完成。 | **PASSED** (0.101s) |
| **Case C** | `testCaseC_ocrCompletesBeforeSessionReady_automaticallyContinuesTranslationWhenSessionReady` | OCR 優先完成並保存原文，Session 較晚完成，觸發 `handleSessionReady` 自動接續翻譯。 | **PASSED** (0.005s) |
| **Case D** | `testCaseD_sessionReadyBeforeOCRCompletes_transitionsDirectlyToTranslatingAndCompleted` | Session 預先就緒，OCR 完成後直接切換為 `translating`，不卡在等待狀態。 | **PASSED** (0.035s) |
| **Case E** | `testCaseE_rapidSelection_cancelsFirstTask_strictlyDisplaysSecondPhotoResult` | 快速連續選取兩張不同照片，第一張任務被安全取消，畫面保證只展示第二張照片之結果。 | **PASSED** (0.015s) |
| **Case F** | `testCaseF_dismissDuringProcessing_cleansUpAndCanReopenCleanly` | 處理期間關閉頁面，驗證背景任務與 Session 被正確清理，再次開啟運作正常無洩漏。 | **PASSED** (0.030s) |
| **Case G** | `testCaseG_photoLoadFailure_setsFailedStateWithActionableError` | 模擬圖片讀取損毀或異常，驗證進入 `failed` 狀態並提供可操作提示，絕無無限 loading。 | **PASSED** (0.003s) |
| **Case H** | `testCaseH_translationModelNotDownloaded_setsFailedStateAndNoFakeHistory` | 離線模型未下載或逾時，驗證顯示錯誤、提供「重試處理」按鈕，且 SQLite 不存入假歷史。 | **PASSED** (0.005s) |
| **Case I** | `testCaseI_retryReusesPendingPhotoWithoutRepicking` | 失敗後使用者點擊重試，系統自動複用已保存之 `pendingPhoto` 完成翻譯，不要求重新選圖。 | **PASSED** (0.008s) |

### 測試執行匯總
```bash
# 1. 照片翻譯準確度與生命週期專項測試 (37/37 PASS)
xcodebuild test -project EnglishCoach.xcodeproj -scheme EnglishCoach \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -only-testing:EnglishCoachTests/PhotoTranslationOCRAccuracyTests
** TEST SUCCEEDED ** [37 tests, 0 failures, 9.526s]

# 2. 全專案單元測試 (274/274 PASS)
xcodebuild test -project EnglishCoach.xcodeproj -scheme EnglishCoach \
  -destination 'platform=iOS Simulator,name=iPhone 17'
** TEST SUCCEEDED ** [274 tests, 0 failures, 26.962s]

# 3. iOS 官方 Release 編譯打包驗證
xcodebuild build -project EnglishCoach.xcodeproj -scheme EnglishCoach \
  -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO
** BUILD SUCCEEDED **
```

---

## 五、測試層級界定與 iPhone 實機驗收指引

> [!IMPORTANT]
> **嚴正聲明：模擬器測試不能等同於 iPhone 真實設備驗收。**  
> 模擬器環境無法載入真實的 Apple 神經引擎離線翻譯模型，其 Session 初始化與 XPC 行為多以模擬替身處理。真正的驗收必須於全新安裝的 iPhone 實機上進行。

### 測試層級差異對照表

| 項目 | Simulator 自動測試 | 首次啟動流程模擬測試 | 真正 iPhone 全新安裝實機測試 |
| :--- | :--- | :--- | :--- |
| **環境特性** | Xcode 模擬器進程 | Mock OCR / Mock Session 時序測試 | 實體 A 系列 / M 系列神經引擎 |
| **隱私狀態** | 記憶體預設值 | 重置 `TranslationPrivacyManager` | 真實 iOS 沙盒、TCC 權限與系統 UserDefaults |
| **PhotosPicker** | 模擬器預載圖庫 | 模擬二進位 Data 注入 | 系統 PhotoKit XPC 彈窗與授權流程 |
| **Translation 模型** | 模擬環境直接放行 | 模擬 12s 逾時、延遲或異常拋錯 | 需連接 Apple Translation Daemon 進行握手 |
| **本報告之角色** | 保證代碼語法與回歸無破壞 (274/274) | 保證狀態機與非同步競態邏輯 100% 正確 | **最終真實使用者體驗的唯一評判標準** |

### 真正 iPhone 實機驗收步驟 (全新安裝)

1. **環境清理**：
   - 在 iPhone 上長按刪除現有 `EnglishCoach` App。
   - （可選）至系統「設定 > 一般 > iPhone 儲存空間」確認無殘留快取。
2. **安裝 Release Build**：
   - 透過 Xcode 安裝最新編譯之 Release 版本至 iPhone 實機。
3. **初次開啟與立即選圖驗收**：
   - 開啟 App，首頁點擊「照片與截圖翻譯」。
   - **立即**點擊「相簿選取」，自相簿選擇一張英文或繁中截圖。
   - **預期現象**：
     - 相簿收起後，畫面立即出現圓形旋轉提示與進度文字：「正在讀取選取之圖片...」→「正在辨識圖片文字 (Apple Vision OCR)...」。
     - 圖片成功顯示於預覽區，原文完整出現在編輯區。
     - 若離線模型尚未初始化，顯示「正在準備 Apple 翻譯服務...」。
     - 模型就緒後，文字自動切換為譯文，段落對照區呈現原文與譯文，並具備 🔊 英文朗讀按鈕。
     - **絕不可再出現無任何反應或卡在空白畫面的狀況**。
4. **相簿重複選取同張照片**：
   - 點擊「更換照片」，再次點選剛剛的同一張照片。
   - **預期現象**：系統能再次觸發辨識並刷新，不被忽略。
5. **重試按鈕驗收**：
   - 關閉手機 Wi-Fi 與行動網路，若出現模型準備逾時提示，點擊「重試處理」，確認可直接自動重試，不需再次進入相簿點選照片。
