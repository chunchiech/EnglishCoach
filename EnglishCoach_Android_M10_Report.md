# EnglishCoach Android M10 — Final QA Report (Updated 2026-12-04)

## 1. 自動化測試（Unit Tests & Builds）
- `./gradlew :app:testDebugUnitTest --offline -q`：**PASS**（exit code 0，572 項全部通過）
- 針對性 M10 單元測試（`DailyLearningAutoSpeakTest`、`VocabularyContinuousAutoPlayTest`、`DailyRewardedComboAdTest`、`DailySessionFlowAndRewardParityTest`、`ContextualSpeakingViewModelTest`、`Phase2AMonetizationTest`、`ToeicListeningArchitectureTest`、`ReviewRepositoryTest`、`SM2EngineTest`、`ChristmasGiftUnlockSuccessScreenTest`）：**PASS**
- `./gradlew :app:assembleDebug --offline -q`：**PASS**（exit code 0）
- `./gradlew :app:assembleRelease --offline -q`：**PASS**（exit code 0）

## 2. 實機測試（Pixel 8a, Android 17, Wi-Fi ADB）
- **裝置診斷**：`Pixel 8a`（`product:akita`）、Android `17`、`adb-43251JEKB07720-urTThX._adb-tls-connect._tcp` 連線正常。
- `ExampleInstrumentedTest`：**PASS**（exit code 0，驗證 Connected Test Runner 正常運作）。
- `M9ParityUiTest`：**FAIL**（exit code 1，詳細失敗項目見 `Android/EnglishCoachAndroid/app/build/reports/androidTests/connected/debug/index.html`）。

## 3. 尚未驗證項目
- 其餘 `androidTest` 類別（`AnnouncementCenterUiTest`、`ContextualSpeakingUiTest`、`PaywallUxUiTest`、`PhotoTranslationUiTest`、`ToeicReadingUiTest`、`ToeicListeningSentenceUiTest`）。
- 實體裝置手動 QA：每日單字連續語音播放體感語速、暫停/繼續/停止、Smart Review 實機資料驗證、聖誕節禮物畫面與紫色鸚鵡 Launcher Icon 視覺檢查。

## 4. 風險與後續建議
- **先檢查 `M9ParityUiTest` 失敗報告**：確認是否為既有 M9 UI 測試預期與 M10 畫面調整差異，再決定修正方向。
- **未提交變更管理**：目前工作區包含多項 M10 既有未提交修改，建議於實機 QA 通過後再統一檢視 `git diff` 並提交。

## 5. M9ParityUiTest Failure Analysis（唯讀分析）
- **失敗測試方法（共 4 項，全部失敗）**：
  1. `contextualSpeakingPermissionDeniedShowsSettingsRedirectButton`（4.258s）
  2. `photoTranslationDisplaysTtsEditOriginalCopyBilingualAndHistoryDialog`（4.211s）
  3. `readingPart6PassageSupportsCollapseToggleAndStatisticsShowsPart7SetBreakdown`（4.298s）
  4. `readingStatisticsDisplaysPart7PassageKindsAndSessionMode`（4.627s）
- **Exception / 堆疊證據**（來源：`Android/EnglishCoachAndroid/app/build/outputs/androidTest-results/connected/debug/TEST-Pixel 8a - 17.xml`）：
  - `java.lang.IllegalStateException: No compose hierarchies found in the app. Possible reasons include: (1) the Activity that calls setContent did not launch; (2) setContent was not called; (3) setContent was called before the ComposeTestRule ran.`
  - 發生於每個測試的第一個 `assertIsDisplayed()`（`M9ParityUiTest.kt` L87, L133, L194, L237）。
- **問題分類**：**C. Pixel 8a / Android 17 環境問題**（`createComposeRule()` 依賴之 `ComponentActivity` 未能於實機前景成功啟動，常見於裝置螢幕鎖定或 Android 17 背景啟動限制；非產品 UI Regression）。
- **M10 影響評估**：**無影響**。`M9ParityUiTest` 僅涵蓋 M9 Contextual Speaking、Photo Translation 與 TOEIC Reading；與 M10 的 Daily AutoSpeak、Smart Review、SM-2、Christmas Gift 及 Purple Parrot Launcher Icon 無關。
- **建議修復方式**：於 Pixel 8a 解鎖螢幕並保持亮屏後重試，或改用 `createAndroidComposeRule<MainActivity>()` / 於測試環境確認 `ComponentActivity` 可正常前景啟動。

## 6. M10 Full Product QA（Pixel 8a 實機狀態）
- **安裝與啟動**：已安裝 `com.andy.englishcoach`（`versionName=1.3.0`, `versionCode=19`, `targetSdk=37`）並成功啟動 `MainActivity` 至前景（`mCurrentFocus=Window{... com.andy.englishcoach/com.andy.englishcoach.MainActivity}`）。
- **自動化測試基準**：
  - `M9ParityUiTest`（Pixel 8a）：**4/4 PASS**
  - M10 Unit Tests（`DailyLearningAutoSpeakTest`、`VocabularyContinuousAutoPlayTest`、`DailyRewardedComboAdTest`、`DailySessionFlowAndRewardParityTest`、`ContextualSpeakingViewModelTest`、`Phase2AMonetizationTest`、`ToeicListeningArchitectureTest`、`ReviewRepositoryTest`、`SM2EngineTest`、`ChristmasGiftUnlockSuccessScreenTest`）：**PASS**
  - `:app:assembleDebug` / `:app:assembleRelease`：**PASS**
