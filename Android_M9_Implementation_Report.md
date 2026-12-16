# EnglishCoach M9 — Android 功能補齊與修復實作報告 (Implementation Report)

> **建立日期**：2026-12-03  
> **目標平台**：Android (`/Users/andy/EnglishCoach/Android/EnglishCoachAndroid/`)  
> **保留設定**：`applicationId = com.andy.englishcoach`、`versionName = 1.3.0`、`versionCode = 19`、Room Schema `v6`、TOEIC 3,600 單字、既有 SM-2 / 商品 ID / Free & PRO 權益 / AdMob 設定  
> **跨平台基準文件**：`Android_iOS_Feature_Parity_M9.md`  
> **測試驗證報告**：`Android_M9_Test_Report.md`

---

## 1. M9 執行摘要

本階段依實際雙平台原始碼盤點完成 `Android_iOS_Feature_Parity_M9.md`，並以「單一功能模組逐一檢查 → 修復 → 補測 → 驗證」的節奏，在不觸動任何 iOS 檔案、Room Schema v6、Google Play Billing 核心與 AdMob 核心的前提下，完成 5 個核心模組之 P0/P1/P2/P3 差異補齊與關鍵實機缺陷修復。

---

## 2. Android 實際完成項目（按模組）

### 模組 1：P0 — SM-2 演算法安全與智慧複習額度隔離（Domain A & B）
1. **修復 SM-2 Day-1 跳過（Double-Jump to 6 Days）**：
   - 於 `QuizRepository.commitQuizSession()` 偵測當日剛翻完單字卡尚未測驗之紀錄（`correctCount == 0 && wrongCount == 0 && repetitionCount == 1 && intervalDays == 1 && learnedDate == today`），改以 `rep=0, interval=0` 起算首測 SM-2，確保首次答對精準排程於 Day-1 (`interval=1, rep=1`) 而非直接跳到 Day-6。
2. **修復智慧複習測驗污染每日學習額度**：
   - 於 `ReviewRepository.commitReviewQuizSession()` 加入 `consumeDailyQuota: Boolean = false` 預設參數，並由 `ReviewViewModel` 明確傳入 `false`，確保免費智慧複習不再耗盡每日學習與測驗額度。
3. **強化 `SM2Engine` 防禦性邊界（對齊 iOS `DatabaseManager.swift`）**：
   - 補齊 `easinessFactor.isFinite()` 與正值檢查、`maxOf(1, interval)` 防零天無限到期迴圈、`interval.coerceIn(1, 36500)` 及 `repCount.coerceIn(0, 10000)` 上限保護。
4. **每日測驗支援題序洗牌**：
   - 於 `QuizRepository.generateQuiz` / `generateQuizForSession` 加入 `shuffleQuestions: Boolean = false`，並於 `QuizViewModel.startQuiz()` 啟用洗牌（對齊 iOS `QuizView.swift`）。

### 模組 2：P0/P1 — Manifest `<queries>`、TTS 隔離、語音辨識生命週期與每日學習/口說（Domain A & E）
1. **補齊 Android 11+ `<queries>` 宣告**：
   - 於 `AndroidManifest.xml` 加入 `android.speech.RecognitionService` 與 `android.intent.action.TTS_SERVICE`，解決 `targetSdk = 37` 在實機查詢語音辨識與 TTS 引擎失敗之問題。
2. **解決共用 `TtsManager` 語速外洩與狀態同步**：
   - `TtsManager.speak()` 固定以 `speechRate = 1.0f`、`pitch = 1.0f` 朗讀，徹底阻斷 TOEIC Listening 0.5x–1.5x 語速污染單字/測驗/口說/翻譯發音。
   - 新增 `speakWithOptions()`、`setPitch()`、`currentlySpeakingText: StateFlow<String?>` 及 `onStop` 回呼同步。
3. **強化 `AndroidSpeechRecognizerManager` 與情境口說生命週期**：
   - 加入 `sessionGeneration` 防呆，過濾已取消錄音之延遲 `onError`/`onResults`；修正 `onResults` 空白字串未處理缺陷。
   - `DailyLearningViewModel` 補齊 `stopSpeakingRecording()` 1.2 秒寬限期避免丟失延遲 `onResults()`、監聽 `isRecording` 斷落防止卡死 `LISTENING`、翻回正面/換卡/進出情境口說一律先停 TTS。
   - `DailyLearningScreen` 移除與 `CompletionScreen` 衝突之重複自動跳轉（保留完成畫面與明確開始測驗 CTA），並於 `TierCompletedScreen` 補上「前往智慧複習中心」主要按鈕。
   - `ContextualSpeakingPracticeContent` 補上 5 柱即時 RMS 音量視覺條與麥克風權限被拒後的「前往系統設定開啟權限」按鈕。
   - `QuizViewModel` 遵循 `autoSpeakEnabled` 設定；`QuizScreen` 與 `ReviewCenterScreen` 離頁時自動停止 TTS。

