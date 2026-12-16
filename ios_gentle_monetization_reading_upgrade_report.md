# EnglishCoach iOS — 溫和訂閱推薦與 TOEIC 閱讀體驗改版驗收報告

**報告日期**：2026 年 11 月 28 日  
**專案名稱**：EnglishCoach iOS (Xcode Project: `EnglishCoach.xcodeproj`)  
**專案位置**：`/Users/andy/EnglishCoach`  
**Git 基準**：Branch `main`，HEAD `ca4794a90bb7023ab7ed176f219846f928d839ee`  
**測試結果**：**372 / 372 Tests PASS (100% 通過率)**  
**建置結果**：**Release Build SUCCEEDED** & **iPhone 16 Pro Max Debug Build SUCCEEDED**  

---

## 一、改版摘要與關鍵成果指標

本次改版針對 **EnglishCoach iOS** 進行全方位的「溫和商業化推薦」與「TOEIC 閱讀體驗升級」，在嚴格保障既有所有功能、Android 專案獨立性、SM-2 演算法、AdMob/UMP 與 StoreKit 2 安全的前提下，順利達成以下核心升級：

| 項目 | 改版前狀態 | 改版後成果 | 驗證狀態 |
| :--- | :--- | :--- | :---: |
| **Paywall 預設方案** | 預設選取年繳方案 | **預設選取月繳方案 (NT$99/月)**，年繳置於下方做為優惠方案 | ✅ 測試通過 |
| **年繳價格與優惠文案** | 標籤未標準化 | **平均每月約 NT$41.6**，標記「優惠方案・省 NT$689」，換算年省 57% | ✅ 測試通過 |
| **PRO 溫和推薦框架** | 缺乏統一生命週期管理 | 於五大單元完成時**最多觸發 1 次**，可關閉、非阻斷式、PRO 用戶全面靜默 | ✅ 測試通過 |
| **TOEIC Part 5 閱讀模式** | 僅支援即時反饋 | 支援**學習模式（即時反饋）**與**測驗模式（統一交卷結算）** | ✅ 測試通過 |
| **TOEIC Part 6 閱讀模式** | 僅支援即時反饋 | 支援**雙模式**切換，測驗模式交卷後提供逐題展開檢討 | ✅ 測試通過 |
| **TOEIC Part 7 閱讀模式** | 僅支援即時反饋 | 支援**雙模式**切換，單篇/雙篇/三篇皆支援交卷計分與檢討 | ✅ 測試通過 |
| **紫色鸚鵡學習助教** | 僅部分靜態頁面使用 | 深度整合至學習開始、答對、答錯、單元完成、PRO 溫和推薦等情境 | ✅ 驗證通過 |
| **完整單元測試套件** | 361 題測試 | **372 / 372 全數測試 PASS**（新增 11 項整合測試，0 失敗） | ✅ 100% PASS |
| **發行建置與實機編譯** | — | **Generic iOS Release Build** 與 **實機 Debug Build** 均建置成功 | ✅ BUILD SUCCEEDED |

---

## 二、Paywall 商業化規則與 StoreKit 2 實作

遵循官方商業化補充規格，修正 Paywall 選取與計價邏輯：

