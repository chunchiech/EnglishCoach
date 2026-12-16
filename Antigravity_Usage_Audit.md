# Antigravity CLI Usage Optimization — 完整唯讀診斷報告 (`Antigravity_Usage_Audit.md`)

- **診斷時間**：`2026-12-03T14:15:00+08:00`
- **作業系統與硬體**：macOS `27.2.1` (`26B131`) / Apple M2（8 核心、8 GB 統一記憶體）
- **CLI 版本與路徑**：`/Users/andy/.local/bin/agy` (`1.5.22`, `ANTIGRAVITY_LS_VERSION=cli-1.5.22`)
- **診斷原則**：**100% 唯讀盤點與實測數據剖析**。已暫停所有 `EnglishCoach` M10 開發工作；未修改任何既有設定檔、規則檔、Hook 或專案程式碼；不將 M9 功能測試結果混同為 Usage 優化成果。

---

## 一、目前 Antigravity CLI 全域與專案設定現況盤點

### 1. 全域設定檔（`settings.json` 與 `config.json`）
| 檔案路徑 | 狀態與大小 | 權限 | 診斷結果 |
| :--- | :--- | :--- | :--- |
| `~/.gemini/antigravity-cli/settings.json` | 存在（`500 bytes`） | `0600` | CLI 主設定檔；受 Antigravity **硬編碼系統保護邊界（hardcoded system protection boundary）** 保護，Agent 工具不可直接讀寫，須由使用者透過 CLI 內建指令（如 `/statusline`、`/settings`）或手動編輯管理。 |
| `~/.gemini/config/config.json` | 存在（`91 bytes`） | `0600` | Language Server 使用者狀態與外掛啟停狀態檔；同樣受硬編碼保護邊界保護，官方規範禁止手改以免覆寫執行期狀態。 |
| `~/.gemini/config/projects/*.json` | 存在（3 個專案索引） | `0644` | 僅登記 `default-cli-project`、`/Users/andy/EnglishCoach`、`/Users/andy/Downloads/gmail-ai-cleaner`；無異常權限擴張。 |

### 2. 全域與專案 `GEMINI.md` 現況
目前已存在上一階段建立的規則檔（且經本輪系統提示詞 `<user_rules>` 驗證已自動載入生效）：
- **全域規則 `~/.gemini/config/GEMINI.md`**：存在（`2,803 bytes`，約 `761 tokens`），包含 7 條 Balanced 原則（單一 Agent 優先、禁止重複讀檔、精準搜尋、最小修改、控制終端輸出、分級測試、長對話交接）。
- **專案規則 `/Users/andy/EnglishCoach/GEMINI.md`**：存在（`1,671 bytes`，約 `476 tokens`）。
- **專案規則 `/Users/andy/FieldDogWater/GEMINI.md`**：存在（`1,434 bytes`，約 `407 tokens`）。
- **常駐規則預算佔比**：合計約 **`1,237 / 20,000 tokens`（佔官方 `defaultRulesBudget` 之 `6.2%`）**，單檔亦遠低於 `24,000 bytes` 上限。
- **待改善缺口**：
  1. 目前全域 `GEMINI.md` 尚未針對 **「模型分級選用（Model Tiering：何時該用 Carbon/Flash、何時才用 Neon High/Opus）」** 與 **「大型 JSON/資源檔（如 `toeic_reading_bank.json`、CSV）禁止整檔 `read_file`」** 訂定硬性規範（M9 Subagents 正是因為直接讀取大型題庫檔導致單一 Subagent Context 暴衝至 42 萬 tokens）。
  2. `/Users/andy/CompressOne`（本機另一個活躍且曾產生 `85.1 MB` 超大對話紀錄的專案）尚未建立精簡 `GEMINI.md`。

