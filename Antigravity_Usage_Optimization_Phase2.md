# Antigravity Usage Optimization — Phase 2 實測驗證與效能基準報告

- **執行時間**：`2026-12-03T15:32:00+08:00`
- **執行模式**：**單一 Agent（`0` Subagents）**，僅分析本機既有 `transcript.jsonl` 紀錄與執行非破壞性驗證，未刪除任何設定、未修改任何專案業務程式碼。
- **CLI 與環境**：`/Users/andy/.local/bin/agy` (`1.5.22`) / macOS `27.2.1` / Apple M2 (`8 GB RAM`)

---

## 一、第一階段部署驗收結果（Step 1）

### 1. `agy-harness audit` 與 `agy-usage` 實測驗收
- **`agy-harness audit`**：**`PASS`**
  - `agy plugin validate --strict --json` 官方驗證器對 `~/.gemini/config/hooks.json` 檢查結果：**`exit=0`（0 錯誤、0 警告）**。
  - `context-guard` (`PreInvocation`) 實測乾跑延遲：**`30.19 ms`**，常態輸出 `{}`（**0 模型 Token 注入**）。
  - 系統保護邊界：`~/.gemini/antigravity-cli/settings.json` (`0600`) 與 `~/.gemini/config/config.json` (`0600`) 完好未動。
  - 背景程序檢查：**`0` 個殘留或常駐程序**。
- **`agy-usage` 實測驗收**：**正常運作**
  - 成功讀取官方 `agy usage --json` 配額與 `brain/*/transcript.jsonl` 真實 Token / Cache / Context 指標。

### 2. Context Guard 真實觸發驗證（Production 實證）
檢查狀態檔 `/Users/andy/.local/share/agy-harness/state/context_guard_state.json`，確認 `PreInvocation` Hook **已在真實對話回合中自動載入並觸發**：
```json
{
  "conversations": {
    "ac12dedb-9074-46be-99c9-bad24b46d8eb": {
      "notified_level": 2,
      "last_tokens": 327952,
      "last_steps": 604,
      "updated_at": 1796282698.1222138
    }
  }
}
```
- 驗證結論：Hook 正常載入、精準偵測本對話突破高水位（`327,952 tokens`）並記錄 `notified_level: 2` 去重狀態，後續回合自動靜默輸出 `{}` 不重複干擾。

### 3. 無效或重複 Hook 全面盤點
掃描本機所有官方 Hook 載入路徑：
| 檢查路徑 | 是否存在 | 狀態與結論 |
| :--- | :---: | :--- |
| `/Users/andy/.gemini/config/hooks.json` | **是** (`242B`) | 唯一有效之官方全域 `PreInvocation` Hook（`context-guard`） |
| `/Users/andy/.gemini/hooks.json` | 否 | 無重複舊檔 |
| `/Users/andy/.gemini/antigravity-cli/hooks.json` | 否 | 無舊版 TUI 錯位殘留檔 |
| `/Users/andy/EnglishCoach/.agents/hooks.json` | 否 | 無工作區重複 Hook |
| `/Users/andy/FieldDogWater/.agents/hooks.json` | 否 | 無工作區重複 Hook |
| 已安裝 Plugins 內含 Hook | 否 | `GetAllPlugins` 確認內建 `swarm` 外掛 `hasHooks=False` |

> **結論**：全機僅有 **1 個乾淨、有效、無重複** 的 `PreInvocation` Hook。

### 4. 全域與專案 `GEMINI.md` 重複規範檢查與微調結果
- **檢查發現之重複項**：第一階段初版中，全域 `~/.gemini/config/GEMINI.md` 與專案 `EnglishCoach/GEMINI.md`、`FieldDogWater/GEMINI.md` 皆重複敘述了「Tier 1/2/3 分級測試定義」、「`-q` / `-quiet` 安靜輸出原則」及「禁止 `git reset / clean / push` 破壞性指令」。
- **Phase 2 微調去重（已先建立快照 `20261203_152700_pre-phase2-tuning` 後更新）**：
  - **全域 `~/.gemini/config/GEMINI.md`**（`2,775 bytes` / `~767 tokens`）：統籌定義 **Balanced 開發模式（一般任務 vs 大型任務）**、通用輸出節制、禁止重複啟動背景建置任務、Git 安全與跨模型快取保護。
  - **專案 `EnglishCoach/GEMINI.md`**（由 `1,671B` 精簡至 **`1,497B` / `~427 tokens`**）與 **`FieldDogWater/GEMINI.md`**（由 `1,434B` 精簡至 **`1,098B` / `~313 tokens`**）：移除所有通用重複條文，100% 僅保留專案專屬目錄、受保護檔案清單、大型題庫禁讀清單與單行工具鏈指令。
  - **整體規則預算佔比**：由 `6.2%` 進一步降至 **`6.0%`（`~1,194 / 20,000 tokens`）**，達成零重複規範。

