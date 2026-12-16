# EnglishCoach M9 — Android 測試與 Pixel 8a 實機驗收報告 (Test Report)

> **建立日期**：2026-12-03  
> **測試環境**：macOS (arm64)、Android Studio JBR、Gradle 9.6.0 (`AGP 9.4.1`, `Kotlin 2.2.10`)  
> **實機裝置**：Google **Pixel 8a** (`akita`, Android 17 / API 37, Wi-Fi ADB `adb-43251JEKB07720-urTThX._adb-tls-connect._tcp`)  
> **備註**：本報告所有實機數據皆來自真實連線之 Pixel 8a，未以模擬器冒充實機。

---

## 1. 階段性完整驗收總表

| 驗收項目 | 執行指令 | 結果 | 詳細數據 |
|---|---|---|---|
| **Unit Tests（全量重跑）** | `./gradlew :app:testDebugUnitTest --rerun-tasks --offline` | **PASS** | **47 suites / 555 tests / 555 passed / 0 failed / 0 skipped** (37s) |
| **Debug Build** | `./gradlew :app:assembleDebug --offline` | **PASS** | `app-debug.apk` 成功建置（無編譯錯誤） |
| **Pixel 8a Compose UI / Instrumented Tests** | `./gradlew :app:connectedDebugAndroidTest --offline` | **PASS** | **8 suites / 42 tests / 42 passed / 0 failed / 0 skipped**（實機 `Pixel 8a - 17`, 1m 7s） |
| **Pixel 8a 實機安裝與冷啟動 Logcat 查核** | `adb install -r app-debug.apk` + `adb shell am start -W` + `adb logcat` | **PASS** | Cold Launch `1,641 ms`，`MainActivity` `mResumed=true`，**0** `AndroidRuntime:E` 崩潰、**0** `ToeicUsageManager:W` Room 主執行緒異常 |
| **iOS 零修改查核** | Pre-M9 vs Post-M9 `git diff --stat` 比對 | **PASS** | **0** iOS 檔案被修改 |
| **Billing / AdMob / Room 保護查核** | Pre-M9 vs Post-M9 `git diff --stat` 比對 | **PASS** | **0** 受保護檔案被修改 |

---

## 2. Unit Tests 詳細結果（47 Suites / 555 Tests — 100% PASS）

### M9 新增與強化之單元測試重點
1. **`SM2EngineTest`**：新增 `testDefensiveGuardsMatchIosBounds`（驗證 `interval=0` 防無限迴圈、`Double.NaN` EF 回退 `2.5`、上限 `[1, 36500]` 與 `[0, 10000]`）。
2. **`QuizRepositoryTest`**：新增 `testFlashcardThenFirstQuizSchedulesDay1NotDay6`（驗證翻卡後首測答對排程 Day-1 而非 Day-6）與 `testShuffleQuestionsChangesOrderWhenEnabled`。
3. **`ReviewRepositoryTest`**：更新 `testQuotaBehavior` 與 `testAppRestartPersistence`，驗證免費智慧複習測驗不污染每日學習額度。
4. **`ContextualSpeakingViewModelTest`**：新增 `delayedFinalResultAfterStopSpeakingIsStillEvaluated`（驗證手動停錄後延遲 `onResults()` 仍正確評分）與 `openSpeakingAndFlipBackStopSharedTts`。
5. **`VoiceTranslationTest`**：新增 `testChineseConverter_toeicBusinessVocabularyExpanded`、`testViewModel_manualStopDoesNotDoubleTranslateOrDoubleDeductQuota`（驗證手動停錄不再重複翻譯或扣 2 次額度）、`testViewModel_speakOriginalAndTranslationCancelSpeechRecognizer`。
6. **`PhotoTranslationViewModelTest`**：新增 `clearSelectionAndDisposeNeverSynchronouslyRecycleUiExposedBitmap`（驗證 P0-10 RenderThread 崩潰防護）與 `photoTranslationSavesHistoryAndSupportsEditRetranslateAndPendingCameraPersistence`。
7. **`ToeicListeningHubViewModelTest` & `ToeicPracticeViewModelTest`**：新增 `testHubTotalRemainingQuotaIncludesRewardedBonus`（驗證 0 免費 + 1 獎勵 = 1 總剩餘額度）與 `testPreviousQuestionPreservesSubmittedAnswerAndPreventsScoreInflation`（驗證返回上一題不膨脹分數並寫入非空 `answersJson`）。
8. **`ToeicReadingSystemTest`**：新增 `readingStatsTrackPart7PassageKindsModeAndPartFilteredWrongReview` 與 `timedExamPrioritizesUnattemptedPart5Questions`。
9. **`StudyStreakManagerTest`（新增檔案）**：驗證 `Asia/Taipei` 連續學習天數同日冪等、跨日遞增、中斷歸零與最長紀錄保留。
10. **`AnnouncementManagerTest`**：更新並驗證 5 個真實 Android CTA 路由（含 `PHOTO_TRANSLATION`、`TOEIC_READING`）。