### 3. `~/.gemini/config/hooks.json` 與 Context Guard 現況
- **設定檔 `~/.gemini/config/hooks.json`**：存在，目前註冊 1 個 `PreInvocation` Hook（`context-guard`），呼叫 `/usr/bin/python3 /Users/andy/.local/share/agy-harness/hooks/context_guard.py`（`timeout: 5`）。
- **Context Guard 實況評估**：
  - **優點**：常態輸出 `{}`（0 模型 Token 注入），讀取 `transcript.jsonl` 尾部 64KB 耗時約 `25–30 ms`；`120k tokens` 軟門檻使用 `metadata.user_markdown`（`systemMessage: ""`，0 模型 Token），`165k tokens` 高水位單次注入簡短提醒。
  - **現存盲點（尚可改善處）**：
    1. **門檻偏晚**：實測當 Context 超過 `100k–120k tokens` 後，每一輪工具呼叫都在重刷十多萬 `cache_read_tokens`；等到 `165k tokens` 才提醒模型收斂，往往已經多跑了數十輪高成本迭代（例如 M9 主對話一路膨脹至 **`491,585 tokens`**！）。
    2. **缺乏 `PreToolUse` 硬性防呆護欄**：目前僅靠 `GEMINI.md` 軟性文字約束 Subagent 數量與大檔讀取；若模型在高壓任務下忽略文字規則，仍可能再次觸發 `invoke_subagent` 併發扇出或無範圍 `find` 掃描。透過 `PreToolUse` (`matcher: "invoke_subagent"`) 設為 `"decision": "ask"`，即可在模型試圖啟動 Subagent 時強制交由使用者確認，100% 杜絕未經同意的多 Agent 暴衝！

### 4. Agent、Skills、Plugins、MCP 使用情況
| 組件類型 | 本機實測數量與狀態 | Context / Token 影響評估 |
| :--- | :--- | :--- |
| **自訂 Agents** | **`0` 個**（`agy agents` 為空；僅系統內建 `self`、`research`、`image-generator`） | 無自訂 Agent 常駐描述負擔。 |
| **MCP Servers** | **`0` 個**（`~/.gemini/config/mcp_config.json` 為 `0 bytes`；`agy mcp list` 回傳 `No MCP servers configured.`） | **零 MCP 工具 Schema 膨脹**（極佳，無隱藏每輪數千 Token 的 MCP 工具定義稅）。 |
| **Plugins** | 使用者外掛 **`0` 個**；內建外掛僅 `swarm`（1 個） | 乾淨無冗餘外掛。 |
| **Skills** | 內建 `16` 個 Skills，CLI 預設掛載 `6` 個描述（採 **Progressive Disclosure**，僅注入名稱與單行描述，不載入全文） | 常駐開銷極低（啟動首輪總系統 + 工具 + 規則僅 `11,699 tokens`）。 |
| **Orchestrator 模型** | 最近 25 份對話紀錄中 `gemini-pro-orchestrator*` 呼叫數為 **`0`** | 未使用高單價 Orchestrator 模型。 |

### 5. Usage Monitor 與原生 TUI Status Line 支援度確認
經逆向檢驗 `agy 1.5.22` 二進位結構與官方 CLI 文件，確認 **`agy 1.5.22` 原生完整支援兩套官方監控機制**：
1. **指令式 Quota 查詢（已支援）**：
   - 終端機執行 `agy usage --json` 或互動介面輸入 `/usage`、`/quota`（串流超過 1 分鐘時背景亦會自動刷新 Quota）。
   - 本機另已配置 `/Users/andy/.local/bin/agy-usage` 整合 `agy usage --json` 與 `transcript.jsonl`。
2. **原生即時 TUI Status Line（CLI 原生支援，但目前 `settings.json` 尚未啟用！）**：
   - `agy 1.5.22` 於 `~/.gemini/antigravity-cli/settings.json` 原生支援 `statusLine` 區塊，且**無需手改受保護的 `settings.json`**，使用者可直接在 `agy` 互動介面輸入內建斜線指令：
     ```text
     /statusline <script_path>
     ```
   - **運作機制**：每當 Agent 狀態更新（節流上限每 `300 ms` 一次、逾時 `5s`），CLI 會自動透過 `stdin` 傳入即時 `StatusLineData` JSON，內含官方原生欄位：
     - Context：`context_window_size`、`used_percentage`、`exceeds_200k_tokens`
     - Token 與 Cache：`input_tokens`、`cache_read_tokens`、`thinking_tokens`、`total_output_tokens`、`total_tokens`
     - Quota 與 Subagent：`remaining_fraction`、`reset_time`、`expires_in`、`subagent_usd`、`task_count`
   - 支援 `"stack_with_default": true`（保留官方預設狀態列並於下方疊加自訂即時監控列）。這是目前**尚未啟用、且零 Token 消耗即可即時看見每輪 Context % 與 5h Quota %** 的最佳原生功能。

