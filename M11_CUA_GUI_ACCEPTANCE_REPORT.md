# M11 Cua Driver GUI Acceptance Report

## 1. 測試環境聲明
- **測試裝置**：Android Emulator `Pixel_8_API_35`（`emulator-5554`，`qemu-system-aarch64` `pid=38597, window_id=6820`）
- **實體設備檢查**：執行 `adb devices -l` 確認目前**無實體 Pixel 8a 連線**，故以下僅代表 Emulator GUI 驗收結果，絕不冒充實機測試。
- **工具與方法**：以 `adb shell uiautomator dump` + `adb shell input tap` 驅動 Guest Android 觸控，並以 **Cua Driver 0.73.3 (`get_window_state`)** 擷取桌面模擬器視窗截圖且逐張視覺檢視確認。

---

## 2. M11 擴充 GUI 驗收結果（含 Dark Mode）

| # | 驗收項目 | 操作與檢視內容 | 截圖檔 | 結果 |
|---|---|---|---|---|
| 1 | Settings 主題切換與隱私授權 | 切換「外觀主題 → 深色模式」，檢視版本 `1.3.0 (19)` 與「語音／拍照翻譯隱私授權」 | `m11_01_dark_settings.png` | **PASS** |
| 2 | Dashboard（Dark Mode） | 檢視深色背景、進度環、看廣告按鈕、`🎄 聖誕送禮活動` 與官方波波圖示 | `m11_02_dark_dashboard.png` | **PASS** |
| 3 | Announcement Center（Dark Mode） | 檢視置頂「聖誕限定禮物」活動公告、分類膠囊與未讀紅點 | `m11_03_dark_announcements.png` | **PASS** |
| 4 | TOEIC Listening Hub & Part 1（Dark Mode） | 進入英文聽力練習並開啟 Part 1 照片描述，檢視題目圖、播放鈕與 A–D 選項 | `m11_04_dark_listening_hub.png`, `m11_05_dark_listening_p1.png` | **PASS** |
| 5 | Smart Review（Dark Mode） | 進入智慧複習中心，檢視深色模式完成態與返回按鈕 | `m11_06_dark_smart_review.png` | **PASS** |
| 6 | Voice Translation（Dark Mode） | 進入雙向語音即時翻譯，檢視 5 步驟教學 Sheet 與示範句發音鈕 | `m11_07_dark_voice_trans.png` | **PASS** |
| 7 | Photo Translation（Dark Mode） | 進入照片翻譯，檢視 `EN→繁中 ⇄` 切換、剩餘 10 次額度、看廣告 +10、相簿／相機按鈕與隱私說明 | `m11_12_dark_photo_trans.png` | **PASS** |
| 8 | Daily Learning（Dark Mode） | 進入每日單字，檢視 `?` 導覽鈕、`連續發音` 控制列與 `aimed` 單字卡 | `m11_13_dark_daily_learning.png` | **PASS** |
| 9 | Contextual Speaking（Dark Mode） | 翻卡點擊「情境翻譯・口說練習」，檢視 `英 ➔ 中 (en-US) ⇄`、`翻譯這句`、`複習這個單字` 與 `開始口說` | `m11_14_dark_speaking.png` | **PASS** |
| 10 | Library 3,600 字庫（Dark Mode） | 進入 TOEIC 核心單字庫，檢視 3,600 字搜尋欄、等級標籤與發音按鈕 | `m11_09_dark_library.png` | **PASS** |
| 11 | Personal Saved Words（Dark Mode） | 進入個人單字收藏，檢視全部／待複習篩選與波波空狀態伴讀卡片 | `m11_10_dark_saved_words.png` | **PASS** |
| 12 | App 背景切換與恢復 | `KEYCODE_HOME` 退至桌面再 `am start` 恢復前景，確認無閃退或狀態遺失 | `m11_11_resume_dashboard.png` | **PASS** |
