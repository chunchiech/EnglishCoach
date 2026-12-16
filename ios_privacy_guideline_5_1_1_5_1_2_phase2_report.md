# EnglishCoach iOS 第二階段隱私合規技術核實報告
## 深入查證 Speech、Translation、AdMob 資料流與 Apple Guideline 5.1.1(i) / 5.1.2(i) 審查問題

**專案名稱**：EnglishCoach iOS  
**審查爭議版本**：iOS 1.2.3 (Build 17)  
**核實基準代碼**：`EnglishCoach/` 原始專案（對照 `IOS/` 備份目錄）  
**核實日期**：2026 年 10 月 31 日  
**報告性質**：技術證據查核與代碼分析（依交付限制：未修改程式碼、未修改 Android、未提交 App Store）

---

## 核心核查結論摘要

| 查核維度 | 核心結論 | 法律與合規性質 | 程式碼證據等級 |
|:---|:---|:---|:---|
| **第三方 AI 服務（OpenAI, Gemini 等）** | **完全不存在**任何第三方 AI API、SDK 或雲端呼叫 | 審查員之**誤判（False Positive）**，因新翻譯功能而推測 | 100% 程式碼檢索證實（0 符合項） |
| **Apple Speech 語音辨識** | 存在條件式將語音 PCM 封包傳送至 **Apple 伺服器**之程式路徑 | **Apple 第一方系統服務**（非第三方 AI），但音訊確實可能離機 | 程式碼行數與邏輯分支完全證實 |
| **Apple Translation 翻譯** | 模型安裝時離線，未安裝時由 **Apple 伺服器**處理或下載套件 | **Apple 第一方系統服務**（非第三方 AI），依模型狀態決定 | 程式碼逾時備忘與官方 API 證實 |
| **Google AdMob 廣告 SDK** | 存在將設備識別碼、IP、診斷數據傳送至 **Google 伺服器** | **第三方服務資料傳輸**，但未啟用 ATT 跨 App 追蹤 | `Package.resolved` 與代碼證實 |
| **現行隱私政策與問卷** | 聲明「無廣告、無外部傳輸」，與現有功能**嚴重脫節** | 違反 App Store 隱私揭露真實性規範 | `docs/privacy-policy.html` 文本證實 |

---

## 一、Speech Framework 深度核查

