# M10 Cua Driver GUI Acceptance Report

## 1. 測試環境與工具狀態
- **測試裝置**：Android Emulator `Pixel_8_API_35`（macOS `arm64`，`qemu-system-aarch64` 視窗 `pid=38597, window_id=6820`）
  - ⚠️ **聲明**：本次 GUI 驗收係於 **Android Emulator** 執行，並**未**於實體 Pixel 8a 實機執行（不以 Emulator 冒充實機測試）。
- **Cua Driver 版本**：`0.73.3`（`cua-driver permissions status --json` 顯示 `accessibility: true`, `screen_recording: true`, `daemon_running: true`）。
- **互動方式說明**：`qemu-system-aarch64` 對 macOS Accessibility Tree 回報 `element_count: 0`（Guest OpenGL 畫面），故以 `adb shell uiautomator dump` + `adb shell input tap` 執行精確 Android 觸控操作，並全程使用 **Cua Driver (`cua-driver call get_window_state`)** 擷取 macOS 桌面模擬器視窗真實截圖並逐張人工／視覺檢視確認。

---

## 2. 實際 GUI 驗收項目與結果

| # | 測試項目 | 操作步驟 | 預期結果 | 實際結果（截圖確認） | 狀態 |
|---|---|---|---|---|---|
| 1 | App 啟動與 Onboarding | `adb install -r app-debug.apk` 後啟動 `MainActivity`，依序點擊「先不用」→「先使用預設建議直接開始」→「下一步」→「完成並開始學習」 | 順利進入 Dashboard，無閃退 | 正常呈現 Onboarding 提醒／程度評估／目標／情境流程並進入首頁（`emu_01_launch.png`） | **PASS** |
| 2 | Dashboard 與聖誕賀卡 | 檢視首頁 Hero Card、統計、目標切換與聖誕活動卡 | 顯示 0% 進度環、看廣告按鈕、聖誕波波「送朋友一份多益禮物」卡 | 畫面完整呈現 `每日練習`、`🎬 看廣告，解鎖 5 個單字＋5 題測驗` 及 `🎄 聖誕送禮活動` 與官方波波圖示（`emu_02_dashboard.png`） | **PASS** |
| 3 | Free 分級 Paywall 閘門 | 於 Dashboard 點擊「750+ 進階」 | 跳出「升級 EnglishCoach PRO」PaywallBottomSheet | 成功開啟 Paywall，顯示權益對照與 Google Play 商品載入狀態（Emulator 無 Play 帳號顯示重試卡，無寫死假價格）（`emu_03_paywall_gate.png`） | **PASS** |
| 4 | Daily Learning 導覽與單字卡 | 點擊「開始今日練習」 | 首次顯示 4 步「每日單字學習指南」，關閉後顯示 `?` 按鈕、連續發音列與單字卡 | 成功彈出學習指南，點「開始學習」後正確顯示 `aimed` 單字卡與 `連續發音` 控制列（`emu_04_learning_guide.png`, `emu_05_daily_learning.png`） | **PASS** |
| 5 | Settings 與隱私區塊 | 點擊首頁右上角齒輪進入設定並向下捲動 | 顯示學習目標、互動支持與關於／隱私區塊 | 版面正常、無文字裁切或重疊（`emu_06_settings_privacy.png`） | **PASS** |
| 6 | TOEIC Reading 7 步導讀 | 捲動首頁點擊「TOEIC 閱讀訓練」 | 首次顯示「TOEIC 閱讀導讀 (1/7)」及右上角「導讀」按鈕 | 成功顯示 7 步導讀對話框與背後 Part 5–7 儀表板（`emu_07_reading_tutorial.png`） | **PASS** |

---

## 3. 尚待實體裝置或人工驗收之項目
以下項目受限於 Emulator 環境（無真實麥克風收音、無實體相機、無 Google Play 正式商店帳號及無實體 Pixel 8a）或本次時間範圍，列為**尚待實機人工驗收**：
1. 實體 Pixel 8a 上之麥克風語音辨識（Contextual Speaking 與 Voice Translation 真人語音輸入）。
2. 實體相機拍照 OCR（Photo Translation 鏡頭拍攝與相簿選圖雙指縮放）。
3. 實體裝置上之單字自動連續發音與背景切換音訊焦點實測。
4. Google Play 測試軌道內購／訂閱與系統深色模式全頁對比度實機檢視。
5. Smart Review、TOEIC Listening、Announcement Center、Library 與 Personal Saved Words 之進階互動路徑點測。
