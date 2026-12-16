# EnglishCoach iOS 第三階段隱私合規實作與交付報告
**針對 Apple App Review Guideline 5.1.1(i) 與 Guideline 5.1.2(i) 審查遭拒之全面技術整改**

---

## 報告概要

- **執行日期**：2026 年 11 月 1 日
- **適用版本**：iOS 1.2.3 (Build 17)
- **執行狀態**：技術實作完成、自動化測試 100% 通過（207 項測試全數 Passed）
- **核准依據**：
  - `ios_privacy_guideline_5_1_1_5_1_2_audit_report.md`（第一階段清查報告）
  - `ios_privacy_guideline_5_1_1_5_1_2_phase2_report.md`（第二階段技術核實報告）
- **整改重點**：
  1. 徹底消除 Apple 審查人員對「未經授權分享個資給第三方 AI（如 OpenAI / ChatGPT / Gemini）」的誤解。
  2. 建立完整的事前自訂隱私告知機制（Pre-Disclosure Sheet），於語音錄音與即時翻譯前明確揭露資料流向。
  3. 保留「本機辨識優先 + Apple 官方伺服器備援」，嚴格把關未授權時絕不啟動錄音與傳輸任務。
  4. 整合 Google Mobile Ads SDK 11.13.0 與 Google UMP SDK 2.7.0，落實 `canRequestAds` 廣告請求守門機制與隱私選項管理表單（`presentPrivacyOptionsForm`）。
  5. 於「設定」頁面提供完整的隱私狀態查看、資料說明檢閱、授權即時撤回與廣告偏好管理。
  6. 同步更新公開隱私權政策（`docs/privacy-policy.html` 及 `docs/privacy.html`），確保公開條款、App 實際行為與 App Store Connect 問卷三者 100% 一致。

---

## 一、問題根源與整改對策矩陣

| 審查項目 | Apple 拒絕原因 | 實際程式碼根因 | 第三階段修正對策 |
| :--- | :--- | :--- | :--- |
| **Guideline 5.1.1(i)**<br>Data Collection | 審查員認為 App 可能將使用者個人資料分享給第三方 AI 服務，且未在傳送前取得明確同意。 | 1. 宣傳與介面使用「AI 語音翻譯」字眼，讓審查員誤以為串接 OpenAI / Gemini 等第三方 AI。<br>2. 第一次點擊麥克風時僅彈出 iOS 系統麥克風/語音辨識權限，缺乏 App 自訂的資料流向事前揭露（Pre-Disclosure）。 | 1. 新增 `TranslationPrivacyConsentSheet`，在任何錄音前以原生視窗明確揭露：本功能僅使用 Apple 官方原生框架，絕無傳輸給第三方 AI 服務。<br>2. 實作 `TranslationPrivacyManager`，嚴格阻絕未同意時的錄音與傳輸。 |
| **Guideline 5.1.2(i)**<br>Data Use | 未充分揭露資料內容、接收對象與用途，公開隱私權政策與實際行為不符。 | 1. 舊版隱私權政策（2025/11）宣稱「本應用程式不包含任何第三方廣告」，但專案已整合 Google AdMob 11.13.0。<br>2. 舊政策未充分說明 `Speech.framework`、`Translation.framework` 及 Google UMP 的資料邊界。 | 1. 全面重寫公開隱私權政策，誠實揭露 SQLite、Speech、Translation、Vision、AdMob、UMP、StoreKit。<br>2. 白紙黑字載明「絕無串接任何第三方生成式 AI 服務」。<br>3. 在「設定」頁面提供隱私狀態查看與撤回同意功能。 |

---

## 二、架構設計與程式碼實作細節

