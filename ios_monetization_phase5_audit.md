# EnglishCoach iOS — Phase 5 商業化規則稽核與實作報告

> **專案版本基準**
> - **HEAD Commit**: `ca4794a90bb7023ab7ed176f219846f928d839ee`
> - **穩定標籤**: `englishcoach-ios-photo-translation-stable-2026-11-26`
> - **Git 狀態規範**: 未執行任何 Git Commit、Push、Reset、Clean 或 Rebase，嚴格保留所有工作目錄檔案與使用者修改。

---

## 一、商業化核心規格驗證

### 1. 訂閱定價與 StoreKit 2 整合
- **月訂閱方案 (Monthly Subscription)**：`NT$99 / month`
  - Product ID: `com.andy.EnglishCoach.subscription.monthly`
- **年訂閱方案 (Annual Subscription)**：`NT$490 / year`（折合約 `NT$41 / month`，省 58%）
  - Product ID: `com.andy.EnglishCoach.subscription.annual`
  - **Paywall 預設主推方案**：年訂閱在 `PremiumView.resolveDefaultPlan` 預設選中，高亮超值標籤。
- **終身尊榮方案 (Legacy Lifetime)**：`com.andy.EnglishCoach.premium`（舊用戶權益保留）
- **價格呈現原則**：
  - 以 StoreKit 2 `Product.displayPrice` 優先動態顯示。
  - 無商品資訊時採官方規格本地 Fallback（`NT$490／年`、`NT$99／月`）。
  - 不得硬編碼虛假折扣倒數或不實特價。
  - 不擅自新增免費試用或促銷條件。

---

### 2. TOEIC Reading 每日免費額度與廣告規則
- **免費用戶基礎額度**：
  - **每日免費 1 題**。
  - **模組共用規則**：此 1 題為**整個 TOEIC Reading 模組（Part 5、Part 6、Part 7）合併共用**，並非每 Part 各 1 題。在 Part 5 作答 1 題後，Part 6 與 Part 7 額度即同步歸零。
  - **已作答題目無限制複習**：已解鎖或已回答過的題目（記錄於 `TOEICReadingRecordManager` 或 `unlockedQuestionIDs`）可隨時重看解析與複習，不重複扣額度。
- **Rewarded Ad 激勵廣告獎勵**：
  - 成功完整觀看廣告後，額外發放 **+1 題閱讀額度**。
  - 觀看失敗、中途關閉或關閉跳出視窗時，**嚴格不發放額度**。
  - **防重複發放 (Anti-duplicate Session)**：透過 `AdManager.shared.didEarnRewardInCurrentSession` 與 `DailyRewardQuotaManager` 綁定單一廣告 Session ID，同一廣告絕不重複發放。
  - **跨日重置 (Midnight Rollover)**：採用 `Asia/Taipei`（UTC+8）時區換日重置，跨日後自動回歸每日免費 1 題。
- **UI Gating 整合**：
  - [TOEICReadingHomeView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingHomeView.swift)：展示「今日剩餘額度：X 題（Part 5/6/7 共用）」即時橫幅與「看廣告 +1 題」按鈕。
  - [TOEICReadingLearningView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingLearningView.swift) (Part 5)：作答前檢查 `usageManager.canAnswer(questionId:)`，額度用盡自動開啟 Paywall（`.reading` 上下文）。作答成功扣除額度。
  - [TOEICReadingPart6View.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingPart6View.swift) (Part 6)：題組點選作答前檢查額度並扣除。
  - [TOEICReadingPart7View.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingPart7View.swift) (Part 7)：各題篇章作答前檢查額度並扣除。

---

### 3. 照片與截圖翻譯 (Photo Translation) 額度規則
- **免費用戶基礎額度**：
  - **每日免費 10 次** 照片與截圖智慧翻譯。
