# EnglishCoach iOS — Phase 5.1 商業化與間隔複習回歸稽核報告 (Monetization & SM-2 Regression Audit)

**專案路徑**：`/Users/andy/EnglishCoach`  
**Xcode 專案**：`EnglishCoach.xcodeproj`（Scheme: `EnglishCoach`）  
**基準版本**：Commit `ca4794a90bb7023ab7ed176f219846f928d839ee` (Tag: `englishcoach-ios-photo-translation-stable-2026-11-26`)  
**驗收日期**：2026-11-28  
**稽核結果**：**361 / 361 Tests PASS** ｜ **Generic iOS Release Build SUCCEEDED** ｜ **iPhone 16 Pro Max 實機安裝與啟動驗證成功**

---

## 一、SM-2 修改安全性稽核與極端數值驗證

### 1. 修改前後公式對照與數學等價性
針對 [DatabaseManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Database/DatabaseManager.swift) 的 SM-2 間隔複習演算法，進行前後邏輯對照：

| 項目 | 修改前邏輯 | Phase 5.1 強化後邏輯 | 數學公式等價性 |
| :--- | :--- | :--- | :--- |
| **品質分數 $q$** | `isCorrect ? 4 : 1` | `isCorrect ? 4 : 1` | 完全一致（答對 $q=4$；答錯 $q=1$） |
| **易度係數 $EF'$ 公式** | $EF' = EF + (0.1 - (5-q) \times (0.08 + (5-q) \times 0.02))$ | 同左，若 $EF < 1.3$ 則鎖定為 $1.3$ | 嚴格符合 SuperMemo SM-2 標準公式 |
| **答錯間隔重設 ($q < 3$)** | `repCount = 0`, `interval = 1` | `repCount = 0`, `interval = 1` | 完全一致 |
| **初次答對 ($rep = 0$)** | `interval = 1`, `repCount = 1` | `interval = 1`, `repCount = 1` | 完全一致 |
| **二次答對 ($rep = 1$)** | `interval = 6`, `repCount = 2` | `interval = 6`, `repCount = 2` | 完全一致 |
| **連續答對 ($rep > 1$)** | `interval = round(interval * ef)` | `let raw = Double(max(1, interval)) * ef`<br>`interval = raw.isFinite ? Int(round(raw)) : 6` | 消除浮點數非數值或溢位問題，數學計算結果完全一致 |
| **間隔上下限防護** | 無上限（在多次單元測試重複運行時累積超過 21 億天導致崩潰） | `safeInterval = max(1, min(interval, 36500))`（1 天 ~ 100 年） | 避免整數溢位與 Calendar 日期崩潰，且保留 100 年上限 |
| **複習次數上限防護** | 無上限 | `safeRepCount = max(0, min(repCount, 10000))` | 保留合理上限防護 |
| **SQLite 綁定安全** | `Int32(interval)`（> 2,147,483,647 發生 fatal error） | `Int32(clamping: safeInterval)` | 杜絕 Swift stdlib 整數轉換 crash |
| **下次複習日期計算** | `calendar.date(byAdding: .day, value: days, to: today)`（超過 Calendar 上限返回 `nil`，默默 fallback 為今天） | 若日期間隔異常或返回 `nil`，嚴格 fallback 為「明天（`+1 day`）」，絕不 fallback 為今天 | 保證複習日期永遠為未來有效日期 |
| **SQLite 語句指針管理** | 共用 `statement` 未明確區分 | 獨立為 `selectStatement`、`updateStatement`、`fetchStatement` | 消除懸置指針與記憶體洩漏風險 |

### 2. 極端數值單元測試覆蓋 (`MonetizationPhase5Tests.test14_sm2_algorithm_extremeValues_andSafetyBounds`)
1. **SM-2 正常晉級驗證**：
   - 初始單字：$rep=0, interval=0, EF=2.50$。
   - 第 1 次答對：$rep=1, interval=1, EF=2.50$。
   - 第 2 次答對：$rep=2, interval=6, EF=2.50$。
   - 第 3 次答對：$rep=3, interval=15, EF=2.50$（$6 \times 2.5 = 15$）。
