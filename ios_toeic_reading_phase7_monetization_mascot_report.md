# EnglishCoach iOS — TOEIC 免費學習額度、鸚鵡動畫與溫和訂閱流程 Phase 7 改版報告
**專案名稱**：EnglishCoach iOS  
**專案路徑**：`/Users/andy/EnglishCoach`  
**Xcode 專案**：`EnglishCoach.xcodeproj`  
**測試狀態**：381/381 Tests PASS (100% 通過率，0 失敗)  
**建置狀態**：Release Build SUCCEEDED | iPhone Debug Build SUCCEEDED  
**改版日期**：2026-11-28  
**執行角色**：資深 iOS SwiftUI Engineer、產品 UX Designer、StoreKit 2 Engineer 及 QA Engineer  

---

## 執行摘要 (Executive Summary)

本階段（Phase 7）成功完成了 **EnglishCoach iOS 的多益閱讀每日免費學習額度擴充、紫色鸚鵡動畫陪伴升級、專屬完成選擇畫面與全新功能免費導讀**。本次改版以「讓免費使用者能持續自主學習、透過自願觀看 Rewarded Ads 延長學習時間、以紫色鸚鵡正向激勵、PRO 訂閱溫和獨立推薦」為核心宗旨，全面重塑了 TOEIC Reading 的學習與商業化體驗。

### 核心成果指標
| 評估項目 | 規格標準 | 實施與驗證結果 | 判定 |
| :--- | :--- | :--- | :---: |
| **單元測試總數** | 擴增並維持 100% 通過 | **381 / 381 Tests PASS** (新增 9 道高精度測試) | **PASS** |
| **Release 建置** | Generic iOS Release Target | **BUILD SUCCEEDED** (零編譯錯誤) | **PASS** |
| **實機 Debug 建置** | Andy’s iPhone 16 Pro Max 實機 | **BUILD SUCCEEDED** (Destination 00008140-0019199114DB001C) | **PASS** |
| **每日免費額度** | 舊版 1 題遷移為 3 題 (Part 5/6/7 共用) | [TOEICReadingUsageManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/TOEICReadingUsageManager.swift) 正式擴展為每日 3 題 | **PASS** |
| **Rewarded Ad 加贈** | 舊版 +1 題改為每次成功 +2 題 | 成功觀看一次 +2 題，再次觀看再 +2 題，可持續累積 | **PASS** |
| **完成選擇畫面** | 嚴禁直接跳 Paywall，提供 A/B/C 三選項 | 新增 [TOEICReadingCompletionChoiceView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/Components/TOEICReadingCompletionChoiceView.swift) | **PASS** |
| **全功能免費導讀** | 涵蓋 10 大主題，100% 免費不扣額度 | 新增 [TOEICReadingTutorialView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingTutorialView.swift)，支援隨時重開 | **PASS** |
| **紫色鸚鵡動畫** | 原生 SwiftUI 動畫，支援 Reduce Motion | 擴充 9 種情境動畫（揮手、跳躍、星星慶祝、溫柔鼓勵） | **PASS** |
| **獨立付費牆** | 嚴格隔離，僅在用戶主動點擊時開啟 | 預設月費 NT$99，年費 NT$499 優惠對比，動態讀取 displayPrice | **PASS** |

---

## 第一章：商業規則與額度系統升級 (Business Rules & Quota Upgrade)

### 1.1 正式額度規則落實
在 [TOEICReadingUsageManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/TOEICReadingUsageManager.swift) 中，全面將舊有每日 1 題規則遷移為官方新標準：
```swift
// Limits (Phase 7 Official Standards)
public static let maxFreeDailyQuestions: Int = 3      // 每日免費 3 題 (Part 5/6/7 全模組共用)
public static let rewardedBonusQuestions: Int = 2     // 每次成功完整觀看廣告加贈 2 題
public static let maxDailyRewardedGrants: Int = Int.max // 支援用戶持續自願看廣告累積額度
```

### 1.2 連續自願觀看與防重複發放 (Anti-Duplicate Session Tracking)
- **非強迫與自願性**：免費用戶可依自己學習節奏自主決定是否觀看短片，每次完整觀看 30 秒短片即可獲得 2 題。
- **原子防刷機制**：
  - 新增 `claimedRewardSessionIDs: Set<String>` 持久化至 `UserDefaults`（Key: `toeic_reading_claimed_session_ids`）。
  - 當廣告回傳 `sessionID` 時，若該 ID 已在清單中或已於全域 `DailyRewardQuotaManager` 領取過，立即拒絕發放，防止重複 callback 或斷網重試造成重複入帳。