---

## 3. Pixel 8a Compose UI / Instrumented Tests 詳細結果（8 Suites / 42 Tests — 100% PASS）

> **實機環境插曲與修復記錄**：首次在 Android 17（API 37）Pixel 8a 執行 `:app:connectedDebugAndroidTest` 時，原有 `espresso-core:3.5.1` 因 Android 16/17 移除隱藏 API `InputManager.getInstance()` 導致 41 個 Compose UI 測試失敗。將 `gradle/libs.versions.toml` 測試相依 `espressoCore` 升級為 `3.7.0`（僅影響 `androidTest`，零正式碼變動）後，42 / 42 實機測試全數通過。

| 測試套件 | 測試數 | 通過 | 失敗 | 驗證重點 |
|---|---:|---:|---:|---|
| `ExampleInstrumentedTest` | 1 | 1 | 0 | App Context 與 `com.andy.englishcoach` 套件識別 |
| `M9ParityUiTest`（M9 新增） | 4 | 4 | 0 | 情境口說麥克風權限「前往系統設定」、照片翻譯 TTS/編輯原文/雙語複製/純文字歷史對話框、閱讀 Part 6 文章收合切換、閱讀統計 Part 7 單雙三篇與測驗模式顯示 |
| `AnnouncementCenterUiTest` | 5 | 5 | 0 | 首頁公告卡紅點/未讀數、分類篩選、全部已讀、TOEIC 聽力與照片翻譯 CTA 導航 |
| `ContextualSpeakingUiTest` | 4 | 4 | 0 | 情境口說介面、錄音回饋與重試流程 |
| `PaywallUxUiTest` | 7 | 7 | 0 | 會員權益對照、動態 Google Play 價格顯示、無預選方案、載入/重試狀態 |
| `PhotoTranslationUiTest` | 6 | 6 | 0 | 空狀態、相簿/相機操作、OCR 區塊配對顯示、錯誤重試 |
| `ToeicReadingUiTest` | 11 | 11 | 0 | Part 5/6/7 練習、多篇切換、限時測驗、錯題複習與統計畫面 |
| `ToeicListeningSentenceUiTest` | 4 | 4 | 0 | Part 3 逐句高亮、單句重播、5 段語速切換 (`0.75x`/`1.25x`)、換題清除高亮 |
| **總計** | **42** | **42** | **0** | **Pixel 8a (Android 17) 100% 通過** |

---

## 4. Pixel 8a 實機冷啟動與 Logcat 驗收

- **裝置識別**：`adb-43251JEKB07720-urTThX._adb-tls-connect._tcp device product:akita model:Pixel_8a device:akita`
- **APK 安裝**：`adb install -r app/build/outputs/apk/debug/app-debug.apk` → `Success`
- **冷啟動量測**：`LaunchState: COLD`, `Status: ok`, `TotalTime: 1641 ms`, `WaitTime: 1644 ms`
- **頂層 Activity 查核**：`ACTIVITY com.andy.englishcoach/.MainActivity ... mResumed=true mStopped=false mFinished=false`
- **Logcat 查核 (`AndroidRuntime:E`, `ToeicUsageManager:W`)**：**0 筆崩潰、0 筆 Room 主執行緒存取警告**（確認 M9 `ToeicUsageManager` IO 卸載修復生效）。

---

## 5. 最終保護查核結論

- **iOS 專案修改數**：`0`
- **受保護 Billing 核心（5 檔）修改數**：`0`
- **受保護 AdMob 核心（4 檔）修改數**：`0`
- **Room Schema (`EnglishCoachDatabase.kt` v6) 修改數**：`0`
- **`app/build.gradle.kts`（版本號 / applicationId / Release 設定）修改數**：`0`
- **Release AAB**：未產生（遵循 M9 規範）