---

## 二、第二階段發現：最近 10 筆真實開發對話浪費剖析（Step 2）

以下僅分析本機 `~/.gemini/antigravity-cli/brain/` 內最近 **10 筆真實使用者開發對話**（排除子 Agent 對話與單輪測試指令）：

### 1. 最近 10 筆開發對話實測數據總表

| # | 對話 ID (前8碼) | 日期時間 | 任務摘要 | Steps / Turns | 峰值 Context | 未快取 Input | Cache Read | Output | 讀檔總數 (重讀 / 未分段) | 指令數 (Gradle / Xcode / 截斷) | Subagents | 跨模型切換 |
| :-: | :--- | :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | :---: |
| 1 | `ac12dedb` | 12-03 15:25 | EnglishCoach M9/M10 & Usage 優化 | 600 / 183 | **509,561** | 2,041,809 | 47,633,889 | 277,431 | 156 (**43** / 77) | 107 (**22** / 0 / **8**) | **8** | **2 次** |
| 2 | `d435dd89` | 12-03 04:58 | Pixel 8a ADB Wi-Fi 連通性診斷 | 16 / 5 | 14,717 | 20,101 | 44,951 | 4,316 | 0 (0 / 0) | 8 (0 / 0 / 0) | 0 | 0 |
| 3 | `c303180a` | 12-03 04:45 | Android 與 Mac mini ADB 配對修復 | 35 / 8 | 33,949 | 36,710 | 164,496 | 12,613 | 0 (0 / 0) | 23 (0 / 0 / 1) | 0 | 0 |
| 4 | **`6a61da6c`** | 12-03 03:59 | **EnglishCoach iOS 單字練習 Crash 修復** | **5,042 / 2,212** | **510,821** | **11,866,060** | **349,780,612** | **1,508,489** | **673** (**506** / 57) | **986** (**45** / **173** / **105**) | 0 | **1 次** |
| 5 | `327416df` | 11-30 10:58 | EnglishCoach iOS Crash 初步排查 | 195 / 95 | 136,054 | 275,164 | 6,945,241 | 22,841 | 25 (**13** / 0) | 56 (0 / 4 / 5) | 0 | 0 |
| 6 | `d07cab62` | 11-30 10:35 | TranslationService Timeout 檢查 | 43 / 21 | 32,071 | 63,979 | 410,400 | 5,974 | 7 (3 / 0) | 10 (0 / 0 / 1) | 0 | 0 |
| 7 | `e2bf47f3` | 11-30 09:58 | API Usage 與每日學習檢查 | 278 / 136 | 203,271 | 516,324 | 13,502,640 | 38,313 | 35 (**15** / 0) | 80 (0 / **12** / **15**) | 0 | 0 |
| 8 | `630dfd8b` | 11-30 07:48 | 追蹤已啟動之 `xcodebuild` 全量測試 | 235 / 117 | 162,397 | 663,350 | 10,127,818 | 53,285 | 24 (**16** / 0) | 80 (0 / **9** / **9**) | 0 | 0 |
| 9 | `5235f967` | 11-30 06:24 | 等待 task-159 `xcodebuild test` 驗收 | 165 / 80 | 122,008 | 235,405 | 5,059,903 | 15,715 | 21 (**12** / 0) | 44 (0 / 5 / 4) | 0 | 0 |
| 10 | `29eac924` | 11-30 06:02 | iOS 聖誕送禮主視覺與波波動畫升級 | 166 / 65 | 159,449 | 232,146 | 6,534,897 | 39,954 | 32 (**13** / 0) | 19 (0 / 6 / 1) | 0 | 0 |

### 2. 六大浪費維度深度診斷與因果鏈