---

## 二、五大核心指標嚴格區分與實測盤點（絕不混為一談）

許多非官方文章常將「Context 大小」、「累積 Token」、「Quota 扣點」與「工具次數」混為一談。以下依據本機真實觀測資料嚴格拆解：

### 指標 1：實際觀測到的 Token 使用量（Observed Token Usage）
> **定義**：每次模型推理（`PLANNER_RESPONSE`）實際送入與產出的 Token 計數，分為三類（單價權重完全不同）：
> - `input_tokens`（未命中快取之新輸入 Token，**單價高**）
> - `cache_read_tokens`（命中 Prompt Cache 之歷史前綴 Token，**單價約為未快取輸入的 10%～25%**，但每輪仍會計費！）
> - `output_tokens`（模型輸出與工具參數生成 Token，**單價最高**）

- **當前對話（`ac12dedb` 全程截至 Step 574）實測值**：
  - 主 Agent：`input_tokens = 1,702,961` ｜ `cache_read_tokens = 45,103,699`（快取命中率 `96.36%`）｜ `output_tokens = 257,432`
  - 8 個 Subagents 合計：`input_tokens = 2,060,998` ｜ `cache_read_tokens = 21,864,998` ｜ `output_tokens = 135,338`
  - **單一對話總計**：未快取輸入 **`3,763,959`** + 快取讀取 **`66,968,697`** + 輸出 **`392,770`** Tokens。
- **本機歷史最近 25 筆 `transcript.jsonl` 實測總計**：
  - 未快取輸入 **`49,804,979`** + 快取讀取 **`1,420,183,366`（14.2 億！）** + 輸出 **`6,523,510`** Tokens。

### 指標 2：Quota 消耗（Account Quota Consumption）
> **定義**：Antigravity 依「模型家族成本權重 × 各類 Token 消耗成本」折算後，從帳號 **5 小時滑動視窗（`5h`）** 與 **7 天週配額（`weekly`）** 扣除的百分比。高階模型（`Gemini 4 Neon High`、`Claude Opus 5.5`）每 Token 扣減的 Quota 遠高於輕量模型（`Gemini 4 Carbon Low`）。

- **本機最新實測官方 Quota（`2026-12-03 14:13` `agy usage --json`）**：
  - **Gemini Models**（Neon / Carbon / Hydrogen 共用池）：
    - `weekly` 剩餘：**`20.83%`**（已消耗 **`79.17%`**，將於 `2026-12-08T13:43:50Z` 重置）— **本週配額已進入低水位區！**
    - `5h` 剩餘：**`86.88%`**（已消耗 `13.12%`，將於 `2026-12-03T11:12:12Z` UTC 重置）
  - **Claude and GPT models**（Opus 5.5 / Sonnet 5.5 共用池）：
    - `weekly` 剩餘：**`50.00%`**（已消耗 **`50.00%`**，將於 `2026-12-09T23:06:36Z` 重置）
    - `5h` 剩餘：**`100.00%`**（早先 `07:22` 曾因長上下文切換 Opus 5.5 耗盡至 `0%`，目前已過重置時間恢復為 `100%`）

### 指標 3：Context 使用量（Instantaneous Context Window Usage）
> **定義**：**「單一輪推理當下」** 塞進模型視窗的總輸入長度（`當輪 input_tokens + 當輪 cache_read_tokens`），代表對話當下的「肥胖程度」，而非跨輪累加總和。

- **實測關鍵演變**：
  - 對話啟動首輪（Step 1）：**`11,699 tokens`**（證明系統提示詞 + 工具宣告非常精簡，絕無坊間傳言「一開局就扣 8 萬隱形 Token」）。
  - M9 結束時峰值（Step 355）：膨脹至 **`491,585 tokens`**（將近 50 萬 Context！這導致後期每執行一個小指令，每輪都要重刷近 50 萬 `cache_read_tokens`）。
  - 系統自動截斷摘要（Context Summary）後目前水位（Step 574）：**`296,254 tokens`**（仍處於近 30 萬的高水位，因此每多聊一輪都在重讀近 30 萬快取 Token）。
  - **跨模型切換懲罰實證**：在 Step 451 當 Context 約 `18.7 萬` 時從 `Gemini 4 Neon` 切換至 `Claude Opus 5.5`，因不同模型無法共用 Prompt Cache，單輪直接產生 **`input_tokens = 187,672`、`cache_read_tokens = 0`**，一輪就吃掉極大比例的 Claude `5h` Quota！