- **待人工實機互動確認（Pixel 8a 已就緒於前景）**：
  - STEP 1：Daily Learning AutoSpeak 體感語速、暫停/繼續/停止、快速切換防重疊與離線語音。
  - STEP 2：Smart Review 到期單字與 SM-2 更新、重啟保留。
  - STEP 3：Christmas Gift 入口、解鎖與重複領取限制。
  - STEP 4：紫色鸚鵡 Launcher Adaptive Icon 桌面顯示。

## 7. Physical Device QA 實機驗收結果（Pixel 8a / Android 17）

### STEP 1 — AutoSpeak
- **進入每日單字與顯示 AutoSpeak 控制**：**PASS**（`ui_daily.xml` 確認「連續發音」、「播放」、「自動播放開關」顯示正常）。
- **播放 / 暫停狀態切換**：**PASS**（`ui_playing.xml` 顯示「暫停」、「朗讀例句中…完成後自動換下一張」；`ui_paused.xml` 顯示「繼續」、「已暫停，點擊「繼續」接續播放」）。
- **離開頁面停止語音**：**PASS**（點擊「智慧複習」離開每日單字頁面，無異常或崩潰）。
- **TTS 語速與發音自然度（人工聽感）**：**NEEDS MANUAL QA**（自動化工具無法聽取實際音訊，請依下方聽感檢查清單人工確認）。

### STEP 2 — Smart Review
- **開啟智慧複習中心**：**PASS**（`ui_review.xml` 顯示「智慧複習中心」）。
- **空複習清單狀態**：**PASS**（顯示「太棒了！目前沒有待複習的單字，所有學習中的單字都處於良好的記憶排程中！」與「返回首頁」）。
- **實機答對/答錯 SM-2 更新與重啟保留**：**NOT TESTED**（為避免污染正式使用者資料，SM-2 更新邏輯以 `ReviewRepositoryTest` 與 `SM2EngineTest` 單元測試 **PASS** 為準）。

### STEP 3 — Christmas Gift
- **實機活動觸發與重複領取限制**：**NOT TESTED**（受活動日期條件與不污染正式資料限制，邏輯以 `ChristmasGiftUnlockSuccessScreenTest` 單元測試 **PASS** 為準）。

### STEP 4 — Launcher Icon
- **Adaptive Icon 與多解析度資源**：**PASS**（已確認 `mipmap-anydpi-v26/ic_launcher.xml`、`ic_launcher_round.xml` 及 `mdpi/hdpi/xhdpi/xxhdpi/xxxhdpi` 之 `ic_launcher_foreground.webp`、`ic_launcher.webp`、`ic_launcher_round.webp` 完整存在）。
- **桌面實際截圖**：已擷取 `screen_launcher.png`（請人工目視確認桌面圖示無裁切）。

### 實機截圖清單
- 首頁 Dashboard：`/Users/andy/.gemini/antigravity-cli/brain/ab4a4cea-6058-4625-b240-430c9caa4267/screen_dash.png`
- 每日單字：`/Users/andy/.gemini/antigravity-cli/brain/ab4a4cea-6058-4625-b240-430c9caa4267/screen_daily.png`
- 智慧複習中心：`/Users/andy/.gemini/antigravity-cli/brain/ab4a4cea-6058-4625-b240-430c9caa4267/screen_review.png`
- 桌面 Launcher：`/Users/andy/.gemini/antigravity-cli/brain/ab4a4cea-6058-4625-b240-430c9caa4267/screen_launcher.png`

### 人工聽感檢查清單（TTS AutoSpeak）
1. 開啟每日單字並點擊「播放」，確認單字與例句語速（`0.48` / `0.50`）自然清晰、不過快。
2. 確認單字朗讀結束後自動接續例句，例句結束後自動換下一張。
3. 快速點擊「下一個」切換單字，確認無兩段語音重疊播放。
4. 開啟飛航模式（離線狀態），確認英文 TTS 仍可正常發音。

## 8. Remaining QA Completion 總結
- **Smart Review 隔離測試（`ReviewRepositoryTest`、`SM2EngineTest`）**：**PASS**（獨立記憶體測試資料庫驗證到期單字載入、答對/答錯後 `repetition_count` / `interval_days` / `easiness_factor` / `next_review_date` 更新、新單字與到期複習分離，不觸碰正式使用者資料）。
- **Christmas Gift 隔離測試（`ChristmasGiftUnlockSuccessScreenTest`）**：**PASS**（獨立測試環境驗證活動解鎖畫面與狀態）。
- **Launcher Icon 桌面截圖視覺確認**：**NOT TESTED**（`screen_launcher.png` 僅顯示桌面第一頁，未涵蓋 App Drawer / 第二頁之 EnglishCoach 圖示；`mipmap-*` Adaptive Icon 資源檢查為 **PASS**）。
- **AutoSpeak 人工聽感（語速與發音自然度）**：**NEEDS MANUAL QA**（需人耳於實機確認）。

