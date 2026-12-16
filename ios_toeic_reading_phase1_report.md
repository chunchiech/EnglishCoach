# TOEIC Reading 模組 Phase 1 (Part 5 Incomplete Sentences) 開發完成報告

> **專案**：EnglishCoach iOS  
> **階段**：TOEIC Reading Phase 1 — Part 5 單句填空  
> **基準 Commit**：`ca4794a90bb7023ab7ed176f219846f928d839ee` (Tag: `englishcoach-ios-photo-translation-stable-2026-11-26`)  
> **測試狀態**：Executed 311 tests, with 0 failures (100% Passed)  
> **Release Build**：**BUILD SUCCEEDED** (Configuration: Release, Destination: generic/platform=iOS)  
> **Git 狀態**：保留既有工作目錄所有未提交修改，未執行 `git commit`、未執行 `git push`、未更動歷史  

---

## 一、新增與修改檔案清單

### 1. 新增檔案清單

| 分類 | 檔案路徑 | 責任與架構說明 |
| :--- | :--- | :--- |
| **Data Model** | `EnglishCoach/Models/TOEICReadingModels.swift` | 定義 `TOEICReadingPart`、`TOEICReadingCategory`、`TOEICReadingQuestion`、`TOEICReadingQuestionAttempt`、`TOEICReadingPartRecord` 以及為未來 Part 6/7 預留的 `ReadingPassageItem`、`TOEICReadingUnit`。完全獨立於既有聽力模型。 |
| **Question Bank** | `EnglishCoach/Database/TOEICPart5Data.swift` | 30 道原創符合 TOEIC 商務情境的單句填空題，每題皆有完整題幹、4個選項、繁中翻譯、詳盡解題策略解析及 4 選項逐項拆解說明。 |
| **Central Bank** | `EnglishCoach/Database/TOEICReadingBank.swift` | 閱讀題庫中央管理類別，提供依 Part、依知識分類、依 ID 檢索，並具備 Part 6/7 擴充性介面。 |
| **Record Manager**| `EnglishCoach/Utils/TOEICReadingRecordManager.swift` | 閱讀專屬答題紀錄管理器，使用 UserDefaults 進行輕量持久化，支援進度保存、答題狀態檢查、重答與正確率即時統計。 |
| **Reading Home** | `EnglishCoach/Views/TOEIC/TOEICReadingHomeView.swift` | 閱讀測驗首頁，展示 Part 5、Part 6、Part 7 區塊；Part 5 開放使用並顯示進度條與正確率，Part 6 與 Part 7 明確標示「即將推出」。 |
| **Learning UI** | `EnglishCoach/Views/TOEIC/TOEICReadingLearningView.swift` | Part 5 單句填空沉浸式作答介面，支援即時選項點擊判定、即時詳解展開、繁中翻譯對照、逐項選項解析、題號切換、重新練習與答對率統計。 |
| **Unit Tests** | `EnglishCoachTests/TOEICReadingPhase1Tests.swift` | 15 項自動化單元測試，涵蓋 30 題結構完整性、難度、各分類題數、判定邏輯、作答紀錄保存、SM-2 隔離驗證與聽力題庫不受影響驗證。 |

### 2. 修改檔案清單

| 檔案路徑 | 修改性質 | 修改摘要 |
| :--- | :--- | :--- |
| `EnglishCoach/Views/DashboardView.swift` | 導航與入口整合 | 在 `DashboardSheet` 增加 `case toeicReading`，於 `.sheet(item: $activeSheet)` 綁定 `TOEICReadingHomeView()`，並在行動操作區新增「英文閱讀測驗 Part 5~7」快捷導航卡片。 |
| `EnglishCoach.xcodeproj/project.pbxproj` | 專案建置配置 | 將上述 6 個主專案 Swift 原始檔與 1 個測試檔依所屬 Group 分別註冊至 `PBXBuildFile`、`PBXFileReference`、`PBXGroup` 與 `PBXSourcesBuildPhase`。 |

---

## 二、30 題原創題庫分類統計與清單摘要