1. **長對話未整理（頭號殺手 — 佔總浪費 >75%）**：
   - 對話 `#4 (6a61da6c)` 單筆竟執行了 **`5,042` 步、`2,212` 輪推理**，峰值 Context 達 **`510,821 tokens`**，單一對話吃掉 **1,186 萬未快取輸入 Token + 3.49 億快取讀取 Token**！
   - 10 筆對話中有 **7 筆** 峰值 Context 超過 `120k tokens`（其中 3 筆超過 `200k`、2 筆突破 `500k`），完全解釋為何 `Gemini Weekly Quota` 快速下降。
2. **過長 Terminal 輸出 → Context 擠出 → 瘋狂重複讀檔（關鍵惡性循環！）**：
   - 在對話 `#4` 中，`read_file` 高達 `673` 次，但獨立檔案只有 `167` 個，**重複讀檔高達 `506` 次（重讀率 `75.2%`）**：其中 `SpeechRecognizerManager.swift` 被讀了 **69 次**、`WordPracticeAudioLifecycleCrashFixTests.swift` **58 次**、`SoundPlayer.swift` **49 次**！
   - **根因揭曉**：該對話執行了 `173` 次 `xcodebuild` 與 `45` 次 `gradlew`，產生 **`105` 次超長截斷輸出**。大量建置 Log 灌爆 50 萬 Context 視窗後觸發系統自動截斷歷史步驟，把先前讀過的程式碼擠出視窗，迫使模型一再重讀同一批檔案！
3. **重複執行全量 Xcode / Gradle 測試與背景輪詢**：
   - 對話 `#4`（218 次建置測試）、`#7`（12 次 `xcodebuild`）、`#8`（9 次 `xcodebuild`）顯示過去習慣直接跑全量 `xcodebuild test`，甚至在背景測試尚未跑完時重複啟動新測試或用指令輪詢 Log（如對話 `#8`、`#9` 使用者不得不手動制止重新啟動測試）。
4. **跨模型切換後的快取歸零暴衝（實證數據）**：
   - 對話 `#4` Step 3491：由 `gemini-3.8-flash-high`（前輪 `cache_read = 187,752`）切換至高單價 `gemini-4-neon-high` → 當輪 **`cache_read_tokens` 瞬間歸 `0`、`input_tokens` 暴衝至 `159,435`**，隨後更在 `200k–510k` 超巨型視窗上連續跑了 `497` 輪 `gemini-4-neon-high`！
   - 對話 `#1` Step 451 / Step 458：`gemini-4-neon-high` → `claude-opus-5-5-medium`（單輪 `input_tokens = 187,672`, `cache = 0`）→ `gemini-4-carbon-low`（單輪 `input_tokens = 121,295`, `cache = 0`）。**三次長上下文切換合計白白多付超過 `46.8 萬` 高單價未快取輸入 Token！**
5. **不必要的 Subagent 併發啟動**：
   - 僅發生在對話 `#1 (ac12dedb)` 的 M9（4 個）與 M10（4 個，全數 429 失敗），共 8 個 Subagents 額外消耗 **206 萬未快取輸入 Token**。其餘 `#2`～`#10` 均為 0 Subagents。

---

## 三、尚未解決的浪費項目（Remaining Unresolved Waste）

雖然第一階段與本次規則微調已部署 `GEMINI.md` 與 `PreInvocation` Context Guard，但以下 **4 項結構性風險仍待解決**：

1. **當前這筆對話本身（`ac12dedb`）仍處於 `330k+ tokens` 超高水位**：
   - 本對話因承載了 M9 + M10 前段歷史，目前每執行 **1 輪**（即使只是簡短文字回覆）都在重刷 **33 萬+ `cache_read_tokens`**。**若不開新對話或執行 `/compact`，後續每一輪都在持續失血。**
2. **尚未設置 `PreToolUse` 硬性攔截 Subagent 併發**：
   - `GEMINI.md` 為軟性文字規則；若未來大型任務提示詞中包含「請使用多 Agent 分工」（如 M10 原提示詞第 7 節），模型會遵從使用者提示詞而覆寫全域規則，再次一次啟動 4 個 Subagents。需透過 `hooks.json` 的 `PreToolUse` (`"decision": "ask"`) 建立硬性確認閥門。
3. **終端機底部尚未掛載原生即時 `statusLine`**：
   - 目前需手動執行 `agy-usage` 才能查看水位；若掛載 `agy 1.5.22` 原生 `/statusline`，每輪結束可即時在畫面底部看到 Context % 與 5h/Weekly Quota %，在突破 80k 時就能直覺按下 `/compact`。
