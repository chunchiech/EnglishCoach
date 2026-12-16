# EnglishCoach iOS — TOEIC Reading Phase 3 (Part 7 Reading Comprehension) 開發報告

## 執行摘要
本階段已正式完成 **TOEIC Reading Phase 3：Part 7 Reading Comprehension（閱讀理解）** 之模組開發與完整整合。
承襲 Phase 1（Part 5，30 題）與 Phase 2（Part 6，16 題）的架構體系，本階段依據標準 TOEIC 規格實作了共 **54 道原創題目**，精準對應官方題號 **第 147 題至第 200 題**。

至此，**TOEIC 閱讀測驗 100 題完整架構**（Part 5：30 題、Part 6：16 題、Part 7：54 題）已在 iOS 端全面建置完成！

在專案保護原則下（**未執行 Git Commit、未執行 Git Push、未執行 git reset / clean / rebase，完整保留所有既有未提交與未追蹤變更**），全套測試（包含 Part 5、Part 6、Part 7、聽力 Part 1~4、照片翻譯及既有功能共 **337 項測試**）**100% 全數通過**，且 **iOS Release Build** 構建成功。

---

## 1. Part 7 題庫配置與文章架構 (TOEICPart7Data)
題庫建置於 [TOEICPart7Data.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Database/TOEICPart7Data.swift)，涵蓋 16 個獨立題組、28 篇多樣化商務文體，題號由 147 至 200 連續且無重複：

### A. Single Passages（單篇閱讀）：11 題組，共 29 題 (Q147–Q175)
| 題組 ID | 文章類型 | 主題情境 | 題數 | 題號範圍 | 涵蓋考點分類 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `p7_unit_01` | 商務電子郵件 (Email) | IT 全公司強制多因素驗證 (MFA) 設定指引 | 2 題 | 147–148 | 目的主旨、細節資訊 |
| `p7_unit_02` | 內部備忘錄 (Memo) | 四樓設施全面整修與臨時共享座位排程 | 2 題 | 149–150 | 細節資訊、推論判斷 |
| `p7_unit_03` | 商務廣告 (Advertisement) | SavoryBites 企業餐飲外燴服務與首購優惠 | 2 題 | 151–152 | 細節資訊、否定/排除 (NOT) |
| `p7_unit_04` | 線上對話記錄 (Online Chat) | 物流港口碼頭吊車維護致貨櫃延誤應變調度 | 2 題 | 153–154 | 目的主旨、推論判斷 (發言意圖) |
| `p7_unit_05` | 商務正式信函 (Letter) | 數位行銷合約年度續約提案與費率優惠條款 | 3 題 | 155–157 | 目的主旨、細節資訊、語境字彙 (retain) |
| `p7_unit_06` | 活動議程表 (Schedule) | 太平洋金融科技高峰論壇 (FinTech) 日程表 | 3 題 | 158–160 | 細節資訊、細節資訊、推論判斷 |
| `p7_unit_07` | 顧客評價回饋 (Review) | 巨景行政會議中心三天企業領導峰會五星評價 | 3 題 | 161–163 | 主旨大意、細節資訊、推論判斷 |
| `p7_unit_08` | 財經新聞專題 (Article) | Solaris Power 獲 8,000 萬美元融資建電池廠 | 3 題 | 164–166 | 主旨大意、細節資訊、語境字彙 (surpass) |
| `p7_unit_09` | 企業規範指引 (Instructions) | 差旅與公務費用報銷政策、單據要求與審批期限 | 3 題 | 167–169 | 目的主旨、細節資訊、否定/排除 (NOT) |
| `p7_unit_10` | 正式公告 (Announcement) | 頂峰製藥第八屆年度慈善 5 公里趣味路跑嘉年華 | 3 題 | 170–172 | 目的主旨、細節資訊、代名詞指涉 (them) |
| `p7_unit_11` | 商業請款發票 (Invoice) | 人體工學升降桌與網椅採購發票與付款條件 | 3 題 | 173–175 | 細節資訊、推論判斷、細節資訊 |

