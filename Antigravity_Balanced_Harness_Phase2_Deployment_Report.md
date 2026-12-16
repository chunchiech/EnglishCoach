# Antigravity Balanced Harness — Phase 2 正式部署驗收報告

- **部署完成時間**：`2026-12-03T17:02:00+08:00`
- **執行模式**：**單一主 Agent（`0` Subagents、`0` Swarm、`0` Workflow）**
- **CLI 與作業系統**：`/Users/andy/.local/bin/agy` (`1.5.22`) / macOS `27.2.1` (`Apple M2`, `8 GB RAM`)
- **保護邊界查核**：`EnglishCoach`、`FieldDogWater`、`CompressOne` 既有業務程式碼 **0 修改**；系統保護檔 `~/.gemini/antigravity-cli/settings.json` 與 `~/.gemini/config/config.json` **0 修改**。

---

## 一、規格預先驗證結果（對齊 `agy 1.5.22` 官方實作，零猜測欄位）

在寫入任何設定前，已先針對 `agy 1.5.22` 二進位結構、內建 `agy plugin validate --strict` 驗證器與 `antigravity.google` 官方文件完成規格確認：

1. **`PreToolUse` 事件與工具名稱驗證**：
   - 事件名稱：`PreToolUse`（結構須包覆於 `[{"matcher": "<regex>", "hooks": [{"type": "command", "command": "...", "timeout": 5}]}]`）。
   - 多 Agent 實際工具名稱：`invoke_subagent`、`define_subagent`、`run_workflow`、`swarm`。
   - 經 `/Users/andy/.local/bin/agy plugin validate --strict --json` 實測上述 `matcher` 回傳 **`exit=0`（0 錯誤、0 警告）**。
   - 輸入契約：`stdin` 傳入 camelCase JSON（`toolCall.id`、`toolCall.name`、`toolCall.args`、`stepIdx`）；輸出契約：`{"decision": "ask", "reason": "..."}` 強制於 TUI 彈出使用者確認提示，一般工具回傳 `{"decision": "allow"}`。
2. **原生 `statusLine` `stdin` JSON 規格驗證**：
   - 官方 `StatusLineData` 欄位確認：
     - `model`: `{"id", "display_name", "effort"}`
     - `context_window`: `{"context_window_size", "used_percentage", "remaining_percentage", "total_input_tokens", "total_output_tokens", "current_usage": {"input_tokens", "output_tokens", "cache_creation_input_tokens", "cache_read_input_tokens"}}`
     - `exceeds_200k_tokens`: `bool`
     - `quota`: `{"gemini-5h": {"remaining_fraction", ...}, "gemini-weekly": {...}, "3p-5h": {...}, "3p-weekly": {...}}`
     - `terminal_width`: `int`
   - 掛載機制：由 CLI 內建斜線指令 `/statusline <script_path>` 掛載（節流上限每 `300 ms` 一次、逾時 `5s`），無需手改受保護的 `settings.json`。
3. **`CompressOne` 專案路徑與結構驗證**：
   - 實測確認位於 `/Users/andy/CompressOne`（Git 倉庫 + XcodeGen `project.yml`，Bundle ID `com.andy.compressone`，iOS `17.0+`，Swift `6.0` Strict Concurrency，含 `App/`、`Core/`、`Features/`、`Data/`、`Services/`、`Security/`、`UI/`、`Resources/`、`Tests/UnitTests`、`Tests/UITests`）。

---

## 二、本次新增與更新檔案清單

| 項目 | 檔案路徑 | 變更類型與說明 |
| :--- | :--- | :--- |
| **P1 Subagent 防護腳本** | `/Users/andy/.local/share/agy-harness/hooks/subagent_gate.py` | **新增**：攔截 `invoke_subagent`、`define_subagent`、`run_workflow`、`swarm` 並回傳 `decision="ask"` 要求確認（若 `Model=inherit` 額外提示改用 `flash`）；一般單 Agent 工具回傳 `allow`；異常自動 fail-open。 |
| **P1 Context Guard 下調門檻** | `/Users/andy/.local/share/agy-harness/hooks/context_guard.py` | **更新**：預警門檻調整為 **`80,000 tokens`**（純 UI 提醒，0 模型 Token）與 **`130,000 tokens`**（高水位交接與 `/compact` 提醒），保留去重、壓縮後自動重置與 fail-open `{}`。 |
| **P1 全域 Hook 設定** | `/Users/andy/.gemini/config/hooks.json` | **更新**：同時註冊 `subagent-gate` (`PreToolUse`) 與 `context-guard` (`PreInvocation`)。 |
| **P2 原生 Status Line** | `/Users/andy/.local/share/agy-harness/statusline.py` | **新增**：純標準庫解析官方 `stdin` JSON，顯示模型、Context 使用量與百分比、Cache Hit Ratio、Quota 剩餘比例及 `>=80k` / `>=130k` / `Quota<20%` 警示（0 LLM API、0 網路請求、0 檔案掃描）。 |
| **P3 全域規則補強** | `/Users/andy/.gemini/config/GEMINI.md` | **更新**（`2,865 bytes` / `~791 tokens`）：增訂 `>200` 行大型 JSON/CSV/題庫禁無目的整檔讀取、禁止無理由重讀同檔、`flash`/`flash_lite` 僅限低複雜度唯讀子任務、主 Agent 保留架構判斷／複雜除錯／最終整合權限、優先沿用既有上下文。 |
| **P3 CompressOne 規則** | `/Users/andy/CompressOne/GEMINI.md` | **新增**（`1,561 bytes` / `~445 tokens`）：定義模組邊界、`SafeFileReplacementService` / `StoreKit` / Signing 保護區、禁止 `read_file` 讀取二進位影音壓縮測試檔、單點測試指令。 |
| **Harness Manager 擴充** | `/Users/andy/.local/share/agy-harness/agy_harness.py` | **更新**：納入 `CompressOne` 備份／還原／稽核管理，並於 `audit` 新增 `PreToolUse` 與 `statusline.py` 自動化靜態＋動態驗證。 |

