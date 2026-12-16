# M14 Cua Driver Visual Acceptance Report

## 1. 測試環境
- **裝置**：Android Emulator `Pixel_8_API_35`（`emulator-5554`，`qemu-system-aarch64` `pid=38597, window_id=6820`）
- **工具**：Cua Driver `0.73.3` (`get_window_state`) 擷取桌面模擬器視窗真實截圖並逐張視覺檢查。

## 2. 逐頁視覺驗收結果

| # | 驗收畫面 | 截圖檔 | 檢查項目（Header / 圓角 / 字體 / 間距 / 色彩漸層 / 底部安全區 / 波波比例） | 狀態 |
|---|---|---|---|---|
| 1 | Announcement Center（未讀與分類篩選） | `m14_01_announcement_center.png` | `CenterAlignedTopAppBar`（「關閉 / 公告中心 / 全部已讀」）、橫向 6 分類膠囊、18dp 紫框白卡、未讀紅點、`NEW` 紅標、左右行動入口比例與留白均與 iOS 一致 | **PASS** |
| 2 | Announcement Center（全部已讀後） | `m14_02_announcement_read.png` | 點擊「活動」篩選、「全部」及「全部已讀」後狀態即時更新 | **PASS** |
| 3 | TOEIC Reading Landing（頂部與導讀） | `m14_03_reading_landing_top.png` | 「關閉 / 導讀 / 英文閱讀測驗 / PRO / 統計」Header 整齊不擁擠，首次 7 步導讀正常彈出 | **PASS** |
| 4 | TOEIC Reading Landing（Hero + 版本 + 聖誕活動 + 進度） | `m14_04_reading_landing_campaign.png` | 紫藍漸層 Hero、`2026 年 12 月版本` 卡片、深紫紅綠金框聖誕波波卡（使用原始 `purple_parrot.png` 無失真）、Part 5/6/7 進度卡視覺與層次與 iOS 高度一致 | **PASS** |
| 5 | TOEIC Reading Part 5（答題解析與波波教練） | `m14_05_part5_explanation.png`, `m14_06_part5_explanation_scrolled.png` | 橘/綠選項狀態明確；`PurpleParrotCompanion` 波波教練區塊、正確答案提示、中文題意與策略正常顯示；固定 `bottomBar`（「上一題 / 紫藍漸層下一題」）不遮擋題目與解析捲動 | **PASS** |
