# EnglishCoach iOS — 照片翻譯段落對照雙語朗讀語言修復與驗收報告

**日期**: 2026-11-26  
**目標系統**: iOS 17.0+ (SwiftUI, AVFoundation AVSpeechSynthesizer)  
**測試環境**: iPhone 17 模擬器 (iOS 27.2 SDK) & iOS Generic Release Device  
**測試結果**: **282 / 282 單元測試 PASS (0 Failures), Release Build 成功**  

---

## 一、問題背景與修復目標

### 1. 原先缺陷分析
1. **朗讀按鈕語言硬編碼**: 在段落對照與全文對照中，原先的朗讀邏輯直接固定呼叫 `soundPlayer.speak(text, language: "en-US")`。當翻譯方向為「英文 → 繁體中文」時，繁體中文譯文被錯誤強制使用美式英語語音引擎朗讀，導致發音異常或雜音。
2. **段落原文缺乏獨立朗讀按鈕**: 原先段落卡片上方之原文區域未提供朗讀按鈕，僅譯文提供朗讀按鈕，無法滿足中英文雙向聽力對照需求。
3. **全文對照原文無朗讀**: 全文對照視圖僅有譯文提供朗讀按鈕，原文卡片缺乏播放按鈕。
4. **語言切換時語音殘留**: 使用者點擊對調語言方向按鈕時，既有語音播放未立即中斷，可能造成語音發音與新方向不一致。

### 2. 修復規格與要求
* **繁體中文 → 英文 (`zh-Hant → en-US`)**:
  * 上方原文：繁體中文，使用 `zh-TW` 語音朗讀。
  * 下方譯文：英文，使用 `en-US` 語音朗讀。
* **英文 → 繁體中文 (`en-US → zh-Hant`)**:
  * 上方原文：英文，使用 `en-US` 語音朗讀。
  * 下方譯文：繁體中文，使用 `zh-TW` 語音朗讀。
* **獨立按鈕**: 每個段落與全文卡片的原文與譯文各自擁有獨立朗讀按鈕。
* **架構一致性**: 使用既有 `SoundPlayer.swift` (`AVSpeechSynthesizer`)，不重複建立第二套 TTS，防止快速連續點擊造成的音訊佇列重疊。
* **可測試性**: 在 `SoundPlayer` 提供 `@Published public private(set) var currentlyPlayingLanguage: String?`，使單元測試能直接驗證朗讀參數，而非僅檢查 UI 元件。

---

## 二、核心修改內容與架構

### 1. `EnglishCoach/Services/ScreenshotOCRService.swift`
在 `AppLanguage` 列舉加入 `speechLanguageCode` 屬性，統一整個 App 的朗讀語言代碼映射：
```swift
public var speechLanguageCode: String {
    switch self {
    case .traditionalChinese: return "zh-TW"
    case .simplifiedChinese: return "zh-CN"
    case .english: return "en-US"
    case .japanese: return "ja-JP"
    case .korean: return "ko-KR"
    case .mixed, .undetermined: return "en-US"
    }
}
```

### 2. `EnglishCoach/Utils/SoundPlayer.swift`
1. **加入可測試屬性**:
   ```swift
   @Published public private(set) var currentlyPlayingLanguage: String? = nil
   ```
2. **語音解析與狀態管理**:
   - 在 `executeSpeak` 中精確設定 `self.currentlyPlayingLanguage = language`。
   - `resolveVoice(for:)` 針對 `zh-TW` / `zh-Hant` 解析出台灣繁體中文語音（優先順序：`zh-TW` → `zh-HK` → `zh-CN`）；針對 `en-US` 解析出美式英語語音。
   - 在 `stopSpeaking`、`handleSpeechFinished`、`handleSpeechCancelled` 中徹底重設 `currentlyPlayingLanguage = nil` 與 `currentlyPlayingText = nil`。
   - 快速切換時停止前一個播放並指派全新 `UUID` Playback ID，保證 AudioQueue 絕不重疊。

### 3. `EnglishCoach/Views/ScreenshotTranslationView.swift`
1. **ViewModel 支援**:
   ```swift
   public var sourceSpeechLanguageCode: String { selectedSourceLanguage.speechLanguageCode }
   public var targetSpeechLanguageCode: String { selectedTargetLanguage.speechLanguageCode }
   ```
2. **對調語言立即停止既有播放**:
   在 `swapLanguagesAndRetranslate()` 內優先呼叫 `SoundPlayer.shared.stopSpeaking(reason: "Language swapped")`。
3. **段落對照視圖 (`pairedParagraphsView`)**:
   - 段落原文 Header: 加入 `speechButton(text: item.original, languageCode: viewModel.sourceSpeechLanguageCode, label: "朗讀原文")`
   - 段落譯文 Header: 加入 `speechButton(text: item.translation, languageCode: viewModel.targetSpeechLanguageCode, label: "朗讀譯文")`
4. **全文對照視圖 (`fullTextCardsView`)**:
   - 原文卡片 Header: 加入 `speechButton(text: viewModel.originalText, languageCode: viewModel.sourceSpeechLanguageCode, label: "朗讀原文")`
   - 譯文卡片 Header: 加入 `speechButton(text: viewModel.translatedText, languageCode: viewModel.targetSpeechLanguageCode, label: "朗讀譯文")`