### 指標 4：Agent 呼叫數（Agent & Turn Invocations）
> **定義**：獨立 Agent 實例數（主 Agent + `invoke_subagent` 子對話）以及各自觸發的模型推理輪數（Planner Turns）。

- **當前對話（`ac12dedb`）實測**：
  - 主 Agent 實例：**`1` 個**（共 `174` 次 Planner Turns：其中 M9 佔 `109` 輪）。
  - `invoke_subagent` 子 Agent 實例：**`8` 個**（M9 啟動 `4` 個 `research` Subagents 共跑 `108` 輪；M10 啟動 `4` 個 `research` Subagents 共跑 `40` 輪後全數撞上 HTTP `429` 中斷）。
- **本機歷史對話對照**：在最近 25 份對話中，其餘單一 Agent 對話 `invoke_subagent` 均為 `0`，但存在 **「單一對話跑 2,212～2,960 輪不開新對話／不 `/compact`」** 的極端長對話現象。

### 指標 5：工具呼叫數（Tool Call Count）
> **定義**：Agent 呼叫 `read_file`、`run_command`、`edit_file` 等工具的次數。工具呼叫越多、回傳文字越長，下一輪的 `input_tokens` 與後續每輪的 `cache_read_tokens` 就呈階梯式永久墊高。

- **當前對話實測總計：`864` 次工具呼叫**
  - 主 Agent（全程）：**`375` 次**（`read_file`: 155、`run_command`: 98、`edit_file`: 75、`write_file`: 22、`update_steps`: 16、`invoke_subagent`: 8、`manage_subagents`: 1），其中包含 **43 次重複讀檔** 與 **16 次工具錯誤（含權限拒絕與沙箱重試）**。
  - M9 四個 Subagents 合計：**`344` 次**（`read_file`: 289、`run_command`: 50、`send_message`: 4、`manage_task`: 1）。
  - M10 四個失敗 Subagents 合計：**`145` 次**（`read_file`: 124、`run_command`: 21 — 因 429 中斷而完全白費）。

---

## 三、專項評估：M9 執行紀錄中 4 個 Subagents 的工作量與必要性分析

### 1. M9 主 Agent vs 4 個 Subagents 實測數據對照表（全數使用 `gemini-4-neon-high`）

| 執行單元 | Planner 輪數 | 未快取 `input_tokens` | 快取 `cache_read_tokens` | `output_tokens` | 峰值 Context | 工具呼叫總數 (`read_file` / `run_command`) | 與前序 Subagent 重複讀檔數 | 事後又被主 Agent 重讀檔數 |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **M9 主 Agent** (`steps 0..355`) | 109 | 664,361 | 32,583,894 | 141,157 | 491,585 | 235 (`111` / `42`) | — | — |
| **Sub 1**：Vocab / SM2 / Speaking (`f3dd3bbe`) | 25 | 413,029 | 4,504,442 | 31,913 | 404,853 | 90 (`78` / `11`) | 0 | **24 檔** |
| **Sub 2**：TOEIC Listen / Read (`7320d288`) | 27 | 349,570 | 3,883,982 | 30,846 | 341,396 | 79 (`63` / `14`) | **5 檔** | **14 檔** |
| **Sub 3**：Voice / Photo Trans (`728c2224`) | 28 | 257,630 | 3,810,660 | 27,063 | 245,970 | 63 (`49` / `13`) | **17 檔** | **14 檔** |
| **Sub 4**：Announce / Dash / Monet (`612b5b4c`) | 28 | 436,494 | 7,030,316 | 28,234 | 424,745 | 112 (`99` / `12`) | **38 檔** | **21 檔** |
| **4 個 M9 Subagents 合計** | **108** | **1,456,723** | **19,229,400** | **118,056** | 各達 **24.6萬–42.5萬** | **344** (`289` / `50`) | **跨組重讀 93 次** | **49 個獨立檔案被主 Agent 再讀一次** |