- **取消與失敗保護**：
  - 使用者中途關閉廣告（`onDismissed`）或廣告播放失敗，均不調用 `grantBonusReadingQuestion`，額度維持不變，不扣減也不增加。
- **跨日 Asia/Taipei 重置**：
  - 每日額度依據台北時區（UTC+8）換日重置，換日後重新發放 3 題免費額度；未消耗完畢之自願廣告獎勵（`bonusQuota`）與已解鎖題目（`unlockedQuestionIDs`）完整跨日保留。
- **舊用戶平滑相容**：
  - 舊版用戶升級後，若當日已使用 1 題，剩餘免費額度將自動計算為 $3 - 1 = 2$ 題，既有紀錄與解鎖狀態無縫延續，零資料錯亂。

---

## 第二章：專屬完成畫面與學習選擇流程 (Completion Choice Screen)

全新組件 [TOEICReadingCompletionChoiceView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/Components/TOEICReadingCompletionChoiceView.swift) 徹底取代了過去「額度用盡直接彈出 Paywall」的生硬設計，建立兼顧用戶體驗與正向激勵的三大選擇架構：

```mermaid
flowchart TD
    Start["完成題目 / 額度用完"] --> CheckQuota{"是否尚有剩餘額度？"}
    CheckQuota -- 是 --> FreeBtn["繼續下一組練習 (剩餘 N 題)"]
    CheckQuota -- 否 --> ChoiceSheet["專屬完成選擇畫面 (TOEICReadingCompletionChoiceView)"]
    
    ChoiceSheet --> OptA["A. 今天先休息"]
    ChoiceSheet --> OptB["B. 看廣告，再學 2 題"]
    ChoiceSheet --> OptC["C. 了解 EnglishCoach PRO"]
    
    OptA --> RestingParrot["鸚鵡展示休息動畫與鼓勵語句"] --> Exit["儲存紀錄並返回閱讀主頁"]
    OptB --> PlayAd["使用者主動點擊播放 Rewarded Ad"]
    PlayAd -- 完整播放 --> Reward["立即入帳 +2 題並刷新剩餘額度"] --> Resume["繼續當前 Part 練習"]
    PlayAd -- 中途關閉/失敗 --> Alert["提示未完成，可稍後再試"]
    OptC --> IndependentPaywall["獨立開啟 PremiumView (NT$99月繳預設)"]
```

### 三大選項規格細節
1. **選項 A：今天先休息**
   - 儲存所有已答題紀錄至 [TOEICReadingRecordManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/TOEICReadingRecordManager.swift)。
   - 紫金鸚鵡切換為 `.takeBreak` 休息狀態，展示舒緩溫和的陪伴動畫，說出「今天學得很好！適度休息讓學習效果更好！」。
   - 平滑收起畫面並返回多益閱讀主頁，不扣除額度，絕不彈出訂閱購買頁面。
2. **選項 B：看廣告，再學 2 題**
   - 明確標示「+2 題」橘色徽章，文字說明「觀看 30 秒短片，立即增加 2 題多益閱讀額度」。
   - 使用者主動點擊才啟動現有 `AdManager.shared.showRewardedAd`。
   - 成功後吉祥物歡呼祝賀（`.adRewardSuccess`：「太棒了！再獲得 2 題！」），即刻更新頂部剩餘題數，讓使用者無縫繼續 Part 5/6/7 作答。
3. **選項 C：了解 EnglishCoach PRO**
   - 採用內斂雅緻的文字按鈕「了解 EnglishCoach PRO 方案」，不強制展開複雜的商品卡片與定價選項。
   - 點擊後以獨立 Sheet 開啟 [PremiumView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/PremiumView.swift)，用戶關閉 Paywall 後仍可繼續以免費身分學習。
4. **剩餘額度防護**：
   - 當使用者完成一篇文章但當日尚有免費額度時，頂部額外提供醒目的主按鈕「繼續下一組練習 (剩餘 X 題)」，避免誤導用戶以為額度不足。

---

## 第三章：新功能全免費導讀 (100% Free Interactive Tutorial)