### 1. 集中式授權管理核心：`TranslationPrivacyManager.swift`
檔案路徑：[`EnglishCoach/Utils/TranslationPrivacyManager.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/TranslationPrivacyManager.swift)

- **執行緒安全**：採用 `@MainActor` 保證 UI 與業務邏輯狀態同步。
- **持久化機制**：使用 `UserDefaults` 記錄同意狀態及精確授權時間戳記：
  - `translation_privacy_consent_granted`: `Bool`
  - `translation_privacy_consent_timestamp`: `Date`
- **核心介面**：
  - `isConsentGranted: Bool`：全域授權狀態讀取。
  - `consentDate: Date?`：取得同意時間。
  - `formattedConsentDateString: String`：格式化輸出繁體中文時間（如 `2026/11/01 15:30`）。
  - `grantConsent()`：使用者點擊「同意並開始使用翻譯」時調用。
  - `declineConsent()`：使用者點擊「不同意」時調用，標記拒絕並阻斷功能。
  - `revokeConsent()`：使用者於「設定」頁面主動撤回時調用，清除時間戳記並即時使後續錄音與翻譯失效。
  - `resetForTesting()`：提供單元測試環境隔離。

### 2. 語音辨識嚴格安全攔截：`SpeechRecognizerManager.swift`
檔案路徑：[`EnglishCoach/Utils/SpeechRecognizerManager.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/SpeechRecognizerManager.swift)

- **新增錯誤類型**：`SpeechRecognitionError.consentNotGranted`（使用者未同意語音與即時翻譯隱私條款）。
- **錄音前哨阻斷**：
  ```swift
  public func startRecording(locale: Locale = Locale(identifier: "en-US")) async throws {
      // 隱私合規守門檢查：未取得使用者事前同意時，嚴格阻絕建立音訊引擎與辨識任務
      guard TranslationPrivacyManager.shared.isConsentGranted else {
          print("SpeechRecognizer: Translation privacy consent not granted. Aborting.")
          throw SpeechRecognitionError.consentNotGranted
      }
      // ... 後續系統權限檢查與 AVAudioEngine 啟動
  }
  ```
- **音訊生命週期保證**：
  - 語音僅存於 `AVAudioEngine` 之記憶體緩衝區（`AVAudioPCMBuffer`）。
  - 辨識結束或取消時立即調用 `audioEngine.stop()` 與 `inputNode.removeTap(onBus: 0)`。
  - 絕不寫入本機硬碟檔案，絕無常駐背景錄音。

### 3. 原生隱私揭露視窗：`TranslationPrivacyConsentSheet.swift`
檔案路徑：[`EnglishCoach/Views/TranslationPrivacyConsentSheet.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TranslationPrivacyConsentSheet.swift)

採用 Apple Human Interface Guidelines 規範設計之原生 SwiftUI 表單，具體揭露四項關鍵隱私資訊：
1. **麥克風與語音資料收集**：僅在使用者主動按住或點擊錄音鍵時收集英文發音，目的為即時辨識為文字以進行翻譯。
2. **本機處理與 Apple 官方伺服器備援**：支援本機辨識之裝置（A12 晶片以上）優先於裝置端離線處理；若裝置不支援或模型未安裝，將透過 Apple 官方安全伺服器辨識。音訊於辨識完成後立即自記憶體清除，絕不保存。
3. **無第三方 AI 服務聲明**：特別以警示區塊白紙黑字聲明：**本應用程式絕未將您的語音或文字傳輸給任何第三方人工智慧服務（如 OpenAI、ChatGPT、Gemini、Anthropic 等）**。
4. **自主控制權**：使用者可隨時在「設定 > 隱私與資料管理」中檢視資料流說明或一鍵撤回同意。提供「同意並開始使用翻譯」與「不同意」按鈕。

### 4. 翻譯與截圖畫面守門機制
檔案路徑：
- [`EnglishCoach/Views/VoiceTranslationView.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/Views/VoiceTranslationView.swift)
- [`EnglishCoach/Views/ScreenshotTranslationView.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/Views/ScreenshotTranslationView.swift)

- **自動預檢**：使用者第一次進入「即時翻譯」畫面時，若尚未同意，自動彈出 `TranslationPrivacyConsentSheet`。
- **主動防護**：使用者點擊「開始錄音」或輸入文字點擊「翻譯」時，先檢查 `TranslationPrivacyManager.shared.isConsentGranted`，未同意時立即彈出告知視窗並阻止後續所有動作。
- **撤回警示橫幅**：若使用者曾在設定中撤回同意，畫面頂部常駐警示橫幅「語音與即時翻譯服務已停止授權」，並提供「查看說明」按鈕引導重新同意。
- **截圖 OCR 翻譯**：圖片載入後，若未取得同意，阻止調用 Translation 框架，彈出隱私同意視窗。

### 5. Google AdMob 11.13.0 & UMP 2.7.0 合規修正：`AdManager.swift`
檔案路徑：[`EnglishCoach/Services/AdManager.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/Services/AdManager.swift)