### 2. 必要性與投資報酬率（ROI）結論：**「高浪費、低必要性（弊大於利）」**

1. **未快取輸入 Token（最貴項目）暴增 2.19 倍**：
   - 4 個 Subagents 光在「唯讀盤點階段」消耗的未快取 `input_tokens` 高達 **`1,456,723`**，是 M9 主 Agent 整個開發＋修 Bug＋寫測試＋跑實機全程（`664,361`）的 **`2.19 倍`**！
   - 原因：每個 Subagent 預設繼承了昂貴的 **`gemini-4-neon-high` (`Model: inherit`)**，且各自從 `cache_read_tokens = 0` 冷啟動，把龐大的 Swift/Kotlin 原始碼與多益題庫 JSON 全文塞進 4 個獨立視窗（峰值各自高達 24.6 萬～42.5 萬 tokens）。
2. **嚴重的跨 Agent 重複掃描與重複讀檔**：
   - 主 Agent 在啟動 Subagents 前（Step 8–10）**已經建立好完整 `ios_files.txt` 與 `android_files.txt` 清單**，但 4 個 Subagents 啟動後不知道這份清單，又各自執行了 **13 次全目錄 `find` 與 33 次 `grep`**。
   - 4 個 Subagents 共執行 `289` 次 `read_file`，實際只涵蓋 `196` 個獨立檔案（**93 次重複讀檔**，其中 Subagent 4 有 **38 個檔案**與前三個 Subagents 重疊，如 `MainActivity.kt`、`DashboardView.swift`、`PremiumManager.swift` 等共用樞紐檔）。
   - 更關鍵的是：因為 Subagent 只回傳文字報告，主 Agent 進入實作修改時**仍必須親自讀取原始碼才能精準 `edit_file`**，導致其中 **49 個檔案被主 Agent 再次重讀**，形同雙重付費。
3. **直接誘發 M10 的 429 速率限制崩潰**：
   - M10 開場再次複製相同的「4 個 `gemini-4-neon-high` Subagent 併發扇出」模式，短短 1 分鐘內瞬間發起 40 輪高階模型請求、吞掉 **`604,275` 未快取 input_tokens**，直接撞上個人併發/速率配額（4 個全數 `RESOURCE_EXHAUSTED 429` 失敗），產出價值為 **0**。
4. **什麼情況下才真正需要 Subagent？**
   - 唯有當「純探索範圍超過 20+ 個後續完全不需要修改的檔案」，且**明確指定 `Model: "flash"` 或 `"flash_lite"`（絕不用 `inherit` 繼承高階 Neon High / Opus 模型）**、最多 **1 個** Subagent 彙整摘要時，才具備隔離主對話 Context 的正面效益。像 M9/M10 這種「盤點完馬上要在同一批檔案上動刀修改」的任務，由主 Agent 用精準 `grep` + 行號區間 `read_file` 分模組逐一處理，既能共享 98% Prompt Cache，又省下 145 萬+ 未快取輸入 Token。

---

## 四、真正能省 Usage 的具體改善項目清單（依節省效益排序，待您確認後部署）

> 以下項目依實測數據排序，區分為 **「立即可做的使用習慣／工作流調整（零改檔）」** 與 **「待您確認後可部署的設定強化項目」**：

### P0（最高效益 — 預估減少 50%～70% Quota 消耗）：終結「超長萬步對話」與「高水位跨模型切換」
1. **立即切斷 >150k Context 的舊對話（使用 `/compact` 或開新對話）**：
   - **實證依據**：本機有 3 筆對話跑到 `5,000+` steps（單筆消耗 `3.4 億～3.9 億` cache tokens），且**目前這筆對話 Context 已達 `296,254 tokens`**。在此狀態下每發一句話，都要為 29.6 萬背景歷史買單。
   - **改善做法**：每個里程碑（如 M9 完成、或本次 Usage 優化完成）立即執行 `/compact` 或帶精簡交接摘要開新對話，讓常態 Context 維持在 **`15k～80k tokens`** 區間。
