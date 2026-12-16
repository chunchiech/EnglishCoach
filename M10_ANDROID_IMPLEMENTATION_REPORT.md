# M10 Android Implementation Report

## 1. 執行原則與保護邊界
- **iOS 唯讀**：`EnglishCoach/` 目錄完全未修改（`git diff --stat EnglishCoach/` 為空）。
- **受保護模組零異動**：未修改 `GooglePlayBillingRepository.kt`、`BillingRepository.kt`、`PremiumEntitlementProvider.kt`、`PremiumProduct.kt`、`GooglePlayProductDetailsMapper.kt`、`AdConfiguration.kt`、`AdManager.kt`、`DailyRewardQuotaManager.kt`、`app/build.gradle.kts` 及 Room `EnglishCoachDatabase.kt`（Schema v6）。
- **Git 安全**：保留原有 worktree 變更，未執行任何 `git reset` / `clean` / `rebase` / `commit` / `push`，未產生 Release AAB。

---

## 2. 本次實作完成項目

### A. 核心學習邏輯與資料層（P0）
1. **Study Streak 全面串接**：
   - `QuizViewModel.kt`、`ReviewViewModel.kt`、`ToeicPracticeViewModel.kt`、`ToeicReadingViewModel.kt` 於完成測驗／練習時自動呼叫 `studyStreakManager?.recordStudyActivity()`，並由 `MainActivity.kt` 注入 `StudyStreakManager`。
2. **Daily Quiz 進場上限與題庫補充**：
   - `QuizViewModel.startQuiz()` 新增 `!isPremium && isDailyLimitReached` 閘門，達每日免費上限時開啟 `showPaywall = true` 引導升級或觀看獎勵廣告，避免無限重刷。
   - `QuizRepository.generateQuizForSession()` 修正 `offset >= allTodayWords.size` 重複回傳同一批單字的問題，並新增 `getWordsForQuizSupplement()` 補充同級／全庫未考過單字。
3. **Dashboard 邏輯對齊**：
   - `DashboardViewModel.selectTargetLevelWithGate()` 對免費使用者切換 `750+ 進階` / `860+ 金證` 套用 Paywall 閘門。
   - `DailyLearningPreferences` 新增 `getDailyCompletedWordsCount()` / `recordCompletedWordCard()`，於 `DailyLearningViewModel.onNextCard()` 即時記錄翻卡進度，與測驗完成數解耦。
   - `DashboardScreen.kt` 補齊免費使用者首頁「🎬 看廣告，解鎖 5 個單字＋5 題測驗」按鈕、聖誕活動賀卡 `ChristmasGiftHeroCard`、TOEIC 閱讀聖誕徽章，以及「單字例句情境翻譯」、「TOEIC 核心單字庫」、「個人單字收藏」捷徑卡。
4. **Smart Review 全等級與 Listening 錯題隔離**：
   - `ReviewViewModel.loadReviewWords()` 與 `startReviewQuiz()` 預設 `targetLevel = null`，顯示全等級到期與錯題單字（與 iOS `getReviewList()` 一致），不混入 Reading / Listening 錯題。
   - 新增 `ToeicListeningWrongStore.kt`（獨立 SharedPreferences，不動 Room v6），於 `ToeicPracticeViewModel.submitAnswer()` 記錄／答對移除 Listening 錯題。
5. **TTS 發音細節修復**：
   - `TtsManager.kt` 新增 `speakManually(text, locale, speechRate)` 與 `speakManuallyExample()`（使用 `VOCABULARY_EXAMPLE_SPEECH_RATE = 0.81f`，且自動相容測試子類別覆寫），並於 `dispatchSpeak()` 加入語系 fallback 鏈（`en-US` → `en-GB` → `en`、`zh-TW` → `zh-HK` → `zh-Hant` → `zh-CN`）。

### B. 每日學習導覽、個人化抽樣與口說／翻譯對齊（P1）
1. **Daily Learning 4 步導覽與 A-Res 抽樣**：
   - `SettingsPreferences.kt` 新增 `hasSeenLearningGuide()` / `setHasSeenLearningGuide()`。
   - `DailyLearningScreen.kt` 新增首次學習指南對話框與 TopAppBar `?` 重開按鈕。
   - `DailyLearningRepository.kt` 整合 `OnboardingPreferences`，於 Tier 2 未學單字採用 A-Res 加權抽樣（優先情境 3.0x / 2.0x / 1.5x）。
2. **Contextual Speaking 雙向切換與 SM-2 展開卡**：
   - `ContextualSpeakingModels.kt`、`DailyLearningViewModel.kt` 與 `ContextualSpeakingPracticeContent.kt` 補齊 `英 ➔ 中` / `中 ➔ 英` 語系切換、「翻譯這句」展開卡與「複習這個單字」SM-2 記憶狀態卡。
3. **翻譯隱私管理與 Photo Translation 配額**：
   - 新增 `TranslationPrivacyManager.kt` 與 `TranslationPrivacyConsentDialog.kt`，並於 `SettingsScreen.kt` 加入「語音／拍照翻譯隱私授權」狀態檢視與撤銷／授權切換。
   - 新增 `PhotoTranslationUsageManager.kt`（10 次/日免費 + 獎勵廣告 +10 次 + PRO 無限，台北時區重設）。
4. **TOEIC Reading 7 步導讀**：
   - `ToeicReadingFlowScreen.kt` 新增首次 7 步免費導讀 `ToeicReadingTutorialDialog` 與 TopAppBar「導讀」按鈕。
5. **單字庫與個人單字收藏**：
   - 新增 `LibraryScreen.kt`（可搜尋 3,600 單字，免費版 `id > 300` 鎖定並引導 Paywall，支援發音與加入收藏）。
   - 新增 `SavedWordsStore.kt`（SharedPreferences + JSON，不動 Room v6）與 `PersonalSavedWordsScreen.kt`（搜尋、全部／待複習篩選、手動新增、刪除與獨立 SM-2 閃卡複習）。

### C. 聖誕活動、公告、品牌波波「PurpleParrot」與 Dark Mode（P1–P2）
1. **Christmas Gift Campaign**：
   - 新增 `ChristmasThemeManager.kt`（12/1–12/31 台北時區自動啟用、支援手動覆寫與分享永久解鎖狀態）與 `ChristmasShareUnlockDialog.kt`（使用系統分享 Sheet 並銜接既有的 `ChristmasGiftUnlockSuccessScreen`）。
   - `AnnouncementModels.kt` 的 `LocalAnnouncementProvider(includeChristmasEvent)` 於聖誕期間加入置頂活動公告 `christmas_share_2026`。
2. **品牌吉祥物「波波」與主題**：
   - 新增 `PurpleParrotCompanion.kt`，直接使用 iOS 原始資產 `R.drawable.purple_parrot` 與動態浮動（遵守系統 `ANIMATOR_DURATION_SCALE`），提供 8 種情境語音氣泡伴讀。
   - `Theme.kt` 解除 `darkTheme = false` 強制鎖定，改為預設跟隨系統 `isSystemInDarkTheme()`。