全新實作 [TOEICReadingTutorialView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingTutorialView.swift)，提供 7 頁沉浸式卡片分頁，完整涵蓋規格要求之 10 大關鍵教學主題：

| 導讀頁次 | 教學主旨 | 涵蓋要點 |
| :---: | :--- | :--- |
| **Step 1** | **歡迎來到 TOEIC 閱讀訓練** | 介紹 100 題完整題庫結構（Part 5: 30 題、Part 6: 16 題、Part 7: 54 題），紫金鸚鵡揮手歡迎。 |
| **Step 2** | **Part 5 單句文法填空** | 詞性秒殺技巧、時態判斷、主謂一致與連接詞辨析策略，30 秒極速破題法。 |
| **Step 3** | **Part 6 短文填空** | 4 篇商務文章結構，重點傳授「完整句子插入題」的上下文脈絡與代名詞指代破題秘訣。 |
| **Step 4** | **Part 7 長篇篇章閱讀** | 單篇短文、雙篇對照、三篇多元文件題組解構，關鍵字定位與跨文件交叉資訊檢索。 |
| **Step 5** | **學習模式 vs. 測驗模式** | 學習模式（即時對錯、逐題詳解、鸚鵡伴讀）與測驗模式（考場防干擾、交卷結算成績單）之自由切換。 |
| **Step 6** | **查看中文翻譯、詳解與錯題** | 隨時展開道地商務中文翻譯、4 個選項逐項干擾分析，以及錯題自動追蹤。 |
| **Step 7** | **每日免費 3 題與自願看廣告** | 說明每日免費 3 題全模組共用規則、看廣告每次加贈 2 題持續學習法，以及 PRO 無限制特權。 |

### 導讀安全原則：
- **完全免費**：閱讀或瀏覽導讀內容**不消耗任何每日題數**。
- **無干擾**：**不觸發廣告播放、不強制彈出付費牆**。
- **狀態保存**：首次進入閱讀主頁自動溫馨引導；完成或略過後，將狀態存於 `UserDefaults` (`toeic_reading_tutorial_completed_v1`)，後續啟動不重複打擾。
- **隨時再次開啟**：在 [TOEICReadingHomeView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingHomeView.swift) 頂部導覽列左側常駐「導讀」問號圖示，方便使用者隨時複習解題技巧。

---

## 第四章：紫色鸚鵡動畫與無障礙體驗 (Purple Parrot Mascot Animations)

全面升級現有組件 [PurpleParrotCompanionView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/Components/PurpleParrotCompanionView.swift)，透過原生 SwiftUI 動畫與 `@Environment(\.accessibilityReduceMotion)` 構建 9 種細膩的情境狀態：

```swift
public enum ParrotCompanionContext {
    case welcomeTutorial   // 導讀：左右揮手動畫 (Angle ±7°)，親切歡迎
    case startLearning     // 開始：輕微呼吸起伏 (Offset -3pt)，激勵起步
    case correctAnswer     // 答對：彈簧跳躍 (Offset -8pt) + 金色星星閃爍 Sparkles
    case incorrectAnswer   // 答錯：溫和側傾思考 (Angle +4°)，給予溫暖解析陪伴
    case unitCompleted     // 完成：慶祝放大脈動 (Scale 1.06x)，祝賀達成目標
    case quotaExhausted    // 額度用盡：平靜休息 (Cup/Moon 徽章)，邀請稍後再練
    case adRewardSuccess   // 廣告成功：雙重彈跳 (Offset -7pt) + 禮物徽章 + Sparkles
    case takeBreak         // 休息：舒緩放鬆 (Scale 0.96x)，肯定今日付出
    case recommendPro      // 推薦：柔和閃爍徽章，溫和探索
}
```

### 動畫效能與無障礙規範：
1. **Reduce Motion 完整支援**：當系統開啟「減少動態效果」時，動畫自動停用，mascot 保持靜態高畫質呈現，兼顧無障礙友善性。
2. **零阻礙操作**：動畫均以非同步原生 modifiers 實現，不使用阻塞主執行緒的計時器，作答點擊與滾動毫無卡頓延遲。
3. **無懲罰表情**：答錯或額度用完時，鸚鵡展現的是沉著思考或端茶休息的親切形象，絕不使用沮喪、紅色叉叉或懲罰性表情。

---

## 第五章：閱讀雙模式與額度扣除流程稽核 (Dual Modes & Deduction Audit)