### 模組 3：P0/P1 — 語音翻譯與照片翻譯安全及功能補齊（Domain F & G）
1. **修復 ML Kit 行動網路下載卡死**：
   - `MlKitTranslationService` 移除強制 `requireWifi()` 造成的 Android `DownloadManager` 行動網路無限等待，改以無網路類型限制條件搭配 `withTimeout(30_000L / 15_000L)` 超時保護。
2. **擴充繁體中文商業/多益字典轉換**：
   - 於 `ChineseConverter` 補齊高頻多益商務詞彙單字映射（如 職/貿/匯/際/廳/廚/歷/衛/營/銷/績/獎/貨/運/倉/單/價/訂/購 等），並保持既有 13 句一對多陷阱句 100% 精準。
3. **修復語音翻譯手動停止重複翻譯與雙重扣額度（P0-8）**：
   - 於 `VoiceTranslationViewModel` 以 `activeRecordingSessionId` / `manualStopConsumedSessionId` 在 `stopListening()` 前預標記同次錄音已處理，徹底避免單句重複翻譯並扣 2 次額度。
   - 強化 TTS 與麥克風互斥（`speakOriginal` / `speakTranslation` / `speakSampleSentence` 先取消錄音）、支援「朗讀原文」按鈕、實作播放/停止切換狀態、將 `showPaywall` 改為 `LaunchedEffect`、新增 7 柱即時 RMS 音量條、移除 `onCleared()` 誤關共用 `MlKitTranslationService`、`VoiceTranslationUsageManager` 改用 `Locale.US` 格式化日期。
4. **修復照片翻譯同步 `bitmap.recycle()` RenderThread 崩潰（P0-10）並補齊核心體驗**：
   - `PhotoTranslationViewModel` 移除對已公開至 UI State 之 `previewBitmap` 的同步 `recycle()`。
   - 新增純文字本機歷史儲存 `PhotoTranslationHistoryStore.kt`（SharedPreferences JSON，上限 30 筆，不存圖片、不動 Room v6）與歷史管理視窗。
   - 新增每區塊英文原文/繁中譯文 TTS 朗讀、編輯原文重新翻譯視窗、複製雙語對照按鈕，以及相機暫存 `pendingCameraUri` 偏好持久化。

### 模組 4：P0/P1 — TOEIC Listening Part 1–4 & Reading Part 5–7（Domain C & D）
1. **TOEIC Listening**：
   - 修復 `ToeicUsageManager` 在正式環境 Main Thread 查詢/寫入 Room 被 `try/catch` 吞掉的缺陷，改於正式 Main Thread 自動切換 `Dispatchers.IO` 非同步同步解鎖資料；廣告未就緒時主動預載。
   - 修復 `ToeicListeningHubViewModel` 與 `QuotaBanner` 餘額顯示漏加獎勵題數（改顯示 `totalAvailablePractice = free + bonus`）。
   - `ToeicAudioPlayer` 支援 Part 3 男聲 (`0.90f`) / 女聲 (`1.10f`) 音高區分，且播放中調整語速會立即以新語速重播當句；`ToeicPracticeScreen` 補上「從頭重播」按鈕、對齊 iOS 升冪 5 段語速 (`0.5x / 0.75x / 1.0x / 1.25x / 1.5x`)、移除選項重複 `(A)` 前綴。
   - `ToeicPracticeViewModel` 以 `submittedAnswers` 記憶已作答題目，防止返回上一題重複計分膨脹分數，並於結算寫入真實 `answersJson`；新增 `refreshEntitlementState()` 供購買 PRO 後即時解鎖。
2. **TOEIC Reading**：
   - `ReadingPracticeScreens` 加入切題自動捲回頂部、Part 6 當前空格 `[NNN]` 紫色等寬高亮、Part 6/7「收合文章／展開文章」切換，並修復完成頁分母使用 `answeredAccuracyPercentage` 與「答對 X / Y 題」一致。
   - `ToeicReadingRecordStore` 與 `ToeicReadingFlowScreen` 補齊 Part 7 單篇／雙篇／三篇正確率分組統計、Top 8 弱點考點（含排名 `#1..#8` 與正確率%）、近 15 筆歷史紀錄（含模式標籤與 `MM/dd HH:mm` 時間戳記，向下相容舊 JSON）。
   - `ToeicReadingViewModel` 支援依 Part 篩選錯題複習 (`partFilter`)，且限時測驗優先抽取未作答題目／單元避免每次重複相同前 N 題。