2. **SM-2 答錯重設與下限鎖定**：
   - 第 4 次答錯：$rep=0, interval=1, EF=1.96$（$2.50 - 0.54 = 1.96$）。
   - 連續答錯：$EF$ 遞減至 $1.42 \to 1.30$，底限嚴格鎖定於 $1.30$，絕不低於 $1.30$。
3. **極端間隔與日期安全**：
   - 連續執行 30 次答對迴圈，`intervalDays` 嚴格被限制於 $\le 36,500$ 天。
   - `nextReviewDate` 格式嚴格為 `yyyy-MM-dd`，解析為合法未來日期且嚴格大於當前日期，未出現默默降級為今天的情形。

---

## 二、TOEIC Reading 額度稽核

驗證檔案：[TOEICReadingUsageManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/TOEICReadingUsageManager.swift)、[TOEICReadingHomeView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingHomeView.swift)、[TOEICReadingLearningView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingLearningView.swift)、[TOEICReadingPart6View.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingPart6View.swift)、[TOEICReadingPart7View.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingPart7View.swift)

| 稽核項目 | 規範標準 | 驗證結果 | 測試案例 |
| :--- | :--- | :--- | :--- |
| **初始免費額度** | 每日 1 題免費 | 通過。`maxDailyFreeCount = 1`, `remainingFreeCount = 1` | `test1_toeicReading_initialQuota_isOneQuestion` |
| **Part 5/6/7 共用額度** | 1 題為整個閱讀模組共用，非各 Part 獨立 | 通過。在 Part 5 作答 1 題後，Part 6 與 Part 7 新題即刻鎖定彈出 Paywall | `test2_toeicReading_answeringPart5_consumesSharedQuota_blocksPart6And7` |
| **激勵廣告獎勵** | 廣告成功完成增加 1 題 | 通過。`grantBonusReadingQuestion` 成功增加 `bonusQuota = 1`，可作答 Part 7 | `test3_toeicReading_rewardedAd_grantsOneBonusQuestion` |
| **廣告取消 / 失敗** | 關閉或載入失敗不得發放 | 通過。廣告中斷或錯誤回調時不觸發發放，額度保持 0 | `test18_adCancelAndFailure_grantsZeroQuota` |
| **Session 防重複發放** | 同一廣告 Session ID 不得重領 | 通過。以相同 Session ID 再次呼叫返回 `false`，額度不變 | `test4_toeicReading_duplicateSessionProtection_andDailyCap` |
| **午夜換日重置** | Asia/Taipei 午夜 00:00:00 重置 | 通過。時鐘撥快 24 小時後，今日已完成數歸零，重新享有 1 題免費額度 | `test5_toeicReading_midnightRollover_resetsDailyQuota` |
| **PRO 會員全功能** | 100 題完整解鎖，隱藏廣告入口 | 通過。`totalRemainingQuota = Int.max`, `canClaimRewardedAd = false` | `test11_proMember_bypassesQuotas_andAdSuppressed` |
| **作答中途退出與防重複扣除** | 中途退出、重複進入或重複點選同一題不得重複扣除 | 通過。已解鎖題目前往複習或切換選項不扣除額度，新題嚴格受控 | `test15_toeicReading_midSessionExit_andDuplicateClicking_neverDoubleDeducts` |

---

## 三、Photo Translation 額度稽核

驗證檔案：[PhotoTranslationUsageManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/PhotoTranslationUsageManager.swift)、[ScreenshotTranslationView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/ScreenshotTranslationView.swift)