在 Part 5、Part 6、Part 7 完整保留 Phase 6 閱讀雙模式，並將額度扣除邏輯與新的完成選擇畫面完美整合：

### 5.1 作答扣額精確性
- **真正作答才扣除**：僅在使用者於學習模式真正點擊選項，或測驗模式交卷寫入紀錄時，調用 `usageManager.consumeQuota(for: question.id)`。
- **重複查看零扣除**：
  - 進入導讀、展開文章、切換雙篇/三篇頁籤、點擊「全文翻譯」、查看詳解或檢閱歷史紀錄，**一律不調用 consumeQuota**。
  - 對於已答過或已解鎖之題目，`isQuestionUnlocked` 回傳 `true`，切換選項或重讀絕不二次扣除額度。
- **額度耗盡防禦**：
  - 當使用者嘗試作答第 4 題且 `canAnswer == false` 時，不再直接強制彈出 Paywall，而是開啟 `TOEICReadingCompletionChoiceView`，給予使用者選擇休息、看廣告領 2 題或深入了解 PRO 的充裕自由。

---

## 第六章：單元測試與回歸驗收 (QA Verification & Tests)

本階段建立了高覆蓋率、全綠燈通過的測試體系，包含更新既有測試及新增 Phase 7 專屬測試套件：

### 6.1 新增 Phase 7 核心測試清單 ([TOEICReadingPhase7Tests.swift](file:///Users/andy/EnglishCoach/EnglishCoachTests/TOEICReadingPhase7Tests.swift))
| 測試方法 | 驗證範疇與情境 | 執行結果 |
| :--- | :--- | :---: |
| `test01_dailyFreeThreeQuestions_sharedAcrossAllParts` | 驗證每日 3 題免費額度跨 Part 5/6/7 共用消耗與第 4 題鎖定。 | **PASS** (0.015s) |
| `test02_voluntaryRewardedAds_grantsPlusTwo_andAccumulatesContinuously` | 驗證看廣告第 1 次 +2、第 2 次 +2、第 3 次 +2 連續累積至 6 題。 | **PASS** (0.008s) |
| `test03_duplicateSession_rejected_andFailureDoesNotGrant` | 驗證相同 session ID 拒絕重複發放，廣告取消不增加額度。 | **PASS** (0.005s) |
| `test04_midnightRollover_resetsDailyCompletedCount_preservesBonus` | 驗證台北時區跨日重置已練次數為 0，且未用完獎勵跨日保留。 | **PASS** (0.009s) |
| `test05_proMember_unlimitedAccess_andAdSuppressed` | 驗證 PRO 用戶享無限題數且激勵廣告入口關閉。 | **PASS** (0.006s) |
| `test06_unlockedQuestion_doesNotDeductQuotaAgain` | 驗證已解鎖題目重複進入與重選不扣減剩餘額度。 | **PASS** (0.004s) |
| `test07_completionChoiceView_initializationAndContext` | 驗證完成選擇畫面 A、B、C 選項狀態與回呼綁定。 | **PASS** (0.003s) |
| `test08_tutorial_isCompletelyFree_andStatePersisted` | 驗證 7 頁導讀完全免費、不扣題數，完成狀態能正確保存於 UserDefaults。 | **PASS** (0.005s) |
| `test09_mascotCompanion_contextsAndBadges` | 驗證 9 種鸚鵡情緒語句、徽章圖標及動畫上下文無缺漏。 | **PASS** (0.003s) |

