# M14 iOS vs Android UI/UX Visual Parity Matrix

> 基準來源：iOS 唯讀原始碼（`AnnouncementCenterView.swift`、`TOEICReadingLearningView.swift`、`TOEICReadingHomeView.swift`、`TOEICVersionHeaderBadgeView.swift`、`ChristmasGiftHeroCardView.swift`、`PurpleParrotCompanionView.swift`）。

| 畫面 | 元件 / 區塊 | iOS 設計規格 | Android 現況（M13 前） | M14 移植目標 |
|---|---|---|---|---|
| **1. Announcement Center** | Header | 左「關閉」、中「公告中心」、右「全部已讀」 | 左返回箭頭、中「公告中心」、右「全部已讀」 | 對齊左「關閉」、中「公告中心」、右「全部已讀」（維持無障礙返回） |
| | Category Filter | 橫向 6 分類膠囊；選取紫色填滿白字、未選白底紫細框 | `FilterChip` 樣式 | 改為 `18dp`/`pill` 圓角膠囊，選取紫色填滿、未選 `surface` + 紫框 |
| | Announcement Card | `18dp` 圓角白卡、未讀 `1.3dp` 紫框與紅點、分類 Badge、置頂、NEW、日期、粗體標題、3 行摘要、左紫 CTA / 右「查看詳情 >」 | 既有卡片樣式接近，陰影與邊框比例可再微調 | 精準對齊 `18dp` 圓角、未讀紅點/紫框、`NEW`/`已讀` 標籤與左右行動入口 |
| **2. TOEIC Reading Part 5** | Header | 左「關閉」、中「Part 5 單句填空」、右「PRO」與「重新開始」 | 左返回、標題、無 PRO 入口與重試鈕 | 補齊「關閉」、標題、PRO 入口（非 PRO 時）與「重新開始」 |
| | Mode Selector | 頂部「學習模式 / 測驗模式」切換膠囊 | 無內建模式切換列（僅 Dashboard 切換） | 補齊「學習模式 / 測驗模式」切換膠囊 |
| | Progress Header | `1 / 30`、正確率、答題次數、進度條 | 僅顯示題號與進度條 | 補齊正確率與答題次數指標 |
| | Explanation Card | **紫色波波教練 (`PurpleParrotCompanionView`)** + 結果（綠/橘）+「解題關鍵策略：」+ 灰底「選項逐項剖析：」 | **缺少波波教練區塊**、僅基本解析與選項 | 完整嵌入 `PurpleParrotCompanion`（`R.drawable.purple_parrot`）、策略圖示與灰底選項剖析 |
| | Bottom Navigation | **固定底部操作列**（左「上一題」、右紫漸層「下一題」），不遮住捲動 | 隨內容捲動之按鈕 | 改為 `Scaffold(bottomBar = ...)` 固定底部列，長篇解析可自由捲動不遮擋 |
| **3. TOEIC Reading Landing** | Header | 左「關閉」+「導讀」、中「英文閱讀測驗」、右「PRO」+ 統計 | 左箭頭、標題「TOEIC 閱讀訓練」、右「導讀」+「閱讀統計」 | 對齊「關閉」、「導讀」、「英文閱讀測驗」、「PRO」與統計入口 |
| | Reading Hero | 紫藍漸層 `20dp` 圓角卡片、`TOEIC Reading`、`全真閱讀題庫訓練`、題數 | 已有紫藍漸層 Hero Card | 對齊「TOEIC Reading」、「全真閱讀題庫訓練」與動態總題數 |
| | Version Information Card | `TOEICVersionHeaderBadgeView`（`2026 年 12 月版本`、`持續更新中`、`內容持續擴充`、3 大 Pillar、PRO 持續更新承諾） | **缺少此卡片** | 新增 `ToeicVersionHeaderBadgeCard` 完整對齊 iOS 資訊架構 |
| | Christmas Campaign Card | `ChristmasGiftHeroCardView`（深紫紅綠漸層+金框、波波圖示、活動期間、4 個亮點膠囊、CTA 與 PRO 區隔註記） | 僅 Dashboard 有簡化版 | 在 Reading Landing 加入完整 `ChristmasReadingCampaignCard`（12/1–12/31 顯示） |
| | Reading Progress Card | 總體進度、Part 5/6/7 完成數、平均正確率、進度百分比 | 僅總答題數、正確率、待複習數 | 補齊 Part 5/6/7 分部完成數與進度百分比（全數動態計算） |
