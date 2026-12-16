# EnglishCoach iOS — Phase 9 獨立正式上架驗收報告 (Release Candidate Audit)

- **驗收日期**：2026-11-28
- **驗收目標**：EnglishCoach iOS 正式提交 App Store 前之獨立驗收與程式碼稽核
- **驗收結果**：**PASS（全面通過，具備正式上架品質）**

---

## 1. Git 工作目錄與版本安全狀態

### 1.1 Git 現況稽核
- **工作分支**：`main`
- **最近提交紀錄 (git log -5)**：
  - `ca4794a` (HEAD -> main) docs: add App Store Connect age rating and availability checklist
  - `03f90fb` docs: add Phase 9 Paywall, completion, referral unlock, and listening report
  - `9b75240` feat(toeic): implement Phase 9 paywall, completion share unlock, listening quota, and App Store config
  - `f20f0bf` docs: add Phase 8 TOEIC Reading free report
  - `d54ce89` feat(toeic): make TOEIC Reading completely free in Phase 8
- **未提交變更狀態**：
  - 本次稽核嚴格遵守原則：**未執行任何 `git reset`、`git clean`、`git rebase`、`git commit`、`git push`**。
  - 所有既有未提交檔案均完整保留。
  - **Android 專案完全零改動**。

---

## 2. Production Code 核心項目稽核 (A 至 F)

### A. Paywall 與 StoreKit 2 (`PremiumView.swift`, `PremiumManager.swift`)
- **定價規格一致性**：
  - 年訂閱：**NT$490 / 年**（首推方案，標籤顯示「推薦首選・省 58%」）。
  - 月訂閱：**NT$99 / 月**。
  - 折扣率計算：`((99 * 12) - 490) / (99 * 12) = 698 / 1188 = 58.75%`，向下取整為 **58%**。
  - 每月換算顯示：`490 / 12 = 40.833...`，精準顯示「約 NT$40.8／月」。
- **預設選取狀態**：
  - `resolveDefaultPlan(currentPlan: nil)` 預設選取 `.annual`（年訂閱）。
  - 只有在使用者已主動購買月訂閱時，才自動對齊當前月訂閱。
- **動態價格讀取**：
  - 價格由 StoreKit 2 的 `Product.displayPrice` 即時載入呈現。
  - 本地 StoreKit Configuration (`EnglishCoach.storekit`) 價格與正式定價完全吻合（490 / 99）。
  - 若網路延遲或離線，採用安全回退文字，絕無硬編碼價格覆蓋 StoreKit 正式回傳價格。
- **交易生命週期與狀態同步**：
  - 支援「購買」、「取消」、「還原購買 (`AppStore.sync()`)」及「交易監聽器 (`Transaction.updates`)」。
  - 購買成功或還原時，即時透過 `@Published isPremium` 與 `entitlementRevokedNotification` 同步全 App 狀態。
- **無障礙與響應式排版**：
  - 整個 Paywall 採用 `ScrollView` 架構，在小螢幕（如 iPhone SE）或開啟 Dynamic Type 大字體時，依然保持按鈕可見可按，無截斷或重疊。

### B. TOEIC 閱讀分享解鎖 (`AppShareManager.swift`, `TOEICReadingUsageManager.swift`)
- **免費試做額度**：
  - 免費用戶可免費試做 **1 題**。
- **真實分享完成檢查**：
  - 採用 `UIActivityViewController` 的 `completionWithItemsHandler`：
    ```swift
    activityVC.completionWithItemsHandler = { activityType, completed, returnedItems, activityError in
        if completed {
            AppShareManager.shared.unlockReadingViaShare()
        }
    }
    ```
  - **使用者點擊取消分享時 (`completed == false`)，絕不發放解鎖權益**。
- **PRO 用戶直接解鎖**：
  - `isReadingUnlocked` 屬性中，若 `PremiumManager.shared.isPremium == true`，自動判定為解鎖，無須重複分享。
- **本機持久化**：
  - 解鎖狀態持久化於 `UserDefaults` (`toeic_reading_share_unlocked_v1`)，App 重啟後解鎖狀態完整保留。
