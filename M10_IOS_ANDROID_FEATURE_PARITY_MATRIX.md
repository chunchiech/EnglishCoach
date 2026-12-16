# M10 iOS vs Android Feature Parity Matrix

> **盤點原則**：本文件完全依據 iOS（唯讀規格）與 Android 現有原始碼逐檔比對產出，未實作或僅部分實作之項目皆明確標示，絕不將部分完成標記為完整移植。

---

## 總覽矩陣

| # | 模組 | iOS 實作狀態 | Android 現況 | 差異摘要 | 難度 |
|---|---|---|---|---|---|
| 1 | Dashboard / Home | 完整 | 部分對齊 | 缺免費分級 Paywall 閘門、首頁看廣告按鈕、獨立單字卡進度計數、學習中心/情境翻譯入口、聖誕徽章 | 中 |
| 2 | Daily Vocabulary Learning | 完整 | 部分對齊 | Android 多出「自動連續發音」；缺首次 4 步學習導覽與 `?` 說明、A-Res 個人化權重抽樣、情境麵包屑 | 中 |
| 3 | Vocabulary Flashcards | 完整 | 完整對齊 | 3D 翻轉、正面/背面欄位一致；Android `onNextCard` 即時標記 `learned=1`（iOS 於 Quiz 結算時標記） | 低 |
| 4 | TTS Pronunciation | 完整 | 部分對齊 | Android 具備 6 模組授權閘門與自動連播；缺手動例句慢速（0.81x）與多語系備援鏈（en-US→en-GB、zh-TW→zh-HK→zh-CN） | 低 |
| 5 | Daily Quiz | 完整 | 部分對齊 | Android 缺每日達上限進場 Paywall 閘門、題庫不足補充池（`getWordsForQuizSupplement`）、廣告失敗重試對話框；Android 多出自動朗讀題目與同級干擾項隔離 | 低–中 |
| 6 | Smart Review | 完整 | 部分對齊 | Android 目前依 `targetLevel` 篩選（iOS 為全等級跨級複習）；Android 缺單字列情境麵包屑、複習詳情內建口說練習；Android 多出閱讀錯題捷徑橫幅 | 低 |
| 7 | SM-2 Spaced Repetition | 完整 | 完整對齊 | `SM2Engine.kt` 與 iOS `DatabaseManager.updateSM2` 數學公式與邊界（`[1, 36500]`、`[0, 10000]`、`EF >= 1.3`）100% 一致 | 無 |
| 8 | Wrong Answer Management | 完整 | 部分對齊 | 單字錯題與閱讀錯題已分離；Listening 錯題尚無獨立錯題複習佇列與 UI；Reading 錯題複習畫面缺 Part 篩選膠囊 | 中 |
| 9 | TOEIC Listening Part 1–4 | 完整 | 部分對齊 | Android 整合 Hub + 練習 + 逐句精聽與 5 段語速/男女聲調；缺獨立 `TOEICTestView` 測驗交卷模式與測驗歷史紀錄 UI；Hub 靜態寫死題數與廣告按鈕上限 | 中 |
| 10 | TOEIC Reading Part 5–7 | 完整 | 部分對齊 | Android 具備 Part 5–7 題庫、解析、錯題與統計；缺 7 步免費導讀（`TOEICReadingTutorialView`）、Part 6/7 單元內切換、波波伴讀與溫和推薦卡 | 中 |
| 11 | Timed Reading Exam | iOS 無計時 | Android 超前 | Android 已實作 15 分鐘混合/分部限時測驗、跨旋轉與背景 Wall-Clock 倒數、自動交卷與詳細檢討；Dashboard 缺 `PART6_TIMED`/`PART7_TIMED` 獨立入口 | 低 |
| 12 | Contextual Speaking | 完整 | 部分對齊 | Android 領先具備 LCS + F1 文字比對引擎與多單字切換；缺雙向切換（英↔中）、「翻譯這句」按鈕、SM-2 狀態展開卡與隱私同意彈窗 | 中 |
| 13 | Voice Translation | 完整 | 部分對齊 | Android 具備雙向語音翻譯、ML Kit + 繁體轉換與防連點鎖；缺獨立隱私同意彈窗，獎勵額度未跨日保留（iOS 保留未使用 bonus） | 低–中 |
| 14 | Photo Translation | 完整 | 部分對齊 | Android 目前僅支援 Latin OCR + 單向 `EN→ZH-TW`；缺雙向（中→英）OCR 與切換、每日免費額度/廣告解鎖/PRO 閘門、偵測單字點擊收藏、全文/段落切換 | 高 |
| 15 | Screenshot Translation | 完整（合一） | 部分對齊（合一） | iOS `ScreenshotTranslationView` 支援相簿選取截圖與 OCR 噪音過濾；Android 透過 Photo Picker 支援截圖選取，缺社群/UI 噪音過濾與低信心提示 | 中 |
| 16 | Announcement Center | 完整 | 部分對齊 | 架構、已讀儲存與分類篩選已對齊；Android 缺聖誕活動置頂公告、詳情頁活動圖片橫幅支援 | 低 |
| 17 | Christmas Gift Campaign | 完整 | 部分對齊 | Android 僅有 `ChristmasGiftUnlockSuccessScreen`；缺 `ChristmasThemeManager`（12/1–12/31 台北時區）、首頁 `ChristmasGiftHeroCard` 與分享解鎖引導彈窗 | 中 |
| 18 | PRO Membership | 完整（StoreKit 2） | 完整（Play Billing，受保護） | Android 受保護 Billing 模組嚴格使用 `localizedPrice` 與 Play 狀態機；僅缺 `GentleRecommendationManager` 溫和推薦卡（不修改 Billing 核心） | 低 |
| 19 | User Settings | 完整 | 部分對齊 | Android 缺獨立「隱私與資料管理」區塊（語音/拍照隱私同意狀態與撤銷）、任意時間挑選器（目前為 4 預設選項）；個人化區塊位置與 iOS 不同 | 低–中 |
| 20 | Learning Goals | 完整 | 部分對齊 | Android 允許 Free 使用者開啟目標設定（強制 10 題）；iOS 僅限 PRO 調整每日目標量，Free 級別切換鎖定於 Paywall | 低 |
| 21 | Learning Statistics | 完整 | 部分對齊 | Reading 統計 1:1 對齊（缺單列進度條）；Dashboard 統計 Android 採分級統計（iOS 為全詞庫統計） | 低 |
| 22 | Notification / Reminder | 完整 | 完整對齊 | 皆支援 19:00 預設、台北時區、`POST_NOTIFICATIONS` / 權限檢查與相同提醒文案 | 無 |
| 23 | Avatar / Mascot (波波) | 完整 | 部分對齊 | Android 已使用 `purple_parrot.png` 實作 `AnimatedPurpleParrotHero`；缺 9 種情境對話氣泡伴讀 `PurpleParrotCompanionView` 與聖誕帽/圍巾/眨眼/禮盒動畫 | 中 |
| 24 | Empty / Completion States | 完整 | 部分對齊 | 公告與 Paywall 空狀態已對齊；`LessonCelebrationScreen` 缺連續學習天數徽章與閱讀/聽力雙推薦卡（Android 多出廣告/翻譯/評分按鈕） | 低 |
| 25 | Dark Mode / Theme | 完整 | 未啟用 | `Color.kt`/`Theme.kt` 已定義 DarkColorScheme，但 `Theme.kt` 強制 `darkTheme = false` 且畫面寫死 `EnglishCoachColors.Background`/`Surface` 淺色 Token | 中–高 |
| 26 | Vocabulary Library (`LibraryView`) | 完整（未接主導覽） | 缺失 | Android 無可搜尋 3,600 字單字庫畫面與 `id > 300` PRO 鎖定瀏覽介面 | 中 |
| 27 | Personal Saved Words (`PersonalSavedWordsView`) | 完整（SQLite 獨立表） | 缺失 | Android 無個人單字收藏儲存庫、手動新增、獨立 SM-2 複習及拍照單字收藏入口 | 中–高 |
| 28 | Onboarding & Placement Test | 完整 | 完整（順序不同） | Android 為 6 步整合流程（提醒→測驗→目標→情境）；iOS 為 情境→目標→測驗，提醒獨立彈窗 | 低 |
| 29 | Study Streak | 完整 | 部分對齊 | Android 僅於進入慶祝頁時記錄；完成 Daily Quiz、Review Quiz、TOEIC Reading/Listening 未自動觸發 `recordStudyActivity()` | 低 |