### B. Double Passages（雙篇閱讀）：2 題組，共 10 題 (Q176–Q185)
| 題組 ID | 文章組合 | 情境與跨篇核心關聯 | 題數 | 題號範圍 | 跨篇題與重要考點 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `p7_unit_12` | 需求諮詢信 + 軟體方案提案書 | 零售集團詢問 8 門市庫存系統 (預算 $26,000)，軟體公司提供 Standard / Enterprise / Ultimate 三級方案 | 5 題 | 176–180 | **Q178 (跨篇比對預算與門市數量選出 Enterprise 方案)**、Q179 (streamline 字彙)、**Q180 (跨篇核對 6/15 前免收 $2,000 移轉費)** |
| `p7_unit_13` | 產品召回公告 + 保固索賠維修信 | 事務機電源短路召回公告（批次 2601-2604），律師事務所依序號 (PP45-2603-9941) 要求到府更換阻燃模組 | 5 題 | 181–185 | Q181 (召回原因)、Q182 (免費更換模組)、**Q183 (跨篇比對批次序號確認符合資格)**、**Q185 (跨篇核對檢附發票與保固卡)** |

### C. Triple Passages（三篇閱讀）：3 題組，共 15 題 (Q186–Q200)
| 題組 ID | 三篇組合 | 情境與跨篇核心關聯 | 題數 | 題號範圍 | 跨篇題與重要考點 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `p7_unit_14` | 徵才廣告 + 應徵者求職信 + 視訊面試邀請函 | 媒體總監職缺偏好西語，應試者門多薩寄信應徵，人資邀請參加 3 人視訊面試並準備 10 分鐘簡報 | 5 題 | 186–190 | Q186 (NOT 題)、**Q187 (跨篇比對墨西哥成長與西語專長)**、**Q188 (跨篇計算 9/5 投遞比 9/10 截止早 5 天)**、**Q190 (跨篇統合面試委員名單)** |
| `p7_unit_15` | 採購發票 + 承運商中斷公告 + 客服補償信 | 咖啡館訂購咖啡機與咖啡豆，遇暴雪結冰封路延遲，批發商退還 $250 運費並改於 10/8 專車送達 | 5 題 | 191–195 | Q191 (採購品項)、Q192 (暴雪延誤)、**Q193 (跨篇核對退還 $250 運費)**、**Q194 (跨篇比對新送達日 10/8)**、Q195 (reimbursement 字彙) |
| `p7_unit_16` | 高峰會公告 + 主講人簡介 + 與會者評估問卷 | 瑞士日內瓦供應鏈峰會，永續長范斯博士主講零碳貨運，總監奧康納早鳥報名並給予回饋 | 5 題 | 196–200 | **Q196 (跨篇對照 10/10 報名享 $550 早鳥價)**、**Q197 (跨篇整合零排放教科書主題)**、Q198 (永續長職務)、**Q199 (跨篇整合風力帆技術)**、Q200 (Wi-Fi 與插座不足) |

---

## 2. 資料模型與題庫管理擴充
1. **`TOEICReadingModels.swift`**：
   - `TOEICReadingPart.isAvailable`：`part7` 正式改為 `true`，標籤為「開放學習」，`isComingSoon` 為 `false`。
   - `ReadingPassageSetType`：新增枚舉 (`single`, `double`, `triple`)，支援圖示、標題與篩選器。
   - `ReadingPassageType`：擴充新增 `chat`, `review`, `instructions`, `announcement` 等豐富商務文體。
   - `ReadingPassageItem`：新增 `passageGroupId`、`difficulty`、`wordCount`，具備向下相容預設值。
   - `TOEICReadingQuestion`：新增 `questionNumber`（147 至 200）與 `displayQuestionNumber` 屬性。
   - `TOEICReadingCategory`：擴充 `mainIdea`, `specificInformation`, `inference`, `vocabularyInContext`, `purpose`, `negativeFact`, `reference`, `crossTextConnection`。