- **Rewarded Ad 激勵廣告獎勵**：
  - 成功完整觀看廣告後，額外發放 **+10 次翻譯額度**。
  - 同樣防範重複發放與單日跨功能互斥規則。
- **額度扣除嚴格時機**：
  - **僅在翻譯真正成功完成 (`state = .completed`) 時扣除**。
  - **相機拍照取消、相簿選取取消**：不扣額度。
  - **Vision OCR 辨識失敗或無文字**：不扣額度。
  - **翻譯服務離線逾時、網路中斷、系統錯誤**：不扣額度。
  - **同一翻譯工作 Job ID 重試**：透過 `recordedJobIDs` 集合防護，不重複扣額度。
- **UI Gating 整合**：
  - [ScreenshotTranslationView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/ScreenshotTranslationView.swift)：
    - 頂部卡片即時顯示「今日剩餘額度：X 次（每日免費 10 次）」與「看廣告 +10 次」按鈕。
    - 拍照按鈕與相簿選取觸發前檢查 `photoUsageManager.canTranslate`，額度不足時自動彈出 `PremiumView(context: .photo)`。

---

### 4. 雙向即時語音翻譯 (Voice Translation) 保持狀態
- **完整保留既有成熟機制**：
  - 免費用戶每日 10 句體驗。
  - 觀看廣告領取 +10 句語音。
  - 嚴格維持 `VoiceTranslationUsageManager.swift` 既有架構，未被任何變更破壞。

---

### 5. PRO 尊榮會員權益與廣告完全抑制
- **PRO 專屬權益**：
  - 全程零廣告干擾（Banner、插頁、Rewarded 全部抑制）。
  - 無每日單字測驗上限（超越 10 題限制）。
  - 無每日雙向語音翻譯上限。
  - **無每日多益閱讀題數上限**：完整練習 100 道原創閱讀題目（Part 5: 30 題、Part 6: 16 題、Part 7: 54 題）。
  - 無每日拍照翻譯上限。
  - **絕不在 PRO 會員畫面彈出激勵廣告詢問或獎勵入口**。

---

### 6. Paywall 畫面合規實作 (`PremiumView.swift`)
- **清晰方案呈現**：
  - 標題：「EnglishCoach PRO」
  - 推薦方案：「年訂閱方案 NT$490／年（約 NT$41／月，省 58%）」
  - 彈性方案：「月訂閱方案 NT$99／月」
- **功能對比清單 (Comparison Card)**：
  - 零廣告干擾純淨體驗
  - 多益閱讀測驗完整題庫（免費每日 1 題 / PRO 100 題完整題庫）
  - 照片與截圖智慧翻譯（免費每日 10 次 / PRO 無上限）
  - 雙向語音即時口說翻譯（免費每日 10 句 / PRO 無上限）
  - 3,600 個核心多益單字庫
  - 英文即時發音朗讀
  - 間隔複習與進階學習
- **法規與合約完整揭露**：
  - **管理訂閱 (Manage Subscriptions)**：已加入直通 Apple ID 訂閱管理中心之官方連結 (`https://apps.apple.com/account/subscriptions`)。
  - **恢復購買 (Restore Purchases)**：支援 StoreKit 2 `AppStore.sync()` 快速恢復。
  - **使用條款** 與 **隱私權政策** 官方外部連結完整保留。

---

## 二、檔案修改與新架構盤點

