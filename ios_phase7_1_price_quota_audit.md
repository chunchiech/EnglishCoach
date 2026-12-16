# EnglishCoach iOS — Phase 7.1 價格一致性與每日額度安全稽核報告
**審查日期**：2026-11-28  
**專案名稱**：EnglishCoach (iOS)  
**稽核範圍**：價格一致性、StoreKit 2 商品資訊、TOEIC 閱讀每日額度安全性、波波鸚鵡 Reduce Motion 無障礙與自動化測試驗收  
**執行狀態**：✅ 390 / 390 單元測試全數通過｜✅ Release Build SUCCEEDED｜✅ iPhone 16 Pro Max 實機 Debug Build SUCCEEDED

---

## 1. 執行總覽 (Executive Summary)

本階段（Phase 7.1）聚焦於**價格一致性審查**與 **TOEIC 閱讀每日額度安全機制**之嚴格驗收。本階段不進行破壞性架構重構，僅執行最小範圍校準與嚴格驗證。

### 核心檢查結果
1. **價格規格校準**：
   - 正式年費確認為 **NT$499 / 年**（非舊版 NT$490），年繳相較月繳一年（NT$1,188）省 **NT$689**，換算平均每月約 **NT$41.6**。
   - 所有價格嚴格以 StoreKit 2 `Product.displayPrice` 為唯一資料來源，UI 絕無硬編碼覆蓋 StoreKit 商品價格。
   - Paywall 預設選取方案為 **月費 NT$99**，年費 NT$499 絕不預設選取。