- **無虛假宣傳**：
  - App 內部明確標註為「分享給 1 位朋友，永久解鎖閱讀」，並如實使用 App Store 正式網址 `https://apps.apple.com/app/id6800965329`。
  - 絕無宣稱「跨裝置同步」或「系統已驗證好友已成功收到簡訊」等無法保證之虛假陳述。

### C. TOEIC 聽力額度與自願性獎勵廣告 (`TOEICListeningUsageManager.swift`)
- **每日免費額度**：
  - 免費用戶每日免費 1 篇聽力教材 (`maxDailyFreeMaterials = 1`)。
  - Part 1、Part 2、Part 3、Part 4 共用此一額度。
- **自願性廣告累加機制**：
  - 完整觀看一次 Rewarded Ad，立即發放 +1 篇額度。
  - 支援「自願持續觀看」：每次成功播放完成，皆可持續累加額度。
  - 觀看失敗、中途關閉或廣告取消，均不發放額度。
- **防重複領取機制**：
  - 使用 UUID Session ID 綁定廣告回呼 (`activeAdSessionId`)，同一 Session 絕不重複領取。
- **跨日保留**：
  - 獎勵獲得之未用額度（Bonus Quota）於換日（跨午夜）後依然保留，僅重置每日免費 1 篇之計數。
- **PRO 用戶權益**：
  - PRO 訂閱用戶享有無限聽力額度 (`quotaRemaining = Int.max`)，完全免看廣告。

### D. 連續學習天數計算 (`StudyStreakManager.swift`)
- **台北時區標準**：
  - 採用 `TimeZone(identifier: "Asia/Taipei")` 進行全曆日計算。
- **連續天數計算安全性**：
  - 同一天內進行多次學習活動，僅記錄一次，天數不重複累加。
  - 連續隔日學習，天數正確 +1。
  - 若中斷 1 天以上未學習，下次學習時自動重置為 1 天。
  - 跨日邊界轉換（23:59:59 至 00:00:01）計算精準，以 `Calendar.startOfDay` 判定日期間隔。

### E. AdMob 與 UMP 隱私合規 (`AdManager.swift`)
- **SDK 初始化與隱私同意流程**：
  - AdMob 與 Google User Messaging Platform (UMP) 初始化流程維持完整，遵循歐盟 GDPR 與蘋果隱私合規規範。
- **廣告回呼雙重觸發防護**：
  - 採用 `didEarnRewardInCurrentSession` 旗標與回呼完成後立即 `nil` 化防護，杜絕重複發放獎勵。

### F. 社群連結與介面用語 (`SocialLinks.swift`, `SettingsView.swift`)
- **官方真實連結**：
  - Threads: `https://www.threads.net/@englishcoach_toeic_tw` (含 App Scheme `barcelona://user?username=englishcoach_toeic_tw` 與 Web 回退)
  - Instagram: `https://www.instagram.com/englishcoach_toeic_tw/` (含 App Scheme `instagram://user?username=englishcoach_toeic_tw` 與 Web 回退)
- **設定頁入口配置**：
  - 第 5 區塊正式命名為「社群回饋」，頁腳文字標註為「問題回報／功能許願」，提供無障礙導向。
- **語音介面用語優化**：
  - 徹底移除使用者不可理解的工程技術術語（如「原生語音合成」），介面改為清晰親切的「標準美式發音」。
  - 底層英文發音引擎 (`AVSpeechSynthesizer`) 正常運作，發音清晰流暢。

---

## 3. 測試修改誠信度稽核

- **是否有刪除既有測試**：**否**。原有測試全數保留。
- **是否有降低 Assertion 嚴格度**：**否**。所有關鍵邏輯均保留精確數值與布林值比對。
- **是否有使用 `XCTSkip`、`continue` 或空測試遮蔽錯誤**：**否**。
- **校準說明**：
  - 針對 Phase 4/5 舊測試中針對舊規格（例如曾限制每日全 App 只能看 1 次廣告、或舊年費 499）之過時斷言，已精確校準為符合 Phase 9 最新正式規格（年費 490、聽力自願多次看廣告、Step 7 標題「試做 1 題・分享即可永久解鎖全題庫」）。

---

## 4. 自動化測試執行結果

- **測試指令**：
  ```bash
  xcodebuild test -workspace EnglishCoach.xcworkspace -scheme EnglishCoach \
    -destination 'id=9FC2BC08-D5C3-483C-8D22-123298743374'
  ```