- **啟動時機守門**：嚴格依循 Google 官方 UMP 規範，在 `UMPConsentInformation.sharedInstance.canRequestAds` 為 `true` 時才啟動 `GADMobileAds.sharedInstance().start` 與載入激勵廣告：
  ```swift
  public func startGoogleMobileAdsSDK() {
      guard UMPConsentInformation.sharedInstance.canRequestAds else {
          print("AdMob: Consent not ready (canRequestAds == false), deferring SDK initialization.")
          return
      }
      // 啟動 GADMobileAds 並預載廣告
  }
  ```
- **隱私偏好管理介面**：
  - 新增 `isPrivacyOptionsFormRequired: Bool`：檢查是否需要展示隱私管理表單。
  - 新增 `presentPrivacyOptions(from:completion:)`：串接 `UMPConsentForm.presentPrivacyOptionsForm`，讓歐盟/英國及支援地區之使用者隨時重設廣告追蹤同意選項。

### 6. 設定頁面專屬「隱私與資料管理」：`SettingsView.swift`
檔案路徑：[`EnglishCoach/Views/SettingsView.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/Views/SettingsView.swift)

新增「隱私與資料管理」獨立專區（Section 6）：
1. **語音與即時翻譯同意狀態**：即時徽章顯示「已授權」或「未授權」，並展示同意日期。
2. **查看資料說明**：隨時重新叫出 `TranslationPrivacyConsentSheet` 檢視資料邊界與技術說明。
3. **撤回同意按鈕**：以紅色醒目樣式呈現，點擊後彈出防呆確認對話框「確定要撤回同意嗎？撤回後，App 將立即停止所有語音錄音與即時翻譯功能」。確認後調用 `revokeConsent()`，即時生效。
4. **管理廣告同意設定**：若所在區域支援 Google UMP，提供按鈕直接開啟 Google 隱私選項表單。
5. **本機資料儲存說明**：說明學習進度、TOEIC 測驗歷史及答題紀錄均儲存於本機沙盒 SQLite，絕不上傳自家伺服器。

### 7. 公開網站隱私權政策全面修正
檔案路徑：
- [`docs/privacy-policy.html`](file:///Users/andy/EnglishCoach/docs/privacy-policy.html)
- [`docs/privacy.html`](file:///Users/andy/EnglishCoach/docs/privacy.html)

- **更新生效日期**：2026 年 11 月 1 日。
- **清除矛盾陳述**：刪除舊版「本應用程式不包含任何第三方廣告」的矛盾敘述，真實揭露 Google AdMob SDK（版本 11.13.0）與 Google User Messaging Platform（UMP SDK 2.7.0）。
- **誠實揭露所有資料流與第三方 SDK**：
  1. 本機資料庫：SQLite3（完全留存於裝置端）。
  2. 語音辨識：Apple `Speech.framework`（本機神經網路引擎優先，Apple 伺服器備援，音訊不持久化）。
  3. 系統翻譯：Apple `Translation.framework`（本機離線模型優先，未下載時透過 Apple 官方安全通道）。
  4. 圖片文字辨識：Apple `Vision.framework`（100% 離線本機神經網路處理）。
  5. 廣告服務：Google AdMob 11.13.0（僅在取得同意或合法基礎下載入非個人化廣告，收集非個人識別之診斷與廣告成效指標）。
  6. 內購服務：Apple `StoreKit 2`（由 Apple 處理付款，App 不接觸信用卡資料）。
- **明文保證**：白紙黑字設立獨立專章聲明「**未整合任何第三方 AI 模型服務（No Third-Party AI Services）**：本應用程式絕無使用、亦無將任何文字、音訊、圖片或對話記錄傳輸至第三方生成式 AI 或機器學習模型供應商（例如 OpenAI ChatGPT、Google Gemini、Anthropic Claude、Microsoft Copilot 或其他自架/雲端 AI API）」。

---

## 三、Xcode 專案檔配置與測試驗證

### 1. 專案檔（`project.pbxproj`）登記
檔案路徑：[`EnglishCoach.xcodeproj/project.pbxproj`](file:///Users/andy/EnglishCoach/EnglishCoach.xcodeproj/project.pbxproj)

已在 `EnglishCoach` 與 `EnglishCoachTests` Target 中正確建立 `PBXBuildFile`、`PBXFileReference`、`PBXGroup` 與 `PBXSourcesBuildPhase`，確保全專案在 CI/CD 與本機建置中無編譯警告與路徑遺失：
- `TranslationPrivacyManager.swift` (`PBXFileReference: 5BEF91012DB1C00000000001`)
- `TranslationPrivacyConsentSheet.swift` (`PBXFileReference: 5BEF91032DB1C00000000002`)
- `PrivacyComplianceTests.swift` (`PBXFileReference: 5BEF91052DB1C00000000003`)

### 2. 自動化單元測試：`PrivacyComplianceTests.swift`
檔案路徑：[`EnglishCoachTests/PrivacyComplianceTests.swift`](file:///Users/andy/EnglishCoach/EnglishCoachTests/PrivacyComplianceTests.swift)

共編寫 9 項針對性合規測試：
1. `testInitialState_consentIsNotGrantedByDefault()`：驗證全新安裝或重置後，預設狀態必為未同意（`isConsentGranted == false`）。
2. `testStartRecordingWithoutConsent_throwsConsentNotGrantedError()`：驗證未取得授權時，`SpeechRecognizerManager.startRecording` 必拋出 `.consentNotGranted` 錯誤，且不改變錄音狀態。
3. `testVoiceTranslationViewModel_blocksRecordingAndPresentsConsentSheetWhenNoConsent()`：驗證在 ViewModel 層調用錄音時，若未同意必被攔截並設定 `showPrivacyConsentSheet = true`。
4. `testVoiceTranslationViewModel_blocksTranslationAndPresentsConsentSheetWhenNoConsent()`：驗證文字翻譯時若未同意亦被攔截並彈出 Sheet。
5. `testGrantConsent_enablesRecordingAndRecordsTimestamp()`：驗證使用者點擊同意後，狀態切換為 `true`，記錄時間戳記，且後續錄音與翻譯不再彈出 Sheet。
6. `testRevokeConsent_immediatelyBlocksRecordingAndTranslation()`：驗證在設定中撤回同意後，狀態立刻切換為 `false`，後續所有錄音與辨識立即恢復受阻狀態。
7. `testTranslationAvailability_modelStatesDistinction()`：驗證離線本機模型（`.installed`）與需聯網/下載（`.supported`）狀態具有明確的繁體中文說明區分。
8. `testAdManager_privacyOptionsInterface()`：驗證 Google UMP 隱私選項介面可用性。
9. `testCoreToeicFeatures_isolatedAndFunctionalWithoutTranslationConsent()`：驗證核心功能隔離性——當使用者拒絕即時翻譯授權時，TOEIC 單字庫讀取、SQLite 統計、SM-2 間隔複習及每日學習功能依舊 100% 正常運作。

### 3. 全專案測試執行結果

- **測試指令**：
  ```bash
  xcodebuild test -project EnglishCoach.xcodeproj -scheme EnglishCoach -destination 'platform=iOS Simulator,name=iPhone 17'
  ```
- **測試環境**：
  - Device: iPhone 17 Simulator
  - Architecture: arm64
  - OS Build: 23F77 (iOS 26.5 / iOS 18+)
  - Toolchain: Xcode Default Toolchain
- **測試結果**：
  ```text
  Test Suite 'Selected tests' passed at 2026-10-31 23:47:59.
  Executed 207 tests, with 0 failures (0 unexpected) in 52.985 seconds.
  ** TEST SUCCEEDED **
  ```
  - **總測試數**：207 項
  - **通過測試數**：207 項（含 9 項隱私合規專項測試、22 項語音翻譯與用量測試、176 項單字與測驗核心測試）
  - **失敗數**：0
  - **略過數**：0

---

## 四、App Store Connect 提審回覆範本 (App Review Notes / Appeal)

當重新提交 iOS 1.2.3 (Build 17) 或新 Build 至 App Store Connect 時，請在 **App Review Notes** 或針對 Guideline 5.1.1(i) / 5.1.2(i) 的回覆欄位填入以下內容：

```markdown
Dear Apple App Review Team,

Thank you for your feedback regarding Guideline 5.1.1(i) (Data Collection) and Guideline 5.1.2(i) (Data Use).

We would like to clarify and provide full transparency regarding how data is handled in EnglishCoach:

1. NO THIRD-PARTY AI SERVICES INVOLVED:
EnglishCoach does NOT transmit, share, or process any user data, voice audio, or text with third-party AI or machine learning service providers (such as OpenAI/ChatGPT, Google Gemini, Anthropic Claude, etc.). The naming "AI Voice Translation" in previous promotional materials referred strictly to Apple's native on-device machine learning and neural speech frameworks.

2. ONLY OFFICIAL APPLE FRAMEWORKS ARE USED:
- Speech Recognition: Implemented using Apple's native Speech.framework (SFSpeechRecognizer). Priority is given to on-device recognition (requiresOnDeviceRecognition). If the device does not support on-device recognition, audio is sent strictly to Apple's recognition servers for transcription. Audio buffers are processed in volatile memory and immediately discarded.
- Translation: Implemented using Apple's native Translation.framework. Downloaded offline language packs are utilized whenever available.
- Text Recognition (OCR): Implemented using Apple's native Vision.framework (VNRecognizeTextRequest), running 100% locally on-device.

3. EXPLICIT PRE-PERMISSION PRIVACY DISCLOSURE & CONSENT (Guideline 5.1.1(i)):
We have implemented a dedicated, native modal sheet (TranslationPrivacyConsentSheet) that appears before any microphone recording or translation request is initiated:
- It explicitly explains that microphone audio is captured solely for transcribing spoken English to provide translation.
- It clarifies that on-device processing is prioritized, with Apple official servers used as fallback.
- It explicitly states that NO third-party AI services are used.
- Users are provided with "同意並開始使用翻譯" (Agree & Continue) and "不同意" (Decline) choices. If the user declines, no audio recording or transmission task will ever be created.

4. USER CONSENT MANAGEMENT & REVOCATION (Guideline 5.1.2(i)):
- Users can review the full privacy explanation, check their current consent status and timestamp, or revoke their consent at any time in "Settings > 隱私與資料管理" (Settings > Privacy & Data Management).
- Revoking consent immediately blocks all subsequent recording and translation requests.
- All core TOEIC learning, vocabulary quizzes, and SM-2 spaced repetition features operate independently via local SQLite database and remain 100% accessible even if translation consent is declined or revoked.

5. PRIVACY POLICY & ADMOB UMP COMPLIANCE:
- Our public Privacy Policy (https://andymac-pro.github.io/EnglishCoach/privacy-policy.html) has been updated as of November 1, 2026. It accurately reflects our integration of Google Mobile Ads SDK (11.13.0) and Google User Messaging Platform (UMP 2.7.0).
- Ad requests are strictly gated behind UMPConsentInformation.sharedInstance.canRequestAds.
- A "管理廣告同意設定" (Manage Ad Consent Options) shortcut is provided in Settings via presentPrivacyOptionsForm.

We believe these comprehensive enhancements fully address the requirements of Guidelines 5.1.1(i) and 5.1.2(i). Thank you for your review.
```

---

## 五、交付清單與檔案索引

| 類別 | 檔案路徑 | 變更性質 | 核心作用 |
| :--- | :--- | :--- | :--- |
| **隱私授權核心** | [`EnglishCoach/Utils/TranslationPrivacyManager.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/TranslationPrivacyManager.swift) | 新增 | 集中管理即時翻譯隱私同意狀態、時間戳記、撤回與重置 |
| **事前告知視窗** | [`EnglishCoach/Views/TranslationPrivacyConsentSheet.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TranslationPrivacyConsentSheet.swift) | 新增 | 原生 SwiftUI 隱私揭露視窗，載明資料邊界、Apple 伺服器備援與無第三方 AI 聲明 |
| **單元測試套件** | [`EnglishCoachTests/PrivacyComplianceTests.swift`](file:///Users/andy/EnglishCoach/EnglishCoachTests/PrivacyComplianceTests.swift) | 新增 | 9 項針對未授權阻斷、彈出告知、同意時間記錄、撤回即時生效、TOEIC 核心隔離之自動化測試 |
| **語音管理守門** | [`EnglishCoach/Utils/SpeechRecognizerManager.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/SpeechRecognizerManager.swift) | 修改 | 錄音前檢核 `isConsentGranted`，未同意拋出 `.consentNotGranted` 嚴格阻斷 |
| **即時翻譯畫面** | [`EnglishCoach/Views/VoiceTranslationView.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/Views/VoiceTranslationView.swift) | 修改 | 點擊錄音/翻譯前守門、首次進入自動彈出告知、撤回後展示醒目警示橫幅 |
| **截圖辨識畫面** | [`EnglishCoach/Views/ScreenshotTranslationView.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/Views/ScreenshotTranslationView.swift) | 修改 | 選取照片後若未同意則彈出告知視窗並阻止調用翻譯 |
| **廣告合規整合** | [`EnglishCoach/Services/AdManager.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/Services/AdManager.swift) | 修改 | 依據 Google UMP `canRequestAds` 守門廣告啟動，支援 `presentPrivacyOptionsForm` |
| **設定隱私專區** | [`EnglishCoach/Views/SettingsView.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/Views/SettingsView.swift) | 修改 | 新增「隱私與資料管理」Section，提供狀態檢視、說明查看、同意撤回與 Google 廣告同意管理 |
| **專案檔配置** | [`EnglishCoach.xcodeproj/project.pbxproj`](file:///Users/andy/EnglishCoach/EnglishCoach.xcodeproj/project.pbxproj) | 修改 | 正確關聯新增之 Swift 源檔案與測試 Target |
| **現有測試相容** | [`EnglishCoachTests/SpeechTranslationTests.swift`](file:///Users/andy/EnglishCoach/EnglishCoachTests/SpeechTranslationTests.swift) | 修改 | 於 `setUp()` 與 `tearDown()` 整合授權環境隔離 |
| **現有測試相容** | [`EnglishCoachTests/VoiceTranslationUsageTests.swift`](file:///Users/andy/EnglishCoach/EnglishCoachTests/VoiceTranslationUsageTests.swift) | 修改 | 於 `setUp()` 與 `tearDown()` 整合授權環境隔離 |
| **公開隱私條款** | [`docs/privacy-policy.html`](file:///Users/andy/EnglishCoach/docs/privacy-policy.html) | 修改 | 完整揭露 SQLite、Speech、Translation、Vision、AdMob 11.13.0、UMP 2.7.0，聲明絕無第三方 AI |
| **公開隱私條款** | [`docs/privacy.html`](file:///Users/andy/EnglishCoach/docs/privacy.html) | 修改 | 鏡像同步更新，確保兩個存取路徑內容完全一致 |

---

## 六、結語與後續建議

本次第三階段隱私合規修正已在 iOS 端構建出**完整的防護與授權閉環**：
1. **未經同意絕不啟動**：在程式碼層面，麥克風錄音、音訊傳輸與即時翻譯在取得明確同意前均被嚴格阻絕。
2. **無第三方 AI 傳輸疑慮**：全功能僅使用 Apple 官方原生架構，並在公開隱私權政策與 App 告知視窗中白紙黑字載明。
3. **使用者完全自主控制**：隨時可於設定頁面撤回同意，且不影響 TOEIC 核心學習功能。
4. **廣告同意符合官方標準**：Google UMP 2.7.0 守門機制與設定表單已就緒。

所有 207 項自動化單元測試已全數驗證通過。您可以安心將此版本提審至 App Store Connect，並附上上述審查備忘錄。