2. **`TOEICReadingBank.swift`**：
   - 載入 `TOEICPart7Data.loadUnits()`，自動整合 16 個題組與 54 道題目。
   - 題庫總題數達到 **100 題**（Part 5: 30 + Part 6: 16 + Part 7: 54）。

---

## 3. 使用者介面設計 (TOEICReadingPart7View)
新增專屬 SwiftUI 視圖 [TOEICReadingPart7View.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingPart7View.swift)：
1. **篇章分類切換列 (Segment Filter Bar)**：
   - 支援「全部 (54題)」、「單篇 (29題)」、「雙篇 (10題)」、「三篇 (15題)」快速水平滑動篩選。
2. **多篇文章分頁卡片 (Passages Multi-Tab Card)**：
   - 針對雙篇與三篇閱讀，提供「篇章 1」、「篇章 2」、「篇章 3」平滑標籤切換，解決長篇擠壓螢幕問題。
   - 支援展開 / 收合機制，提供最佳 iPhone 閱讀可讀性。
   - 每一篇章皆支援一鍵切換「繁體中文全文對照」，背景底色清楚分離原文與譯文。
3. **作答與反饋區**：
   - 明確標示題號（`Question 147` ~ `Question 200`）與考點徽章（如「跨篇」、「主旨」、「排除」）。
   - 四選一即時點擊判定，綠色勾勾與紅色叉叉清晰直覺。
   - 完整中文解析面板：包含題目繁中翻譯、解題關鍵剖析、(A)(B)(C)(D) 四個選項逐項詳細解說。
4. **導航與結算面板**：
   - 支援上一題、下一題按鈕跨題組無縫切換。
   - 題組完成時自動跳出「題組完成結算卡」，顯示答題分數、正確率、逐題檢視、重新練習及前往下一題組功能。

---

## 4. 閱讀首頁整合 (TOEICReadingHomeView)
更新 [TOEICReadingHomeView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICReadingHomeView.swift)：
- **Part 7 正式開放**：狀態徽章顯示「開放學習」，點擊卡片直接開啟 `TOEICReadingPart7View`。
- **總進度全面整合 100 題**：
  - 閱讀總進度卡精確計算 Part 5、Part 6、Part 7 答題總和：`已完成 X / 100 題 (Part 5: A/30 ・ Part 6: B/16 ・ Part 7: C/54)`。
  - 綜合正確率指標即時連動計算。

---

## 5. 紀錄隔離與 SM-2 零污染驗證
- **獨立儲存鍵**：[TOEICReadingRecordManager.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Utils/TOEICReadingRecordManager.swift) 使用獨立 UserDefaults 鍵值 `toeic_reading_records_part7`。
- **完全隔離**：
  - Part 7 作答完全不影響 Part 5 (`toeic_reading_records_part5`) 及 Part 6 (`toeic_reading_records_part6`)。
  - 不寫入或更動 SQLite `words.db`、`daily_learning` 或 `review_queue`。
  - SM-2 單字記憶複習排程與單字庫統計數據 100% 保持獨立零干擾。

---