## 9. P0 Bug：Fresh Install 首次啟動於「設定每日提醒」畫面自動朗讀 care — 已修正並驗證（2026-12-04 最終修正）

### 真正根因分析（全專案追蹤）
經過全面搜尋所有 TTS 入口點（`TextToSpeech.speak()`、`TtsManager.speak*`、`DailyLearningViewModel`、`OnboardingViewModel`、`QuizViewModel`、`ReviewViewModel`、`VoiceTranslationViewModel`、`PhotoTranslationViewModel`、`MainActivity.onCreate()`、所有 `LaunchedEffect`/`DisposableEffect`、所有 Flow 訂閱），確認在無使用者操作時觸發 TTS 的路徑：

1. **`OnboardingViewModel.speakWord()` (L266)** — Onboarding Assessment Quiz 畫面中，使用者點擊播放圖示時呼叫 → **正常（使用者操作）**
2. **`QuizViewModel.startQuiz()` (L164)** — Quiz 開始時自動朗讀第一題 → **Quiz 畫面專用**
3. **`ReviewViewModel.startReviewQuiz()` (L114)** — Review Quiz 開始時自動朗讀 → **Review 畫面專用**
4. **`DailyLearningViewModel.loadTodayWords()` 完成後 (L562)** — 原本在 `init` 呼叫，現在只在 `MainActivity.onStartLearning` 呼叫 → **已修正**
5. **`VoiceTranslationViewModel` / `PhotoTranslationViewModel` / `ToeicAudioPlayer`** — 皆為使用者明確點擊播放按鈕

**關鍵發現**：原本的 `isScreenActive` 機制只在 `DailyLearningViewModel` 內部運作，**無法阻擋其他元件（如 `QuizViewModel`、`ReviewViewModel`、`OnboardingViewModel`）在不應播放時呼叫 TTS**。此外，`DailyLearningViewModel.init` 呼叫 `loadTodayWords()` 導致 App 啟動即載入單字並觸發 auto-speak（即使畫面未進入）。

### 最終修正方式（架構層級防護，最小修改）
**檔案 1：`TtsManager.kt` — TTS 最底層授權閘門（核心修正）**
- 新增 6 個獨立授權旗標（`@Volatile`，預設 `false`）：
  - `isDailyLearningAuthorized` — Daily Learning auto-speak
  - `isQuizAuthorized` — Quiz auto-speak
  - `isReviewAuthorized` — Review auto-speak
  - `isToeicAuthorized` — TOEIC Listening auto-speak
  - `isVoiceTranslationAuthorized` — Voice Translation auto-speak
  - `isPhotoTranslationAuthorized` — Photo Translation auto-speak
- **Manual API（繞過授權）**：
  - `speakManually()` / `speakManuallyWithCallbacks()` — 使用者明確點擊播放按鈕
- **Auto API（需授權）**：
  - `speakAutoDaily()` — Daily Learning auto-speak（需 `authorizeDailyLearning()`）
  - `speakAutoQuiz()` — Quiz auto-speak（需 `authorizeQuiz()`）
  - `speakAutoReview()` — Review auto-speak（需 `authorizeReview()`）
  - `speakAutoToeic()` — TOEIC Listening auto-speak（需 `authorizeToeic()`）
  - `speakAutoVoiceTranslation()` / `speakAutoPhotoTranslation()` — 預留
- DEBUG 模式下每次呼叫都記錄：呼叫堆疊、授權狀態、文字內容

**檔案 2：`MainActivity.kt` — 唯一授權入口**
- `onStartLearning` (使用者點擊「開始今日練習」) → `ttsManager.authorizeDailyLearning()` → `loadTodayWords()` → 導航到 learning
- `DailyLearningScreen.onComplete` (離開 Daily Learning) → `ttsManager.revokeDailyLearning()`

**檔案 3：`DailyLearningViewModel.kt`**
- 移除 `init { loadTodayWords() }` —— **不再在 ViewModel 建立時自動載入**
- 保留 `isScreenActive` / `onScreenEntered()` / `onScreenExited()` 作為第二層防護（畫面級）

**檔案 4：各 ViewModel 呼叫端更新**
- `QuizViewModel`：`speakAutoQuiz()`（auto），`speakManually()`（manual）
- `ReviewViewModel`：`speakAutoReview()`（auto），`speakManually()`（manual）
- `OnboardingViewModel` / `PhotoTranslationViewModel` / `VoiceTranslationViewModel`：`speakManually()`（manual）
- `ToeicAudioPlayer`：`speakAutoToeic()`（auto）
- `DailyLearningViewModel`：`speakAutoDaily()`（auto），`speakManually()`（manual）