---

## 三、P2 原生 Status Line 一鍵啟用與管理方式

腳本已部署並驗證就緒（`/Users/andy/.local/share/agy-harness/statusline.py`）。請直接在您的 `agy` 互動式終端機輸入以下官方內建斜線指令即可一鍵掛載（完全不需手動觸碰受保護的 `settings.json`）：

```text
/statusline ~/.local/share/agy-harness/statusline.py
```

- **常用切換指令**：
  - 暫時關閉自訂狀態列：`/statusline off`
  - 重新開啟自訂狀態列：`/statusline on`
  - 恢復預設狀態列：`/statusline reset`
- **實測顯示範例**：
  - 常態低水位 + 週配額提醒：`G4-Carbon (Low) | Ctx:52.0k(5.0%) | Cache:94% | Quota G5h:65% Gwk:14% 3P5h:100% 3Pwk:50% | [QUOTA<20%]`
  - 高水位 Context + 配額耗盡：`Opus-5.5 (Medium) | Ctx:145.0k(72.5%) | Cache:90% | Quota 3P5h:0% 3Pwk:50% | [!CTX>=130k /compact] [!QUOTA 0%]`

---

## 四、部署後逐項驗收結果（9 項全數 PASS）

1. **`hooks.json` 格式與官方嚴格驗證**：**`PASS`**
   - 執行 `agy plugin validate --strict --json` 回傳 **`exit=0`**（0 錯誤、0 警告）。
2. **`PreToolUse` 攔截未授權多 Agent 呼叫測試**：**`PASS`**
   - `invoke_subagent` (`Model=inherit` / `Model=flash`)、`run_workflow`、`swarm`、`define_subagent` 共 5 組測試全數回傳 `decision="ask"`（延遲 `25.12–26.82 ms`）。
   - 單一 Agent 正常工具（`read_file`、`edit_file`、`run_command`）全數回傳 `decision="allow"`（零阻斷）。
   - 損毀 JSON 輸入測試回傳 `decision="allow"`（Fail-open 正常）。
3. **Context Guard `80k / 130k` 門檻測試**：**`PASS`**
   - `65k (<80k)` -> `{}`（`28.06 ms`）；`82k (>=80k)` -> 觸發 `80k 預警` UI 提示且 `systemMessage=""`（0 模型 Token，`28.03 ms`）；`95k` 同對話重複呼叫 -> `{}` 去重靜默；`135k (>=130k)` -> 觸發 `130k 高水位提醒` 與交接建議（`26.27 ms`）；壓縮至 `45k` 後再升至 `84k` -> 自動重置並正常再次提醒。
4. **Status Line 原生 `stdin` JSON 讀取與輸出測試**：**`PASS`**
   - 正確解析 `context_window`、`current_usage`、`exceeds_200k_tokens`、`quota`、`terminal_width`；當 `quota` 未提供時自動省略配額欄位，絕不偽造數據（延遲 `25.80–26.16 ms`）。
5. **Status Line 零外部呼叫驗證**：**`PASS`**
   - 靜態與執行期雙重確認：`0` LLM API、`0` 網路模組（無 `urllib`/`socket`/`http`）、`0` 子程序、`0` `transcript.jsonl` 磁碟重掃。
6. **`GEMINI.md` 全域與專案規則載入實測**：**`PASS`**
   - 於 `/Users/andy/CompressOne` 實測執行 `agy --model gemini-4-carbon-low --effort low --print=...`，模型正確回報新版全域規則 4 大章節標題及 `CompressOne` 專屬 Bundle ID `com.andy.compressone`，且全體規則僅佔 `defaultRulesBudget` 之 **`6.2%`（`~1,236 / 20,000 tokens`）**。
7. **`agy-harness audit` 總體檢查**：**`PASS`**（`0` 錯誤、`0` 殘留背景程序、系統保護檔 `0600` 完好）。
8. **備份與還原往返測試（Backup / Restore）**：**`PASS`**
   - 部署前快照：`20261203_165242_pre-p1p2p3-deploy`
   - 部署後最終快照：`20261203_170124_post-p1p2p3-final`
   - 對 `/Users/andy/CompressOne/GEMINI.md` 寫入測試變更後執行 `agy-harness restore 20261203_170124_post-p1p2p3-final`，SHA-256 雜湊值 `100%` 還原一致（`a445c83677fe946b...`）。
9. **零修改業務程式碼查核**：**`PASS`**
   - `EnglishCoach`、`FieldDogWater`、`CompressOne` 原有業務程式碼與未提交工作區變更 100% 保持原狀。

---

## 五、還原方式速查

- **退回本次 P1+P2+P3 部署前狀態**：
  ```bash
  agy-harness restore 20261203_165242_pre-p1p2p3-deploy --dry-run
  agy-harness restore 20261203_165242_pre-p1p2p3-deploy
  ```
- **退回所有優化前之最初原始狀態（兩種方式皆可）**：
  ```bash
  agy-harness restore --earliest
  # 或直接執行獨立 Shell 還原腳本：
  /Users/andy/.local/share/agy-harness/backups/20261203_083610_pre-optimization-baseline/restore.sh
  ```