### 模組 5：P1/P2/P3 — 公告中心、連續學習與首頁、設定頁、深色模式狀態列、生命週期（Domain H, I, J-UI）
1. **公告中心**：於 `AnnouncementModels.kt` 新增 `PHOTO_TRANSLATION` 與 `TOEIC_READING` CTA 路由，將過期「照片截圖（即將推出）」更新為已上線公告並可一鍵導航至照片翻譯。
2. **連續學習與首頁**：新增 `StudyStreakManager.kt`（SharedPreferences + `Asia/Taipei`），於 `DashboardScreen` 補齊 2×2 統計卡（加入核心單字庫 3,600 與連續學習天數）、頂部可點擊「PRO / 升級 PRO」膠囊與完成後聽力/閱讀推薦卡；`AnimatedPurpleParrotHero` 尊重系統減弱動畫設定。
3. **設定頁與提醒通知**：修正 `DailyReminderReceiver` 誤用引導文案之缺陷；於 `SettingsScreen` 接上既有 `autoSpeakEnabled`、`hapticFeedbackEnabled` 開關與 `InAppFeedbackBottomSheet` 意見回饋表單，補上 Android 13+ 通知權限請求與系統設定導引、直接「恢復購買」列（呼叫既有 callback，不動 Billing 核心）與離線本機隱私保護說明。
4. **深色模式狀態列可讀性修復**：`Theme.kt` 對齊現行淺色頁面色彩，避免系統深色模式下將狀態列圖示設為白色導致看不見。
5. **`MainActivity` 生命週期與旋轉保護**：`currentScreen` 與 `showPaywall` 改用 `rememberSaveable`；透過 `ViewModelProvider` 保留 `ToeicReadingViewModel` 與 `PhotoTranslationViewModel` 跨越旋轉不中斷限時測驗；於 `onStop()`/`onDestroy()` 完整釋放語音翻譯 `voiceSpeechService` 與 `ttsManager`；購買/恢復 PRO 成功時同步刷新聽力 ViewModels；修正每日學習廣告獎勵重複領取呼叫。
6. **Paywall 比較表安全文案微調（非受保護 Billing 核心）**：於 `PaywallPresentationModel.kt` 比較表補列已免費提供之 `TOEIC 閱讀`。

---

## 3. 修改與新增檔案清單（100% 位於 Android 專案與根目錄報告）

### 新增檔案（4 個）
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/data/preference/StudyStreakManager.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/phototranslation/PhotoTranslationHistoryStore.kt`
- `Android/EnglishCoachAndroid/app/src/test/java/com/andy/englishcoach/data/preference/StudyStreakManagerTest.kt`
- `Android/EnglishCoachAndroid/app/src/androidTest/java/com/andy/englishcoach/ui/M9ParityUiTest.kt`

### 修改之 Android 原始碼與測試檔（35 個）
- `Android/EnglishCoachAndroid/gradle/libs.versions.toml`（僅更新 `espressoCore` 測試相依 `3.5.1 → 3.7.0` 以相容 Pixel 8a Android 17）
- `Android/EnglishCoachAndroid/app/src/main/AndroidManifest.xml`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/MainActivity.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/announcement/AnnouncementModels.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/audio/ToeicAudioPlayer.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/data/repository/QuizRepository.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/data/repository/ReviewRepository.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/data/sm2/SM2Engine.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/notification/DailyReminderReceiver.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/phototranslation/PhotoTranslationViewModel.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/reading/ToeicReadingModels.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/reading/ToeicReadingRecordStore.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/reading/ToeicReadingViewModel.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/toeic/usage/ToeicUsageManager.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/translation/converter/ChineseConverter.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/translation/engine/MlKitTranslationService.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/translation/speech/AndroidSpeechRecognizerManager.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/translation/usage/VoiceTranslationUsageManager.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/celebration/AnimatedPurpleParrotHero.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/dashboard/DashboardScreen.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/dashboard/DashboardUiState.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/dashboard/DashboardViewModel.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/learning/ContextualSpeakingPracticeContent.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/learning/DailyLearningScreen.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/learning/DailyLearningViewModel.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/paywall/PaywallPresentationModel.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/phototranslation/PhotoTranslationScreen.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/quiz/QuizScreen.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/quiz/QuizViewModel.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/reading/ReadingPracticeScreens.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/reading/ToeicReadingFlowScreen.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/review/ReviewCenterScreen.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/review/ReviewViewModel.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/settings/SettingsScreen.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/theme/Theme.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/toeic/ToeicListeningHubScreen.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/toeic/ToeicListeningHubViewModel.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/toeic/ToeicPracticeScreen.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/toeic/ToeicPracticeViewModel.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/translation/VoiceTranslationScreen.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/translation/VoiceTranslationViewModel.kt`
- `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/util/TtsManager.kt`
- 單元與 Compose UI 測試檔：`SM2EngineTest.kt`、`QuizRepositoryTest.kt`、`ReviewRepositoryTest.kt`、`ContextualSpeakingViewModelTest.kt`、`VoiceTranslationTest.kt`、`PhotoTranslationViewModelTest.kt`、`ToeicListeningHubViewModelTest.kt`、`ToeicPracticeViewModelTest.kt`、`ToeicReadingSystemTest.kt`、`AnnouncementManagerTest.kt`、`AnnouncementCenterUiTest.kt`、`ToeicListeningSentenceUiTest.kt`