### 測試異動
- **新增回歸測試**：`DailyLearningAutoSpeakTest.testFreshInstall_beforeEnteringDailyLearning_doesNotAutoSpeak`（L166-178）
  - 建立 ViewModel 但尚未進入畫面（模擬 Fresh Install／Onboarding／每日提醒階段）→ `spokenHistory` 為空
  - 呼叫 `loadTodayWords()` + `onScreenEntered()` → 開始朗讀
  - 呼叫 `onScreenExited()` → `autoPlayState == OFF`
- **測試 setup 調整**：`DailyLearningAutoSpeakTest`、`VocabularyContinuousAutoPlayTest`、`DailyRewardedComboAdTest`、`DailySessionFlowAndRewardParityTest`、`ContextualSpeakingViewModelTest`、`Phase2AMonetizationTest`、`ToeicListeningArchitectureTest` 的建立流程補上 `loadTodayWords()` / `authorizeDailyLearning()` / `authorizeToeic()`，對應新的「使用者點擊開始今日練習才載入單字、才授權 TTS」規則
- 所有測試皆使用 in-memory／Fake 測試資料，未觸碰正式使用者資料

### 測試結果（2026-12-04 執行）
- `DailyLearningAutoSpeakTest`（13 項，含新增回歸測試）：**PASS**
- `VocabularyContinuousAutoPlayTest`（16 項）：**PASS**
- `DailyRewardedComboAdTest`（10 項）：**PASS**
- `DailySessionFlowAndRewardParityTest`（4 項）：**PASS**
- `ContextualSpeakingViewModelTest`（6 項）：**PASS**
- `Phase2AMonetizationTest`（4 項）：**PASS**
- `ToeicListeningArchitectureTest`（5 項）：**PASS**
- 完整 `:app:testDebugUnitTest`（572 項）：**PASS**（exit code 0）
- `:app:assembleDebug`：**PASS**（exit code 0）
- `:app:assembleRelease`：**PASS**（exit code 0）

### Fresh Install 實機驗收
- **NOT TESTED**：真正的 Fresh Install 需要解除安裝或清除 App 資料，會刪除 Pixel 8a 上的正式學習資料，因此本次未執行。
- 建議人工驗收步驟：在測試機或確認可清除資料的裝置上解除安裝 → 安裝新 Debug APK → 首次開啟，在「設定每日提醒」與完成 Onboarding 前，確認完全沒有任何朗讀 → 點擊「開始今日練習」進入每日單字後，確認依 AutoSpeak 設定正常朗讀 → 離開頁面後語音停止。

### 先前驗收失敗記錄
- **第一次驗收 (2026-12-03)**：修正 `isScreenActive` 但未移除 `init` 裡的 `loadTodayWords()`，且無 TTS 底層授權閘門 → **FAIL**
- **第二次驗收 (2026-12-04 上午)**：Fresh Install 重裝仍自動朗讀 → **FAIL** → 導致本次架構層級修正

## 10. 最終驗證總結（2026-12-04 更新）

### Git 狀態
- 分支：`main`。所有原本未提交的修改都保留著，未執行 reset 或 checkout。
- 本次 P0 修正的程式碼在 `TtsManager.kt`、`MainActivity.kt`、`DailyLearningViewModel.kt`、`DailyLearningScreen.kt` 以及對應的測試檔。

### Diff 審查
- **`TtsManager` 授權閘門**：`speakAuto*()` (auto-speak) 必須通過對應 `authorize*()`；`speakManually*()` (使用者手動播放) 繞過檢查。
- **建立 ViewModel 不等於進入每日學習**：`DailyLearningViewModel.init` 不再呼叫 `loadTodayWords()`。`isScreenActive` 預設 `false`，`isDailyLearningAuthorized` 預設 `false`。
- **`MainActivity.onStartLearning` 是唯一授權入口**：使用者點擊「開始今日練習」→ `authorizeDailyLearning()` → `loadTodayWords()` → `currentScreen = "learning"` → 畫面進入 → `onScreenEntered()` → 依 AutoSpeak 設定朗讀。
- **Onboarding／每日提醒階段 / Home**：`DailyLearningScreen` 只會出現在 `MainActivity.kt` 的 `\"learning\" ->` 分支。這些階段不會進入這個分支，所以 `isScreenActive` 維持 `false`，`isDailyLearningAuthorized` 維持 `false`，任何 `speakAutoDaily()` 呼叫都會被 TtsManager 直接阻擋。
  - 注意：ViewModel 和 `TtsManager` 物件仍然會在 `MainActivity.onCreate()` 建立（既有架構，沒有改）。只是在這段期間 TTS 被授權閘門阻擋。
- **Compose 重組**：`DisposableEffect(viewModel)` 以 `viewModel` 為 key，重組時 key 不變不會重複觸發 `onScreenEntered()`/`onScreenExited()`。`lastAutoSpokenWordIndex` 也防止重複播放。
- **背景切換**：`DailyLearningScreen.kt` 的 `LifecycleEventObserver` 在 `ON_STOP` 呼叫 `onBackgrounded()` → `onScreenDisposed()` → `ttsManager.stop()` 並暫停自動播放。

### Unit Tests
- 所有 572 項單元測試 **PASS**（含 AutoSpeak 相關 53 項、Daily Learning 流程 33 項、Monetization 4 項、TOEIC Listening 5 項、SM-2、Christmas Gift、Review 等）
- 所有測試皆使用 in-memory／Fake 資料，未觸碰正式使用者資料