2. **禁止在 Context > 50k 時跨模型家族切換（Gemini ↔ Claude）**：
   - **實證依據**：Step 451 單次切換模型直接產生 `187,672` 未快取輸入 Token 並打爆 Claude 5h 配額。
   - **改善做法**：若需切換模型家族（例如從 Gemini 換 Claude Opus），務必**先 `/compact` 或開新對話再切換**。

### P1（高效率防呆 — 待確認部署）：新增 `PreToolUse` Subagent 攔截護欄與下調 Context Guard 門檻
1. **於 `~/.gemini/config/hooks.json` 新增 `subagent-gate`（`PreToolUse` matcher: `"invoke_subagent|run_workflow|swarm"`）**：
   - **作用**：當模型試圖呼叫 `invoke_subagent` 時，若未明確降級使用輕量模型（`flash` / `flash_lite`）或未獲授權，Hook 自動回傳 `{"decision": "ask", "reason": "Subagent 將建立獨立冷快取視窗並消耗額外 Quota，確定啟動嗎？"}` 交由您決定是否放行。
   - **效益**：從機制上 **100% 根除 M9/M10 式的 4-Subagent 併發暴衝與 429 浪費**，且在未呼叫 Subagent 的一般回合**完全不觸發（0 ms、0 Token）**。
2. **將 `context_guard.py` 軟／硬提醒門檻由 `120k / 165k` 下調至更務實的 `80k / 130k`**：
   - **作用**：在 Context 剛突破 `80k`（0 模型 Token 的純 UI 提示）與 `130k` 時提早預警，防止對話不知不覺膨脹到 M9 的 `491k tokens`。

### P2（即時可視化 — 待確認部署）：啟用 `agy 1.5.22` 原生 TUI `statusLine` 即時監控列
1. **建立輕量腳本 `~/.local/share/agy-harness/statusline.py` 並由 `/statusline` 啟用**：
   - **作用**：直接讀取 `agy` 每 300ms 傳入 `stdin` 的原生 `StatusLineData` JSON（**無須額外發 API 請求、0 Token 消耗**），在終端機底部即時顯示單行精簡儀表：
     `[Model] Ctx: 42.1k (21%) | CacheHit: 97% | Gemini 5h: 87% Wk: 21% | 3P 5h: 100%`
   - **部署方式**：因 `settings.json` 受系統硬編碼邊界保護，腳本備妥後您只需在 `agy` 輸入一行 `/statusline ~/.local/share/agy-harness/statusline.py` 即可原生掛載（隨時可 `/statusline off` 關閉）。

### P3（規則精準補強 — 待確認部署）：補強全域 `GEMINI.md` 模型分級與大檔禁讀條款 + 補齊 `CompressOne` 專案規則
1. **於 `~/.gemini/config/GEMINI.md` 補入 2 條高報酬細則（增加不到 150 tokens）**：
   - **禁止整檔讀取大型資料資產**：對 `.json` / `.csv` / `.sql` / `.pbxproj` 超過 200 行之資料檔（如 `toeic_reading_bank.json`、`toeic_3600.csv`），強制使用 `python3` / `jq` / `head` 擷取結構與筆數，禁止 `read_file` 塞入對話視窗。
   - **必要時之 Subagent 模型降級強制令**：若使用者明確要求啟動唯讀搜尋 Subagent，必須指定 `Model: "flash"` 或 `"flash_lite"`，禁止預設 `inherit` 高單價主模型。
2. **為 `/Users/andy/CompressOne` 補建精簡 `GEMINI.md`**（避免影音測試資產與 Xcode 建置輸出灌爆 Context）及利用 `agy conversations compact` 壓縮閒置的 `1.75 GB` 歷史對話磁碟空間。

---

## 五、本次診斷完整性聲明
- **已暫停事項**：`EnglishCoach` M10 所有開發工作已完全暫停。
- **零修改驗證**：本次診斷期間未修改任何既有設定檔（`settings.json`、`config.json`、`hooks.json`、`GEMINI.md`）與任何專案程式碼，僅新增本診斷報告 `Antigravity_Usage_Audit.md`。
- **下一步**：請審閱上述 **P1～P3 待部署改善項目**，確認您希望部署哪些項目後我再執行。
