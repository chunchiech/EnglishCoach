# EnglishCoach iOS — TOEIC Reading 模組開發前架構盤點報告 (Phase 0 Audit)

**專案名稱**：EnglishCoach iOS (`/Users/andy/EnglishCoach`)  
**報告日期**：2026-11-26  
**報告階段**：Phase 0（唯讀盤點與架構評估，不修改程式碼、不執行 Migration、不建立 Git Commit）  
**當前基準版本存檔**：
- **Commit SHA**：`ca4794a90bb7023ab7ed176f219846f928d839ee`
- **Annotated Tag**：`englishcoach-ios-photo-translation-stable-2026-11-26`

---

## 一、專案保護與基準確認

1. **版本狀態確認**：
   - 目前已成功建立 iPhone 實機驗收的照片翻譯正式穩定版本存檔（Commit: `ca4794a`，Tag: `englishcoach-ios-photo-translation-stable-2026-11-26`）。
   - 本次盤點嚴格遵循唯讀原則：
     - 未執行 `git checkout`、`git reset`、`git rebase`、`git clean` 或任何修改歷史之指令。
     - 完整保留所有未提交之修改（包含 Android 專案檔案、TOEIC Listening 未追蹤題庫及測試檔案）。
     - 不修改任何 iOS 與 Android 原始碼，不執行任何 SQLite 實體 Migration，不變更版本號。

---

## 二、現有 TOEIC 相關架構深度盤點