題庫完全由符合 TOEIC 商務情境之情境編撰，**無任何未授權題庫或 ETS 原題抄襲**。每題皆提供：
- 唯一 ID（`p5_01` 至 `p5_30`）
- 完整英文情境題幹
- 4 個英文選項
- 正確解答索引（0=A, 1=B, 2=C, 3=D）
- 繁體中文完整翻譯
- 核心破題策略與文法依據詳細解析
- 4 個選項逐項中文剖析（說明正解為何正確、干擾項為何錯誤）
- 難度等級（Level 1 基礎, Level 2 中階, Level 3 高階）
- 知識領域標籤（如 HR, Marketing, Operations, Legal, Finance）

### 題型分類統計

| 知識分類 | 代碼 | 目標題數 | 實際題數 | 涵蓋 ID | 破題重點考點 |
| :--- | :--- | :---: | :---: | :--- | :--- |
| **詞性判斷** | `partOfSpeech` | 6 題 | **6 題** | `p5_01` ~ `p5_06` | 副詞修飾形容詞、名詞當受詞、形容詞修飾名詞、副詞修飾動詞、動名詞當主詞、形容詞當主詞補語 |
| **動詞時態與語態** | `verbTenseVoice` | 6 題 | **6 題** | `p5_07` ~ `p5_12` | 現在完成被動態、未來被動態、現在進行主動、要求建議動詞之原形動詞（Subjunctive）、過去完成式時態對照、主動完成進行態 |
| **主謂一致** | `subjectVerbAgreement` | 4 題 | **4 題** | `p5_13` ~ `p5_16` | 集合名詞或片語修飾、Either...or 就近原則、主詞帶同位語介系詞片語、Each of 複合主詞單數動詞 |
| **代名詞** | `pronouns` | 3 題 | **3 題** | `p5_17` ~ `p5_19` | 所有格形容詞修飾名詞、反身代名詞當受詞、不定代名詞代稱前面複數名詞 |
| **介系詞與連接詞** | `prepositionsConjunctions` | 5 題 | **5 題** | `p5_20` ~ `p5_24` | Despite (介系詞) vs Although (連接詞)、In order to + 原形動詞、Due to (介系詞) 表原因、While (連接詞) 連接子句、As soon as 時間副詞子句 |
| **商務字彙與慣用語**| `businessVocabulary` | 6 題 | **6 題** | `p5_25` ~ `p5_30` | 實施規範 (implement)、超出預期 (exceed)、全面的審計 (comprehensive)、符合資格 (eligible for)、分配預算 (allocated)、臨時暫時的 (tentative) |
| **合計** | — | **30 題** | **30 題** | `p5_01` ~ `p5_30` | **100% 覆蓋所有要求指標** |

---

## 三、UI 介面與操作流程

### 1. 閱讀測驗首頁 (`TOEICReadingHomeView`)
- **頂部 Header**：展示 TOEIC Reading 標題、圖示與整體學習進度卡片（完成度百分比、作答題數、正確率、作答統計）。
- **Part 5 卡片**：
  - 狀態標籤：「開放學習」（綠色 Badge）
  - 題數顯示：「共 30 題・詞性、時態、主謂、代名詞、介連、字彙」
  - 快速開始按鈕：可直接開啟單句填空練習。
- **Part 6 卡片**：
  - 狀態標籤：「即將推出」（灰色 Badge）
  - 說明：段落填空（Text Completion）16 題預留區塊，點擊顯示提示訊息，未偽裝為可作答。
- **Part 7 卡片**：
  - 狀態標籤：「即將推出」（灰色 Badge）
  - 說明：單篇／雙篇／三篇閱讀理解（Reading Comprehension）54 題預留區塊，點擊顯示提示訊息。

### 2. Part 5 單句填空學習介面 (`TOEICReadingLearningView`)
- **進度導航欄**：
  - 顯示目前題號與總題數（例如 `第 1 / 30 題`）
  - 分類標籤 Badge（如 `詞性判斷`、`動詞時態與語態`）與難度星號
  - 右上角即時答對率百分比指示器