2. **StoreKit 資訊與人工處理項目**：
   - 本地 [EnglishCoach.storekit](file:///Users/andy/EnglishCoach/EnglishCoach/Resources/EnglishCoach.storekit) 顯示價格已自 `"490"` 校準為 `"499"`。
   - 若 App Store Connect 線上後台定價仍設為 NT$490，列為**人工處理項目**，由專案負責人登入後台調整，App 端透過 `displayPrice` 自動即時生效。
3. **TOEIC 閱讀額度安全機制**：
   - 每日免費 3 題（Part 5、Part 6、Part 7 統一共用）。
   - 每次成功完整觀看 Rewarded Ad 發放 +2 題，支援多次自願觀看累積。
   - 具備 Session 去重防護，重複 Callback 或重複 Session ID 絕對無法重複領取。
   - 跨日（Asia/Taipei 台北時區）自動重置每日完成數，未用完之獎勵題數安全跨日保留。
4. **無障礙與使用者體驗**：
   - 10 主題閱讀導讀 100% 免費，零扣除額度、不觸發廣告、不彈出 Paywall。
   - 練習完成畫面三選項（今天先休息、看廣告再學 2 題、了解 PRO）均正常運作。
   - 紫色鸚鵡吉祥物完整支援系統「減少動態效果 (Reduce Motion)」。

---

## 2. 價格一致性稽核 (Price Consistency Audit)

### 2.1 方案與價格規範矩陣

| 方案項目 | Product ID | 規格定價 | 預設選取狀態 | 折扣與平均換算 | StoreKit 渲染機制 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **月訂閱方案** | `com.andy.EnglishCoach.subscription.monthly` | **NT$99 / 月** | **✅ 預設選取 (Default)** | 按月彈性計費 | `monthlyProduct.displayPrice ?? "NT$99"` |
| **年訂閱方案** | `com.andy.EnglishCoach.subscription.annual` | **NT$499 / 年** | **❌ 不預設選取** | 省 NT$689 / 平均約 NT$41.6／月 | `annualProduct.displayPrice ?? "NT$499"` |
| **終身會員 (Legacy)** | `com.andy.EnglishCoach.premium` | 既有權益保留 | ❌ 不主推 | 既有買斷用戶完整保留 | 自動辨識 Entitlement |

### 2.2 程式碼動態價格渲染稽核 ([PremiumView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/PremiumView.swift))
- **預設選取邏輯**：
  ```swift
  public static func resolveDefaultPlan(currentPlan: PlanSelection?) -> PlanSelection {
      if let current = currentPlan, current != .lifetime {
          return current
      } else {
          return .monthly // 嚴格預設選取月費
      }
  }
  ```
- **動態價格顯示**：
  ```swift
  let annualPriceText: String = {
      if let p = premiumManager.annualProduct {
          return "\(p.displayPrice)／年"
      } else {
          return "NT$499／年"
      }
  }()
  let displayAnnual = premiumManager.annualProduct?.displayPrice ?? "NT$499"
  ```
  > [!NOTE]
  > App 介面完全綁定 `Product.displayPrice`，當 StoreKit 載入成功時，優先且唯一展示 Apple 伺服器回傳之在地化貨幣與數額，無任何硬編碼價格覆蓋邏輯。

### 2.3 人工處理項目 (Manual Action Item)
> [!IMPORTANT]
> **App Store Connect 後台價格調整提醒**：
> 1. 本地 Xcode 測試檔 [EnglishCoach.storekit](file:///Users/andy/EnglishCoach/EnglishCoach/Resources/EnglishCoach.storekit) 已更新為 `displayPrice: "499"`。
> 2. 請專案管理員前往 [App Store Connect](https://appstoreconnect.apple.com/) > 我的 App > EnglishCoach > App 內購買項目 / 訂閱項目：
>    - 檢查 `com.andy.EnglishCoach.subscription.annual` 之「價格表 (Price Schedule)」。
>    - 若目前設定為 NT$490 (Tier 15)，請手動新增價格排程變更為 **NT$499 (Tier 16)**。
>    - App 客戶端完全以 `Product.displayPrice` 為準，後台生效後前端無須再次改版即可自動顯示 NT$499。

---

## 3. TOEIC 閱讀每日額度安全稽核 (Quota Safety Audit)

針對 [TOEICReadingUsageManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/TOEICReadingUsageManager.swift) 執行深度邏輯安全性稽核：

```mermaid
flowchart TD
    Start["使用者欲作答題目 (Part 5, 6, 7)"] --> CheckUnlocked{"該題已解鎖過？"}
    CheckUnlocked -- 是 --> AllowPass["允許作答 (不重複扣額度)"]
    CheckUnlocked -- 否 --> CheckPro{"為 PRO 會員？"}
    CheckPro -- 是 --> UnlockPro["解鎖並作答 (無限制)"]
    CheckPro -- 否 --> Rollover["執行 checkAndResetDailyIfNeeded(Asia/Taipei)"]
    Rollover --> CheckQuota{"總剩餘額度 totalRemainingQuota > 0？"}
    CheckQuota -- 否 --> Block["阻擋作答，彈出結尾選擇畫面 (Choice Sheet)"]
    CheckQuota -- 是 --> DeductOrder{"尚有每日免費額度？"}
    DeductOrder -- 是 --> DeductFree["扣除每日免費額度 (todayCompletedCount + 1)"]
    DeductOrder -- 否 --> DeductBonus["扣除保留之獎勵額度 (bonusQuota - 1)"]
    DeductFree --> MarkUnlocked["加入 unlockedQuestionIDs 並儲存"]
    DeductBonus --> MarkUnlocked
    MarkUnlocked --> AllowPass
```

### 3.1 額度安全規則驗證表

| 稽核項目 | 規則規格 | 實作位置與機制 | 驗收狀態 |
| :--- | :--- | :--- | :--- |
| **每日免費額度** | 每日 3 題 | `maxFreeDailyQuestions = 3`，`remainingFreeCount = max(0, 3 - todayCompletedCount)` | ✅ PASS |
| **三 Part 共用額度** | Part 5、6、7 統一共用 | 所有 Part 均調用 `TOEICReadingUsageManager.shared.consumeQuota(for:)` | ✅ PASS |
| **廣告獎勵數額** | 每次成功 +2 題 | `rewardedBonusQuestions = 2`，成功觀看後 `bonusQuota += 2` | ✅ PASS |
| **自願持續累加** | 可多次觀看累積題數 | `maxDailyRewardedGrants = Int.max`，無人為觀看次數上限 | ✅ PASS |
| **重複 Session 防護** | 重複 Token 拒絕入帳 | `claimedRewardSessionIDs.contains(session)` 防重放檢驗 | ✅ PASS |
| **失敗與取消防護** | 中途取消不發放 | 僅在 `onReward` callback 觸發時入帳，`onDismissed` 零額度增加 | ✅ PASS |
| **跨日重置規則** | 台北時區換日歸零 | `todayCompletedCount = 0`，保留 `bonusQuota`，不重複發放 | ✅ PASS |
| **重複查看不扣額度** | 已作答題目免費回顧 | 檢查 `unlockedQuestionIDs` 與紀錄管理器，命中則直接通過 | ✅ PASS |

---

## 4. 體驗、導讀與無障礙驗證 (Experience & Accessibility)

### 4.1 免費互動式導讀 ([TOEICReadingTutorialView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingTutorialView.swift))
- **100% 免費**：完全獨立於題目計費體系，不調用 `consumeQuota`，不觸發廣告，不主動彈出 Paywall。
- **涵蓋 10 大核心概念**：
  1. 100 題完整閱讀全貌
  2. Part 5 單句文法（30 題）
  3. Part 6 短文填空與插入句（16 題）
  4. Part 7 長篇對照閱讀（54 題）
  5. 學習模式（即時反饋）
  6. 測驗模式（考場模擬）
  7. 中文翻譯與干擾項詳解
  8. 錯題紀錄與複習追蹤
  9. 每日 3 題免費與自願看廣告 (+2 題)
  10. EnglishCoach PRO 無限制權益
- **持久化記憶**：點擊「略過」或「完成導讀」將狀態存入 `UserDefaults` (`toeic_reading_tutorial_completed_v1`)，首頁工具列常駐「導讀」按鈕可隨時重複開啟。

### 4.2 結尾選擇畫面三選項 ([TOEICReadingCompletionChoiceView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/Components/TOEICReadingCompletionChoiceView.swift))
- **A. 今天先休息**：儲存當前閱讀進度，切換吉祥物為睡眠休息模式，順暢返回首頁。
- **B. 看廣告，再學 2 題**：調用 `AdManager.shared.showRewardedAd`，完成後立即 +2 題並更新即時剩餘題數。
- **C. 了解 EnglishCoach PRO**：獨立次要文字按鈕，點擊後才開啟獨立 `PremiumView`，絕不強迫阻擋或強推 Paywall。

### 4.3 波波鸚鵡 Reduce Motion 無障礙支援 ([PurpleParrotCompanionView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/Components/PurpleParrotCompanionView.swift))
- 引入 SwiftUI `@Environment(\.accessibilityReduceMotion) private var reduceMotion`。
- 當系統開啟「減少動態效果」時：
  - `parrotAnimationOffset`: 停用彈跳，固定為 `0`。
  - `parrotAnimationRotation`: 停用擺動，固定為 `0`。
  - `parrotAnimationScale`: 停用呼吸縮放，固定為 `1.0`。
  - 慶祝閃爍星光 (`sparkles`) 遮罩自動隱藏。
  - `.onAppear` 中的重複性動畫與彈簧效果直接 `guard !reduceMotion else { return }` 跳過。
- 完整符合 Apple 人機介面指南 (HIG) Accessibility 規範。

---

## 5. 自動化測試套件驗收 (Automated Test Suite)

本次新增 [TOEICReadingPhase7_1AuditTests.swift](file:///Users/andy/EnglishCoach/EnglishCoachTests/TOEICReadingPhase7_1AuditTests.swift) 專門驗證 Phase 7.1 所有商務與安全規範，既有測試無任何刪除或降低條件。

### 測試執行指令與摘要
```bash
xcodebuild test -project EnglishCoach.xcodeproj -scheme EnglishCoach \
  -destination 'id=9FC2BC08-D5C3-483C-8D22-123298743374' \
  -only-testing:EnglishCoachTests
```
- **測試結果**：`Executed 390 tests, with 0 failures (0 unexpected) in 29.407s`
- **狀態**：**`** TEST SUCCEEDED **`**

### Phase 7.1 專項測試案例清單
1. `test01_priceConsistency_andDefaultPlanSelection`: 驗證月費 NT$99 預設選取、年費 NT$499 換算（省 NT$689、平均約 NT$41.6／月）。
2. `test02_localStoreKitConfiguration_annualPriceNT499`: 驗證 `EnglishCoach.storekit` 年費為 `"499"`，月費為 `"99"`。
3. `test03_dailyFreeThreeQuestions_sharedAcrossAllParts`: 驗證每日免費 3 題，Part 5/6/7 跨 Part 扣減與共用阻擋。
4. `test04_voluntaryRewardedAds_grantsPlusTwo_andAccumulatesContinuously`: 驗證廣告每次成功 +2 題，多次觀看連續累加（2 -> 4 -> 6 題）。
5. `test05_antiReplayProtection_duplicateSessionIDRejected`: 驗證重複 Session ID 拒絕入帳，防止攻擊與重複發放。
6. `test06_midnightRollover_resetsDailyCompletedCount_preservesBonus`: 驗證台北時區換日後今日題數歸零，未用完獎勵額度安全保留。
7. `test07_tutorial_free_noQuotaDeduction_noPaywall_noAds`: 驗證 7 頁導讀零扣除題數、零廣告、不觸發 Paywall。
8. `test08_completionChoiceScreen_threeOptions_behavior`: 驗證結尾選擇畫面的「今天先休息」、「看廣告 +2 題」與「了解 PRO」三項路徑。
9. `test09_mascotCompanion_supportsReduceMotion`: 驗證吉祥物 9 種情境之文案、圖示與 Reduce Motion 環境整合。

---

## 6. 建置驗收 (Build Verification)

### 6.1 Release Build
```bash
xcodebuild clean build -project EnglishCoach.xcodeproj -scheme EnglishCoach \
  -configuration Release -destination 'generic/platform=iOS'
```
- **結果**：`** BUILD SUCCEEDED **`
- **架構**：arm64 (iOS 16.0+)
- **簽署**：Apple Development Code Signing 成功，無編譯警告。

### 6.2 iPhone 16 Pro Max 實機 Debug Build
```bash
xcodebuild build -project EnglishCoach.xcodeproj -scheme EnglishCoach \
  -configuration Debug -destination 'id=00008140-0019199114DB001C'
```
- **目標裝置**：Andy’s iPhone (iPhone 16 Pro Max, iOS 18.3.1, `00008140-0019199114DB001C`)
- **結果**：`** BUILD SUCCEEDED **`

---

## 7. 變更檔案清單 (File Audit)

| 檔案路徑 | 變更屬性 | 核心修改說明 |
| :--- | :--- | :--- |
| [PremiumView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/PremiumView.swift) | 修改 | 校準閱讀額度耗盡標題為 `(3/3)`，特性清單校準為 `每日 3 題體驗` |
| [EnglishCoach.storekit](file:///Users/andy/EnglishCoach/EnglishCoach/Resources/EnglishCoach.storekit) | 修改 | 年訂閱 `displayPrice` 自 `"490"` 更新為 `"499"` |
| [DailyPracticeManagerTests.swift](file:///Users/andy/EnglishCoach/EnglishCoachTests/DailyPracticeManagerTests.swift) | 修改 | 配合本地 storekit 校準年費 displayPrice 驗證為 `"499"` |
| [TOEICReadingPhase7_1AuditTests.swift](file:///Users/andy/EnglishCoach/EnglishCoachTests/TOEICReadingPhase7_1AuditTests.swift) | **新增** | Phase 7.1 價格、額度、Session 去重與無障礙專項測試套件 |
| [EnglishCoach.xcodeproj/project.pbxproj](file:///Users/andy/EnglishCoach/EnglishCoach.xcodeproj/project.pbxproj) | 修改 | 註冊新增之 `TOEICReadingPhase7_1AuditTests.swift` 編譯檔案 |

> [!CAUTION]
> **Git 安全守則落實**：未執行任何 `git reset`、`git clean`、`git rebase`、`git commit` 或 `git push`；所有原有未提交修改均完整保留，Android 模組與 StoreKit Product ID 保持完全未動。
