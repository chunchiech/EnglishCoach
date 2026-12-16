# M14 Implementation Report

## 1. 安全與保護邊界
- **iOS 唯讀 (`EnglishCoach/`)**：完全未修改任何 Swift / SwiftUI / Assets / Xcode 檔案。
- **受保護模組**：Billing、AdMob、Premium Entitlement、商品 ID、Room Schema v6、Signing 零異動；M13 已批准的 `mlkit-text-recognition-chinese:16.0.1` 依賴完整保留。
- **Git 安全**：保留既有 worktree，未執行 `git reset / clean / rebase / commit / push`，未產生 Release AAB。

---

## 2. 三大畫面 iOS UI/UX 移植實作總結

### 畫面一：Announcement Center（[AnnouncementCenterScreen.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/announcement/AnnouncementCenterScreen.kt)）
- **Header**：改為 `CenterAlignedTopAppBar`，左側「關閉」（保留 `contentDescription = "返回"`）、中央「公告中心」、右側「全部已讀」。
- **Category Filter**：膠囊圓角篩選列（`全部` / `活動` / `新功能` / `版本更新` / `重要通知` / `學習推薦`），選取為品牌紫色填滿白字、未選取為 `Surface` 底色搭配 `1.dp` 淡紫色邊框（`alpha = 0.14f`）。
- **Announcement Card**：`18.dp` 圓角卡片、未讀紅點、`1.3.dp` 紫色邊框、分類 Badge、置頂標記、`NEW`/`已讀` 標籤、發布日期、粗體標題、摘要、左側紫色行動入口與右側「查看詳情 >」。

### 畫面二：TOEIC Reading Part 5（[ReadingPracticeScreens.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/reading/ReadingPracticeScreens.kt)）
- **Header**：`CenterAlignedTopAppBar`，左側「關閉」、中央題型標題（`Part 5 句子填空`）、右側「重新開始」。
- **Progress Header**：呈現 `1 / 100` 題號、已作答數、答對數、即時正確率百分比與紫色線性進度條。
- **Explanation Card (`ReadingExplanationCard`)**：
  - 嵌入官方原始 `R.drawable.purple_parrot` 製作的 `PurpleParrotCompanion`（「波波・鸚鵡學習教練」與答對／答錯情境鼓勵語）。
  - 回答結果標題（綠色正確 / 橘色錯誤與正確選項代號）+「加入錯題複習」膠囊鈕。
  - 「中文題意」、「💡 解題關鍵策略：」及「選項逐項剖析：」區塊。
- **固定底部操作列 (`Scaffold.bottomBar`)**：未送出顯示「確認送出答案」，送出後固定於底部顯示「上一題」與紫藍漸層「下一題／查看本次成績」，長篇解析捲動不遮擋操作列。

### 畫面三：TOEIC Reading Landing / Campaign（[ToeicReadingFlowScreen.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/reading/ToeicReadingFlowScreen.kt) & [MainActivity.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/MainActivity.kt)）
- **Header**：`CenterAlignedTopAppBar`，左側「關閉」+「導讀」、中央「英文閱讀測驗」、右側「PRO」（非會員顯示）+「統計」。
- **Reading Hero**：紫藍漸層圓角卡片，顯示 `TOEIC Reading` 標籤、動態題庫總數（`共 286 題完整架構`）與「全真閱讀題庫訓練」標題說明。
- **Version Information Card (`ToeicVersionHeaderBadgeCard`)**：對齊 iOS `TOEICVersionHeaderBadgeView`，呈現「2026 年 12 月版本」、「● 持續更新中」、「內容持續擴充」、「TOEIC Vocabulary / Listening / Reading」標籤與「PRO 不只是解鎖現在，更是享受持續更新」。
- **Christmas Campaign Card (`ChristmasReadingCampaignCard`)**：於 12/1–12/31 台北時區呈現，採用深紫／聖誕紅／松綠漸層與香檳金邊框、官方 `R.drawable.purple_parrot`、活動期間 `2026/12/01～2026/12/31`、4 大亮點標籤、「🎁 送出聖誕禮物・立即解鎖／繼續閱讀練習」CTA 及 PRO 權益區隔註記。
- **Reading Progress Card**：動態計算總答題、整體正確率、待複習錯題與 Part 5 / Part 6 / Part 7 各自完成題數。

### 測試調適
- [ToeicReadingUiTest.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/androidTest/java/com/andy/englishcoach/ui/reading/ToeicReadingUiTest.kt)：配合固定底部列（移除不必要之 `performScrollTo()`）、新標題「英文閱讀測驗」及統計多節點「1 題」更新 3 處斷言。