5. **通用的朗讀按鈕元件**:
   ```swift
   private func toggleSpeech(for text: String, languageCode: String) {
       let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
       guard !trimmed.isEmpty else { return }
       
       if isSpeaking(text: trimmed) {
           soundPlayer.stopSpeaking(reason: "User tapped to stop speech")
       } else {
           soundPlayer.stopSpeaking(reason: "Stop previous speech before starting new speech")
           soundPlayer.speak(trimmed, language: languageCode)
       }
   }
   ```

---

## 三、語言代碼與語音對照矩陣

| 翻譯方向 | 上方區塊 (原文) | 原文朗讀語言 | 原文發音語系 | 下方區塊 (譯文) | 譯文朗讀語言 | 譯文發音語系 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **繁體中文 → 英文** | 🇹🇼 繁體中文 | `zh-TW` | 台灣繁體中文 (zh-TW) | 🇺🇸 英文 | `en-US` | 美式英語 (en-US) |
| **英文 → 繁體中文** | 🇺🇸 英文 | `en-US` | 美式英語 (en-US) | 🇹🇼 繁體中文 | `zh-TW` | 台灣繁體中文 (zh-TW) |

---

## 四、自動化單元測試驗收結果

在 `EnglishCoachTests/PhotoTranslationOCRAccuracyTests.swift` 實作 Case A 至 Case H 共 8 組完整測試案例：

| 測試案例 | 驗證項目 | 預期結果 | 實際測試輸出 | 結果 |
| :--- | :--- | :--- | :--- | :---: |
| **Case A** | 繁中 → 英文雙語代碼與播放 | 原文 `zh-TW`、譯文 `en-US` | `currentlyPlayingLanguage` 精確匹配 | **PASS** |
| **Case B** | 英文 → 繁中雙語代碼與播放 | 原文 `en-US`、譯文 `zh-TW` | `currentlyPlayingLanguage` 精確匹配 | **PASS** |
| **Case C** | 段落對照 (`pairedParagraphs`) 各段朗讀 | 原文與譯文段落獨立播放 | 代碼與文字一致，播放流暢 | **PASS** |
| **Case D** | 全文對照 (`fullTextCards`) 卡片朗讀 | 原文卡片與譯文卡片獨立播放 | 代碼與文字一致，無相互干擾 | **PASS** |
| **Case E** | 對調方向 (`swapLanguages`) | 即時中斷當前語音，語言代碼反轉 | `isSpeaking == false`, 代碼即時更新 | **PASS** |
| **Case F** | 快速切換朗讀按鈕 | 立即停止前一語音，防止聲音重疊 | AudioQueue 乾淨覆蓋，無重疊 | **PASS** |
| **Case G** | 點擊停止朗讀按鈕 | 狀態徹底重設 | `currentlyPlayingLanguage == nil` | **PASS** |
| **Case H** | 語音解析正確性 (`resolveVoice`) | `zh-TW` 映射中文語系，`en-US` 映射英語 | AVSpeechSynthesisVoice 正確匹配 | **PASS** |

### 全套測試執行總結
```text
Test Suite 'EnglishCoachTests.xctest' passed at 2026-11-26 07:26:13.623.
	 Executed 282 tests, with 0 failures (0 unexpected) in 30.479 (30.617) seconds
** TEST SUCCEEDED **
```

---

## 五、Release Build 編譯驗收

* **指令**: `xcodebuild build -project EnglishCoach.xcodeproj -scheme EnglishCoach -configuration Release -destination generic/platform=iOS CODE_SIGNING_ALLOWED=NO`
* **編譯結果**: `** BUILD SUCCEEDED **`
* **確認事項**:
  - 無任何 Linker 符號遺失錯誤。
  - 無任何 Swift Concurrency 資料競爭警告。
  - 無任何未宣告的 API 呼叫。

---

## 六、iPhone 實機驗收操作手冊

1. **進入「照片與截圖翻譯」功能**:
   - 點擊底部「截圖翻譯」分頁。
2. **情境一：繁體中文照片（如 Threads 貼文）**:
   - 點擊「相簿選取」選擇繁體中文圖片。
   - 畫面自動辨識為「🇹🇼 繁體中文 → 🇺🇸 英文」。
   - **測試段落原文**: 點擊段落 1 原文右上角「朗讀原文」，iPhone 發出清晰標準台灣繁體中文發音。
   - **測試段落譯文**: 點擊段落 1 譯文右上角「朗讀譯文」，iPhone 發出自然標準美式英語發音。
   - **切換至全文對照**: 切換上方分段器為「全文」，分別點擊原文與譯文卡片上的朗讀按鈕，確認中文原文讀中文、英文譯文讀英文。
3. **情境二：英文照片或手動對調方向**:
   - 點擊語言列「🇹🇼 繁體中文 ⇄ 🇺🇸 英文」切換方向為「🇺🇸 英文 → 🇹🇼 繁體中文」。
   - 確認切換瞬間任何正在播放的語音立即靜音。
   - 點擊上方原文朗讀按鈕：此時朗讀英文。
   - 點擊下方譯文朗讀按鈕：此時朗讀繁體中文。
4. **情境三：防重疊與停止**:
   - 點擊朗讀後快速點擊另一個朗讀按鈕，確認前一個語音立刻中斷，不會有兩個聲音同時發出。
   - 點擊正在播放按鈕顯示的「停止」，確認立即停止朗讀。