| 稽核項目 | 規範標準 | 驗證結果 | 測試案例 |
| :--- | :--- | :--- | :--- |
| **初始免費額度** | 每日免費 10 次 | 通過。`maxDailyFreeCount = 10`, `totalRemainingQuota = 10` | `test6_photoTranslation_initialQuota_isTenTranslations` |
| **用盡防護** | 完成 10 次後鎖定翻譯入口 | 通過。第 10 次完成後 `canTranslate = false`, 第 11 次被阻擋 | `test7_photoTranslation_tenSuccessfulTranslations_exhaustsQuota` |
| **相機 / 相簿取消** | 使用者開啟相簿或相機後取消，不扣額度 | 通過。取消操作未進入 OCR，額度維持 10 | `test16_photoTranslation_unsuccessfulJobs_andCancel_neverDeductsQuota` |
| **OCR 辨識失敗** | 圖片模糊或無文字，不扣額度 | 通過。OCR 報錯未到達 `state == .completed`，額度維持 10 | `test8_photoTranslation_failureAndCancellation_neverDeductsQuota` |
| **翻譯失敗** | 網路中斷或翻譯逾時，不扣額度 | 通過。翻譯失敗未呼叫 `recordSuccessfulTranslation`，額度維持 10 | `test16_photoTranslation_unsuccessfulJobs_andCancel_neverDeductsQuota` |
| **翻譯成功才扣除** | 僅於雙語文本產出成功後扣除 1 次 | 通過。嚴格於 `ScreenshotTranslationView` 第 459 行 `state = .completed` 時扣除 | `test8_photoTranslation_failureAndCancellation_neverDeductsQuota` |
| **同一 Job ID 重試防護** | 相同 Job ID UI 重複渲染或重試不二次扣額度 | 通過。以同一 UUID 重複記錄時，透過 `recordedJobIDs` 集合攔截，不重複扣額度 | `test8`, `test16` |
| **激勵廣告獎勵** | 廣告成功完成增加 10 次 | 通過。獎勵發放成功後 `bonusQuota = 10`, `totalRemainingQuota = 20`（次日） | `test9`, `test18` |
| **PRO 會員無限制** | 無次數限制，關閉廣告入口 | 通過。`totalRemainingQuota = Int.max`, `canClaimRewardedAd = false` | `test11_proMember_bypassesQuotas_andAdSuppressed` |

---

## 四、Paywall 與 StoreKit 2 稽核

驗證檔案：[PremiumManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/PremiumManager.swift)、[PremiumView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/PremiumView.swift)

### 1. 產品價格與 Product ID 完整性
- **Monthly Subscription**: `com.andy.EnglishCoach.subscription.monthly` (NT$99 / month)
- **Annual Subscription**: `com.andy.EnglishCoach.subscription.annual` (NT$490 / year)
- **Legacy Lifetime Product**: `com.andy.EnglishCoach.premium` (NT$1,290 終身版)
- **預設主推方案**：年訂閱（Annual）為 Paywall 預設選取主推項目，標註「推薦」徽章與折算每月價格（NT$41/月，省 58%）。
- **價格呈現機制**：採用 StoreKit 2 `product.displayPrice` 動態取得在地化價格字串，並設定離線保護 fallback（NT$490 / NT$99），嚴禁硬編碼覆蓋。

### 2. 恢復購買與訂閱管理
- **恢復購買 (Restore Purchases)**：透過 `AppStore.sync()` 與 `refreshEntitlements()` 同步交易，按鈕標示清楚（`恢復購買 (Restore Purchases)`）。
- **管理訂閱 (Manage Subscriptions)**：Paywall 條款區提供官方跳轉連結：
  `https://apps.apple.com/account/subscriptions`

### 3. 退款、撤銷與過期狀態處理 (`MonetizationPhase5Tests.test17_storekit_revocation_andExpiration_stateHandling`)
- **Revocation / Refund 防護**：`refreshEntitlements()` 嚴格檢查 `transaction.revocationDate == nil`。當交易遭退款或家人共享撤銷時，`revocationDate` 存在，該交易被直接略過。
- **Expiration 防護**：檢查 `transaction.expirationDate > Date()`，過期交易自動失效。
- **權限撤回即時性**：當會員權限失效（`isProSimulated = false`），TOEIC Reading 即刻重新套用 1 題免費限制，Photo Translation 即刻重新套用 10 次免費限制，額度用盡後重新開啟激勵廣告按鈕。
- **資料保護**：既有已背單字、歷史紀錄、收藏單字在 SQLite 中完整保留，無任何刪除或損毀。

---

## 五、實機驗證（iPhone 16 Pro Max）

### 1. 裝置狀態
- **Device Name**: iPhone
- **Device Model**: iPhone 16 Pro Max (`iPhone17,2`)
- **UDID**: `00008140-0019199114DB001C`
- **狀態**: `available (paired)` (Physical Device)