---

## 詳細模組盤點

### 1. Dashboard / Home
- **iOS 實作位置**：`EnglishCoach/Views/DashboardView.swift`, `MainTabView.swift`, `DashboardStatsGrid.swift`, `DashboardCompletionRecommendationsView.swift`, `DailyPracticeManager.swift`
- **iOS 使用者操作流程**：3-Tab 結構（首頁、即時翻譯、設定）；首頁可切換目標等級（Free 點擊 `750+`/`860+` 觸發 Paywall）、檢視 120pt 圓環進度、點擊主 CTA 進入單字學習/測驗/額外練習/即時翻譯、點擊看廣告解鎖 `+5 單字 + 5 題測驗`、進入智慧複習、學習中心、公告、TOEIC 聽力/閱讀、拍照/語音/例句翻譯。
- **iOS 資料模型與邏輯**：`DailyPracticeManager` 分別追蹤 `todayCompletedWordsCount` 與 `todayCompletedCount`（台北時區重設）；`DatabaseManager.getStatistics()` 回傳全庫統計。
- **Android 現況**：`MainActivity.kt`, `DashboardScreen.kt`, `DashboardViewModel.kt`, `DashboardUiState.kt`。單一 Route 切換 + 右上角設定鈕；等級切換未鎖定 Paywall；`todayWordsCompletedCount` 耦合於測驗次數而非翻卡進度；缺少首頁廣告解鎖按鈕、學習中心入口與例句翻譯捷徑。
- **預計修改檔案**：`DashboardScreen.kt`, `DashboardViewModel.kt`, `DashboardUiState.kt`, `DailyLearningPreferences.kt`, `MainActivity.kt`
- **驗收標準**：Free 使用者切換 `750+`/`860+` 觸發 Paywall；首頁顯示並可觸發廣告組合解鎖；單字卡學習進度獨立於測驗進度更新；補齊情境翻譯捷徑與聖誕閱讀徽章。