### Build
- `:app:assembleDebug`：**PASS**
- `:app:assembleRelease`：**PASS**（`app-release.apk` 產生時間晚於最後一次修改程式碼的時間）

### Fresh Install 實機驗收
- **NOT TESTED**：要做 Fresh Install 就得解除安裝或清除資料，會刪掉 Pixel 8a 上的正式學習資料。
- 驗收條件：Fresh Install 後第一次開啟 App，停在每日提醒設定畫面時，不能自動朗讀 care 或任何單字。目前已有程式碼與單元測試的證據（`testFreshInstall_beforeEnteringDailyLearning_doesNotAutoSpeak`），但還需要在可以清除資料的裝置上實際確認一次。

## 11. 修改檔案清單
1. `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/util/TtsManager.kt` - 核心修正（6 個獨立授權旗標、Manual/Auto API 分離、DEBUG 完整堆疊記錄）
2. `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/MainActivity.kt` - 唯一授權入口（`onStartLearning` 呼叫 `authorizeDailyLearning()`，`onComplete` 呼叫 `revokeDailyLearning()`）
3. `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/learning/DailyLearningViewModel.kt` - 移除 `init { loadTodayWords() }`，保留畫面級防護
4. `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/learning/DailyLearningScreen.kt` - 生命週期綁定（保留）
5. `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/quiz/QuizViewModel.kt` - 呼叫 `speakAutoQuiz()`/`speakManually()`
6. `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/review/ReviewViewModel.kt` - 呼叫 `speakAutoReview()`/`speakManually()`
7. `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/onboarding/OnboardingViewModel.kt` - 呼叫 `speakManually()`
8. `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/phototranslation/PhotoTranslationViewModel.kt` - 呼叫 `speakManually()`
9. `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/translation/VoiceTranslationViewModel.kt` - 呼叫 `speakManually()`/`speakManuallyWithCallbacks()`
10. `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/audio/ToeicAudioPlayer.kt` - 呼叫 `speakAutoToeic()`
11. 測試檔 13 個：對應新 API 與授權流程調整 setup

## 12. 尚未驗收項目
- ❌ Fresh Install 實機測試（需清除資料裝置）
- ❌ 離線 TTS 語音品質人工聽感確認
- ❌ Smart Review 實機 SM-2 更新驗證
- ❌ Christmas Gift 實機觸發驗證
- ❌ Launcher Icon 桌面截圖視覺確認（第二頁/App Drawer）
- ❌ `M9ParityUiTest` 環境問題修復後重試

## 13. 自動播放入口完整清單與授權條件

| 功能 | Auto-Speak 入口 | 授權條件 | Manual 入口 | 使用場景 |
|------|-----------------|----------|-------------|----------|
| **Daily Learning** | `speakAutoDaily()` | `authorizeDailyLearning()` (用戶點擊「開始今日練習」) | `speakManually()` | 用戶點擊單字/例句播放按鈕 |
| **Quiz** | `speakAutoQuiz()` | `authorizeQuiz()` (用戶點擊「開始今日測驗」/ 進入 Quiz 畫面) | `speakManually()` | 用戶點擊題目播放按鈕 |
| **Review** | `speakAutoReview()` | `authorizeReview()` (用戶點擊「智慧複習」/ 進入 Review Quiz) | `speakManually()` | 用戶點擊複習單字播放按鈕 |
| **TOEIC Listening** | `speakAutoToeic()` | `authorizeToeic()` (用戶點擊 TOEIC 練習/開始播放) | — | 句子級逐句朗讀 |
| **Voice Translation** | `speakAutoVoiceTranslation()` | `authorizeVoiceTranslation()` (預留) | `speakManually()`/`speakManuallyWithCallbacks()` | 用戶點擊原文/譯文/例句播放 |
| **Photo Translation** | `speakAutoPhotoTranslation()` | `authorizePhotoTranslation()` (預留) | `speakManually()` | 用戶點擊原文/譯文播放 |
| **Onboarding** | — | — | `speakManually()` | Assessment Quiz 點擊單字播放 |

**核心原則**：
- 所有 **Manual API** 繞過授權，只用於**使用者明確點擊**播放按鈕
- 所有 **Auto API** 必須通過對應 `authorize*()`，只用於**畫面進入/流程自動推進**時的自動朗讀
- 預設所有授權為 `false`，App 啟動、Home、Onboarding、Daily Reminder 期間**零 TTS 呼叫**

---

## 14. TTS Authorization Lifecycle Fix（2026-12-04 Phase 2 完整修正報告）

### 修改檔案清單與原因
1. **`Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/quiz/QuizViewModel.kt`**
   - **原因**：移除 `init { startQuiz() }` 無條件啟動行為，防止 App 啟動（如在 Onboarding / Reminder / Home）時執行 Quiz；新增 `authorizeQuiz()`、`revokeQuiz()` 與 `override fun onCleared()`，供 Quiz 畫面進出時管理 TTS 授權。