核查目標檔案：[`EnglishCoach/Utils/SpeechRecognizerManager.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/SpeechRecognizerManager.swift)

### 1. `SFSpeechRecognizer` 的初始化方式
- **程式碼位置**：[`SpeechRecognizerManager.swift` 第 189～196 行](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/SpeechRecognizerManager.swift#L189-L196)
```swift
// 3. Initialize Speech Recognizer with specified Locale
let recognizer = SFSpeechRecognizer(locale: locale)
guard let recognizer = recognizer, recognizer.isAvailable else {
    let error = SpeechRecognitionError.recognizerUnavailable(locale: locale.identifier)
    self.errorMessage = error.localizedDescription
    throw error
}
self.speechRecognizer = recognizer
```
- **分析**：
  - 根據翻譯方向傳入 `Locale(identifier: "en-US")` 或 `Locale(identifier: "zh-TW")` 實體化。
  - `recognizer.isAvailable` 僅檢查當前語系之辨識服務是否可用（包括連線至 Apple 伺服器或本機模型可用），並不保證離線執行。

### 2. `supportsOnDeviceRecognition` 與 `requiresOnDeviceRecognition` 的實際設定
- **程式碼位置**：[`SpeechRecognizerManager.swift` 第 210～216 行](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/SpeechRecognizerManager.swift#L210-L216)
```swift
// 5. Build recognition request & audio engine
let request = SFSpeechAudioBufferRecognitionRequest()
request.shouldReportPartialResults = true
// Prefer on-device recognition if available
if recognizer.supportsOnDeviceRecognition {
    request.requiresOnDeviceRecognition = true
}
self.recognitionRequest = request
```
- **關鍵分支分析**：
  - **分支 A（裝置支援本機辨識）**：
    - 條件：`recognizer.supportsOnDeviceRecognition == true`。
    - 結果：顯式設定 `request.requiresOnDeviceRecognition = true`。
    - 行為：強制要求在裝置端 A 系列晶片的神經網路引擎中離線辨識，音訊封包**不離開裝置**。
  - **分支 B（裝置不支援本機辨識，關鍵風險點）**：
    - 條件：`recognizer.supportsOnDeviceRecognition == false`（如舊款 iPhone、特定系統版本，或使用者尚未在 iOS 系統「設定 > 一般 > 鍵盤 > 聽寫」中下載離線語言模型）。
    - 結果：**`request.requiresOnDeviceRecognition` 保持預設值 `false`**。
    - 行為：`SFSpeechRecognizer` 會自動切換至伺服器模式，將音訊即時串流傳送至 **Apple 語音伺服器**。

### 3. `SFSpeechAudioBufferRecognitionRequest` 的音訊輸入與傳輸路徑
- **程式碼位置**：[`SpeechRecognizerManager.swift` 第 221～235 行](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/SpeechRecognizerManager.swift#L221-L235)
```swift
let inputNode = engine.inputNode
let recordingFormat = inputNode.outputFormat(forBus: 0)
...
inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] (buffer: AVAudioPCMBuffer, _: AVAudioTime) in
    request.append(buffer)
    self?.calculateAudioLevel(from: buffer)
}
```
- **分析**：
  - 麥克風擷取之 PCM 原始音訊（1024 buffer size）不斷透過 `request.append(buffer)` 注入辨識請求。
  - 若處於前述「分支 B」，此音訊資料流將直接透過 iOS 系統網路通道上傳至 Apple。

### 4. 錄音音訊是否可能離開裝置？
- **核查結論：是，在特定條件下確實會離開裝置。**
- **傳送對象**：**Apple Inc.（Apple 官方語音辨識伺服器）**。
- **是否傳至第三方 AI（如 OpenAI/Gemini）**：**否，絕無第三方傳輸**。

### 5. 是否有使用者事前告知？
- **程式碼位置**：[`SpeechRecognizerManager.swift` 第 105～144 行](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/SpeechRecognizerManager.swift#L105-L144)
- **分析**：
  - 目前僅依賴 iOS 系統標準彈窗：
    - `AVAudioSession.sharedInstance().requestRecordPermission`（麥克風授權）
    - `SFSpeechRecognizer.requestAuthorization`（語音辨識授權）
  - Apple 系統語音彈窗會載明「語音資料將傳送至 Apple 進行處理」。
  - **App 內部自身無任何事前告知畫面**：使用者在點擊錄音前，未看見任何 EnglishCoach 提供之隱私說明，亦不知道語音如何處理與轉譯。

---

## 二、Translation Framework 深度核查

核查目標檔案：
- [`EnglishCoach/Services/TranslationService.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/Services/TranslationService.swift)
- [`EnglishCoach/Views/VoiceTranslationView.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/Views/VoiceTranslationView.swift)

### 1. 使用的 API 與框架層級
- **引入框架**：`#if canImport(Translation) import Translation #endif`（iOS 18.0+ 原生框架）。
- **主要呼叫 API**：
  1. `LanguageAvailability().status(from: source, to: target)`：檢查語言配對狀態。
  2. `.translationTask(translationConfig) { session in ... }`：SwiftUI 視圖修飾符。
  3. `session.translate(trimmed)`：執行翻譯轉換。

### 2. 語言模型下載與可用性處理
- **程式碼位置**：[`TranslationService.swift` 第 112～136 行](file:///Users/andy/EnglishCoach/EnglishCoach/Services/TranslationService.swift#L112-L136)
```swift
let availability = LanguageAvailability()
let status = await availability.status(from: source, to: target)
switch status {
case .installed:
    return .installed
case .supported:
    return .supported
case .unsupported:
    return .unsupported
}
```
- **官方狀態定義（依據 Apple Developer Documentation）**：
  - `.installed`：離線神經網路模型已完整下載至裝置端沙盒，翻譯在裝置端執行，**無任何網路傳輸**。
  - `.supported`：此語言配對受系統支援，但離線模型**尚未下載**。
  - `.unsupported`：系統不支援此語言配對。

### 3. 模型尚未下載時的處理與網路行為
- **程式碼位置**：[`TranslationService.swift` 第 164～167 行](file:///Users/andy/EnglishCoach/EnglishCoach/Services/TranslationService.swift#L164-L167)
```swift
group.addTask {
    try await Task.sleep(nanoseconds: 12_000_000_000)
    throw TranslationError.translationFailed("翻譯請求逾時（12 秒），離線模型尚未就緒或網路連線不穩。")
}
```
- **技術真相**：
  - 程式碼明確寫入備忘註解：「離線模型尚未就緒或網路連線不穩」。
  - 當狀態為 `.supported`（離線套件未安裝）且使用者觸發翻譯時，iOS 系統守護進程（`translationd`）會透過系統網路向 **Apple 翻譯伺服器** 請求線上翻譯或觸發後台模型套件下載。
  - **不得宣稱「所有情況都是 100% 離線處理」**：在全新設備、首次切換新語言、或使用者未曾手動下載離線模型前，翻譯請求會經由系統網路送往 Apple 伺服器。

### 4. 使用者輸入文字是否會離開裝置？
- **核查結論**：
  - 若已安裝離線模型（`.installed`）：文字留在本機，不離開裝置。
  - 若尚未安裝離線模型（`.supported`）：文字由 iOS 系統傳輸至 **Apple 官方翻譯伺服器**。
  - **絕無傳送給 OpenAI、Google Gemini、DeepL 或任何第三方 AI 公司。**

### 5. 是否存在其他翻譯 API？
- **核查結果**：完全不存在。專案中僅有 `MockTranslationService`，其邏輯為在本地字串前加上 `"[模擬翻譯] 繁體中文："`，純為單元測試與模擬器設計，無網路行為。

---

## 三、AdMob 第三方資料核查

核查目標檔案：
- [`EnglishCoach.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved`](file:///Users/andy/EnglishCoach/EnglishCoach.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved)
- [`EnglishCoach/Services/AdManager.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/Services/AdManager.swift)
- [`EnglishCoach/App.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/App.swift)

### 1. SDK 版本確認
依據 `Package.resolved` 記錄：
- **Google Mobile Ads SDK**：`11.13.0`（Git revision: `7778cc1ab037c10dbbe026959e51e616bd961be9`）
- **Google User Messaging Platform (UMP) SDK**：`2.7.0`（Git revision: `708a282840c2171ee63bd93b87afa49fe507d70e`）

### 2. 初始化與啟動方式
- **程式碼位置**：[`EnglishCoach/App.swift` 第 6 行](file:///Users/andy/EnglishCoach/EnglishCoach/App.swift#L6) 與 [`AdManager.swift` 第 148～189 行](file:///Users/andy/EnglishCoach/EnglishCoach/Services/AdManager.swift#L148-L189)
```swift
// In App.swift
init() {
    AdManager.shared.initialize()
}

// In AdManager.swift
public func initialize() {
    guard !isInitialized else { return }
    isInitialized = true
    
    let parameters = UMPRequestParameters()
    parameters.tagForUnderAgeOfConsent = false
    
    UMPConsentInformation.sharedInstance.requestConsentInfoUpdate(with: parameters) { ...
        UMPConsentForm.loadAndPresentIfRequired(from: topVC) { ...
            self?.startGoogleMobileAdsSDK()
        }
    }
}
```
- **分析**：
  - App 啟動時立刻執行 UMP 同意資訊更新檢查。
  - 在歐盟/歐洲經濟區（EEA）或要求 GDPR 同意的地區，UMP 會自動彈出 Google 官方同意表單。
  - 表單處理完成後，呼叫 `GADMobileAds.sharedInstance().start` 啟動廣告 SDK。

### 3. 廣告請求與 IDFA / ATT 追蹤核查
- **廣告請求**：[`AdManager.swift` 第 203～205 行](file:///Users/andy/EnglishCoach/EnglishCoach/Services/AdManager.swift#L203-L205)
```swift
let request = GADRequest()
GADRewardedAd.load(withAdUnitID: rewardedAdUnitID, request: request)
```
- **IDFA 與 ATT 授權流程核查**：
  - 專案程式碼中 **0** 處引用 `AppTrackingTransparency` 或 `ATTrackingManager`。
  - `Info.plist` 與 `project.pbxproj` 中 **0** 處設定 `NSUserTrackingUsageDescription`。
  - **技術結果**：在 iOS 14.5+ 環境下，由於未請求 ATT，Google Mobile Ads SDK 無法取得 IDFA（讀取結果為全零字串 `00000000-0000-0000-0000-000000000000`）。
  - **結論**：App 運作於**非個人化追蹤模式**（Non-Tracking Mode）。

### 4. Google Mobile Ads SDK 實際收集與傳輸資料
根據 Google 官方開發者指南（*Google Mobile Ads SDK Apple App Privacy Details*），即使未請求 ATT，SDK 在發送廣告請求時仍會收集並向 Google 伺服器傳輸下列資料：
1. **識別碼（Identifiers）**：裝置專屬識別碼（如 IDFV）、廣告請求工作階段識別碼。
2. **位置資訊（Location）**：由連線 IP 位址推斷之粗略地理位置（Coarse Location，國家/城市層級，非精準 GPS）。
3. **使用情況資料（Usage Data）**：廣告曝光、點擊、激勵影片播放完成事件與互動資料。
4. **診斷數據（Diagnostics）**：廣告載入延遲、網路錯誤日誌、SDK 效能監控數據。

### 5. App Privacy 問卷應揭露內容
依據 Apple 與 Google 規範，只要引入 Google Mobile Ads SDK，App Store Connect 的 App Privacy 問卷必須申報：
- **收集項目**：粗略位置（Coarse Location）、裝置識別碼（Device ID）、使用情況資料（Product Interaction / Advertising Data）、診斷資料（Diagnostics）。
- **用途標記**：第三方廣告（Third-Party Advertising）、分析（Analytics）。
- **關聯性**：**未與使用者身分建立關聯**（Not linked to user identity）。
- **追蹤目的**：**未用於跨 App 追蹤**（Not used for tracking）。

---

## 四、全專案網路傳輸清查

為徹底確認是否有任何遺漏的網路呼叫或未知的 SDK，清查結果如下：

### 1. 外部套件與依賴清單
- **CocoaPods (`Podfile`)**：不存在。
- **Carthage**：不存在。
- **Swift Package Manager (`Package.resolved`)**：
  1. `swift-package-manager-google-mobile-ads`（11.13.0）
  2. `swift-package-manager-google-user-messaging-platform`（2.7.0）
  - **除 Google Mobile Ads 外，無任何其他第三方套件。**

### 2. 網路 API 與通訊類別清查
- **`URLSession`**：全專案 **0** 處呼叫。
- **`URLRequest`**：全專案 **0** 處呼叫。
- **`NSURLConnection` / `CFNetwork` / `BSD Sockets`**：全專案 **0** 處呼叫。
- **第三方網路庫（Alamofire / Moya）**：**未安裝**。

### 3. 分析與監測服務清查
- **Firebase Analytics / Crashlytics**：**未安裝**。
- **Adjust / AppsFlyer / Branch**：**未安裝**。
- **Facebook SDK / Mixpanel**：**未安裝**。

### 4. 服務歸類彙整表

| 服務類別 | 實體服務商 | 專案內使用之元件 | 網路傳輸目的 | 傳輸之資料內容 |
|:---|:---|:---|:---|:---|
| **Apple 官方系統服務** | Apple Inc. | `Speech.framework` | 語音轉文字辨識（當本機模型不可用時） | 使用者語音音訊 PCM 串流 |
| **Apple 官方系統服務** | Apple Inc. | `Translation.framework` | 語言模型下載與線上翻譯（當本機模型未安裝時） | 待翻譯句子文字 |
| **Apple 官方系統服務** | Apple Inc. | `StoreKit 2` | 內購商品查詢、購買與訂閱驗證 | 產品 ID、加密交易收據 |
| **其他第三方服務** | Google LLC | `GoogleMobileAds.framework` | 激勵型廣告請求、展示與獎勵驗證 | 裝置 IDFV、IP 粗略位置、廣告互動、診斷日誌 |
| **第三方 AI 服務** | **無** | **無** | **無任何傳輸** | **無任何資料傳送** |
| **自家後端伺服器** | **無** | **無** | **無自建後端** | **無自建資料傳送** |

---

## 五、Apple 審查問題明確回答

### A. 是否存在傳送使用者資料至第三方 AI 服務的程式碼？
**【明確回答：否】**
- **代碼證據**：全專案無任何第三方 AI SDK（OpenAI, Gemini, Anthropic, DeepL 等），無任何網路請求連往任何 AI 伺服器。
- **結論**：Apple 審查指出「可能將使用者個資分享給第三方 AI 服務」在技術代碼層面上是**不存在的**。

### B. 是否存在將使用者語音或文字交由 Apple 系統服務處理的情況？
**【明確回答：是】**
- **代碼證據**：
  1. `SpeechRecognizerManager.swift` 第 213 行：當 `supportsOnDeviceRecognition` 為 false 時，未強制本機辨識，音訊 PCM 封包將送往 Apple 語音辨識伺服器。
  2. `TranslationService.swift` 第 112 行：當離線語言套件狀態為 `.supported`（未下載）時，翻譯依賴 iOS 系統網路通道送往 Apple 翻譯伺服器。
- **結論**：兩者皆為 **Apple 第一方原生服務**（First-Party Apple Services），受 Apple 官方隱私政策保護，但使用者資料在特定情況下確實會離開裝置傳送至 Apple。

### C. 是否存在 Google AdMob 第三方資料傳輸？
**【明確回答：是】**
- **代碼證據**：`EnglishCoach/App.swift` 與 `EnglishCoach/Services/AdManager.swift` 呼叫 Google Mobile Ads SDK，請求激勵廣告並傳送裝置識別碼與診斷數據至 Google 伺服器。
- **結論**：確實存在第三方資料傳輸，且目前隱私政策未如實揭露。

### D. Apple 為何可能判定涉及第三方 AI？哪些是程式碼證據，哪些只是推測？
- **審查員的「推測」成分（Inference）**：
  1. 審查員看見 1.2.3 新增了「即時語音雙向翻譯」與「截圖翻譯」功能。
  2. 業界絕大多數口語對話與翻譯 App 均使用 OpenAI API 或 Google 翻譯 API。審查員主觀推論此功能背後運作了第三方 AI 服務。
- **程式碼的「客觀缺失證據」成分（Fact & Evidence）**：
  1. **無事前告知**：首次使用翻譯時，直接請求麥克風，沒有任何 App 自製彈窗說明處理技術與資料邊界。
  2. **隱私政策嚴重矛盾**：審查員點開 `privacy-policy.html`，政策聲明為「無網路、無廣告、離線 App」，政策中**隻字未提即時翻譯與語音處理**，甚至白紙黑字寫著「本 App 不包含廣告 SDK」，但審查員在 App 內卻能觸發 Google AdMob 廣告！
  3. **審查員邏輯**：隱私政策與實際功能出現重大矛盾，加上翻譯功能缺乏傳輸對象揭露，審查員自然判定 App 未揭露資料接收對象（Guideline 5.1.1(i)）且未誠實說明資料用途（Guideline 5.1.2(i)）。

### E. 目前隱私權政策與 App Privacy 問卷有哪些不一致？

| 項目 | 現行隱私權政策 (`privacy-policy.html`) | 實際專案程式碼狀態 | App Store Connect / PrivacyInfo 應申報內容 |
|:---|:---|:---|:---|
| **第三方廣告** | 聲稱「無廣告服務，不使用廣告 SDK」 | 實際使用 Google Mobile Ads SDK 11.13.0 | 必須申報廣告資料、裝置識別碼、粗略位置 |
| **語音資料** | 僅提及「AVSpeechSynthesizer 發音」 | 使用 `Speech` 框架錄音，可能連線 Apple 伺服器 | 應標明音訊資料用於「App 功能」，且不與身分關聯 |
| **翻譯文字** | 完全未提及翻譯功能 | 使用 Apple `Translation` 框架處理文字 | 應標明文字內容用於「App 功能」，且不與身分關聯 |
| **第三方 AI** | 完全未提及 | 完全未使用任何第三方 AI | 應明確公告「本 App 絕無使用第三方 AI 服務」 |
| **資料清除** | 僅提及解除安裝刪除本機 SQLite | 語音音訊於辨識結束後立即於記憶體丟棄 | 應補充語音暫存丟棄機制與隱私保護政策 |

---

## 六、下一步因應策略（待確認後執行）

本核實報告證實：**問題核心在於「隱私政策嚴重落後導致審查誤解」，而非「真有第三方 AI 違規傳輸」。**

建議之解決步驟：
1. **隱私政策修訂**：全面重寫 `docs/privacy-policy.html`，重點澄清：
   - 明確聲明：**本 App 絕無串接 OpenAI、Gemini 或任何第三方 AI**。
   - 如實揭露：翻譯使用 Apple 官方原生框架，廣告使用 Google AdMob 獎勵廣告。
2. **翻譯前隱私透明告知（事前同意）**：在 `VoiceTranslationView.swift` 實作首次使用之資訊揭露彈窗，賦予使用者同意或拒絕之權利。
3. **App Privacy 營養標籤校正**：在 App Store Connect 正確勾選 Google AdMob 與 Apple 系統功能所需之非關聯資料。
4. **App Review 申訴備忘信**：向 Apple Review 團隊提交詳細技術架構澄清信（說明採用 Apple Translation/Speech 框架，絕無第三方 AI）。
