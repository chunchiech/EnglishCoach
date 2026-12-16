# EnglishCoach iOS App Store 審查遭拒合規稽核報告
## 針對 Guideline 5.1.1(i) 與 Guideline 5.1.2(i) 第三方 AI 資料傳輸與隱私合規調查

**專案名稱**：EnglishCoach iOS  
**審查遭拒版本**：iOS 1.2.3 (Build 17)  
**稽核日期**：2026 年 10 月 31 日  
**審查爭議條款**：
- **Guideline 5.1.1(i) - Legal - Privacy - Data Collection（資料收集與第三方 AI 事前同意）**
- **Guideline 5.1.2(i) - Legal - Privacy - Data Use（資料使用目的與第三方資料分享揭露）**  
**執行狀態**：第一階段專案全面稽核完成（依規範未修改程式碼、未修改 Android、未提交 App Store）

---

## 摘要核心結論（Executive Summary）

1. **是否有第三方 AI API 或 SDK 傳輸？**
   - **稽核結果：100% 確認「無」任何第三方 AI 服務。**
   - 全專案無 OpenAI、Google Gemini、Anthropic Claude、DeepL、Azure Cognitive Services 等任何第三方 AI SDK 或 API。
   - 全專案無任何自建後端伺服器，無任何自訂 `URLSession`、`URLRequest` 或網路資料上傳呼叫。
2. **為何 Apple 審查會判定可能將個資分享給第三方 AI？**
   - **核心誤會來源**：版本 1.2.3 新增了「即時語音翻譯」與「截圖翻譯」功能。Apple 審查員或自動檢測機制依業界常態推斷語音與翻譯必定呼叫了雲端第三方 AI 服務（如 ChatGPT 或雲端翻譯 API）。
   - **現有隱私政策嚴重落後**：公開之隱私權政策（`privacy-policy.html`）最後更新日為 2026 年 9 月 6 日，內容僅聲明為「無網路、無廣告之離線單字卡 App」，完全未提及「語音辨識」、「即時翻譯」、「截圖 OCR」及「Google AdMob 廣告」。
   - **缺乏事前隱私告知與同意機制**：使用者首次進入「即時翻譯」頁面或點擊麥克風時，App 直接啟動系統權限並開始錄音與翻譯，未於事前向使用者清楚揭露資料處理邊界（使用 Apple 原生框架）並取得授權同意。
   - **App Privacy 營養標籤未對齊**：App Store Connect 與 `PrivacyInfo.xcprivacy` 未明確揭露廣告識別資料與音訊/文字處理邊界。

---

## 第一階段：全專案資料傳輸與程式碼追查結果

針對專案內所有 Swift 程式檔、設定檔與資源檔進行逐行與關鍵字深度掃描，比對結果如下：