## 6. 自動化單元測試結果
在 [TOEICReadingPhase3Tests.swift](file:///Users/andy/EnglishCoach/EnglishCoachTests/TOEICReadingPhase3Tests.swift) 中實作 13 項專屬測試：
1. `testPart7Data_loadUnits_returns16UnitsWithPassages`：驗證 16 個題組（11 單篇、2 雙篇、3 三篇）完整載入。
2. `testPart7Data_questionCountsPerSetType`：驗證單篇 29 題、雙篇 10 題、三篇 15 題，總計 54 題。
3. `testPart7Data_allIDsAreUniqueAndSequential`：驗證題目 ID、文章 ID 全域唯一，題號 147 至 200 連續無缺漏。
4. `testPart7Data_allPassagesHaveTitlesBodiesAndTranslations`：驗證每篇文章均有完整標題、英文正文及繁中翻譯。
5. `testPart7Data_allQuestionsHaveFourOptionsAndValidAnswers`：驗證 54 題皆有 4 個非空選項及合法答案索引。
6. `testPart7Data_allQuestionsHaveCompleteExplanationsAndOptionsAnalysis`：驗證每題皆有完整中文解題策略及 4 個選項逐項剖析。
7. `testPart7Data_doublePassagesCrossTextConnection`：驗證雙篇題組皆有 2 篇文章並包含跨篇資訊整合題。
8. `testPart7Data_triplePassagesCrossTextConnection`：驗證三篇題組皆有 3 篇文章並包含跨篇資訊整合題。
9. `testReadingBank_totalQuestionsCount_reaches100`：驗證題庫總題數達到 100 題（30 + 16 + 54）。
10. `testReadingBank_part5AndPart6IntegrityPreserved`：驗證既有 Part 5 與 Part 6 題庫完整無損。
11. `testRecordManager_part7IndependentPersistence`：驗證 Part 7 紀錄獨立儲存且不干擾 Part 5/6。
12. `testRecordManager_doesNotPolluteSM2VocabularyDatabase`：驗證作答不修改 SQLite SM-2 單字複習資料。
13. `testListeningBank_integrityPreserved`：驗證聽力題庫（Part 1~4 共 68 筆教材）完全不受影響。
14. `testReadingPartEnum_part7IsNowAvailable`：驗證 Part 7 `isAvailable == true`。

### 測試執行統計：
- **測試命令**：`xcodebuild test -project EnglishCoach.xcodeproj -scheme EnglishCoach -destination 'platform=iOS Simulator,name=iPhone 17' ONLY_ACTIVE_ARCH=YES`
- **總執行測試數**：**337 項測試**
- **失敗測試數**：**0 項失敗**
- **測試結果**：`** TEST SUCCEEDED **` (耗時 37.625 秒)

---

## 7. Release Build 構建結果
- **構建命令**：`xcodebuild build -project EnglishCoach.xcodeproj -scheme EnglishCoach -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO`
- **構建結果**：`** BUILD SUCCEEDED **`
- **編譯狀態**：Swift 編譯順利、AssetCatalog 封裝無誤、無任何缺少符號。

---

## 8. 異動檔案清單與 Git 狀態
### 新增檔案：
- `EnglishCoach/Database/TOEICPart7Data.swift` (Part 7 題庫與文章資料)
- `EnglishCoach/Views/TOEIC/TOEICReadingPart7View.swift` (Part 7 閱讀作答介面)
- `EnglishCoachTests/TOEICReadingPhase3Tests.swift` (Phase 3 單元測試套件)
- `ios_toeic_reading_phase3_report.md` (開發總結報告)

### 修改檔案：
- `EnglishCoach/Models/TOEICReadingModels.swift` (開放 Part 7、新增篇章組類型、題號及考點分類)
- `EnglishCoach/Database/TOEICReadingBank.swift` (載入 Part 7 題庫，總題數達到 100 題)
- `EnglishCoach/Views/TOEIC/TOEICReadingHomeView.swift` (導航 Part 7、首頁 100 題總進度計算)
- `EnglishCoachTests/TOEICReadingPhase1Tests.swift` (更新 Phase 1 斷言以符合 Part 7 開放)
- `EnglishCoach.xcodeproj/project.pbxproj` (註冊 Phase 3 新增之檔案與測試目標)

### Git 安全保護確認：
- **未執行 Git Commit、未執行 Git Push**。
- **未執行 git reset、git clean、rebase**。
- 既有未提交檔案（Android 專案、Listening 模組、Voice Translation、AdMob、照片翻譯核心模組等）全部完整保留。

---

## 9. 驗收狀態區分
1. **Agent 自動化單元測試**：**已通過** (337/337 測試全數綠燈，覆蓋 Part 1–7 全部題型與隔離驗證)。
2. **Release Build 編譯驗證**：**已通過** (`** BUILD SUCCEEDED **`，正式發布配置編譯無誤)。
3. **iPhone 實機人機互動驗收**：**尚未進行**（需由開發者在實機或模擬器進行長篇排版閱讀、觸控滾動及字型視覺體驗微調）。
