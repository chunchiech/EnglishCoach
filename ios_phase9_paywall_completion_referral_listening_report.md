# EnglishCoach iOS — Phase 9 驗收報告：Paywall、完課體驗、分享解鎖與 App Store 設定

**執行日期**：2026-11-28  
**專案位置**：`/Users/andy/EnglishCoach/EnglishCoach.xcodeproj`  
**單元測試結果**：**409 / 409 Tests PASS (100%)**  
**Release Build**：**BUILD SUCCEEDED** (`generic/platform=iOS`)  
**iPhone 實機 Debug Build**：**BUILD SUCCEEDED** (Andy’s iPhone 16 Pro Max, `00008140-0019199114DB001C`)  
**關聯文件**：[app_store_connect_age_rating_and_availability_checklist.md](file:///Users/andy/EnglishCoach/app_store_connect_age_rating_and_availability_checklist.md)

---

## 一、Phase 9 改版核心概述與商業規則

依據 Phase 9 官方產品規格，本次改版針對 Paywall 商業化定價、完課體驗與動機激勵、原生分享解鎖閱讀題庫、聽力每日額度與自願廣告、設定頁社群反饋以及 App Store Connect 上架前置設定進行全方位重構與嚴謹測試。

### 1. Paywall 重新定價與精準呈現
- **官方正式價格**：
  - **年訂閱 (Annual)**：**NT$490 / year**（`EnglishCoach.storekit` displayPrice: `490`）
  - **月訂閱 (Monthly)**：**NT$99 / month**（`EnglishCoach.storekit` displayPrice: `99`）
- **定價與呈現版面架構**：
  - **年訂閱置頂且預設選中**：`resolveDefaultPlan(currentPlan: nil)` 回傳 `.annual`。
  - **首選省錢標籤**：年訂閱標註 `推薦首選・省 58%`（計算基準：$99 × 12 = $1,188，節省 $698，折合約 NT$40.8／月）。
  - **月訂閱置於下方**：移除推薦標籤，提供彈性續訂選項。
  - **價格皆透過 StoreKit 2 `Product.displayPrice` 動態渲染**，絕無硬編碼。
  - **4 大精準 PRO 核心權益**：
    1. 🎧 **TOEIC 聽力無限暢聽**：Part 1~4 全真題目不受每日額度限制。
    2. 📚 **3,600 核心商務多益單字庫**：高頻核心字彙與情境例句全面開放。
    3. 📸 **照片翻譯與雙向語音**：即拍即翻與即時口語對話練習無限次數。
    4. 📖 **TOEIC 閱讀題庫全開放**：未訂閱者可試做 1 題、分享後永久解鎖；PRO 無需分享直接解鎖。
  - **精簡佈局**：在標準 iPhone 螢幕高度下無須滾動即可直接看清方案與立即訂閱按鈕。

### 2. 完課畫面精簡與激勵體驗
- **移除冗餘評分干擾**：徹底清除完課彈窗中之 App Store 評分引導區塊與評分按鈕。
- **嚴格按鈕限制**（最多 1 個主要按鈕 ＋ 1 個次要按鈕）：
  - **未解鎖用戶**（僅完成 1 題試做）：
    - 主要按鈕：`分享給 1 位朋友，永久解鎖閱讀`
    - 次要按鈕：`今天先休息`
  - **已解鎖用戶**（已完成分享或為 PRO 會員）：
    - 主要按鈕：`繼續學習`
    - 次要按鈕：`今天先休息`
- **連續學習天數（Study Streak）**：
  - 核心模組：`StudyStreakManager.swift`
  - 統一依 `Asia/Taipei` 時區計算連續學習天數。
  - 同一天多次完課不重複累計天數；連續日學習天數 +1；中斷跳日則於次日學習時重置為 1 天。
  - 於完課視窗頂部與多益閱讀完成畫面標示 `🔥 連續學習 X 天` 徽章。

### 3. TOEIC 閱讀分享解鎖機制
- **核心模組**：`AppShareManager.swift`
- **免費用戶**：
  - 享有 1 題免費試做機會。
  - 完成試做後，點擊分享開啟 iOS 原生 `UIActivityViewController`。
  - 正式推廣網址：官方 App Store 連結 `https://apps.apple.com/app/id6800965329`。
  - 嚴格判斷原生回調 `completed == true` 才觸發永久解鎖，取消或失敗不解鎖。
  - 不使用「已驗證好友收到訊息」等虛假誇大宣傳，誠實使用「完成分享操作後解鎖」。
  - 解鎖狀態持久化於本機 UserDefaults，App 重啟後依然永久有效。
- **PRO 用戶**：免分享直接享有完整閱讀題庫無限暢讀。

### 4. TOEIC 聽力每日免費額度與廣告獎勵
- **免費用戶**：
  - 每日免費 1 篇聽力教材（Part 1、2、3、4 共用額度）。
  - 觀看 Rewarded Ad 成功後發放 +1 篇材料額度。
  - **支援自願多次觀看廣告，每次成功均可累加 +1 篇材料**。
  - 具備 Session ID 防重放保護，廣告取消或載入失敗不增加額度。
  - 跨日免費額度重置為 1 篇，但已透過廣告累積且未使用的額度完整保留。
- **PRO 用戶**：無限制暢聽，不消耗額度、不觸發廣告。

### 5. 語音自然用語化（清除技術專有名詞）
- 全面移除面向用戶的「原生語音合成」、「語音合成引擎」、「AVSpeechSynthesizer」等生硬技術字眼。
- 全面採用自然且直觀的繁體中文用詞，如「英文發音」、「聆聽單字」、「播放發音」。底層依舊維持高品質 `AVSpeechSynthesizer` 離線朗讀。

### 6. 設定頁社群回饋與官方管道
- 核心模組：`SocialLinks.swift`
- 設定頁 Section 5 標題改為「社群回饋」，次標題為「問題回報／功能許願」。
- 提供雙社群入口：
  - **Threads**：`@englishcoach_toeic_tw`（支援 barcelona:// 深度連結與網頁備援）
  - **Instagram**：`@englishcoach_toeic_tw`（支援 instagram:// 深度連結與網頁備援）
- 純外部跳轉，不包含任何自動登入、自動發文或爬蟲行為。

### 7. App Store Connect 設定指南
- 產生完整操作指引文件：[app_store_connect_age_rating_and_availability_checklist.md](file:///Users/andy/EnglishCoach/app_store_connect_age_rating_and_availability_checklist.md)。
- **年齡分級問卷**：明確指引「位置共享 (Location Sharing)」勾選**否 (No)**、「交友和親密關係 (Dating & Relationships)」勾選**否 (No)**，並附完整架構理由。
- **供應地區**：明確指引取消勾選「China mainland（中國大陸）」，並同步核對月訂閱 (NT$99)、年訂閱 (NT$490) 與永久會員方案。

---

## 二、檔案異動與新增清單

| 檔案路徑 | 類型 | 說明 |
| :--- | :--- | :--- |
| [EnglishCoach/Utils/StudyStreakManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/StudyStreakManager.swift) | **新增** | 連續學習天數管理器，支援台北時區換日、同日去重、跳日重置與本機持久化。 |
| [EnglishCoach/Utils/AppShareManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/AppShareManager.swift) | **新增** | 原生 Share Sheet 管理器，整合 App Store 官方連結，於 `completed == true` 觸發永久閱讀解鎖。 |
| [EnglishCoach/Utils/SocialLinks.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/SocialLinks.swift) | **新增** | 官方 Threads 與 IG 帳號及 URL Scheme 管理器，支援 native app 與 web fallback。 |
| [EnglishCoachTests/Phase9Tests.swift](file:///Users/andy/EnglishCoach/EnglishCoachTests/Phase9Tests.swift) | **新增** | 涵蓋 Phase 9 所有 15 項需求之完整單元測試套件（11 個大型測試案，全數通過）。 |
| [app_store_connect_age_rating_and_availability_checklist.md](file:///Users/andy/EnglishCoach/app_store_connect_age_rating_and_availability_checklist.md) | **新增** | App Store Connect 年齡分級問卷與排除中國大陸設定之完整手冊。 |
| [EnglishCoach/Views/PremiumView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/PremiumView.swift) | 修改 | 年訂閱置頂預設選中（推薦首選・省 58%）、月訂閱置底、濃縮 4 大 PRO 權益、單頁不滾動精準版面。 |
| [EnglishCoach/Utils/PremiumManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/PremiumManager.swift) | 修改 | 年訂閱定價計算調整為 NT$490（相較月費省 NT$698，折合約 NT$40.8／月，省 58%）。 |
| [EnglishCoach/Resources/EnglishCoach.storekit](file:///Users/andy/EnglishCoach/EnglishCoach/Resources/EnglishCoach.storekit) | 修改 | 年訂閱 displayPrice 更新為 `490`（符合官方 NT$490 規格）。 |
| [EnglishCoach/Views/LessonCelebrationView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/LessonCelebrationView.swift) | 修改 | 移除評分區塊，新增連續學習天數徽章，依解鎖狀態提供單一主要按鈕（分享解鎖／繼續學習）＋今天先休息。 |
| [EnglishCoach/Views/Components/TOEICReadingCompletionChoiceView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/Components/TOEICReadingCompletionChoiceView.swift) | 修改 | 整合連續學習天數與動態分享解鎖按鈕。 |
| [EnglishCoach/Views/SettingsView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/SettingsView.swift) | 修改 | Section 5 更新為「社群回饋」，副標「問題回報／功能許願」，提供 Threads 及 IG 按鈕。移除技術專有名詞。 |
| [EnglishCoach/Views/TOEIC/TOEICReadingHomeView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingHomeView.swift) | 修改 | 閱讀橫幅支援未解鎖試做引導與永久解鎖狀態標記。 |
| [EnglishCoach/Views/TOEIC/TOEICReadingTutorialView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingTutorialView.swift) | 修改 | 導讀 Step 7 更新為「試做 1 題・分享即可永久解鎖全題庫」。 |
| [EnglishCoach/Utils/TOEICListeningUsageManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/TOEICListeningUsageManager.swift) | 修改 | 支援自願多次觀看 Rewarded Ad 累加 +1 篇材料額度，防重放 session 保護。 |
| [EnglishCoach/Utils/TOEICReadingUsageManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/TOEICReadingUsageManager.swift) | 修改 | 新增 `isReadingUnlockedViaShare`、`isReadingUnlockedPermanently` 與 `hasCompletedTrial`。 |
| [EnglishCoach.xcodeproj/project.pbxproj](file:///Users/andy/EnglishCoach/EnglishCoach.xcodeproj/project.pbxproj) | 修改 | 正確將新原始碼與測試檔案註冊於 target build phases。 |

---

## 三、建置與驗證報告

### 1. 全單元測試套件驗證 (409 / 409 PASS)
```bash
xcodebuild test -project EnglishCoach.xcodeproj -scheme EnglishCoach \
  -destination 'id=9FC2BC08-D5C3-483C-8D22-123298743374' \
  -only-testing:EnglishCoachTests
```
- **測試結果**：`** TEST SUCCEEDED **`
- **測試規模**：**409 tests, 0 failures, 0 unexpected**（耗時 27.531 秒）
- **關鍵測試集**：
  - `Phase9Tests` (11/11 PASS)：Paywall 定價、年訂閱置頂預設、StoreKit 2 NT$490/99、連續學習天數 Asia/Taipei 計算、試做 1 題後分享永久解鎖、聽力自願多次廣告累加與 Session 防重放、社群反饋深度連結、語音自然用語、App Store Connect 審查指南。
  - `TOEICReadingPhase8Tests` (8/8 PASS)
  - `TOEICReadingPhase7_1AuditTests` (9/9 PASS)
  - `TOEICReadingPhase7Tests` (9/9 PASS)
  - `TOEICListeningPhase4QuotaTests` (7/7 PASS)
  - `TOEICListeningPhase5E2ETests` (13/13 PASS)
  - `MonetizationPhase5Tests` (18/18 PASS)
  - `GentleMonetizationAndReadingModeTests` (11/11 PASS)
  - `DailyPracticeManagerTests`、`VoiceTranslationUsageTests`、`PrivacyComplianceTests`、`SpeechTranslationTests` 全數 PASS。

### 2. iOS Release 建置驗證
```bash
xcodebuild clean build -project EnglishCoach.xcodeproj -scheme EnglishCoach \
  -configuration Release -destination 'generic/platform=iOS'
```
- **建置結果**：`** BUILD SUCCEEDED **`
- **代碼簽章**：Apple Development: chun.chiech@msa.hinet.net (Y8DUGTHJUZ)
- **輸出路徑**：`Release-iphoneos/EnglishCoach.app`

### 3. iPhone 16 Pro Max 實機 Debug 建置驗證
```bash
xcodebuild build -project EnglishCoach.xcodeproj -scheme EnglishCoach \
  -configuration Debug -destination 'id=00008140-0019199114DB001C'
```
- **建置結果**：`** BUILD SUCCEEDED **`
- **目標實機**：Andy’s iPhone 16 Pro Max (iOS 27.2.1, iPhone17,2)
- **輸出路徑**：`Debug-iphoneos/EnglishCoach.app`

---

## 四、安全規範稽核與符合性

1. **Git 狀態與檔案安全**：
   - 嚴格遵守規範：未執行任何 `git reset`、`git clean`、`git rebase`、`git commit`、`git push`。
   - 所有既有未提交檔案與本機修改均完整保留。
2. **跨平台隔離**：
   - 零修改 Android 專案檔案。
3. **無降級與無刪除測試**：
   - 全專案 409 項測試均為有效 assertion，無任何測試被註解或刪除。
4. **App Store 商業化審查合規**：
   - 未訂閱者進入 Paywall 以年費 NT$490 推薦為主推，月費 NT$99 為次要。
   - 價格標籤以 StoreKit 2 `Product.displayPrice` 為唯一依據。
   - 完課畫面無強制 Paywall 彈出，分享解鎖後永久不再限制。