2. **`Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/quiz/QuizScreen.kt`**
   - **原因**：使用 `DisposableEffect(viewModel)` 於進入 Quiz 畫面時呼叫 `authorizeQuiz()` 與 `startQuiz()`，離開時呼叫 `revokeQuiz()` 與 `stopPlayback()`；新增 `DisposableEffect(lifecycleOwner)` 監聽 `ON_STOP`，在 App 進入背景時撤銷 Quiz 授權並停止播放。
3. **`Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/review/ReviewViewModel.kt`**
   - **原因**：新增 `authorizeReview()`、`revokeReview()` 與 `override fun onCleared()`，供 Review 畫面進出時管理 TTS 授權。
4. **`Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/review/ReviewCenterScreen.kt`**
   - **原因**：使用 `DisposableEffect(viewModel)` 於進入 Review 畫面時呼叫 `authorizeReview()`，離開時呼叫 `revokeReview()` 與 `stopPlayback()`；新增 `DisposableEffect(lifecycleOwner)` 監聽 `ON_STOP`，在 App 進入背景時撤銷 Review 授權並停止播放。
5. **`Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/audio/ToeicAudioPlayer.kt`**
   - **原因**：在 `ToeicAudioPlayer` 介面增加 `authorizeToeic()` / `revokeToeic()`，並於 `DefaultToeicAudioPlayer` 實作；在 `release()` 中確保 `revokeToeic()`，落實聽力播放 Session 結束時撤銷授權。
6. **`Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/toeic/ToeicPracticeViewModel.kt`**
   - **原因**：新增 `authorizeToeic()` 與 `revokeToeic()` 代理呼叫 `audioPlayer`，並於 `onCleared()` 確保撤銷授權與釋放資源。
7. **`Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/toeic/ToeicPracticeScreen.kt`**
   - **原因**：使用 `DisposableEffect(viewModel)` 於進入聽力練習畫面時呼叫 `authorizeToeic()`，離開時呼叫 `revokeToeic()` 與 `stopAudio()`；新增 `LifecycleEventObserver` 在 `ON_STOP` 撤銷授權。
8. **`Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/learning/DailyLearningViewModel.kt`**
   - **原因**：在 `onScreenDisposed()` 中補上 `ttsManager?.revokeDailyLearning()`，確保所有離開單字卡畫面、背景化（`onBackgrounded()`）或 ViewModel 清除（`onCleared()`）時，Daily Learning 授權均被立即撤銷。
9. **`Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/MainActivity.kt`**
   - **原因**：
     - 在系統 `BackHandler` 中為 `learning`、`quiz`、`review`、`toeic_practice` 各路徑補齊授權撤銷呼叫。
     - 移除 Dashboard 與 DailyLearning 中導航至 Quiz 時預先呼叫的 `quizViewModel.startQuiz()`，改由 `QuizScreen` 進入時統一授權與啟動。
     - 在各畫面間跳轉（如 Quiz -> Review, Quiz -> Extra Words, Review -> Dashboard, Toeic -> Hub）補齊對應的 `revoke*()`。
10. **`Android/EnglishCoachAndroid/app/src/test/java/com/andy/englishcoach/util/TtsAuthorizationLifecycleTest.kt`**
    - **原因**：新增專門針對 TTS 授權生命週期的單元測試，驗證 Quiz/Review/TOEIC/Daily Learning 各授權獨立性、進出畫面授權/撤銷、ViewModel 初始化不觸發朗讀、Onboarding 手動播放正常運作。
11. **`Android/EnglishCoachAndroid/app/src/test/java/com/andy/englishcoach/ui/learning/DailyRewardedComboAdTest.kt`** & **`DailySessionFlowAndRewardParityTest.kt`**
    - **原因**：更新測試 setup，在需要驗證 Quiz 題數與獎勵狀態時顯式呼叫 `quizVm.startQuiz()`，對應 QuizViewModel 不再於 init 自動啟動之新規範。

---

### QuizViewModel 啟動流程修改前後比較

| 項目 | 修改前 | 修改後 |
|------|--------|--------|
| **初始化行為** | `init { startQuiz() }` 在物件建構時立即載入題目並嘗試呼叫 `ttsManager?.speakAutoQuiz(...)` | 移除 `init` 區塊；物件建構時為空狀態（`questions.isEmpty()`），完全不執行任何資料查詢或 TTS 呼叫 |
| **啟動時機** | `MainActivity.onCreate()` 初始化 `quizViewModel` 即觸發 | 使用者實際進入 `QuizScreen`，由 `DisposableEffect(viewModel)` 顯式呼叫 `viewModel.authorizeQuiz()` 與 `viewModel.startQuiz()` |
| **TTS 授權狀態** | 啟動時授權為 `false`，雖然因授權閘門被擋下，但若授權狀態殘留則會誤朗讀 | 進入畫面先授權才啟動；未進入畫面時永遠不會呼叫 `speakAutoQuiz()` |
| **畫面離開** | 離開畫面未撤銷授權 | 離開畫面或進入背景立即執行 `revokeQuiz()` 與 `stopPlayback()` |
| **Compose 重組防護** | 無防護 | `DisposableEffect(viewModel)` 綁定穩定 ViewModel 實例，重組時不重複執行 |

