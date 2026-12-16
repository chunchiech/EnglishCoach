# M10 Android Migration Plan

> **不可違反之安全紅線**：
> 1. iOS 目錄（`EnglishCoach/`）完全唯讀，不得修改任何檔案。
> 2. Android 受保護檔案（`GooglePlayBillingRepository.kt`、`BillingRepository.kt`、`PremiumEntitlementProvider.kt`、`PremiumProduct.kt`、`GooglePlayProductDetailsMapper.kt`、`AdConfiguration.kt`、`AdManager.kt`、`DailyRewardQuotaManager.kt`、`app/build.gradle.kts`、`EnglishCoachDatabase.kt` Room v6 `@Entity` schemas）**不得修改**。
> 3. 禁止 `git reset` / `clean` / `rebase` / `commit` / `push` / 產生 Release AAB。

---

## 優先級分級與實作順序

### P0：核心功能缺失、資料錯誤、學習邏輯錯誤
1. **Study Streak 紀錄補齊**：在 `QuizViewModel`、`ReviewViewModel`、`ToeicReadingViewModel`、`ToeicPracticeViewModel` 完成學習/測驗時呼叫 `studyStreakManager.recordStudyActivity()`，不再僅限於開啟慶祝頁才記錄。
2. **Daily Quiz 進場上限與題庫補充修復**：
   - `QuizViewModel.startQuiz()` 檢查 `!isPremium && isDailyLimitReached`（防止無限重刷免費測驗，改為顯示額度已滿引導至 Paywall / 獎勵廣告）。
   - `QuizRepository` 當 `offset >= allTodayWords.size` 時不重複回傳同一批單字，改為補充未考過單字。
3. **Dashboard 邏輯對齊**：
   - `TargetLevelSelector` 對免費使用者套用 `750+`/`860+` PRO 鎖定提示並引導至 Paywall（不破壞既有的 `BillingRepository`）。
   - 獨立追蹤每日已看單字卡數（`todayWordsCompletedCount`），與測驗完成數解耦。
   - 首頁 `DailyPracticeHeroCard` 補齊免費使用者的「看廣告解鎖 5 單字 + 5 題測驗」按鈕。
4. **Smart Review 跨等級與 Listening 錯題獨立分類**：
   - `ReviewViewModel` 預設載入全等級到期/錯題單字（`targetLevel = null`），與 iOS 一致，且不混入 Reading/Listening 錯題。
   - 為 TOEIC Listening 新增獨立錯題儲存（`ToeicListeningWrongStore`，SharedPreferences，不動 Room v6）與錯題複習流程。
5. **Photo Translation 核心能力補齊**：
   - 新增 `PhotoTranslationUsageManager`（10 次/日免費 + 獎勵廣告 +10 次 + PRO 無限，台北時區重設）。
   - 支援雙向翻譯方向切換（`EN → ZH-TW` 與 `ZH-TW → EN`，搭配中文文本辨識或語系偵測與提示）。
   - 支援圖片縮放檢視、提取英文單字清單並可點擊查看詳情與加入個人收藏。
   - 補齊 `TranslationPrivacyConsentDialog`（語音與拍照翻譯共用，符合 iOS 隱私同意流程）。
6. **TTS 發音細節修復**：
   - `TtsManager.speakManually` 支援例句慢速（`0.81f`）與單字速率（`0.86f`），並加入語系 fallback 鏈（`en-US` → `en-GB`、`zh-TW` → `zh-HK` → `zh-CN`）。

### P1：重要功能與使用者操作流程不一致
1. **Daily Learning 導覽與個人化抽樣**：
   - 新增首次 4 步驟學習導覽與 TopAppBar `?` 說明按鈕。
   - `DailyLearningRepository` 結合 `OnboardingPreferences` 權重進行加權抽樣（A-Res），並在單字學習畫面顯示情境標籤。
2. **Contextual Speaking 完整對齊**：
   - 保留 Android 既有的 `SpeakingTextComparisonEngine`，補齊雙向語系切換（`英 ➔ 中` / `中 ➔ 英`）、「翻譯這句」按鈕、可展開之 SM-2 記憶追蹤詳情卡與複製提示。
3. **TOEIC Listening 補齊雙模式與 Hub 修正**：
   - Hub 動態顯示各 Part 實際題數，修正 `QuotaBanner` 廣告領取上限顯示與 `ToeicUsageManager` 同步。
   - 新增「模擬測驗模式（延後交卷＋結算）」與 Listening 錯題複習入口。