### 1. TOEIC 單字資料庫與資料模型
- **資料檔案**：
  - [toeic_3600.csv](file:///Users/andy/EnglishCoach/EnglishCoach/Resources/toeic_3600.csv)：收錄 3,600 個完整校準之 TOEIC 核心單字，依難度分為三階（550+ 基礎、750+ 進階、860+ 金證），欄位已包含 `exam_tags`（例如 `"TOEIC,Reading,Part5,Part7"`, `"TOEIC,Part5,Part6"`）。
  - [DatabaseManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Database/DatabaseManager.swift)：建立 `words` 資料表，具備完整單字屬性（`word`, `phonetic`, `translation`, `example`, `example_translation`, `level`, `topic`, `subtopic`, `part_of_speech`, `exam_tags`）。
- **資料模型**：
  - [Word.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Models/Word.swift)：定義 `Word` 結構體與 `ToeicTarget` 列舉（`.basic`, `.advanced`, `.gold`）。

### 2. 每日單字與每日測驗系統
- **每日學習管理**：
  - [DailyPracticeManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/DailyPracticeManager.swift)：管理每日 10 個免費單字學習額度、PRO 用戶自訂目標（10/20/30/50/100 題）、跨日重置與連續打卡（Streak）。
- **單字測驗流程**：
  - [DailyLearningView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/DailyLearningView.swift)：卡片式學習單字與發音。
  - [QuizView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/QuizView.swift)：每日 4 選 1 選擇題測驗，答題完成後提交至 `DatabaseManager.shared.commitQuizSession`，自動標記 `learned = 1` 並初次建立 SM-2 間隔排程。

### 3. 現有 TOEIC Listening Part 1–4 實作
現有專案中包含兩套不同層次的聽力實作：
1. **全真模擬題目題庫架構**：
   - [TOEICQuestionBank.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Database/TOEICQuestionBank.swift)：管理 Part 1 ~ Part 4 題目與題組，載入 102 道題目：
     - Part 1: [TOEICPart1Data.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Database/TOEICPart1Data.swift)（25 題照片描述）
     - Part 2: [TOEICPart2Data.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Database/TOEICPart2Data.swift)（25 題簡短問答，3 選項 A/B/C）
     - Part 3: [TOEICPart3Data.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Database/TOEICPart3Data.swift)（9 個對話題組，共 26 題）
     - Part 4: [TOEICPart4Data.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Database/TOEICPart4Data.swift)（9 個獨白題組，共 26 題）
   - [TOEICLearningView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICLearningView.swift)：即作即答學習模式（答題後立即展開中文翻譯、關鍵解題線索與選項逐項解析）。
   - [TOEICTestView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICTestView.swift)：模擬考場測驗模式（作答期間不洩漏答案，交卷後產生成績單與完整檢討）。
2. **聽力精聽與跟讀教材模組**：
   - [TOEICListeningBank.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Database/TOEICListeningBank.swift)：將聽力材料拆解為逐句對照之精聽教材（`TOEICListeningMaterial`, `TOEICListeningSentence`）。
   - [TOEICListeningHomeView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICListeningHomeView.swift) 與 [TOEICListeningDetailView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICListeningDetailView.swift)：支援 5 段變速播放（0.8x~1.2x）、中英對照切換、點擊句子即時跳轉。

### 4. 題目資料模型分析
- [TOEICModels.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Models/TOEICModels.swift)：
  - `TOEICPart`：目前僅定義 `case part1, part2, part3, part4`。
  - `TOEICQuestion`：
    - 具備完整題幹、選項（`options: [String]`）、正確答案索引（`correctAnswer: Int`，0-based）、中文翻譯（題幹翻譯、選項翻譯、文章翻譯）、關鍵解題技巧（`keyClue: String`）、逐項解析（`optionExplanations: [String]`）、難度（1~3）與主題分類標籤（`tags: [String]`）。
    - 欄位包含 `audioScript`, `audioFileName`，針對純閱讀題目則為可選或留空。
  - `TOEICQuestionGroup`：以 `questions: [TOEICQuestion]` 封裝一個對話或獨白情境，提供文章與題目之群組對齊。

### 5. 選擇題與答題紀錄架構
- [TOEICTestResult](file:///Users/andy/EnglishCoach/EnglishCoach/Models/TOEICModels.swift#L214)：
  - 記錄測驗 ID、所屬 Part、練習模式、總題數、答對題數、測驗時間戳記與使用者選擇選項字典（`answers: [String: Int]`，即 questionId $\rightarrow$ chosenOptionIndex）。
- [TOEICTestHistoryManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/TOEICTestHistoryManager.swift)：
  - 將歷史測驗結果儲存於 `UserDefaults`（保留最新 50 筆紀錄）。

### 6. 錯題本與學習統計盤點
- **單字錯題本**：
  - [ReviewView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/ReviewView.swift)：透過 `DatabaseManager.shared.getReviewList()` 篩選出 `wrong_count > 0` 或複習時間到期之單字，支援錯題複習測驗。
- **TOEIC 題目專屬錯題本現況**：
  - 目前在 `TOEICTestView` 交卷後，畫面能完整顯示當次測驗的答錯題目與逐題解析。
  - **重要發現**：目前尚未具備「跨測驗場次的持久化 TOEIC 題目錯題本」。一旦關閉成績單，使用者無法在專屬頁面集中複習歷史所有做錯的題型。此項為 Reading 模組設計的核心補強點。

### 7. SM-2 複習系統隔離現況
- [DatabaseManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Database/DatabaseManager.swift)：
  - SM-2 演算法（`updateSM2`）目前僅綁定於 `words` 與 `user_saved_words` 資料表，用於記憶間隔排程（`easiness_factor`, `interval_days`, `next_review_date`）。
  - **架構隔離評估**：現有 SM-2 完全獨立於題目系統。閱讀題目的作答記錄不會污染單字庫的間隔排程，符合「閱讀模組與單字 SM-2 保持適當隔離」之要求。

### 8. Dashboard 與 TOEIC 導航架構
- [DashboardView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/DashboardView.swift)：
  - 定義 `DashboardSheet` 列舉（目前包含 `.learning`, `.quiz`, `.review`, `.paywall`, `.translation`, `.celebration`, `.toeicListening`, `.photoTranslation`）。
  - 在主頁面設有「英文聽力練習 (Part 1~4)」快捷入口按鈕，點擊彈出 `TOEICListeningHomeView`。
  - 目前尚未有 Reading 閱讀專屬按鈕或 Sheet 路由。

### 9. SQLite DatabaseManager 架構
- 目前 `words.db` 初始化三個資料表：
  1. `words`：3,600 筆 TOEIC 單字與進度。
  2. `user_saved_words`：使用者自建與收藏單字（含個人化 SM-2）。
  3. `photo_translation_history`：照片翻譯歷史紀錄。
- 目前尚未建立題目（`toeic_questions`）或篇章（`toeic_passages`）之 SQLite 資料表，聽力題目係透過記憶體結構體載入。

### 10. Premium、廣告與每日免費額度管理
- **訂閱機制**：
  - [PremiumManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/PremiumManager.swift)：基於 StoreKit 2 實現 PRO 權益監聽與購買驗證。
- **全域廣告獎勵管理**：
  - [DailyRewardQuotaManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/DailyRewardQuotaManager.swift)：統籌全 App 每日僅限 1 次 Rewarded Ad 領取（亞洲/台北時區跨日判斷），目前支援 `.combo`, `.voiceTranslation`, `.toeicListening`。
- **聽力額度管理**：
  - [TOEICUsageManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/TOEICUsageManager.swift)：一般用戶各 Part 每日 1 題免費，觀看廣告解鎖 +1 題。
  - [TOEICListeningUsageManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/TOEICListeningUsageManager.swift)：一般用戶每日 1 段免費教材，觀看廣告解鎖 +1 段。

---

## 三、關鍵專屬詞彙搜尋盤點結果

| 搜尋關鍵字 | 搜尋範圍 | 搜尋結果 | 判定與說明 |
| :--- | :--- | :---: | :--- |
| **`TOEICReading`** | 全專案程式碼 | **不存在** | 尚未宣告任何以 `TOEICReading` 為名之類別、結構或視圖。 |
| **`TOEICPart5`** | 全專案程式碼 | **僅存於 CSV 標籤** | 僅在 `toeic_3600.csv` 單字欄位中作為題型分類 tag 出現，無 Swift 型別。 |
| **`TOEICPart6`** | 全專案程式碼 | **僅存於 CSV 標籤** | 僅在 `toeic_3600.csv` 單字欄位中作為題型分類 tag 出現，無 Swift 型別。 |
| **`TOEICPart7`** | 全專案程式碼 | **僅存於 CSV 標籤** | 僅在 `toeic_3600.csv` 單字欄位中作為題型分類 tag 出現，無 Swift 型別。 |
| **`ReadingQuestion`** | 全專案程式碼 | **不存在** | 尚未建立獨立之閱讀專用題目結構體。 |
| **`ReadingPassage`** | 全專案程式碼 | **不存在** | 尚未建立閱讀文章/篇章資料模型。 |
| **`ReadingTest`** | 全專案程式碼 | **不存在** | 尚未建立閱讀專屬測驗流程控制器或 View。 |
| **`TOEICQuestionBank`** | 全專案程式碼 | **存在** | [TOEICQuestionBank.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Database/TOEICQuestionBank.swift)，目前僅註冊載入 Part 1 ~ Part 4 聽力題目。 |

---

## 四、TOEIC Reading 目標規格與考試結構拆解

### 1. 正式考試標準架構（合計 100 題，建議測驗時間 75 分鐘）

```mermaid
flowchart TD
    subgraph TOEIC_Reading["TOEIC Reading 閱讀測驗 (100 題 / 75 分鐘)"]
        direction TB
        Part5["Part 5: Incomplete Sentences\n單句填空 (30 題)\n題號 101 ~ 130\n建議時間: 12~15 分鐘"]
        Part6["Part 6: Text Completion\n段落填空 (16 題 / 4 篇)\n題號 131 ~ 146\n建議時間: 8~10 分鐘"]
        Part7["Part 7: Reading Comprehension\n閱讀理解 (54 題)\n題號 147 ~ 200\n建議時間: 50~55 分鐘"]
        
        Part7 --> P7_Single["單篇閱讀 (Single Passages)\n約 10 篇 (29 題)\n題號 147 ~ 175"]
        Part7 --> P7_Double["雙篇閱讀 (Double Passages)\n2 組 (10 題)\n題號 176 ~ 185"]
        Part7 --> P7_Triple["三篇閱讀 (Triple Passages)\n3 組 (15 題)\n題號 186 ~ 200"]
    end
```

### 2. 各 Part 題型與內容規劃要求

#### Part 5: Incomplete Sentences 單句填空（30 題）
- **特點**：無獨立文章，單句題幹帶有一個底線空格 `______`，4 個選項（A, B, C, D）。
- **涵蓋考點**：
  1. 詞性判斷（名詞、動詞、形容詞、副詞位置）。
  2. 動詞時態與被動語態（過去式、現在完成式、未來式、被動式）。
  3. 主謂一致與代名詞格位（主格、受格、所有格、反身代名詞）。
  4. 連接詞 vs 介系詞（`although` vs `in spite of`, `because` vs `due to`）。
  5. 關係代名詞與關係副詞（`who`, `which`, `that`, `where`, `whose`）。
  6. 商務核心詞彙與固定搭配片語（`comply with`, `contingent upon`）。

#### Part 6: Text Completion 短文填空（16 題，4 篇文章各 4 題）
- **特點**：一篇文章包含 4 個標號空格（`[131]`, `[132]`, `[133]`, `[134]`），對應 4 道獨立題目。
- **文章類型**：電子郵件（Email）、備忘錄（Memo）、通告（Notice）、商業書信（Letter）、新聞簡報（Press Release）。
- **題型配比**：
  - 每篇 3 題為文法/詞彙克漏字。
  - 每篇固定包含 1 題「完整句子插入題」（Sentence Insertion，考驗整段文章前後連貫性與邏輯承接）。

#### Part 7: Reading Comprehension 閱讀理解（54 題）
- **特點**：分為單篇、雙篇、三篇閱讀，必須保持篇章完整呈現，且多道題目與篇章緊密綁定。
- **結構分布**：
  - **單篇閱讀（Single Passages，29 題）**：約 10 篇文章，每篇附帶 2 ~ 4 題。涵蓋即時通訊訊息串（Text message chain）、廣告（Advertisement）、公告（Announcement）、行程表（Schedule）、發票與表格（Invoice/Form）。
  - **雙篇閱讀（Double Passages，10 題）**：2 組，每組兩篇關聯文件，各附 5 題。例如：
    - 篇章 A：研討會邀請函或課程報名簡章；篇章 B：學員退費或異動申請電子郵件。
    - 考點包含「跨文件交叉比對題」（Cross-referencing questions）。
  - **三篇閱讀（Triple Passages，15 題）**：3 組，每組三篇關聯文件，各附 5 題。例如：
    - 篇章 A：產品訂購合約；篇章 B：物流延遲通知信；篇章 C：客戶投訴與補償確認單。
    - 考點包含多文本綜合推論與時序推導。

---

## 五、技術架構評估與重用策略

### 1. 現有架構可重用清單

| 現有模組 / 程式碼 | 重用方式與角色 | 調整幅度 |
| :--- | :--- | :---: |
| **`TOEICQuestion`** | 作為 Part 5/6/7 之題目基底資料結構（題幹、4 選項、答案、詳解、標籤、難度） | 極小（音訊欄位設為可選） |
| **`TOEICQuestionGroup`** | 作為 Part 6 題組或 Part 7 單篇閱讀容器（包含文章文本、翻譯與綁定題目陣列） | 中等（擴充支援多篇閱讀） |
| **`TOEICTestResult`** | 記錄閱讀模擬考成績（Part、模式、總題數、答對數、作答選項字典） | 最小 |
| **`TOEICTestHistoryManager`** | 保存閱讀測驗歷史紀錄與分數折線圖 | 最小 |
| **`TOEICLearningView`** | 重用其「即作即答」之選項卡片樣式、點擊反饋、逐項詳解與關鍵字提示展開邏輯 | 中等（適配閱讀文章上下分欄） |
| **`TOEICTestView`** | 重用其「考場測驗」邏輯、交卷防護對話框、成績卡與逐題複習視圖 | 中等（增加 75 分鐘計時器與題號導航卡） |
| **`PremiumManager`** | 控管閱讀完整 100 題模擬考與無限次題庫練習權益 | 直接重用 |
| **`AdManager`** | 提供一般用戶每日額外練習額度之 Rewarded Ad 播放 | 直接重用 |
| **`DailyRewardQuotaManager`** | 擴充支援 `.toeicReading` 獎勵類型，確保與聽力/單字共用每日 1 次廣告上限 | 極小（新增 Enum Case） |
| **`DashboardView`** | 新增閱讀測驗入口快捷按鈕與進度展示 | 最小 |

### 2. 閱讀模組與單字 SM-2 之適當隔離
- **原則**：閱讀答題屬於情境測驗（Reading Assessment），不應直接自動變更 `words` 資料庫中的 SM-2 間隔（`easiness_factor` 與 `next_review_date`）。
- **解法**：
  - 閱讀測驗之答題記錄儲存於獨立的 `toeic_reading_test_history` 與 `toeic_reading_wrong_questions`。
  - 若使用者在閱讀解析中點擊特定單字「加入個人生詞本」，才呼叫 `DatabaseManager.shared.addUserSavedWord`，此時才獨立進行單字記憶追蹤，達成完美架構隔離。

### 3. 文章與題目的穩定關聯架構設計

為徹底避免「題目被拆散」或「雙篇/三篇閱讀找不到對應文本」，建議規劃專用之篇章資料模型：

```swift
// MARK: - Reading Passage Sub-models

public enum ReadingPassageType: String, Codable {
    case email = "email"
    case memo = "memo"
    case notice = "notice"
    case article = "article"
    case advertisement = "advertisement"
    case textMessage = "text_message"
    case webPage = "web_page"
    case invoice = "invoice"
    case schedule = "schedule"
}

public struct ReadingPassageItem: Identifiable, Codable, Equatable {
    public let id: String
    public let label: String           // e.g. "Document 1", "Email", "Invoice"
    public let type: ReadingPassageType
    public let title: String
    public let content: String         // Formatted English text (with paragraph breaks)
    public let translation: String     // Traditional Chinese translation
    public let senderRecipientHeader: String? // e.g. "From: ... To: ... Date: ..."
}

public struct TOEICReadingUnit: Identifiable, Codable, Equatable {
    public let id: String
    public let part: TOEICPart         // .part6 or .part7
    public let sectionTitle: String    // e.g. "Questions 131-134 refer to the following memo."
    public let passages: [ReadingPassageItem] // 1 for Part 6 & P7 Single; 2 for P7 Double; 3 for P7 Triple
    public let questions: [TOEICQuestion]    // Bound questions (4 for P6; 2~5 for P7)
}
```

- **穩定性保證**：
  - `TOEICReadingUnit` 將篇章與題目緊密綁定，UI 呈現時直接以 Unit 為單位讀取。
  - 無論如何抽樣或分頁，題組內題目永遠與所屬文章同時載入，絕不發生單獨抽出第 178 題卻遺失第 1 篇發票文章的情形。

### 4. 75 分鐘全真模擬考機制設計
- **倒數計時器（Countdown Timer）**：
  - 設定 4,500 秒（75 分鐘）。
  - 使用 `TimelineView` 或基於系統 `Date()` 的差值計時，即使 App 進入背景或手機鎖定，重新開啟時自動依據 `Date().timeIntervalSince(startTime)` 精準校正剩餘秒數。
- **100 題作答導航抽屜（Question Grid Drawer）**：
  - 提供 101 ~ 200 題即時矩陣視圖。
  - 狀態區分：⚪ 未作答、🟣 已作答、🚩 標記待複查（Mark for review）。
  - 點擊任意題號可瞬間跳轉至該題或該題組。
- **交卷與自動評分換算**：
  - 交卷前彈窗提示未作答題數。
  - 時間歸零（00:00）時自動強制交卷。
  - 內建 ETS Reading 原始分（Raw Score 0~100）至量表分（Scaled Score 5~495）對照表。

---

## 六、SQLite 資料庫變更與儲存設計建議

### 1. 儲存架構評估：靜態 Swift 題庫 vs SQLite 資料庫

| 方案 | 優點 | 缺點 | 評估結論 |
| :--- | :--- | :--- | :--- |
| **方案 A：全資料庫化**<br>(所有文章與題目寫入 SQLite) | 動態更新題目無須發布 App 版本 | 需要寫入數十萬字的大型文本，Migration 風險高，富文本與多層次巢狀結構反序列化耗能 | 不建議作為初期核心 |
| **方案 B：混合架構（推薦）**<br>**題庫以 Swift 靜態架構管理**<br>**作答狀態與錯題本以 SQLite 管理** | 1. 題庫百分之百型別安全、零 Migration 崩潰風險。<br>2. 承襲現有 `TOEICPart1~4Data` 模式，架構高度一致。<br>3. 作答進度、75 分鐘暫存、錯題本透過 SQLite 持久化，重開 App 狀態不遺失。 | 題庫更新需隨 App 版本發布 | **強烈推薦 (Recommended)** |

### 2. 建議新增之 SQLite 資料表（於後續開發階段實施）

```sql
-- 1. 閱讀模擬考未完成作答狀態暫存表（支援斷點續答）
CREATE TABLE IF NOT EXISTS toeic_reading_test_sessions (
    id TEXT PRIMARY KEY,
    session_type TEXT NOT NULL,          -- 'part_practice' or 'full_mock_100'
    target_part TEXT,                    -- 'part5', 'part6', 'part7', or 'all'
    start_time TEXT NOT NULL,
    elapsed_seconds INTEGER DEFAULT 0,
    remaining_seconds INTEGER DEFAULT 4500,
    answers_json TEXT NOT NULL,          -- JSON: {"101": 2, "102": 0, ...}
    bookmarks_json TEXT,                 -- JSON array: ["105", "134"]
    is_completed INTEGER DEFAULT 0,
    updated_at TEXT NOT NULL
);

-- 2. 閱讀專屬持久化錯題本資料表
CREATE TABLE IF NOT EXISTS toeic_reading_wrong_questions (
    question_id TEXT PRIMARY KEY,
    part TEXT NOT NULL,                  -- 'part5', 'part6', 'part7'
    passage_group_id TEXT,
    wrong_count INTEGER DEFAULT 1,
    last_wrong_date TEXT NOT NULL,
    last_selected_option INTEGER,
    is_mastered INTEGER DEFAULT 0,       -- 0: 待複習, 1: 已掌握
    notes TEXT
);
CREATE INDEX IF NOT EXISTS idx_reading_wrong_part ON toeic_reading_wrong_questions(part);
CREATE INDEX IF NOT EXISTS idx_reading_wrong_mastered ON toeic_reading_wrong_questions(is_mastered);

-- 3. 閱讀歷史測驗分數紀錄表
CREATE TABLE IF NOT EXISTS toeic_reading_history (
    id TEXT PRIMARY KEY,
    test_date TEXT NOT NULL,
    test_mode TEXT NOT NULL,             -- 'learning', 'test', 'full_simulation'
    target_part TEXT NOT NULL,           -- 'part5', 'part6', 'part7', 'full'
    total_questions INTEGER NOT NULL,
    correct_count INTEGER NOT NULL,
    scaled_score INTEGER,                -- 5 ~ 495
    time_spent_seconds INTEGER,
    answers_json TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_reading_history_date ON toeic_reading_history(test_date);
```

---

## 七、題庫品質標準規範（未來題庫開發準則）

1. **嚴格原創性與版權遵循**：
   - 所有題目均必須為符合真實 TOEIC 出題原則之原創或授權內容，嚴禁直接複製 ETS 官方真題或第三方版權題庫。
2. **完整性規格要求（零缺失原則）**：
   - 每道題目必須 100% 具備：
     - `id`：唯一定位碼（例如 `p5_001`, `p6_g01_q01`, `p7_g01_q01`）。
     - `part`：明確指定所屬 Part（`.part5`, `.part6`, `.part7`）。
     - `prompt`：題幹句子或問題內容。
     - `options`：完整 4 個選項（A, B, C, D）。
     - `correctAnswer`：精確的正確索引值（0 ~ 3）。
     - `promptTranslation` 與 `optionsTranslation`：地道繁體中文翻譯。
     - `keyClue`：核心解題關鍵策略。
     - `optionExplanations`：4 個選項個別的對錯原因分析（絕不允許僅寫「語意不合」等敷衍文字）。
     - `difficulty`：1（550+ 基礎）、2（750+ 進階）、3（860+ 金證）。
     - `tags`：考點標籤（如 `["Grammar", "Tense"]` 或 `["Vocabulary", "Logistics"]`）。
3. **Part 6 與 Part 7 篇章專屬規範**：
   - Part 6 必須確保文章內的標號 `[131]` 與題目的 `id` 對應順序完全吻合。
   - Part 7 雙篇與三篇閱讀必須明確標明篇章標籤（例如 Document 1, Document 2），題目必須包含至少 1 ~ 2 題跨篇交叉比對題。

---

## 八、UI 頁面設計與使用者操作流程

### 1. 使用者操作流程圖

```mermaid
flowchart TD
    Dashboard["主頁 Dashboard"] -->|點擊「英文閱讀測驗」| ReadingHome["TOEIC 閱讀主頁 (TOEICReadingHomeView)"]
    
    ReadingHome --> ModeSelect{"選擇練習模式"}
    
    ModeSelect -->|單元分項練習| PartSelect["Part 5 / Part 6 / Part 7 選擇"]
    PartSelect -->|即作即答| LearningView["閱讀學習視圖 (即時解析)"]
    PartSelect -->|限時小測驗| TestView["單元測驗視圖 (交卷後詳解)"]
    
    ModeSelect -->|全真模擬考| MockExamIntro["75 分鐘全真模考說明頁"]
    MockExamIntro -->|開始測驗| MockExam["100 題模擬考視圖 (75 分鐘倒數)"]
    MockExam -->|交卷確認| MockScorecard["成績單 (ETS 495 分換算 + 弱點分析)"]
    
    ReadingHome -->|點擊錯題本| WrongBook["閱讀專屬錯題本 (集中複習)"]
    ReadingHome -->|歷史紀錄| HistorySheet["歷史成績清單"]
```

### 2. 核心畫面規劃

1. **閱讀主頁（`TOEICReadingHomeView.swift`）**：
   - 頂部：每日閱讀免費練習額度卡片（支援觀看廣告領取額外題數）。
   - 中部：全真 75 分鐘模擬考快捷 Banner（PRO 標籤）。
   - 下部：Part 5、Part 6、Part 7 獨立卡片，提供題數說明、掌握度進度條、學習模式與測驗模式按鈕。
   - 導航列：錯題本按鈕與歷史紀錄圖示。
2. **Part 5 單句練習視圖**：
   - 簡潔卡片式排版，上方大字展示題幹（帶底線空格），下方 4 個圓角選項按鈕。
3. **Part 6 & Part 7 文章對照閱讀視圖**：
   - **雙篇/三篇切換器**：在文章卡片頂部以 Segmented Tab 快速切換（如 `[文件 1: 廣告]`、`[文件 2: 郵件]`）。
   - **題組對照**：文章區塊支援獨立滾動，下方顯示當前題組之子題目；或支援「展開完整文章」浮動視窗，保證作答時隨時可查閱文章。
4. **100 題模擬考作答視圖（`TOEICReadingMockExamView.swift`）**：
   - 頂部常駐：剩餘時間倒數計時器（`74:59`）與進度條。
   - 底部工具列：上一題、下一題、標記待查（Flag）、題號清單抽屜（Sheet Grid）。

---

## 九、需要新增的檔案規劃清單

### 1. Models 資料模型 (新增 2 檔)
- `EnglishCoach/Models/TOEICReadingModels.swift`：定義 `TOEICReadingPart`、`ReadingPassageItem`、`TOEICReadingUnit`、`ReadingMockSession`、ETS 分數換算器。
- `EnglishCoach/Models/TOEICReadingWrongQuestion.swift`：定義閱讀錯題模型。

### 2. Database & Bank 題庫 (新增 4 檔)
- `EnglishCoach/Database/TOEICReadingBank.swift`：中央閱讀題庫管理器。
- `EnglishCoach/Database/TOEICPart5Data.swift`：Part 5 單句填空題庫（30 題原創題庫）。
- `EnglishCoach/Database/TOEICPart6Data.swift`：Part 6 短文填空題庫（4 篇短文，16 題原創題庫）。
- `EnglishCoach/Database/TOEICPart7Data.swift`：Part 7 閱讀理解題庫（涵蓋單篇、雙篇、三篇，54 題原創題庫）。

### 3. Utils 管理器 (新增 2 檔)
- `EnglishCoach/Utils/TOEICReadingUsageManager.swift`：閱讀專屬每日額度與跨日重置。
- `EnglishCoach/Utils/TOEICReadingHistoryManager.swift`：模擬考成績與錯題本 SQLite/UserDefaults 儲存。

### 4. Views 視圖 (新增 5 檔)
- `EnglishCoach/Views/TOEIC/TOEICReadingHomeView.swift`：閱讀專區主頁。
- `EnglishCoach/Views/TOEIC/TOEICReadingLearningView.swift`：即作即答學習視圖。
- `EnglishCoach/Views/TOEIC/TOEICReadingTestView.swift`：單元測驗視圖。
- `EnglishCoach/Views/TOEIC/TOEICReadingMockExamView.swift`：75 分鐘全真模擬考視圖（含計時器與 100 題抽屜）。
- `EnglishCoach/Views/TOEIC/TOEICReadingScorecardView.swift`：閱讀成績單、量表分換算與檢討視圖。

---

## 十、測試計畫 (Test Plan)

| 測試階段 | 測試檔案名稱 | 核心驗證指標 | 預期結果 |
| :--- | :--- | :--- | :---: |
| **Phase 1: 模型與題庫測試** | `TOEICReadingModelTests.swift` | 1. 驗證 Part 5 (30 題)、Part 6 (16 題)、Part 7 (54 題) 合計 100 題。<br>2. 驗證所有題目皆有有效之 4 選項、正確解答 (0~3) 與完整繁體中文解析。<br>3. 驗證文章與題目之 `questionGroupId` 關聯無孤兒題目。 | **PASS** |
| **Phase 2: 計時器與模擬考測試** | `TOEICReadingMockExamTests.swift` | 1. 75 分鐘（4500 秒）倒數推進精確性。<br>2. App 背景暫停、喚醒後時間差補正。<br>3. 100 題作答狀態序列化與反序列化（斷點續答）。<br>4. ETS 原始分至量表分換算公式正確性。 | **PASS** |
| **Phase 3: 篇章切換與排版測試** | `TOEICReadingPassageTests.swift` | 1. Part 6 挖空標記 `[131]~[134]` 解析與題目對齊。<br>2. Part 7 雙篇與三篇閱讀 Tab 切換狀態獨立。<br>3. 題目跨頁切換時文章捲動位置防護。 | **PASS** |
| **Phase 4: 額度與廣告整合測試** | `TOEICReadingQuotaTests.swift` | 1. 一般用戶免費題數扣除與防透支。<br>2. Rewarded Ad 解鎖額外練習。<br>3. 與 `DailyRewardQuotaManager` 台北時區每日上限連動防禦。<br>4. PRO 用戶無限制使用防護。 | **PASS** |
| **Phase 5: 既有功能無損回歸** | `TOEICListeningPhase1~5Tests.swift` | 驗證既有 296 題單元測試全部持續 PASS，聽力模組未受任何影響。 | **PASS** |

---

## 十一、建議分階段開發順序

```mermaid
graph LR
    P0["Phase 0\n架構盤點 (本階段完成)"] --> P1["Phase 1\n資料模型與 Part 5 (30 題)\n單句填空模組"]
    P1 --> P2["Phase 2\nPart 6 (16 題 / 4 篇)\n短文填空與句子插入題"]
    P2 --> P3["Phase 3\nPart 7 (54 題)\n單篇/雙篇/三篇閱讀對照"]
    P3 --> P4["Phase 4\n75 分鐘全真模擬考\n計時器與 100 題導航"]
    P4 --> P5["Phase 5\n閱讀錯題本、額度與\nPRO 權限整合"]
    P5 --> P6["Phase 6\n全套測試、Release Build\n與實機驗收"]
```

1. **Phase 1：基礎模型與 Part 5 單句填空（30 題）**
   - 建立 `TOEICReadingModels.swift`。
   - 實作 `TOEICPart5Data.swift`（30 題高質量原創單句填空題）。
   - 實作 Part 5 練習視圖與單元測試。
2. **Phase 2：Part 6 短文填空（16 題 / 4 篇短文）**
   - 實作 `TOEICPart6Data.swift`。
   - 支援文章標號挖空排版與第 4 題「句子插入題」UI 呈現。
3. **Phase 3：Part 7 閱讀理解（54 題）**
   - 實作 `TOEICPart7Data.swift`（單篇、雙篇、三篇）。
   - 實作多篇切換 Tab 與題組滾動聯動。
4. **Phase 4：75 分鐘 100 題全真模擬考試**
   - 整合 Part 5 + 6 + 7 合計 100 題完整試卷。
   - 實作 75 分鐘背景安全倒數計時器、100 題作答矩陣抽屜與 ETS 量表分換算。
5. **Phase 5：閱讀專屬錯題本與商業化額度**
   - 建立 SQLite 閱讀錯題本資料表與複習頁面。
   - 整合 `DailyRewardQuotaManager` 與 `PremiumManager`。
6. **Phase 6：全套自動化測試與 Release Build 實機驗收**
   - 撰寫完整 Phase 1 ~ 5 單元測試。
   - 驗證 Release Build，產出實機驗收指引。

---

## 十二、可能影響既有功能的風險評估與防護措施

1. **`TOEICPart` Enum 擴充衝突風險**：
   - **風險**：若直接在既有的 `TOEICPart` 中加入 `case part5, part6, part7`，現有的 `TOEICHomeView` 因使用 `ForEach(TOEICPart.allCases)` 會直接把閱讀 Part 渲染進原有的「聽力專區」中。
   - **防護措施**：在 `TOEICPart` 內新增過濾屬性（`isListening: Bool`, `isReading: Bool`），或定義專屬的 `TOEICReadingPart`，確保既有聽力頁面不受任何干擾。
2. **75 分鐘長時間測驗之記憶體與狀態遺失風險**：
   - **風險**：若使用者在測驗第 60 分鐘時切換至其他 App 或接聽電話，系統記憶體回收可能導致作答狀態或計時器重置。
   - **防護措施**：每一題點選選項時，立即非同步寫入 SQLite `toeic_reading_test_sessions` 暫存，計時器採用系統絕對時間差值計算，隨時可 100% 恢復作答現場。
3. **小螢幕設備（如 iPhone SE）長篇閱讀排版風險**：
   - **風險**：Part 7 雙篇與三篇閱讀文章長達數百字，若與題目共用單一垂直滾動視圖，使用者來回滑動尋找答案體驗極差。
   - **防護措施**：文章與題目採「上下分割獨立捲動」或「收折式浮動文章抽屜」設計，並在雙篇/三篇頂部設置明確切換標籤。
4. **Rewarded Ad 跨功能每日配額競爭**：
   - **風險**：`DailyRewardQuotaManager` 規範全 App 每日僅限 1 次 Rewarded Ad 領取。若閱讀模組未妥善對接，可能引發配額超額或衝突。
   - **防護措施**：嚴格呼叫 `DailyRewardQuotaManager.shared.claimDailyReward`，在使用者看過聽力或單字廣告後，閱讀頁面正確提示今日獎勵已領取，導引升級 PRO。

---

## 十三、Phase 0 結論

本階段已全面完成 EnglishCoach iOS 專案針對 TOEIC Reading 模組之唯讀盤點。目前現有系統架構具備極佳的模組化設計，現有的題庫架構、評分模型與商業化額度機制均可高度重用。後續開發只需新增閱讀專屬模型、原創題庫資料與多篇章閱讀 UI，完全能在零破壞現有功能（特別是剛通過驗收之照片翻譯與聽力 Part 1–4）的前提下，平滑導入 100 題 / 75 分鐘的完整 TOEIC Reading 旗艦功能。