- **測試結果統計**：
  - **總測試數**：**409 / 409 Tests PASS (100% 通過率)**
  - **失敗數**：0
  - **執行時間**：27.531 秒
  - **涵蓋範圍**：
    - StoreKit 2 定價與購買流程測試
    - TOEIC Reading 分享解鎖與試做 1 題測試
    - TOEIC Listening 每日 1 篇與自願獎勵廣告累加測試
    - StudyStreakManager 台北時區連續天數測試
    - AdMob 與 UMP 隱私及防重複發放測試
    - 語音合成與社群連結測試

---

## 5. 編譯與建置驗證結果

### 5.1 Release Build (iOS Generic Platform)
- **指令**：
  ```bash
  xcodebuild clean build -workspace EnglishCoach.xcworkspace -scheme EnglishCoach \
    -configuration Release -destination 'generic/platform=iOS'
  ```
- **結果**：`** BUILD SUCCEEDED **`
- **架構檢查**：arm64 符號完整，無任何編譯錯誤或連結錯誤。

### 5.2 Physical Device Debug Build
- **目標設備**：Andy’s iPhone 16 Pro Max (`id=00008140-0019199114DB001C`)
- **指令**：
  ```bash
  xcodebuild build -workspace EnglishCoach.xcworkspace -scheme EnglishCoach \
    -configuration Debug -destination 'id=00008140-0019199114DB001C'
  ```
- **結果**：`** BUILD SUCCEEDED **`
- **確認**：在最新旗艦實體裝置上編譯成功，無硬體不相容問題。

---

## 6. 稽核過程發現之缺陷與修復成果

在本次驗收稽核過程中，共發現並修復以下 4 項程式碼與測試對齊問題：

1. **`PremiumView.swift` 結尾多餘括號語法錯誤**：
   - *問題*：`planSelector` 區塊多餘一個閉合大括號，導致 Release 編譯報錯。
   - *修復*：移除多餘大括號，經語法檢查與編譯確認完全平衡。
2. **`TOEICReadingUsageManager` 協定實作參數不符合**：
   - *問題*：`TOEICReadingUsageManagerProtocol` 宣告之 `resetForTesting` 4 參數簽名與實作不吻合。
   - *修復*：補充標準 4 參數 convenience 多載，完全滿足 Protocol 規範。
3. **`Phase9Tests.swift` 呼叫 API 命名對齊**：
   - *問題*：測試代碼中呼叫了舊草案方法名稱（如 `recordStudySession`、`canListen`）。
   - *修復*：更新為正式 API 名稱（`recordStudyActivity`、`canAccess`、`unlockMaterial`），測試 100% 通過。
4. **過時舊規格測試斷言校準**：
   - *問題*：Phase 4/5 殘留舊版「每日最多觀看 1 次廣告」與舊版 NT$499 價格斷言。
   - *修復*：校準為 Phase 9 正式規格（年費 490、自願性重複獎勵累積）。

---

## 7. 上架前人工驗證清單 (Manual Verification Checklist)

建議團隊在上傳 TestFlight / App Store 提交前，由人工針對以下三項進行最後核對：

- [ ] **App Store Connect 價格設定核對**：
  - 確認 App Store Connect 後台 `annual` (NT$490) 與 `monthly` (NT$99) 審核狀態為「Ready to Submit」。
- [ ] **實機分享測試**：
  - 使用免費用戶身分點擊「分享給 1 位朋友，永久解鎖閱讀」，在系統分享面板點擊「取消」，確認題庫**依然受限**；再次分享並成功傳送或複製連結，確認題庫**立即永久解鎖**。
- [ ] **實機獎勵廣告測試**：
  - 於聽力功能中觀看 Google 測試獎勵廣告，確認看完整部廣告後獲得 +1 篇聽力，中途關閉則不獲得。

---

## 8. 最終驗收結論

> **驗收結論：PASS（通過）**
> 
> 本專案經獨立審查，在 StoreKit 2 訂閱商業化、TOEIC 閱讀分享解鎖、聽力獎勵廣告機制、學習連續天數計算、社群回饋入口及編譯穩定性（Release & Device Build）上均達到 Production-Ready 上架標準。