### 2. Daily Vocabulary Learning & Flashcards & TTS
- **iOS 實作位置**：`DailyLearningView.swift`, `WordCardView.swift`, `DatabaseManager.swift` (`getTodayWordsInternal`), `SoundPlayer.swift`
- **iOS 使用者操作流程**：首次進入顯示 4 步學習導覽（可略過，右上角 `?` 可重開）；顯示情境麵包屑與 TOEIC 目標；3D 翻轉單字卡（正面單字/音標/詞性/發音，背面中文/例句/朗讀例句/情境口說）；完成後觸發 `markTodayLearningCompleted()`。
- **iOS 業務邏輯**：`getTodayWordsInternal` 先取到期複習（`learned=1 AND next_review_date <= today`），再依 `PersonalizedOnboardingPreferences` 權重以 A-Res 演算法加權抽樣未學單字；`SoundPlayer` 單字速率 `0.48f`、例句速率 `0.45f`，語系自動 fallback。
- **Android 現況**：`DailyLearningScreen.kt`, `DailyLearningViewModel.kt`, `WordCardView.kt`, `DailyLearningRepository.kt`, `TtsManager.kt`。具備進階「自動連續播放列（VocabularyAutoPlayBar）」與 6 模組 TTS 授權閘門；但缺少首次學習導覽、`?` 說明、A-Res 權重抽樣、情境麵包屑，且 `speakManually` 例句未降速。
- **預計修改檔案**：`DailyLearningScreen.kt`, `DailyLearningViewModel.kt`, `DailyLearningRepository.kt`, `TtsManager.kt`
- **驗收標準**：首次進入顯示學習導覽並可由 `?` 重開；顯示情境標籤；手動朗讀例句使用慢速（0.81f）且支援多語系 fallback；連續播放於切換畫面/背景時正確暫停不重複發音。