1. **預設選取月訂閱（Monthly Subscription）**：
   - 價格：NT$99 / 月。
   - 在 [PremiumView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/PremiumView.swift#L23-L33) 中，`resolveDefaultPlan(currentPlan:)` 與 `@State private var selectedPlan` 均設為 `.monthly`。
   - `planSelector` 卡片排序調整為：月訂閱卡片置於上方（預設選取），年訂閱卡片置於下方（優惠方案）。
2. **年訂閱優惠標籤與折算邏輯**：
   - 價格：NT$499 / 年。
   - 價格副標：`約 NT$41.6／月`（由 [PremiumManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/PremiumManager.swift#L166-L171) `calculateAnnualEquivalentMonthlyFormatted(annualPrice: 499)` 計算）。
   - 年省金額計算：$99 \times 12 - 499 = 1,188 - 499 = 689$，標記「優惠方案・省 NT$689」。
   - 年繳副標文字：「相較月繳一年 NT$1,188，省 NT$689」。
   - 絕不預設自動選取年繳方案，交由用戶自由主動選擇。

---

## 三、溫和訂閱推薦框架（Gentle PRO Recommendation Framework）

建立架構清晰、無侵入性的溫和推薦中樞：

1. **核心架構**：
   - 新增 [GentleRecommendationManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/GentleRecommendationManager.swift)，遵循 `GentleRecommendationManagerProtocol`。
   - 單元型別 `GentleRecommendationUnit`：
     - `.toeicPart5`（Part 5 單句填空）
     - `.toeicPart6`（Part 6 短文填空）
     - `.toeicPart7`（Part 7 閱讀理解）
     - `.wordLearning`（單字學習完成頁）
     - `.listeningTraining`（聽力教材聽畢）
2. **生命週期與頻率控制**：
   - **展示時機**：僅在用戶「完成該單元」時展示，絕不在答題中途彈出中斷心流。
   - **展示頻率**：每個單元**最多僅展示 1 次**（以 `UserDefaults` 鍵值持久化記錄）。
   - **關閉與稍後再說**：點擊右上角「✕」關閉按鈕或「稍後再說，繼續免費學習」，均會呼叫 `dismissRecommendation(for:)`，標記為已展示，未來不再對該單元重複出現。
   - **PRO 會員全面靜默**：透過 `isPremiumProvider` 判斷，若用戶為 PRO 會員，`shouldShowRecommendation(for:)` 恆為 `false`，完全不佔用任何版面空間。
3. **UI 元件實作**：
   - 新增 [GentleProRecommendationCard.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/Components/GentleProRecommendationCard.swift)。
   - 內嵌紫色鸚鵡頭像、暖心鼓勵文案、PRO 會員核心權益徽章（閱讀全題庫、聽力無限聽、照片翻譯無上限、純淨無廣告）。
   - 主按鈕「探索 EnglishCoach PRO」引導進入 Paywall；次按鈕「稍後再說，繼續免費學習」安靜收合。
4. **全模組嵌入整合**：
   - **單字學習完成頁**：整合於 [LessonCelebrationView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/LessonCelebrationView.swift#L96-L104)。
   - **聽力訓練播放頁**：整合於 [TOEICListeningDetailView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICListeningDetailView.swift#L68-L76)。
   - **TOEIC Part 5、6、7 完成頁**：整合於各 Part 的成績結算 Sheet 中。

---

## 四、TOEIC 閱讀體驗改版：雙學習模式（學習模式 vs. 測驗模式）

新增 [TOEICReadingMode.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Models/TOEICReadingMode.swift)，在 **Part 5**、**Part 6**、**Part 7** 全面導入「學習模式」與「測驗模式」：

```mermaid
flowchart TD
    ModeChoice{"選擇閱讀模式"}
    ModeChoice -->|預設模式| Learn["學習模式 (Learn Mode)"]
    ModeChoice -->|自選切換| Test["測驗模式 (Test Mode)"]
    
    subgraph LearnModeFlow ["學習模式體驗"]
        Learn --> L1["單題作答"]
        L1 --> L2["即時紅綠色視覺反饋"]
        L2 --> L3["展開破題解析 + 鸚鵡助教反饋"]
        L3 --> L4["完成所有題目後結算成績"]
        L4 --> L5["單元完成 Sheet + 溫和 PRO 推薦"]
    end
    
    subgraph TestModeFlow ["測驗模式體驗"]
        Test --> T1["連續作答（僅記錄選取，不揭曉答案）"]
        T1 --> T2["隨時切換題號檢查與修改"]
        T2 --> T3["最後一題點擊『交卷結算』"]
        T3 --> T4["原子化寫入紀錄與計分"]
        T4 --> T5["測驗報告單：得分率 + 逐題展開檢討 + 溫和 PRO 推薦"]
    end
```

### 1. 學習模式（Learn Mode，預設）
- **即時回饋**：點擊選項後立即標示正確答案（綠色）與用戶選取（若錯誤則紅色）。
- **即時解析**：立即展開中文翻譯、破題關鍵、各選項逐項剖析。
- **鸚鵡助教**：即時呈現 `PurpleParrotCompanionView`，答對時給予雀躍激勵，答錯時給予溫和關懷與再接再厲引導。
- **單元總結**：結算單元正確率，並適時呈現溫和 PRO 推薦卡片。

### 2. 測驗模式（Test Mode）
- **擬真模考**：點擊選項僅顯示中性紫色選取狀態，不揭曉對錯，不展開解析，不中斷測驗節奏。
- **暫存作答**：作答紀錄暫存於內存緩衝區（`testAnswers`），用戶交卷前可自由前後翻題修改。
- **交卷結算**：最後一題底部操作列提供「交卷結算」按鈕，點擊後統一結算並寫入資料庫。
- **測驗成績單與逐題檢討**：
  - 統計測驗得分與答對率（如：$4 / 4$ 題，得分率 $100\%$）。
  - 提供「逐題檢討與詳細解析」清單，列出每題題目、用戶回答與正確答案。
  - 支援點擊展開完整破題解析與選項說明。
  - 結算頁面展示鸚鵡助教結算祝賀與溫和 PRO 推薦卡片。

### 3. 三大題型落地細節
- **Part 5 單句填空**（[TOEICReadingLearningView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingLearningView.swift)）：
  - 頂部 Segmented Picker 切換學習/測驗模式。
  - 獨立儲存用戶模式偏好至 `TOEICReadingModePreferences`。
  - 測驗交卷後提供單元測驗報告。
- **Part 6 短文填空**（[TOEICReadingPart6View.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingPart6View.swift)）：
  - 4 篇商務文章，每篇 4 題（含句子插入題）。
  - 測驗模式下文章挖空高亮與題號穩定連動，交卷後可對該篇 4 題逐一檢討。
- **Part 7 閱讀理解**（[TOEICReadingPart7View.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingPart7View.swift)）：
  - 涵蓋 Single、Double、Triple 多篇篇章題組。
  - 雙模式切換不影響篇章 Tab 切換或全文翻譯展開。
  - 測驗模式支援整組交卷結算與詳細解析覆盤。

---

## 五、紫色鸚鵡學習助教（Purple Parrot Companion）

新增 [PurpleParrotCompanionView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/Components/PurpleParrotCompanionView.swift)，將 App 核心吉祥物資產 [PurpleParrot.png](file:///Users/andy/EnglishCoach/EnglishCoach/Assets.xcassets/PurpleParrot.imageset/PurpleParrot.png) 融入學習體驗中：

- **情境對話（ParrotCompanionContext）**：
  - `.startLearning`：「Hello！我是你的英文學習教練，今天一起挑戰進步吧！」
  - `.correctAnswer`：「太厲害了！完全掌握關鍵解題破綻 🎯」
  - `.incorrectAnswer`：「別灰心，錯這題代表又學會一個關鍵盲點！看下方解析就能完全搞懂囉 💪」
  - `.unitCompleted`：「太棒了！今天的目標順利達成 🎉 每天進步一點點，實力就會大不同！」
  - `.recommendPro`：「想解鎖完整無上限題庫與專業解析嗎？讓我陪你持續無痛進步！」
- **UI 特性**：
  - 圓角吉祥物頭像搭配彩色外框光暈。
  - 氣泡對話框採用動態系統配色，深淺模式自然切換。
  - 若資產載入異常具備向量備援渲染能力，絕不造成介面破版。

---

## 六、測試驗收與建置數據

### 1. 單元測試執行結果
新增 [GentleMonetizationAndReadingModeTests.swift](file:///Users/andy/EnglishCoach/EnglishCoachTests/GentleMonetizationAndReadingModeTests.swift)，包含 11 項針對本次改版的全新測試。

執行全專案測試套件：
```bash
xcodebuild test -project EnglishCoach.xcodeproj -scheme EnglishCoach -destination 'platform=iOS Simulator,id=D8A340CA-0977-421A-AD79-6DAA5C73FF97'
```

**測試結果摘要**：
- **總執行測試數**：**372 項**
- **通過數**：**372 項**
- **失敗數**：**0 項**
- **通過率**：**100%**
- **測試總耗時**：**44.62 秒**
- **狀態**：`** TEST SUCCEEDED **`

#### 新增測試項目明細：
| 測試案例 | 驗證重點 | 結果 |
| :--- | :--- | :---: |
| `test01_paywall_defaultPlanIsMonthly` | 驗證 Paywall 預設方案為 Monthly (NT$99)，年繳不被預設選取 | PASS |
| `test02_annualSavingsAndEquivalentMonthlyCalculation` | 驗證年省金額 NT$689、平均月費 NT$41.6/月、年省 57% 計算正確 | PASS |
| `test03_gentleRecommendation_shownOnlyOncePerUnit` | 驗證單元完成溫和推薦每單元最多僅展示 1 次 | PASS |
| `test04_gentleRecommendation_suppressedForPremiumUsers` | 驗證 PRO 用戶全面靜默，不展示升級推薦 | PASS |
| `test05_gentleRecommendation_dismissPermanentlyMarksShown` | 驗證點擊關閉或稍後再說後該單元永久標記為已展示 | PASS |
| `test06_readingMode_defaultIsLearnMode` | 驗證 Part 5/6/7 預設模式均為學習模式 (.learn) | PASS |
| `test07_readingMode_independentPreferencesPerPart` | 驗證各 Part 模式偏好獨立儲存，互不干擾 | PASS |
| `test08_part5_questionsAndLearnScoring` | 驗證 Part 5 題庫 30 題與學習模式即時計分正確性 | PASS |
| `test09_part6_unitsAndTestModeScoring` | 驗證 Part 6 題庫 16 題與測驗模式交卷計分正確性 | PASS |
| `test10_part7_singleDoubleTriplePassagesAndTestSubmission` | 驗證 Part 7 單雙三篇 54 題與測驗模式交卷計分正確性 | PASS |
| `test11_readingQuota_oneFreePerDayAndAdIncrement` | 驗證免費用戶每日 1 題額度、觀看廣告 +1 題、PRO 無限額度隔離性 | PASS |

### 2. Generic iOS Release Build 驗證
```bash
xcodebuild build -project EnglishCoach.xcodeproj -scheme EnglishCoach -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO
```
- **狀態**：`** BUILD SUCCEEDED **`（編譯無錯誤，AppIntents 與 AssetCatalogs 正常完成封裝）。

### 3. iPhone 16 Pro Max 實機 Debug Build 驗證
```bash
xcodebuild build -project EnglishCoach.xcodeproj -scheme EnglishCoach -configuration Debug -destination 'id=00008140-0019199114DB001C' CODE_SIGNING_ALLOWED=NO
```
- **狀態**：`** BUILD SUCCEEDED **`（實機架構 arm64 編譯無錯誤）。

---

## 七、專案安全與防護規範查核

| 查核規範 | 執行狀態 | 說明 |
| :--- | :---: | :--- |
| **Android 專案保護** | ✅ 嚴格遵守 | 未修改任何 Android 目錄下的 Gradle、Kotlin 或資源檔案 |
| **StoreKit 2 安全性** | ✅ 嚴格遵守 | Product ID（`monthlySubscriptionID`、`annualSubscriptionID`、`legacyLifetimeProductID`）保持原樣，無硬編碼價格替換 |
| **AdMob 與 UMP** | ✅ 嚴格遵守 | 未更動廣告單元 ID 與同意書表單呈現邏輯 |
| **SM-2 演算法保護** | ✅ 嚴格遵守 | [DatabaseManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Database/DatabaseManager.swift) 計算邏輯維持完全不變 |
| **額度管理隔離** | ✅ 嚴格遵守 | 閱讀每日 1 題（廣告 +1）、照片翻譯每日 10 次（廣告 +10）邏輯完全保持一致 |
| **Git 規範遵守** | ✅ 嚴格遵守 | **未執行** `git commit`、`git push`、`git reset`、`git clean` 或 `rebase`；所有既有檔案與未追蹤修改完整保留 |

---

## 八、新增與修改檔案清單

### 1. 本次新增檔案
- [GentleRecommendationManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/GentleRecommendationManager.swift)：溫和推薦生命週期與頻率管理器。
- [TOEICReadingMode.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Models/TOEICReadingMode.swift)：TOEIC 閱讀模式（學習 vs 測驗）列舉與用戶偏好儲存。
- [PurpleParrotCompanionView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/Components/PurpleParrotCompanionView.swift)：紫色鸚鵡學習助教元件。
- [GentleProRecommendationCard.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/Components/GentleProRecommendationCard.swift)：單元完成溫和推薦卡片元件。
- [GentleMonetizationAndReadingModeTests.swift](file:///Users/andy/EnglishCoach/EnglishCoachTests/GentleMonetizationAndReadingModeTests.swift)：全新 11 項單元整合驗收測試。

### 2. 本次修改檔案
- [PremiumView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/PremiumView.swift)：改為預設選取月繳（NT$99/月），年繳（NT$499/年）置於下方標記優惠省 NT$689。
- [PremiumManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/PremiumManager.swift)：新增年繳換算月均價格式化與年省金額計算。
- [TOEICReadingLearningView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingLearningView.swift)：Part 5 導入學習/測驗雙模式、鸚鵡助教反饋、測驗交卷結算與溫和推薦。
- [TOEICReadingPart6View.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingPart6View.swift)：Part 6 導入雙模式、擬真測驗交卷結算、逐題展開檢討與溫和推薦。
- [TOEICReadingPart7View.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingPart7View.swift)：Part 7 導入雙模式、篇章集合測驗交卷結算與逐題檢討。
- [LessonCelebrationView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/LessonCelebrationView.swift)：單字學習完成頁嵌入溫和 PRO 推薦。
- [TOEICListeningDetailView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICListeningDetailView.swift)：聽力訓練完成頁嵌入溫和 PRO 推薦。
- [project.pbxproj](file:///Users/andy/EnglishCoach/EnglishCoach.xcodeproj/project.pbxproj)：正確註冊新原始碼檔案與測試檔案至 Xcode 專案建置階段。
- [DailyPracticeManagerTests.swift](file:///Users/andy/EnglishCoach/EnglishCoachTests/DailyPracticeManagerTests.swift) 與 [AdMobMonetizationTests.swift](file:///Users/andy/EnglishCoach/EnglishCoachTests/AdMobMonetizationTests.swift)：同步預設月繳方案斷言。
