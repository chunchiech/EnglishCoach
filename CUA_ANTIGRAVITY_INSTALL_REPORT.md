# Cua Driver × Antigravity CLI 安裝與整合報告

## 1. 系統與版本資訊
- **macOS 版本**：27.2.1（Build `26B131`）
- **CPU 架構**：`arm64`（Apple Silicon）
- **Cua Driver 版本**：`0.73.3`（由原本預裝的 `0.23.2` 升級，git `f59b340e09a4`）
- **Antigravity CLI (`agy`) 版本**：`1.5.25`（`/Users/andy/.local/bin/agy`）
- **Node.js / npm**：`v26.0.0` / `11.12.1`
- **Python**：`/usr/bin/python3` (`3.9.6`)、`/opt/homebrew/bin/python3` (`3.14.3`)

## 2. 安裝方式
- 依據 Cua 官方文件（`trycua/cua` `quickstart.mdx`、`connect-your-agent.mdx`、`gemini.mdx`），macOS Apple Silicon 原生支援 Cua Driver，無需額外安裝虛擬機（VM）。
- 透過官方更新指令 `cua-driver update --apply`（對應官方安裝器 `https://cua.ai/driver/install.sh`）下載 `cua-driver-rs-0.73.3-darwin-universal.tar.gz` 並通過 `SHA256SUMS` 校驗：
  - 安裝路徑：`/Applications/CuaDriver.app/Contents/MacOS/cua-driver`（Bundle ID: `com.trycua.driver`）
  - CLI 符號連結：`/Users/andy/.local/bin/cua-driver`
- `cua-driver doctor` 檢查項目全數 `[ok]`。

## 3. Antigravity MCP 設定與載入結果
- **MCP 設定位置**：`/Users/andy/.gemini/config/mcp_config.json`
- **既有設定備份**：已備份至 `/Users/andy/.gemini/config/mcp_config.json.bak`（原檔案為 0 bytes）。
- **整合指令**：使用官方文件指定的 Antigravity CLI 指令：
  ```bash
  agy mcp add cua-driver /Users/andy/.local/bin/cua-driver mcp
  ```
- **JSON 驗證**：經 `python3 -m json.tool ~/.gemini/config/mcp_config.json` 驗證為合法 JSON：
  ```json
  {
      "mcpServers": {
          "cua-driver": {
              "args": [
                  "mcp"
              ],
              "command": "/Users/andy/.local/bin/cua-driver",
              "disabled": false
          }
      }
  }
  ```
- **MCP 載入狀態**（`agy mcp list`）：
  - `cua-driver` | `stdio` | `enabled` | `/Users/andy/.local/bin/cua-driver mcp`

## 4. Agent Skill 安裝結果
- 執行 `cua-driver skills install` 下載官方版本化 Skill Pack（v0.73.3）至 `/Users/andy/.cua-driver/skills/cua-driver`。
- 建立 Antigravity 技能目錄並完成符號連結（經 `cua-driver skills status` 驗證）：
  - **Antigravity CLI**：`~/.gemini/antigravity-cli/skills/cua-driver` → `/Users/andy/.cua-driver/skills/cua-driver`
  - **Antigravity IDE**：`~/.gemini/config/skills/cua-driver` → `/Users/andy/.cua-driver/skills/cua-driver`
- 已讀取 `SKILL.md`，確認 Antigravity 可正常讀取 Cua Driver 操作指引。

## 5. 權限與安全狀態
- **macOS TCC 權限**（`cua-driver permissions status --json`）：
  - `accessibility`: `true`
  - `screen_recording`: `true`
  - `daemon_running`: `true`（`pid: 35712`, `com.trycua.driver`）
- **Cua Driver 狀態**（`cua-driver status`）：
  - `tool calls`: `open`
  - `permission mode`: `standard (built_in_default)`
  - 安全護欄預設啟用：在 `standard` 模式下會拒絕操控系統密碼/權限同意對話框（`security_prompt_protected`）及終止非本 runtime 啟動的外部行程。

## 6. GUI 實際操作測試結果（Calculator `12 + 34 = 46`）
全程透過 `cua-driver call` 實際操作 macOS 桌面 GUI（未以任何 script 計算冒充）：
1. **開啟 Calculator**：`cua-driver call launch_app '{"bundle_id":"com.apple.calculator"}'` → 成功啟動（`pid: 35867`）。
2. **定位視窗與元件**：`list_windows` 取得 `window_id: 6792`；`get_window_state` 取得按鈕 `element_token`（`1`, `2`, `加`, `3`, `4`, `等於`）。
3. **執行 GUI 點擊**：透過 `run_steps` 依序點擊 `1` → `2` → `+` → `3` → `4` → `=`，6 個步驟全數執行成功（`executed: 6, ok: true`）。
4. **畫面與結果驗證**：
   - Accessibility Tree diff 回報：`+ AXStaticText = "46" (編輯欄位)`、`~ AXStaticText = "12 + 34" (上一個表示式)`。
   - `get_window_state` 擷取實際視窗截圖（230×408 PNG）並以圖像檢視確認畫面顯示 `12+34` 與 `46`。
5. **關閉 Calculator**：透過 `cua-driver call invoke_menu '{"pid":35867,"path":["計算機","結束計算機"]}'` 關閉應用程式，並以 `list_windows` 確認 `"windows": []`。

## 7. 失敗項目及尚未解決問題
- **無失敗項目**。所有安裝、MCP 整合、Skill 連結、權限驗證與 Calculator GUI 實測均已通過。
- **備註（安全機制與選擇性設定）**：
  1. 測試關閉 Calculator 時，單次 CLI `cua-driver call kill_app` 因 `standard` 模式的 `foreign_process_termination_denied` 護欄而拒絕終止外部行程，改以 GUI 原生選單 `invoke_menu` 正常關閉，屬預期安全保護行為。
  2. 依保護設定檔原則，本次未修改 `~/.gemini/antigravity-cli/settings.json`；若日後需要在 `agy -p`（非互動模式）免逐次核准直接呼叫 `cua-driver` 工具，可依官方文件於該檔案加入 `"permissions": { "allow": ["mcp(cua-driver/*)"] }`。

## 8. 後續使用方式
- **重新啟動或開啟 `agy`**：Antigravity CLI 將自動載入 `cua-driver` MCP Server 與 `cua-driver` Skill。
- **日常操作範例**：
  ```text
  Use only the cua-driver tools. Open Calculator, compute 12 + 34, verify 46, and close it.
  ```
- **最小權限（Bounded Mode）建議**：進行無人值守或高風險任務前，可建立 Capability Manifest（YAML）並以 `cua-driver serve --permission-mode bounded --capability-manifest <path> --approve-capability-manifest` 啟動受限守護進程。
- **安全紅線**：禁止用於自動輸入銀行密碼、付款/轉帳、未經確認發布 App、刪除檔案、提交正式表單，或將 API Key / 密碼 / OAuth Token 暴露於畫面截圖中。