### 3. Daily Quiz
- **iOS 實作位置**：`QuizView.swift`, `DatabaseManager.swift` (`commitQuizSession`, `getWordsForQuizSupplement`)
- **iOS 業務邏輯**：進場檢查 `!isPremium && isDailyLimitReached` 觸發 Paywall；題數不足時以 `getWordsForQuizSupplement` 補齊；純手動點擊發音；結算採單一交易寫入 DB；廣告失敗顯示重試對話框。
- **Android 現況**：`QuizScreen.kt`, `QuizViewModel.kt`, `QuizResultScreen.kt`, `QuizRepository.kt`。進場未檢查每日上限；`offset >= allTodayWords.size` 會重複回傳全部單字；無補充池；自動朗讀每題單字（依設定開關）。
- **預計修改檔案**：`QuizViewModel.kt`, `QuizRepository.kt`, `QuizScreen.kt`
- **驗收標準**：達每日免費上限無法無限重刷測驗並引導至 Paywall/獎勵廣告；單字池不足時正確補充題目；完成測驗自動記錄 Study Streak。

### 4. Smart Review & SM-2 & Wrong Answer Management
- **iOS 實作位置**：`ReviewView.swift`, `DatabaseManager.swift` (`getReviewList`, `updateSM2`, `decrementWrongCount`, `incrementWrongCount`)
- **Android 現況**：`ReviewCenterScreen.kt`, `ReviewViewModel.kt`, `ReviewRepository.kt`, `SM2Engine.kt`, `ToeicReadingRecordStore.kt`。
- **差異**：
  1. Android 智慧複習清單預設依 `targetLevel` 過濾（`getReviewWordsByLevel`），iOS 為全等級顯示（`getReviewList`）。
  2. 單字列缺少 `topic · subtopic` 情境麵包屑。
  3. TOEIC Listening 尚未建立獨立錯題紀錄與錯題複習流程（Daily Vocabulary 與 TOEIC Reading 已各自獨立）。
- **預計修改檔案**：`ReviewViewModel.kt`, `DashboardViewModel.kt`, `ReviewCenterScreen.kt`, `ToeicPracticeViewModel.kt`, `ToeicListeningHubScreen.kt`
- **驗收標準**：Smart Review 顯示所有等級到期與錯題單字（不混入 Reading/Listening 錯題）；TOEIC Reading 錯題支援 Part 篩選；TOEIC Listening 支援錯題紀錄與獨立錯題複習。

### 5. TOEIC Listening (Part 1–4)
- **iOS 實作位置**：`TOEICListeningHomeView.swift`, `TOEICListeningDetailView.swift`, `TOEICLearningView.swift`, `TOEICTestView.swift`, `TOEICListeningAudioPlayer.swift`, `TOEICUsageManager.swift`
- **Android 現況**：`ToeicListeningHubScreen.kt`, `ToeicListeningHubViewModel.kt`, `ToeicPracticeScreen.kt`, `ToeicPracticeViewModel.kt`, `ToeicAudioPlayer.kt`, `ToeicUsageManager.kt`
- **差異**：
  1. Hub `PartSelectorSection` 題數標籤寫死（`25 題` 等），應由 Repository 動態計算。
  2. Hub `QuotaBanner` 寫死 `bonusQuota < 1` 即顯示「今日已滿」，與 `ToeicUsageManager` 及 `ToeicQuotaExhaustedDialog` 不一致。
  3. 缺少「模擬測驗模式（延後交卷）」與 Listening 錯題複習模式、測驗歷史檢視。
- **預計修改檔案**：`ToeicListeningHubScreen.kt`, `ToeicListeningHubViewModel.kt`, `ToeicPracticeScreen.kt`, `ToeicPracticeViewModel.kt`
- **驗收標準**：Part 1–4 支援動態題數、音訊播放/重播/5 段語速、練習與交卷測驗雙模式、錯題獨立紀錄與錯題複習。