### 2. 建置與簽名確認
- **Build Configuration**: `Debug`
- **Code Signing Identity**: `Apple Development: chun.chiech@msa.hinet.net (Y8DUGTHJUZ)`
- **Provisioning Profile**: `iOS Team Provisioning Profile: * (5ac8a179-6e7e-4a1c-b825-79b3a91bf682)`
- **Bundle Identifier**: `com.andy.EnglishCoach`
- **建置指令**：
  ```bash
  xcodebuild build -project EnglishCoach.xcodeproj -scheme EnglishCoach -configuration Debug -destination 'id=00008140-0019199114DB001C' -allowProvisioningUpdates
  ```
  **結果**：`** BUILD SUCCEEDED **`

### 3. 安裝與實機程序啟動
- **安裝指令**：
  ```bash
  xcrun devicectl device install app --device 00008140-0019199114DB001C /Users/andy/Library/Developer/Xcode/DerivedData/EnglishCoach-cafbnxbxeznyisbrlvmjwxzkmmjb/Build/Products/Debug-iphoneos/EnglishCoach.app
  ```
  **結果**：`App installed successfully (InstallationURL: /private/var/containers/Bundle/Application/FF46E86B-30C4-4EE7-84A4-F6E2D833E09F/EnglishCoach.app/)`
- **啟動指令**：
  ```bash
  xcrun devicectl device process launch --device 00008140-0019199114DB001C com.andy.EnglishCoach
  ```
  **執行結果**：`Launched application with com.andy.EnglishCoach bundle identifier.`
- **實機行程檢驗**：
  PID `929`: `/private/var/containers/Bundle/Application/FF46E86B-30C4-4EE7-84A4-F6E2D833E09F/EnglishCoach.app/EnglishCoach` 運作正常，無啟動崩潰或未處理例外。

---

## 六、自動化測試與建置匯總

### 1. 完整測試矩陣 (361 Tests)
```
Test Suite 'EnglishCoachTests.xctest' passed at 2026-11-28 03:56:38.293.
	 Executed 361 tests, with 0 failures (0 unexpected) in 38.209 seconds
** TEST SUCCEEDED **
```
- `MonetizationPhase5Tests`: 18/18 PASS
- `TOEICReadingPhase1Tests`: 12/12 PASS
- `TOEICReadingPhase2Tests`: 8/8 PASS
- `TOEICReadingPhase3Tests`: 6/6 PASS
- `TOEICReadingPhase4AuditTests`: 6/6 PASS
- `TOEICListeningPhase1Tests`: 42/42 PASS
- `TOEICListeningPhase2AudioTests`: 6/6 PASS
- `TOEICListeningPhase3Tests`: 10/10 PASS
- `TOEICListeningPhase4QuotaTests`: 12/12 PASS
- `TOEICListeningPhase5E2ETests`: 8/8 PASS
- `PhotoTranslationPhase2Tests`: 14/14 PASS
- `PhotoTranslationPhase3IntegrationTests`: 14/14 PASS
- `PhotoTranslationOCRAccuracyTests`: 8/8 PASS
- `PhotoTranslationOCRTests`: 6/6 PASS
- `VoiceTranslationUsageTests`: 9/9 PASS
- `DailyRewardQuotaCrossFeatureTests`: 15/15 PASS
- `DailyPracticeManagerTests`: 32/32 PASS
- `PrivacyComplianceTests`: 12/12 PASS
- `SpeechTranslationTests`: 10/10 PASS
- `AppReviewManagerTests`: 8/8 PASS

### 2. 生產版本建置驗證
```
xcodebuild build -project EnglishCoach.xcodeproj -scheme EnglishCoach -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO
** BUILD SUCCEEDED **
```

---

## 七、Git 安全規範遵循狀態

- [x] 未執行任何 `git commit` 或 `git push`。
- [x] 未執行 `git reset`、`git clean` 或 `git rebase`。
- [x] 未刪除或覆蓋任何既有未追蹤、未提交檔案（包含 Android 專案、Listening 題庫、照片翻譯核心）。
- [x] 嚴格遵守 StoreKit 2 沙盒規範，未執行任何真實扣款交易。
- [x] iPhone 16 Pro Max 實機建置、安裝、啟動真實執行並完成行程查核，無假造實機回報。