---

### Daily Learning、Quiz、Review、TOEIC 授權生命週期圖

```
1. Daily Learning 生命週期：
   [Dashboard] 點擊「開始今日練習」
        │
        ▼
   ttsManager.authorizeDailyLearning()
        │
        ▼
   [DailyLearningScreen] 進入 ──▶ onScreenEntered() ──▶ 依設定 speakAutoDaily()
        │
        ├─ 點擊「離開」 ──▶ onComplete() ──▶ ttsManager.revokeDailyLearning()
        ├─ Android Back ──▶ BackHandler ──▶ revokeDailyLearning() + onScreenDisposed()
        ├─ 跳轉「智慧複習」 ──▶ revokeDailyLearning() + onScreenDisposed()
        ├─ 練習完成 ──▶ onComplete() ──▶ revokeDailyLearning()
        ├─ App 進入背景 (ON_STOP) ──▶ onBackgrounded() ──▶ revokeDailyLearning()
        └─ Activity 銷毀 (onCleared) ──▶ onCleared() ──▶ revokeDailyLearning()

2. Quiz 生命週期：
   [Dashboard / DailyLearning] 導航到 "quiz"
        │
        ▼
   [QuizScreen] 進入 composition
        │
        ▼
   DisposableEffect(viewModel) ──▶ authorizeQuiz() ──▶ startQuiz() ──▶ speakAutoQuiz()
        │
        ├─ 點擊「離開」/ 測驗完成返回 ──▶ onDispose ──▶ revokeQuiz() + stopPlayback()
        ├─ Android Back ──▶ BackHandler ──▶ revokeQuiz() + stopPlayback()
        ├─ 跳轉智慧複習 / 翻譯 ──▶ revokeQuiz()
        └─ App 進入背景 (ON_STOP) ──▶ LifecycleEventObserver ──▶ revokeQuiz() + stopPlayback()

3. Review 生命週期：
   [Dashboard / Learning / Quiz] 導航到 "review"
        │
        ▼
   [ReviewCenterScreen] 進入 composition
        │
        ▼
   DisposableEffect(viewModel) ──▶ authorizeReview()
        │
        ▼ (若啟動複習測驗) ──▶ startReviewQuiz() ──▶ speakAutoReview()
        │
        ├─ 點擊「返回首頁」 ──▶ onDispose ──▶ revokeReview() + stopPlayback()
        ├─ Android Back ──▶ BackHandler ──▶ revokeReview() + stopPlayback()
        └─ App 進入背景 (ON_STOP) ──▶ LifecycleEventObserver ──▶ revokeReview() + stopPlayback()

4. TOEIC Listening 生命週期：
   [ToeicListeningHub] 選擇題型 / 題目開始練習
        │
        ▼
   [ToeicPracticeScreen] 進入 composition
        │
        ▼
   DisposableEffect(viewModel) ──▶ authorizeToeic()
        │
        ▼ (播放聽力音訊) ──▶ playSentences() ──▶ speakAutoToeic()
        │
        ├─ 點擊「返回」 ──▶ onDispose ──▶ revokeToeic() + stopAudio()
        ├─ Android Back ──▶ BackHandler ──▶ revokeToeic() + stopAudio()
        ├─ 練習完成結束 ──▶ stopAudio() / release() ──▶ revokeToeic()
        └─ App 進入背景 (ON_STOP) ──▶ LifecycleEventObserver ──▶ revokeToeic() + stopAudio()
```

---

### 所有 Auto API 的呼叫位置清單

| API | 檔案位置 | 呼叫場景 | 授權守護 |
|-----|----------|----------|----------|
| `speakAutoDaily()` | `DailyLearningViewModel.kt:252` | 每日單字卡自動朗讀單字與例句 | `isDailyLearningAuthorized`（由 `onStartLearning` 開啟） |
| `speakAutoQuiz()` | `QuizViewModel.kt:163` | 單字測驗進入第一題時自動朗讀 | `isQuizAuthorized`（由 `QuizScreen` DisposableEffect 開啟） |
| `speakAutoQuiz()` | `QuizViewModel.kt:204` | 單字測驗切換下一題時自動朗讀 | `isQuizAuthorized`（由 `QuizScreen` DisposableEffect 開啟） |
| `speakAutoReview()` | `ReviewViewModel.kt:114` | 智慧複習測驗進入第一題時自動朗讀 | `isReviewAuthorized`（由 `ReviewCenterScreen` DisposableEffect 開啟） |
| `speakAutoReview()` | `ReviewViewModel.kt:160` | 智慧複習測驗切換下一題時自動朗讀 | `isReviewAuthorized`（由 `ReviewCenterScreen` DisposableEffect 開啟） |
| `speakAutoToeic()` | `ToeicAudioPlayer.kt:416` | TOEIC 聽力 Part 1~4 逐句密集聽力朗讀 | `isToeicAuthorized`（由 `ToeicPracticeScreen` DisposableEffect 開啟） |

---

### 所有 Manual API 的呼叫位置清單