---

## 4. Billing / AdMob / Room / Release 保護查核

| 保護項目 | 查核狀態 | 說明 |
|---|---|---|
| `applicationId = com.andy.englishcoach` | **PASS（未修改）** | `app/build.gradle.kts` 零異動 |
| `versionName = 1.3.0`, `versionCode = 19` | **PASS（未修改）** | `app/build.gradle.kts` 零異動 |
| Room Schema `v6` (`EnglishCoachDatabase.kt`, Entities) | **PASS（未修改）** | 新資料全部採獨立 SharedPreferences JSON，零 Schema 異動 |
| `GooglePlayBillingRepository.kt` / `BillingRepository.kt` / `PremiumEntitlementProvider.kt` / `PremiumProduct.kt` / `GooglePlayProductDetailsMapper.kt` | **PASS（未修改）** | 100% 唯讀保護，未觸動任何購買、確認、升降級、恢復或商品 ID 邏輯 |
| `AdManager.kt` / `AdConfiguration.kt` / `AdMobIdValidator.kt` / `DailyRewardQuotaManager.kt` | **PASS（未修改）** | 100% 唯讀保護 |
| Release AAB | **PASS（未產生）** | 本階段僅執行 Debug 編譯與實機測試 |

---

## 5. iOS 零修改證明

於 M9 開始前已保存工作樹基準快照（`pre_m9_git_status.txt`、`pre_m9_git_diff_stat.txt`），於 M9 結束後逐檔比對：
- **M9 期間 iOS 異動檔案數**：**0**（`EnglishCoach/`、`EnglishCoachTests/`、`EnglishCoach.xcodeproj/`、`IOS/`、`project.yml` 與 M9 開始前狀態完全一致，未修改任何 `.swift`、`.json`、`.plist`、`.xcassets` 或專案設定）。
- **未使用任何危險 Git 指令**：全程未執行 `git reset`、`git clean`、`git rebase`、`git commit`、`git push`。

---

## 6. 尚未完成項目與後續建議（待下一階段評估，不自動開始 M10）

1. **拍照翻譯中文 OCR 與雙向切換 (`zh <-> en`)**：需加入 `mlkit:text-recognition-chinese` 模型（約 4–6 MB 或 Play Services unbundled），建議於下一階段獨立評估 APK 體積與多語自動偵測。
2. **完整深色模式色彩 Token 化**：目前先修正深色模式下狀態列反白不可見缺陷；後續可將 `EnglishCoachColors` 轉為 `CompositionLocal` 動態深淺色支援全站深色主題。
3. **每日抽題情境權重（A-Res）與逐張斷點續學**：可於下一階段將 `OnboardingPreferences` 情境加權抽題接回 `DailyLearningRepository`。
4. **翻譯隱私同意書視窗與 AdMob UMP Consent**：涉及隱私流程設計與受保護之 `AdManager.kt`，需單獨授權後實作。
5. **跨平台商業化額度決策（唯讀觀察）**：iOS 鎖定 750+/860+ PRO 與照片翻譯 10 次/日額度，Android 目前全免費；需產品端確認是否維持 Android 現狀或調整。
6. **開機重排每日提醒 (`RECEIVE_BOOT_COMPLETED`) 與自訂任意分鐘 TimePicker**：可於下階段補齊重開機排程持久化。