### 6. TOEIC Reading (Part 5–7 & Timed Exam)
- **iOS 實作位置**：`TOEICReadingHomeView.swift`, `TOEICReadingLearningView.swift`, `TOEICReadingPart6View.swift`, `TOEICReadingPart7View.swift`, `TOEICReadingStatisticsView.swift`, `TOEICReadingTutorialView.swift`, `TOEICReadingWrongReviewView.swift`, `TOEICReadingShareUnlockView.swift`
- **Android 現況**：`ToeicReadingFlowScreen.kt`, `ReadingPracticeScreens.kt`, `ReadingExamScreen.kt`, `ToeicReadingViewModel.kt`, `ToeicReadingRepository.kt`, `ToeicReadingRecordStore.kt`
- **差異**：
  1. 缺 7 步免費導讀（`TOEICReadingTutorialView`，首次進入自動顯示 + 工具列「導讀」重開）。
  2. 錯題複習畫面缺少 Part 5 / Part 6 / Part 7 篩選膠囊。
  3. 統計頁單一 Part 行缺少進度條，Dashboard 缺 `PART6_TIMED` / `PART7_TIMED` 直接按鈕。
  4. 缺分享解鎖 / 聖誕禮盒引導流程。
- **預計修改檔案**：`ToeicReadingFlowScreen.kt`, `ReadingPracticeScreens.kt`, `ToeicReadingViewModel.kt`, `ToeicReadingRecordStore.kt`
- **驗收標準**：首次進入閱讀顯示 7 步導讀；錯題複習可依 Part 篩選；完成作答觸發 Study Streak；保留既有限時測驗與統計。

### 7. Contextual Speaking, Voice Translation, Photo / Screenshot Translation
- **Contextual Speaking**：Android 已具 LCS + F1 比對引擎；需補齊雙向語系切換（`英 ➔ 中` / `中 ➔ 英`）、「翻譯這句」按鈕、SM-2 狀態展開卡與翻譯隱私同意彈窗。
- **Voice Translation**：Android 需補齊首次翻譯隱私同意彈窗，並將每日獎勵額度改為跨日保留未用餘額（或對齊 iOS 規則）。
- **Photo / Screenshot Translation**：Android 目前僅支援 Latin OCR + 單向 `EN→ZH-TW`；需補齊：
  1. ML Kit Chinese Text Recognition（或對應雙向識別）與 `繁體中文 ↔ 英文` 切換。
  2. 每日免費額度（10 次/日）+ 看廣告解鎖（+10 次）+ PRO 無限使用（`PhotoTranslationUsageManager`）。
  3. 段落對照 / 全文對照切換、UI 噪音過濾與低信心提示。
  4. 英文單字提取與點擊查看/加入個人收藏（`DetectedWordDetailSheet`）。
  5. 圖片雙指縮放檢視（Zoomable Image Preview）與大圖記憶體安全管理（已有 `SafePhotoImageLoader`）。

### 8. Announcement Center & Christmas Gift Campaign
- **iOS 實作位置**：`AnnouncementCenterView.swift`, `AnnouncementManager.swift`, `ChristmasThemeManager.swift`, `ChristmasGiftHeroCardView.swift`, `TOEICReadingShareUnlockView.swift`
- **Android 現況**：`AnnouncementManager.kt`, `AnnouncementCenterScreen.kt`, `DashboardAnnouncementCard.kt`, `ChristmasGiftUnlockSuccessScreen.kt`
- **差異**：Android 缺 `ChristmasThemeManager`（12/1–12/31 台北時區判斷與正式活動文案常數）、首頁 `ChristmasGiftHeroCard`、分享解鎖流程，以及公告詳情頁圖片橫幅支援。

### 9. Brand Mascot (波波), UI/UX, Dark Mode, Library & Saved Words
- **波波（Purple Parrot）**：Android 已有原始 `R.drawable.purple_parrot`；需新增情境對話氣泡伴讀元件 `PurpleParrotCompanion`（對應 iOS `PurpleParrotCompanionView`）並強化慶祝/聖誕波波視覺（聖誕帽/圍巾/動畫細節，全部基於官方 `purple_parrot.png`）。
- **Dark Mode**：目前 `Theme.kt` 強制 `darkTheme = false` 且多數畫面直接使用 `EnglishCoachColors.Background`/`Surface` 等固定淺色常數；需改為依循 `MaterialTheme.colorScheme` 語意色票並在設定頁/系統支援深淺色切換。
- **Library & Personal Saved Words**：新增可搜尋的單字庫瀏覽畫面（`id > 300` 依 PRO 狀態解鎖）及以獨立 `SavedWordsStore`（不更動受保護的 Room Schema v6）實作之個人收藏單字與獨立 SM-2 複習流程。