| 檔案路徑 | 類型 | 職責與變更重點 |
| :--- | :--- | :--- |
| [TOEICReadingUsageManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/TOEICReadingUsageManager.swift) | 新增 | 管理 TOEIC 閱讀全模組每日 1 題共享免費額度、廣告 +1 獎勵、亞洲/台北換日、已解鎖題目持久化。 |
| [PhotoTranslationUsageManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/PhotoTranslationUsageManager.swift) | 新增 | 管理照片翻譯每日 10 次額度、廣告 +10 獎勵、僅在翻譯成功時扣額度、防重複 Job ID。 |
| [DailyRewardQuotaManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/DailyRewardQuotaManager.swift) | 修改 | 擴充 `DailyRewardType` 加入 `.toeicReading` 與 `.photoTranslation`。 |
| [PremiumView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/PremiumView.swift) | 修改 | Paywall 新增 `.reading` 與 `.photo` 上下文、管理訂閱連結、功能對照表新增閱讀與拍照翻譯、獎勵廣告發放處理。 |
| [TOEICReadingHomeView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingHomeView.swift) | 修改 | 增加閱讀每日額度資訊橫幅、看廣告 +1 按鈕、導向閱讀專屬 Paywall。 |
| [TOEICReadingLearningView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingLearningView.swift) | 修改 | Part 5 作答前額度閘道攔截、PRO 升級入口、作答扣除額度。 |
| [TOEICReadingPart6View.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingPart6View.swift) | 修改 | Part 6 題組作答前額度閘道攔截、作答扣除額度。 |
| [TOEICReadingPart7View.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingPart7View.swift) | 修改 | Part 7 長篇作答前額度閘道攔截、作答扣除額度。 |
| [ScreenshotTranslationView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/ScreenshotTranslationView.swift) | 修改 | 拍照/選相片前額度檢查、`runTranslation` 成功後扣除額度、頂部額度卡片與看廣告 +10 按鈕。 |
| [DatabaseManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Database/DatabaseManager.swift) | 修改 | SM-2 演算法加入 `Int32(clamping:)` 數值防溢位保護與語句句柄分離，防止大型複習歷史下整數轉換崩潰。 |
| [MonetizationPhase5Tests.swift](file:///Users/andy/EnglishCoach/EnglishCoachTests/MonetizationPhase5Tests.swift) | 新增 | 包含 13 組完整單元測試，全面覆蓋閱讀 1 題共享、廣告 +1、拍照 10 次、廣告 +10、防重複、跨日重置、PRO 權益、定價等。 |
| [project.pbxproj](file:///Users/andy/EnglishCoach/EnglishCoach.xcodeproj/project.pbxproj) | 修改 | 註冊新檔案至編譯目標與測試目標。 |

---

## 三、自動化測試與建置驗證結果

### 1. 全單元測試套件執行結果
- **測試命令**：
  ```bash
  xcodebuild test -project EnglishCoach.xcodeproj -scheme EnglishCoach -destination 'platform=iOS Simulator,name=iPhone 17' ONLY_ACTIVE_ARCH=YES
  ```
- **測試規模**：`356` 個測試（含既有多益聽力、閱讀 Phase 1~4、照片翻譯 OCR、語音翻譯及 Phase 5 商業化測試）。
- **測試結果**：
  ```
  Test Suite 'All tests' passed at 2026-11-28 02:49:52.484.
  Executed 356 tests, with 0 failures (0 unexpected) in 41.989 seconds.
  ** TEST SUCCEEDED **
  ```

### 2. iOS Generic Release Build 驗證結果
- **建置命令**：
  ```bash
  xcodebuild build -project EnglishCoach.xcodeproj -scheme EnglishCoach -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO
  ```
- **建置結果**：
  ```
  ** BUILD SUCCEEDED **
  ```

---

## 四、合規檢核總結

1. **定價嚴格性**：月訂閱 NT$99、年訂閱 NT$490 符合 App Store 定價規範，以 StoreKit 2 價格動態呈現，年訂閱為 Paywall 預設主推。
2. **多益閱讀 1 題共享池**：確認 Part 5、6、7 合併共用 1 題每日額度，完全符合 Phase 5 產品規格，未產生各 Part 各 1 題的分裂現象。
3. **拍照翻譯安全保護**：失敗、取消、重複 Job ID 皆不扣額度，完全確保免費用戶權益。
4. **專案保護**：未執行任何 Git Commit、Push、Reset 或 Clean，所有未提交修改均完好無損。