- **情境題幹區**：
  - 清晰排版的商務英文句子，空格以底線標註
- **選項作答區**：
  - 4 個選項卡片（A / B / C / D）
  - 未作答時為 Neutral 樣式；點擊選項後**立即呈現色彩反饋**：
    - 正確選項：綠色邊框 + 綠色打勾圖示
    - 選錯選項：紅色邊框 + 紅色叉叉圖示 + 綠色標註出正確答案
- **即時詳解面板**：作答後自動平滑展開：
  - 繁體中文全句翻譯
  - 核心破題策略與文法原則詳細剖析
  - 4 個選項（A、B、C、D）逐項中文解釋，清楚指出為何各干擾項不合文意或文法
- **底部導航列**：
  - 「上一題」按鈕（首題時停用）
  - 「重答此題」按鈕（清除本題狀態重新挑戰）
  - 「下一題」/「完成測驗」按鈕（末題時自動結算並彈出成績總覽）

---

## 四、答題紀錄與 SM-2 資料隔離架構

### 1. 輕量穩定儲存架構
- 專屬類別：`TOEICReadingRecordManager`
- 儲存鍵值：`toeic_reading_records_part5` 等獨立 UserDefaults Key
- 資料結構：
  ```swift
  struct TOEICReadingPartRecord {
      let part: TOEICReadingPart
      var attempts: [String: TOEICReadingQuestionAttempt] // questionId -> attempt
      var completedQuestionIDs: Set<String>
      var lastUpdated: Date
  }
  ```
- 支援功能：
  - 單題完成狀態查詢（`isQuestionAnswered`）
  - 使用者作答答案與對錯歷史保存（`recordAttempt`）
  - 累計作答數與即時正確率計算（`accuracyPercentage`）
  - 一鍵清除與重設（`resetRecords`）

### 2. SM-2 資料隔離驗證
- **驗證方式**：在 `testReadingDoesNotModifySM2` 測試中，先對 `DatabaseManager.shared.getReviewList()` 與 `DatabaseManager.shared.getStatistics()` 取得基準數據，隨後進行大量 Part 5 作答與紀錄儲存，再次比對資料庫數據。
- **結果**：
  - `words` 表格之複習待辦筆數（`reviewList.count`）前後完全一致（`0 == 0`）。
  - `Statistics` 中的 `totalWords`、`learnedWords`、`errorWords`、`reviewDueCount` 零變更。
  - 完全達到與單字 SM-2 間隔複習資料庫的架構隔離。

---

## 五、自動化單元測試清單與執行結果

### 1. 新增 TOEIC Reading Phase 1 專屬測試 (15 項)

測試檔案：`EnglishCoachTests/TOEICReadingPhase1Tests.swift`