4. **1.75 GB 歷史對話尚未執行冷資料壓縮，且 `CompressOne` 尚無專案規則**：
   - 本機累積 108 筆對話（含多筆 50MB–92MB 舊紀錄），且另一個主力專案 `/Users/andy/CompressOne` 尚未部署精簡版 `GEMINI.md`。

---

## 四、Balanced 開發模式標準作業規範（Step 3 — 已寫入全域 `GEMINI.md`）

已正式確立並部署雙軌 **Balanced Development Mode**：

### 模式 A：一般任務（Standard Task — 90% 日常修 Bug、單一畫面 UI、單一模組調整）
1. **單一 Agent 到底**：`0` Subagents，全程維持同一模型家族以保有 **95%+ Prompt Cache 命中率**。
2. **精準定位**：先以限定目錄與副檔名的 `grep`/`rg`（加 `head -n 60`）定位符號，再用 `read_file(StartLine, EndLine)` 讀取目標區段，**嚴禁重讀已在視窗內的檔案**。
3. **最小修改與單點測試**：僅修改必要行數；迭代期間**只跑單一受影響測試類別**（`--tests "<Class>"` 或 `-only-testing:<Target>/<Class>` 並加 `-q` / `-quiet`），絕不每改一行就跑全量測試。

### 模式 B：大型任務（Large Task — 跨平台對齊、多模組重構）
1. **先切分階段（Slice First），一次只載入一個模組**：將 M10 這類大任務拆成獨立階段（例如：① Daily Learning + TTS → `/compact` → ② Smart Review → `/compact` → ③ 波波與聖誕活動），**完成一個模組並整理 Handoff 摘要後立即 `/compact` 或開新對話**，讓 Context 永遠不超過 `100k`。
2. **研究成果落盤重用（`scratch/`）**：首次盤點的檔案清單、資料表結構或差異筆記直接寫入 `<artifactDir>/scratch/` 或專案報告檔；後續回合直接讀取精簡筆記，**禁止跨階段重複掃描原始碼樹**。
3. **Subagent 嚴格審查制**：預設不用；若使用者明確要求或需掃描 >20 個完全不修改的參考檔，**最多併發 1～2 個、嚴格切分不重疊檔案清單、且強制指定 `Model: "flash"`**（絕不 `inherit` Neon High / Opus）。

---

## 五、Usage Benchmark 建立與實測數據（Step 4）

已於 `agy-harness` 新增可重複執行的非破壞性基準測試指令：
```bash
agy-harness benchmark --model gemini-4-carbon-low --effort low
```
（所有歷史測試自動附加紀錄於 `/Users/andy/.local/share/agy-harness/benchmarks/benchmark_runs.jsonl`）

### 1. 標準測試任務定義（`sm2_ranged_inspection_v1`）
- **任務內容**：於 `/Users/andy/EnglishCoach` 執行唯讀跨輪定位任務——以行號區間 `StartLine=1, EndLine=60` 讀取 `SM2Engine.kt`，萃取類別名稱、核心計算函式簽章與最小 EF 下限（強制觸發「工具呼叫 → 快取重讀 → 結構化輸出」完整 2 輪閉環，零檔案修改）。

### 2. 本次實測 Benchmark 數據（對話 ID：`f38c2547-3ef8-4e63-82a7-e08e1f018c73`）