4. **TOEIC Reading 導讀與錯題篩選**：
   - 新增 7 步驟免費互動導讀（`ToeicReadingTutorialDialog` / Screen）與工具列「導讀」入口。
   - 錯題複習畫面補齊 `全部 / Part 5 / Part 6 / Part 7` 篩選膠囊；Dashboard 補齊 `PART6_TIMED` / `PART7_TIMED` 快捷鍵。
5. **Christmas Gift Campaign & Announcement Center**：
   - 新增 `ChristmasThemeManager`（12/1–12/31 台北時區 + `BuildConfig.DEBUG` 測試切換）與首頁 `ChristmasGiftHeroCard`。
   - 補齊聖誕分享解鎖引導（連接現有 `ChristmasGiftUnlockSuccessScreen`）及公告中心聖誕置頂公告與詳情頁圖片顯示。
6. **單字庫（`LibraryScreen`）與個人單字收藏（`PersonalSavedWordsScreen`）**：
   - 使用現有 `VocabularyDao.getAllWords()` 建置可搜尋單字庫（`id > 300` 依 PRO 狀態解鎖）。
   - 新增 `SavedWordsStore`（SharedPreferences + JSON，完全不更動 Room Schema v6）實作個人單字收藏、手動新增、拍照單字收藏及獨立 SM-2 複習。
7. **Settings 隱私管理區塊 & Voice Translation Bonus 保留**：
   - `SettingsScreen` 補齊「隱私與資料管理」（翻譯隱私同意狀態與撤銷）。
   - `VoiceTranslationUsageManager` 保留未用完之獎勵額度跨日使用（與 iOS 一致）。

### P2：UI、動畫、視覺、品牌吉祥物「波波」與 Dark Mode
1. **品牌吉祥物「波波」完整移植**：
   - 以原始 `R.drawable.purple_parrot` 建立 `PurpleParrotCompanion` 對話氣泡伴讀元件，應用於 Daily Learning、Smart Review、TOEIC Reading/Listening、Speaking、Translation 與 Empty States。
   - 強化 `ChristmasBoboCelebrationHero` 聖誕節慶視覺（聖誕帽/圍巾裝飾與動畫細節）及 `LessonCelebrationScreen` 補齊連續學習天數徽章。
2. **Dashboard 入口卡片補齊**：
   - 補齊「TOEIC 學習中心」版本徽章卡片、「單字例句情境翻譯」捷徑卡片與聖誕徽章。
3. **Dark Mode 全面啟用與語意色票遷移**：
   - 解除 `Theme.kt` 中 `darkTheme = false` 強制鎖定（支援跟隨系統或設定切換 Dark Mode）。
   - 將主要畫面中寫死的 `EnglishCoachColors.Background` / `Surface` / `TextPrimary` / `TextSecondary` 遷移至 `MaterialTheme.colorScheme.*`，確保深色模式對比清晰不破版。

### P3：效能、無障礙與體驗優化
1. **Photo Translation 雙向 OCR 提示與噪音過濾**：對齊 iOS 段落/全文切換與 UI 噪音行過濾邏輯，維持 `SafePhotoImageLoader` OOM 防護。
2. **Reduce Motion 與 TalkBack 無障礙標註**：確保波波動畫遵守系統 `ANIMATOR_DURATION_SCALE`，主要按鈕與進度圓環具備完整 `contentDescription`。
3. **單元測試、Compose UI 測試與 Cua Driver 真實 GUI 驗收**：執行完整測試矩陣與 Emulator / 實機 GUI 操作驗證。

---

## 執行分工（由主 Agent 統一整合與協調）
- **核心與資料庫層**：`StudyStreakManager`、`QuizRepository`、`DailyLearningRepository`、`SavedWordsStore`、`ToeicListeningWrongStore`（不更動 Room v6 與 Billing/AdMob）。
- **學習與複習層**：`DailyLearningViewModel`/`Screen`、`QuizViewModel`、`ReviewViewModel`/`Screen`、`LibraryScreen`、`SavedWordsScreen`、`TtsManager`。
- **TOEIC 層**：`ToeicListeningHub*`、`ToeicPractice*`、`ToeicReading*`。
- **口說與翻譯層**：`ContextualSpeakingPracticeContent`、`VoiceTranslation*`、`PhotoTranslation*`、`TranslationPrivacy*`。
- **首頁、品牌視覺與主題層**：`Dashboard*`、`Announcement*`、`ChristmasThemeManager`、`PurpleParrotCompanion`、`Settings*`、`Theme.kt`（Dark Mode）。
- **測試與 Cua GUI 驗收層**：Unit Tests、Debug Build、`adb` + `Cua Driver` GUI 驗收。