### 1. AI 翻譯 API 與 語音即時翻譯 API
- **呼叫檔案**：
  - [`EnglishCoach/Services/TranslationService.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/Services/TranslationService.swift)
  - [`EnglishCoach/Views/VoiceTranslationView.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/Views/VoiceTranslationView.swift)
  - [`EnglishCoach/Views/ScreenshotTranslationView.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/Views/ScreenshotTranslationView.swift)
- **程式實作技術**：
  - 使用 Apple 於 iOS 17.4 / iOS 18 原生推出的系統級框架：`#if canImport(Translation) import Translation`。
  - 核心呼叫為 `TranslationSession.translate(text)` 與 `LanguageAvailability.status()`。
  - 離線模型下載完畢時（狀態為 `.installed`），翻譯運算 **100% 於本機端 Apple Neural Engine / Foundation Models 離線執行**。
  - 當離線模型尚未安裝或系統需要連線時，由 iOS 系統內部守護進程（`translationd`）與 Apple 伺服器溝通，受 Apple 官方隱私權條款保護。
  - **確認無任何第三方翻譯 API（如 Google Cloud Translation API、DeepL API 等）。**

### 2. AI 對話 API / Gemini / OpenAI / 其他第三方 AI SDK
- **搜尋關鍵字**：`gemini`、`openai`、`chatgpt`、`claude`、`anthropic`、`deepl`、`apiKey`、`secret`、`authorization`。
- **稽核結果**：**零符合項目（0 occurrences）**。
- 專案未曾引入任何生成式 AI 或對話機器人 SDK。

### 3. URLSession、HTTP 請求及網路傳輸程式
- **搜尋關鍵字**：`URLSession`、`URLRequest`、`HTTPURLResponse`、`Alamofire`、`Moya`。
- **稽核結果**：
  - 專案程式碼中 **完全沒有 `URLSession` 呼叫**。
  - 專案內唯一的外部 URL 均為系統跳轉外部 Safari 或系統 URL：
    - 隱私權政策與服務條款網頁：`https://chunchiech.github.io/EnglishCoach/privacy-policy.html`
    - App Store 評分連結：`itms-apps://apps.apple.com/app/id6800965329?action=write-review`
    - 官方社群連結：`https://www.instagram.com/englishcoach_toeic_tw/`、`https://www.threads.net/@englishcoach_toeic_tw`
    - 系統設定頁跳轉：`UIApplication.openSettingsURLString`

### 4. 錄音、語音辨識、語音轉文字相關程式
- **呼叫檔案**：
  - [`EnglishCoach/Utils/SpeechRecognizerManager.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/SpeechRecognizerManager.swift)
- **程式實作技術**：
  - 音訊擷取：使用原生 `AVFoundation`（`AVAudioEngine`、`AVAudioPCMBuffer`）。
  - 語音轉文字：使用 Apple 原生 `Speech` 框架（`SFSpeechRecognizer`、`SFSpeechAudioBufferRecognitionRequest`）。
  - 在程式碼第 213～215 行設定：
    ```swift
    if recognizer.supportsOnDeviceRecognition {
        request.requiresOnDeviceRecognition = true
    }
    ```
  - **資料流向**：若設備與語系支援本機辨識，則音訊與文字 **100% 在裝置本機處理**；若不支援，由 iOS 系統將語音封包傳送至 Apple 官方語音伺服器處理。開發者並無接觸或轉發至任何第三方伺服器。

### 5. 螢幕截圖文字辨識（Screenshot OCR）
- **呼叫檔案**：
  - [`EnglishCoach/Services/ScreenshotOCRService.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/Services/ScreenshotOCRService.swift)
- **程式實作技術**：
  - 使用 Apple 原生 `Vision` 框架（`VNRecognizeTextRequest`、`VNImageRequestHandler`）。
  - **資料流向**：**100% 在裝置本機處理**，絕無任何圖片上傳網路之行為。

### 6. 第三方 SDK 稽核（Google Mobile Ads）
- **外部依賴庫**：
  - `EnglishCoach.xcodeproj` 僅整合一組外部 Swift Package Manager 套件：`swift-package-manager-google-mobile-ads`（Google AdMob SDK）。
  - 呼叫檔案：[`EnglishCoach/Services/AdManager.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/Services/AdManager.swift)。
  - 用途：提供激勵型廣告（Rewarded Video Ads），讓免費使用者完成觀看後解鎖額外單字題數或 10 句語音翻譯額度。
  - **資料流向**：傳送至 **Google 廣告伺服器**。收集裝置識別碼、IP 位址、診斷數據等。

---

## 第二階段：功能資料流完整清單

依據實際程式碼行為，區分處理層級如下表：

| 功能項目 | 處理／傳送之資料內容 | 接收對象／服務商 | 傳輸方式與處理位置 | 是否包含個人資料 | 是否有事前同意機制 | 處理層級歸類 |
|:---|:---|:---|:---|:---|:---|:---|
| **單字學習與單字卡** | 學習紀錄、標記狀態、學習時間 | 本機裝置沙盒 | 本機 SQLite 資料庫，無網路傳輸 | 否（純學習進度） | 系統預設本機運作 | **完全在裝置本機處理** |
| **多益實戰測驗與題庫** | 題目作答紀錄、正確／錯誤題數 | 本機裝置沙盒 | 本機 SQLite 資料庫，無網路傳輸 | 否（純答題統計） | 系統預設本機運作 | **完全在裝置本機處理** |
| **SM-2 間隔重複排程** | 單字複習間隔、難度係數 (EF) | 本機裝置沙盒 | 本機 SQLite 資料庫，無網路傳輸 | 否 | 系統預設本機運作 | **完全在裝置本機處理** |
| **英文語音發音** | 單字與例句英文文字 | Apple iOS 系統 | 原生 `AVSpeechSynthesizer` 離線朗讀，無網路傳輸 | 否 | 系統預設本機運作 | **完全在裝置本機處理** |
| **每日學習提醒通知** | 使用者排程提醒時間 | Apple iOS 系統 | 原生 `UNUserNotificationCenter` 本機排程，無 APNs 伺服器 | 否 | 有（首次安裝請求系統通知授權） | **完全在裝置本機處理** |
| **螢幕截圖文字辨識** | 使用者選取之照片截圖 | Apple iOS 系統 | 原生 `Vision` 框架，神經網路離線 OCR，無網路傳輸 | 潛在可能（截圖可能包含個人文字） | 有（系統相簿選取器授權） | **完全在裝置本機處理** |
| **口語語音辨識 (STT)** | 麥克風錄製之使用者語音音訊 | Apple Inc. | 原生 `Speech` 框架（`SFSpeechRecognizer`）。優先本機辨識，必要時由系統與 Apple 伺服器傳輸 | 潛在可能（使用者口語輸入之內容） | 部分（有麥克風與語音辨識系統授權彈窗，但**缺少 App 專屬隱私告知**） | **完全在裝置本機 / 傳送至 Apple 官方服務** |
| **即時文字翻譯 (Translation)** | 辨識後或輸入之英文／中文句子 | Apple Inc. | 原生 `Translation` 框架（`TranslationSession`）。模型安裝後 100% 離線，無模型時由 Apple 處理 | 潛在可能（翻譯語句內容） | **目前無（首次使用未彈出同意說明）** | **完全在裝置本機 / 傳送至 Apple 官方服務** |
| **Google AdMob 激勵廣告** | 廣告識別碼、IP、廣告互動數據 | Google LLC | Google Mobile Ads SDK 直接與 Google 伺服器傳輸 | 包含設備識別碼與網路診斷數據 | 部分（ATT 與現有政策未充分揭露廣告 SDK） | **傳送至其他第三方服務 (Google)** |
| **App Store 內購訂閱** | 交易收據、產品識別碼 | Apple Inc. | 原生 `StoreKit 2` 與 Apple 伺服器直接加密通訊 | 否（交易資訊由 Apple 管理，開發者不經手信用卡） | 有（Apple 官方購買確認視窗） | **傳送至 Apple 官方服務** |

> [!IMPORTANT]
> **稽核結論**：本 App **「傳送至第三方 AI 服務」之項目為 0**。所有 AI/ML 運算均為 **Apple 原生框架**（Translation, Speech, Vision）。Apple 審查員之所以引用 Guideline 5.1.1(i)，是因看見翻譯功能而認定存在第三方 AI，但 App 既未在 UI 上澄清，亦未在隱私權政策中說明，造成審查誤判。

---

## 第三階段：合規修正方案（事前告知與使用者自主權）

為消除審查疑慮並完全符合 Guideline 5.1.1(i) 與 5.1.2(i)，建議在使用者首次啟動「即時翻譯」功能前，提供明確的隱私揭露與同意畫面：

### 1. 隱私告知畫面設計（`TranslationPrivacyConsentSheet`）
- **觸發時機**：
  - 使用者第一次點擊底部「即時翻譯」Tab。
  - 或首次在「即時翻譯」頁面點擊麥克風錄音按鈕前。
  - 在未取得使用者同意前，**嚴禁預先啟動麥克風錄音、初始化語音引擎或呼叫翻譯 API**。
- **畫面內容揭露重點**：
  1. **處理資料內容**：說明本功能僅處理您主動錄製之口語語音及翻譯文字，不會讀取其他個人資料。
  2. **技術架構澄清（關鍵抗辯點）**：
     - 明確說明本 App **未將資料傳送至任何第三方生成式 AI 服務（如 OpenAI、Gemini 等）**，亦無自建雲端伺服器儲存您的對話。
     - 說明翻譯功能採用 **Apple 官方 Translation 離線神經網路架構**；語音辨識採用 **Apple 官方 Speech 框架**，在裝置支援時均優先於本機離線運算。
  3. **接收服務商說明**：若離線語言套件尚未就緒或系統需進行雲端語音比對，將由 Apple 原生系統服務處理，並受 [Apple 隱私權政策](https://www.apple.com/legal/privacy/) 保護。
- **操作選項與自主權**：
  - **主要按鈕（同意）**：【同意並開始使用翻譯】$\rightarrow$ 寫入 `UserDefaults` 記錄同意狀態與時間戳記，解鎖並允許使用翻譯功能。
  - **次要按鈕（拒絕）**：【不同意】$\rightarrow$ 關閉彈窗，維持拒絕狀態。即時翻譯功能保持鎖定，禁止錄音與翻譯傳輸，但**完全不影響**單字卡學習、多益測驗與 SM-2 複習等其他核心功能。
- **重新查看與撤回同意管理**：
  - 於「設定」（[`SettingsView.swift`](file:///Users/andy/EnglishCoach/EnglishCoach/Views/SettingsView.swift)）新增「翻譯功能隱私與資料設定」區塊。
  - 使用者可隨時檢視資料處理說明，並可隨時將同意狀態切換為「已撤回」，撤回後再次使用須重新授權。

---

## 第四階段：官方隱私權政策（Privacy Policy）修改建議

目前 GitHub Pages 上的政策文件 [`docs/privacy-policy.html`](file:///Users/andy/EnglishCoach/docs/privacy-policy.html) 嚴重過期，必須進行全面修訂以符合 App 實際運作：

### 具體修訂對照表：

| 章節條款 | 目前現狀內容 | 建議修訂內容與依據 |
|:---|:---|:---|
| **更新日期** | 2026 年 9 月 6 日 | 更新為最新發布日期（2026 年 11 月）。 |
| **重點摘要** | 聲明「不使用任何第三方追蹤分析工具或廣告 SDK」 | **刪除「無廣告」不實陳述**，明確揭露整合 Google AdMob 獎勵廣告，並說明資料處理原則。 |
| **第三方 AI 服務特別聲明** | **完全未提及** | **新增專節「第三方 AI 服務與資料傳輸說明」**：明確向 Apple 與使用者聲明：**EnglishCoach 絕無將使用者的個人資料、文字內容、語音錄音或圖片分享給任何第三方 AI 公司（如 OpenAI、Google Gemini、Anthropic 等）。** |
| **即時語音與文字翻譯** | **完全未提及** | **新增專節**：詳細揭露使用 Apple 原生 `Translation` 與 `Speech` 框架。說明語音與文字僅在使用者主動觸發時處理，離線套件安裝後 100% 於裝置本機運作，本 App 不收集、不上傳亦不保留使用者的語音音訊或對話紀錄。 |
| **螢幕截圖文字辨識 (OCR)** | **完全未提及** | **新增專節**：說明截圖文字辨識採用 Apple 原生 `Vision` 本機框架，圖片資料留在本機記憶體中處理，辨識完畢即釋放，絕不上傳雲端。 |
| **第三方廣告服務 (Google AdMob)** | 聲明「無廣告服務」 | **新增專節**：如實揭露使用 Google Mobile Ads SDK 提供激勵型廣告以換取練習額度。說明 Google 可能收集之設備識別碼與診斷數據，並附上 [Google 隱私權政策連結](https://policies.google.com/privacy)。 |
| **資料保存與刪除方式** | 僅提及解除安裝刪除 SQLite | 明確補充：語音錄音檔在辨識結束後立即於記憶體丟棄，不留存於磁碟；本機學習資料隨時可透過清除 App 資料或解除安裝徹底刪除。 |

---

## 第五階段：Apple App Store Connect 修改清單

當進行新版本提審時，App Store Connect 後台須同步更新以下項目：

1. **App 隱私權問卷（App Privacy Questionnaire）更新**：
   - **音訊資料（Audio Data）**：
     - 若使用 Apple Speech 雲端比對，需確認是否勾選「音訊資料」；用途標示為「App 功能（App Functionality）」，且明確勾選「不會用於追蹤（Not used for tracking）」、「不與使用者身分建立關聯（Not linked to user identity）」。
   - **使用者內容（User Content）**：
     - 勾選文字內容（Text / Customer Support / Translation），用途為「App 功能」，未連結身分、不用於追蹤。
   - **識別碼與廣告數據（Identifiers & Advertising Data）**：
     - 針對 Google AdMob，必須在 App Privacy 勾選「裝置識別碼（Device ID）」與「廣告資料（Third-Party Advertising）」，符合 Google SDK 官方規範。
2. **隱私權政策網址（Privacy Policy URL）**：
   - 確保網址 `https://chunchiech.github.io/EnglishCoach/privacy-policy.html` 部署了包含「Apple 翻譯原生架構」、「無第三方 AI 傳輸聲明」與「AdMob 廣告揭露」的最新版本。
3. **App Review Information（給審查人員的備忘說明，極為關鍵）**：
   - 審查人員被拒絕的主要原因在於「誤認呼叫了第三方 AI」。必須在 App Review 備忘錄中主動澄清，英文說明範例如下：

> **App Review Notes for Guideline 5.1.1(i) & 5.1.2(i) Clarification:**
>
> Dear App Review Team,
> 
> Thank you for your feedback regarding Guidelines 5.1.1(i) and 5.1.2(i). We would like to clarify the architecture of EnglishCoach regarding AI and translation:
> 
> 1. **No Third-Party AI Services Used:**
>    EnglishCoach **DOES NOT share or transmit any user personal data, voice audio, or text to any third-party AI services** (e.g., OpenAI, Google Gemini, Anthropic, DeepL, etc.). We do not operate any custom cloud backend servers for AI processing.
> 
> 2. **Apple Native Frameworks Only:**
>    - **Translation**: Powered entirely by Apple’s native `Translation.framework` (`TranslationSession`), running on-device via Apple Foundation Models whenever language packages are installed.
>    - **Speech Recognition**: Powered entirely by Apple's native `Speech.framework` (`SFSpeechRecognizer`), with `requiresOnDeviceRecognition` enabled whenever supported.
>    - **OCR**: Powered entirely on-device by Apple’s native `Vision.framework` (`VNRecognizeTextRequest`).
> 
> 3. **User Transparency & Pre-Consent:**
>    We have added a dedicated **Translation Privacy & Data Transparency Sheet** before users can initiate the voice translation feature. Users are clearly informed that processing is performed locally via Apple system frameworks, and they have the explicit option to Agree or Decline prior to any recording or translation.
> 
> 4. **Updated Privacy Policy & App Privacy:**
>    Our Privacy Policy at https://chunchiech.github.io/EnglishCoach/privacy-policy.html has been comprehensively updated to explicitly disclose our use of Apple native frameworks and Google AdMob rewarded ads.
> 
> Thank you for your continued support!

---

## 第六階段：尚未確認事項與潛在風險評估

| 風險項目 | 現況描述 | 潛在影響 | 建議因應對策 |
|:---|:---|:---|:---|
| **Google AdMob ATT 彈窗要求** | 目前 App 僅展示 Rewarded Ad，未主動觸發 App Tracking Transparency (ATT) 授權彈窗。 | 若 Google Mobile Ads 讀取 IDFA 或被 Apple 視為追蹤，可能引發 Guideline 5.1.2 跨 App 追蹤質疑。 | 確保 AdMob 在未取得 ATT 授權前以 Non-Personalized Ads (NPA) 模式運行，並在 PrivacyInfo.xcprivacy 正確申報。 |
| **SFSpeechRecognizer 伺服器回退** | 部份舊款設備或未下載本機語音套件的語言環境下，`supportsOnDeviceRecognition` 為 false，音訊會傳送至 Apple 伺服器。 | 審查員若在未安裝離線套件的環境測試，可能看見網路流量。 | 在同意畫面與 Privacy Policy 明確記載「由 Apple 系統處理」，並提供離線模型下載導引。 |
| **版本號推進原則** | 遭拒版本為 `1.2.3 (17)`，目前本地工作目錄已有 `1.2.4 (18)` 設定。 | 送審必須使用遞增版本號，否則會發生重複構建衝突。 | 保持當前版本設定不覆蓋，待同意後以 `1.2.4 (18)` 或指定版本進行後續修正。 |

---

## 總結與後續步驟建議

本次稽核已確證：
- **EnglishCoach 原始程式碼中「完全沒有」呼叫任何第三方 AI 服務。**
- 審查遭拒主因為**未主動向使用者與 Apple 審查員澄清技術邊界**，且**外部隱私政策年久未修、與現有功能脫節**所致。

**下一步行動建議（請確認後執行）**：
1. **更新公開隱私權政策**：修改 `docs/privacy-policy.html`，補齊「無第三方 AI 聲明」、「Apple 原生語音/翻譯說明」與「Google AdMob 說明」，並推播至 GitHub Pages。
2. **實作事前隱私同意彈窗**：在 `VoiceTranslationView.swift` 實作 `TranslationPrivacyConsentSheet`，確保首次使用翻譯時必須取得使用者明確同意。
3. **設定頁新增隱私管理選項**：於 `SettingsView.swift` 新增隱私說明與同意狀態重置功能。
4. **App Store Connect 回覆與備忘錄撰寫**：依據本報告提供之英文架構澄清信函，向 App Review 提出申訴說明。