| 指標項目 | 實測數值 | 備註與技術解讀 |
| :--- | :--- | :--- |
| **測試模型與推理強度** | **`gemini-4-carbon-low` (`effort=low`)** | ⚠️ **嚴格區分模型成本**：此 Token 數專屬輕量 `Carbon Low`，不可與高單價 `Neon High` 或 `Claude Opus 5.5` 1:1 等同換算 |
| **總耗時 (Wall Time)** | **`13.82 s`** | 含 CLI 啟動、2 輪模型推理與 1 次精準區間讀檔 |
| **Agent 數量** | **`1`**（主 Agent `1`、Subagents `0`） | 單一 Agent 模式 |
| **Planner 推理輪數** | **`2` 輪** | Turn 1 發出 `read_file`；Turn 2 讀取快取並輸出答案 |
| **Tool Calls 數量** | **`1` 次**（`read_file`: lines 1–60） | 精準區間讀取，0 重複讀檔、0 截斷輸出 |
| **Input Tokens（未快取）** | **`14,144`**（Turn 1: `11,156` + Turn 2: `2,988`） | 驗證開局完整系統提示詞 + 全域/專案 `GEMINI.md` + 工具宣告僅 **`11,156 tokens`**！ |
| **Cache Read Tokens** | **`9,107`**（Turn 1: `0` + Turn 2: **`9,107`**） | Turn 2 即達成 **`75.30%`** 單輪快取命中（全程累計命中率 `39.17%`） |
| **Output Tokens** | **`313`**（Turn 1: `71` + Turn 2: `242`） | 精簡三點回覆含檔案行號連結 |
| **觀測視窗內 Quota 前後變化** | `gemini-weekly`: `14.52724%` → `13.52557%` (`Δ -1.00167%`)<br>`gemini-5h`: `66.07415%` → `65.06749%` (`Δ -1.00666%`)<br>`3p-weekly` / `3p-5h`: `50.00%` / `100.00%` (`Δ 0.00000%`) | ⚠️ **重要歸因說明**：因本次由 `333k Context` 的母對話以背景任務啟動，該 13.8 秒視窗內**同時包含了母對話 `ac12dedb` 一輪 ~340,000 tokens 的背景喚醒回合**！這恰好形成鮮明實證：乾淨新對話跑完完整任務僅需 `23,251` 總輸入 Token，而 34 萬長對話光回應一句話就刷掉其 **14.6 倍** 的 Token 量！日後於一般終端機獨立執行 `agy-harness benchmark` 即可測得純淨單任務 Quota 差值。 |

### 3. 不同模型家族／等級之單輪成本差異對照（基於本機真實 Log，絕不混同計價）

| 模型 ID | 配額池歸屬 | 相對 Quota 單價權重 | 本機實測典型適用場景 |
| :--- | :--- | :---: | :--- |
| `gemini-4-carbon-low` / `medium` | Gemini Pool | **低（基準 1×）** | 日常查檔、小型 UI 微調、測試執行、Usage Benchmark、文件整理 |
| `gemini-4-neon-high` | Gemini Pool | **高（重度推理權重）** | 複雜跨模組架構、棘手並發/音訊狀態機 Bug（**切勿用於 4-Subagent 全倉盲掃**） |
| `claude-sonnet-5-5-*` | Claude & GPT Pool | **中高（獨立配額池）** | 當 Gemini Weekly 水位吃緊（目前剩 `13.5%`）時，可開**全新短對話**分流日常 Kotlin/Swift 實作 |
| `claude-opus-5-5-*` | Claude & GPT Pool | **極高（5h 配額極易見底）** | 僅限極高難度單點核心演算法審查，且務必在 `<40k Context` 短對話使用 |

---

## 六、下一階段行動計畫（Next Steps — 待審核確認後執行）

1. **【立即可做・最高優先】終結本筆 `330k+` 長對話並分流配額池**：
   - 審核完本報告後，建議**直接開啟全新對話**（或執行 `/compact`）再恢復 `EnglishCoach` M10 開發，立刻將每輪背景負擔由 `340,000 tokens` 砍回 `11,156 tokens`（**立省 96.7% 每輪背景輸入量**）。
   - 鑑於目前 `Gemini Weekly` 僅剩 **`13.53%`**（5 天後重置），而 `Claude & GPT` 池仍有 **`50% Weekly / 100% 5h`**，建議在乾淨新對話中適度以 `Claude Sonnet 5.5 (Low/Medium)` 分擔單模組開發，保護剩餘 Gemini 週配額。
2. **【Phase 3 微型加固 — 待您批准後部署】**：
   - **項目 A**：於 `~/.gemini/config/hooks.json` 增設 `PreToolUse` (`matcher: "invoke_subagent|run_workflow|swarm"` -> `"decision": "ask"`)，硬性防止任何提示詞意外觸發多 Agent 扇出。
   - **項目 B**：將 `context_guard.py` 預警門檻由 `120k / 165k` 下調至 **`80k / 130k`**，提早攔截長對話膨脹。
   - **項目 C**：建立零 Token 消耗之 `~/.local/share/agy-harness/statusline.py`，供您以 `/statusline` 啟用底部即時 Context % 與 Quota % 狀態列。
   - **項目 D**：為 `/Users/andy/CompressOne` 補建精簡版專案 `GEMINI.md`。