| # | 測試方法 | 驗證項目 | 結果 |
| :-: | :--- | :--- | :-: |
| 1 | `testAll30QuestionsLoaded` | 驗證 Part 5 題庫精準載入 30 道原創試題 | **PASSED** (0.001s) |
| 2 | `testUniqueQuestionIDs` | 驗證每道題目具備唯一 ID (`p5_01` ~ `p5_30`) | **PASSED** (0.001s) |
| 3 | `testExactlyFourOptionsPerQuestion` | 驗證每題均有非空的 4 個選項 | **PASSED** (0.001s) |
| 4 | `testCorrectAnswerIndexInRange` | 驗證正解索引介於 0~3 且正解文字一致 | **PASSED** (0.001s) |
| 5 | `testTranslationsPresent` | 驗證題幹繁中翻譯與 4 個選項中文翻譯皆具備 | **PASSED** (0.001s) |
| 6 | `testDetailedExplanationPresent` | 驗證繁中詳細解題策略解析非空且詳實 | **PASSED** (0.001s) |
| 7 | `testOptionExplanationsPresent` | 驗證 4 個選項皆有各自獨立的繁中解析 | **PASSED** (0.001s) |
| 8 | `testCategoryDistribution` | 驗證 6 大知識分類分佈（詞性6、時態6、主謂4、代名3、介連5、字彙6） | **PASSED** (0.001s) |
| 9 | `testCorrectAnswerEvaluation` | 驗證點選正解時判定為正確 | **PASSED** (0.001s) |
| 10 | `testIncorrectAnswerEvaluation` | 驗證點選干擾項時判定為錯誤 | **PASSED** (0.000s) |
| 11 | `testAnswerRecordPersistence` | 驗證作答紀錄保存、讀取、覆寫更新與狀態持久化 | **PASSED** (0.001s) |
| 12 | `testAccuracyCalculation` | 驗證答對率百分比計算正確性（如 3 對 1 錯為 75%） | **PASSED** (0.001s) |
| 13 | `testReadingDoesNotModifySM2` | 驗證閱讀作答不觸碰單字庫 SM-2 複習權重與統計 | **PASSED** (0.027s) |
| 14 | `testListeningBankRemainsIntact` | 驗證聽力 Part 1~4 題庫 (68 筆教材) 完整不受影響 | **PASSED** (0.001s) |
| 15 | `testPart5FilteringAndNavigation` | 驗證分類過濾、Badge 標籤、Part 狀態與導航屬性 | **PASSED** (0.001s) |

### 2. 全專案整合測試統計

```
Test Suite 'All tests' passed at 2026-11-26 14:25:19.957.
	 Executed 311 tests, with 0 failures (0 unexpected) in 53.688 (54.091) seconds
** TEST SUCCEEDED **
```
- **既有測試**：296 項（包含 Photo Translation、AdMob、Quota、Listening Part 1~4、Speech Translation、Daily Practice、App Review 等）**全數維持 PASSED**。
- **新增測試**：15 項全部 PASSED。
- **合計**：**311 項測試 100% 通過**。

---

## 六、iOS Release Build 狀態

執行建置指令：
```bash
xcodebuild build -project EnglishCoach.xcodeproj -scheme EnglishCoach -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO
```

建置輸出結果：
```
** BUILD SUCCEEDED **
```
- 無任何編譯錯誤。
- 無 Swift 模組衝突。
- 符號導航與 Framework 依賴完整解析。

---

## 七、Git 狀態與未提交說明

1. **現有分支**：`main`
2. **穩定基準**：
   - Commit: `ca4794a90bb7023ab7ed176f219846f928d839ee`
   - Tag: `englishcoach-ios-photo-translation-stable-2026-11-26`
3. **專案保護遵循**：
   - 未執行任何 `git commit`。
   - 未執行任何 `git push`。
   - 未執行 `git reset`、`git clean` 或任何重寫歷史的操作。
   - 保留工作目錄中所有既有未提交與未追蹤變更（包括 Android 模組、聽力素材、照片翻譯等）。

---

## 八、後續 Part 6 與 Part 7 擴充性評估

1. **資料模型前瞻性**：
   - 已在 `TOEICReadingModels.swift` 中預先定義 `ReadingPassageType`（email, memo, advertisement, article, notice 等）及 `ReadingPassageItem`、`TOEICReadingUnit`。
   - `TOEICReadingQuestion` 內建 `passageGroupId` 欄位，未來在 Part 6（短文克漏字，每篇 4 題）與 Part 7（單篇 2~4 題、雙篇 5 題、三篇 5 題）可直接透過 `passageGroupId` 與文章主體建立一對多關聯，避免題群被拆散。
2. **題庫結構前瞻性**：
   - `TOEICReadingBank` 具備 `questionsByPart[.part6]` 與 `questionsByPart[.part7]` 插槽，Phase 2 / Phase 3 開發時可直接掛載 `TOEICPart6Data` 與 `TOEICPart7Data`，無需改動架構。
3. **計時與模擬考模組相容性**：
   - 首頁架構與各 Part 資料模型已就位，後續開發 75 分鐘全真閱讀模擬考時，可直接引用 `TOEICReadingBank` 進行 100 題動態抽取與計時器倒數。