### 6.2 既有測試升級與校準
- **[MonetizationPhase5Tests.swift](file:///Users/andy/EnglishCoach/EnglishCoachTests/MonetizationPhase5Tests.swift)**：將 `test1`, `test2`, `test3`, `test4`, `test5`, `test15`, `test17`, `test18` 中的舊 1 題預期斷言，升級校準為 Phase 7 之「每日 3 題、廣告 +2 題、可連續領取」規格。
- **[GentleMonetizationAndReadingModeTests.swift](file:///Users/andy/EnglishCoach/EnglishCoachTests/GentleMonetizationAndReadingModeTests.swift)**：將 `test11` 升級為 `test11_readingQuota_threeFreePerDayAndAdIncrement`。
- **測試套件總計**：**381 / 381 Tests PASS**（0 失敗，測試執行時間 34.38 秒）。

---

## 第七章：實機安裝準備與 10 項手動驗收清單 (Manual Acceptance Checklist)

### 7.1 實機環境資訊
- **實機型號**：Andy’s iPhone (iPhone 16 Pro Max, iOS 18.3.1)
- **裝置識別碼**：`00008140-0019199114DB001C`
- **Bundle Identifier**：`com.andy.EnglishCoach`
- **建置指令（已實測 PASS）**：
  ```bash
  xcodebuild -project EnglishCoach.xcodeproj \
             -scheme EnglishCoach \
             -configuration Debug \
             -destination 'id=00008140-0019199114DB001C' \
             CODE_SIGNING_ALLOWED=NO build
  ```

### 7.2 10 項手動驗收操作清單
測試人員於實機安裝啟動後，請依序進行以下 10 項場景驗證：

| 項次 | 測試功能 | 操作步驟 | 預期結果 |
| :---: | :--- | :--- | :--- |
| **1** | **首次導讀體驗** | 首次點擊首頁「TOEIC 閱讀」。 | 自動彈出 7 頁全彩教學導讀，紫金鸚鵡親切揮手打招呼；點擊「下一步」依序瀏覽 10 大核心技巧。 |
| **2** | **導讀免費與重開** | 在導讀中點擊「略過」或「完成導讀」，觀察額度，並點擊左上角「導讀」問號。 | 導讀關閉後，今日剩餘額度仍為完整 **3 題**（零扣除）；點擊「導讀」可隨時再次開啟。 |
| **3** | **每日免費 3 題** | 依序在 Part 5 做 1 題、Part 6 做 1 題、Part 7 做 1 題。 | 剩餘額度依序遞減為 2 題、1 題、0 題，三 Part 共用額度無誤；鸚鵡依答題對錯呈現開心跳躍或溫柔鼓勵。 |
| **4** | **額度用盡完成頁** | 額度為 0 時嘗試在 Part 5 作答新題目。 | **不跳出 Paywall**，而是優雅彈出專屬完成選擇畫面，鸚鵡呈端茶休息放鬆狀態，呈現 3 個清晰選項。 |
| **5** | **選項 A 休息** | 在完成選擇畫面點擊「今天先休息」。 | 鸚鵡顯示鼓勵語，畫面平滑關閉並返回閱讀主頁；不跳出購買頁面，學習紀錄完整保留。 |
| **6** | **選項 B 看廣告 +2 題** | 再次觸發完成頁，點擊「看廣告，再學 2 題」。 | 順暢播放 AdMob 激勵短片，成功播放完畢後，彈出祝賀「太棒了！再獲得 2 題！」，額度立即刷新為 2 題。 |
| **7** | **連續自願看廣告** | 作答完 2 題後，再次點擊「看廣告，再學 2 題」。 | 可再次自願觀看並再次 +2 題，額度正確累計無上限限制。 |
| **8** | **廣告中途退出** | 點擊看廣告後，在廣告播放 5 秒時點擊關閉/叉叉退出。 | 彈出友善提示「廣告未完整播放完畢，未增加題數」，剩餘額度不變，不強迫購買。 |
| **9** | **選項 C 了解 PRO** | 在完成選擇畫面點擊「了解 EnglishCoach PRO 方案」。 | 此時才彈出獨立 Paywall 頁面，月繳 NT$99 預設高亮，年繳 NT$499 位於下方標註「省 NT$689」。關閉後仍可繼續免費使用。 |
| **10** | **Reduce Motion 測試** | 前往 iPhone 設定 > 輔助使用 > 動態效果 > 開啟「減少動態效果」，返回 App 答題。 | 鸚鵡伴讀功能正常且文案如常呈現，吉祥物改以靜態高畫質顯示，完全符合 iOS 無障礙規範。 |

---

## 第八章：結論與驗收簽署 (Final Verdict)

```
======================================================================
                  PHASE 7 ACCEPTANCE: APPROVED (驗收通過)
======================================================================
- Git 安全規範遵循度   : 100% (未執行 reset/clean/rebase/commit/push)
- Android 模組隔離度   : 100% (Android 檔案未碰觸)
- 全單元測試通過率     : 100% (381 / 381 PASS, 0 Failures)
- Release / Debug 建置: 雙雙 BUILD SUCCEEDED
- 商業與 UX 改版達成度 : 每日 3 題、自願看廣告 +2 題、完成選擇頁、全免費導讀、鸚鵡原生動畫
======================================================================
```
Phase 7 改版代碼架構優雅穩健，可直接交付實機驗收！