| API | 檔案位置 | 呼叫場景 | 觸發來源 |
|-----|----------|----------|----------|
| `speakManually()` | `DailyLearningViewModel.kt:678` | 朗讀當前單字 | 使用者點擊單字卡喇叭按鈕 |
| `speakManually()` | `DailyLearningViewModel.kt:686` | 朗讀當前例句 | 使用者點擊例句喇叭按鈕 |
| `speakManually()` | `OnboardingViewModel.kt:266` | 測驗題目發音 | 使用者在 Onboarding Assessment 點擊音量圖示 |
| `speakManually()` | `QuizViewModel.kt:249` | 測驗單字手動重播 | 使用者在 Quiz 卡片點擊喇叭按鈕 |
| `speakManually()` | `QuizViewModel.kt:253` | 測驗結果例句發音 | 使用者在 QuizResultScreen 點擊朗讀 |
| `speakManually()` | `ReviewViewModel.kt:232` | 複習單字發音 | 使用者在 Review 單字卡點擊喇叭按鈕 |
| `speakManually()` | `ReviewViewModel.kt:236` | 複習例句發音 | 使用者在 Review 詳情頁點擊例句發音 |
| `speakManually()` | `PhotoTranslationViewModel.kt:394` | 拍照翻譯發音 | 使用者點擊辨識結果或翻譯播放按鈕 |
| `speakManually()` | `VoiceTranslationViewModel.kt:280` | 語音翻譯手動發音 | 使用者點擊翻譯卡片發音按鈕 |
| `speakManuallyWithCallbacks()` | `VoiceTranslationViewModel.kt:258` | 語音翻譯雙向播放 | 使用者點擊翻譯完成播放按鈕（帶回呼） |

---

### 測試實際執行結果
- **專屬授權測試 (`TtsAuthorizationLifecycleTest`)**：**7/7 PASS**
  1. `testQuizViewModel_initDoesNotStartQuizOrAutoSpeak`：PASS
  2. `testQuiz_authorizationLifecycle_blocksWhenUnauthorized_allowsWhenAuthorized`：PASS
  3. `testReview_authorizationLifecycle_blocksWhenUnauthorized_allowsWhenAuthorized`：PASS
  4. `testToeic_authorizationLifecycle_blocksWhenUnauthorized_allowsWhenAuthorized`：PASS
  5. `testDailyLearning_authorizationLifecycle_and_onScreenDisposed`：PASS
  6. `testFeatureAuthorizations_areCompletelyIndependent`：PASS
  7. `testOnboardingManualSpeak_worksWithoutAnyAuthorization`：PASS
- **重點迴歸測試**：
  - `DailyLearningAutoSpeakTest`（13 項）：**PASS**
  - `VocabularyContinuousAutoPlayTest`（16 項）：**PASS**
  - `ToeicAudioPlayerLifecycleTest`（12 項）：**PASS**
  - `ToeicPracticeViewModelTest`（13 項）：**PASS**
  - `DailyRewardedComboAdTest`（10 項）：**PASS**
  - `DailySessionFlowAndRewardParityTest`（4 項）：**PASS**
  - `QuizRepositoryTest`（13 項）：**PASS**
  - `ReviewRepositoryTest`（14 項）：**PASS**
- **完整單元測試套件 (`./gradlew :app:testDebugUnitTest --offline`)**：**579/579 全部 PASS**（exit code 0）

---

### Debug / Release Build 結果
- `./gradlew :app:assembleDebug`：**PASS**（exit code 0，產出 `app-debug.apk`）
- `./gradlew :app:assembleRelease`：**PASS**（exit code 0，產出 `app-release.apk`）

---

### 尚未解決的問題與死碼清理建議
1. **Voice / Photo Translation 自動播放死碼**：
   - `TtsManager.isVoiceTranslationAuthorized` / `isPhotoTranslationAuthorized` 旗標與 `speakAutoVoiceTranslation()` / `speakAutoPhotoTranslation()` 從未被業務邏輯呼叫（兩功能純粹使用 `speakManually()`）。目前保留避免破壞現有測試，建議未來小步清理。
2. **Fresh Install 實機環境驗證限制**：
   - 乾淨安裝測試需清除 Pixel 8a 裝置正式資料，在提供乾淨測試裝置前無法產生實機 Fresh Install 的 Logcat。

---

### 最終驗收狀態標示

| 驗收項目 | 判定結果 | 備註說明 |
|----------|----------|----------|
| **CODE** | **PASS** | 完整修復 Quiz/Review/TOEIC/Daily Learning 授權閘門與生命週期撤銷 |
| **UNIT TEST** | **PASS** | 579 項單元測試全部通過（含 7 項全新授權生命週期專門測試） |
| **DEBUG BUILD** | **PASS** | `:app:assembleDebug` 建置成功 |
| **RELEASE BUILD** | **PASS** | `:app:assembleRelease`（包含 R8 混淆與優化）建置成功 |
| **FRESH INSTALL DEVICE VERIFICATION** | **NOT VERIFIED** | 依規定，在乾淨測試機採集到「Fresh Install → Onboarding → Daily Reminder 期間零 TTS 朗讀」之實機 Logcat 證據前，不得標示為 PASS |