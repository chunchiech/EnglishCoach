# M10 Android Test Report

## 1. 實際執行命令與結果

### A. 完整 Unit Tests & Debug APK Build
- **執行命令**：
  ```bash
  cd Android/EnglishCoachAndroid && JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home" ./gradlew :app:testDebugUnitTest :app:assembleDebug --offline -q
  ```
- **執行結果**：`BUILD SUCCESSFUL`（exit code `0`）
- **測試統計**（來自 `app/build/test-results/testDebugUnitTest/TEST-*.xml`）：
  - **Suites**：`50`
  - **Tests**：`584`
  - **Failures**：`0`
  - **Errors**：`0`
  - **Skipped**：`0`
- **Debug APK 產出**：
  - `Android/EnglishCoachAndroid/app/build/outputs/apk/debug/app-debug.apk`（`152,406,870` bytes）

### B. 新增 M10 專項單元測試（`M10ParityMigrationTest.kt`）
| 測試案例 | 驗證內容 | 結果 |
|---|---|---|
| `christmasThemeManager_activatesOnlyInDecemberUnlessOverridden` | 11/30、12/01、12/31、1/01 台北時區邊界與手動覆寫、閱讀永久解鎖 | PASS |
| `savedWordsStore_persistsAndAppliesSm2` | 個人單字儲存、待複習查詢、SM-2 計算更新、刪除 | PASS |
| `photoTranslationUsageManager_tracksFreeAndRewardedQuota` | 每日 10 次免費額度、防重放獎勵廣告 +10 次、PRO 無限 | PASS |
| `toeicListeningWrongStore_tracksAndRemovesOnCorrect` | 聽力錯題去重記錄與答對自動移出 | PASS |
| `translationPrivacyManager_grantsAndRevokes` | 翻譯隱私授權預設 `false`、同意與撤銷 | PASS |

### C. 回歸與保護區驗證
- **Billing & AdMob 回歸測試**：`GooglePlayBillingFoundationTest` (17)、`GooglePlayPurchaseLifecycleTest` (30)、`GooglePlaySubscriptionEndToEndTest`、`PurchaseTokenServerVerificationTest` (20)、`AdConfigurationTest` (15)、`DailyRewardQuotaCrossFeatureTest` (13)、`Phase2BAdIntegrationTest` (7) 全數通過。
- **核心學習與 SM-2 / TTS 測試**：`SM2EngineTest` (6)、`DailyLearningRepositoryTest`、`QuizRepositoryTest` (16)、`ReviewRepositoryTest`、`TtsAuthorizationLifecycleTest`、`DailyLearningAutoSpeakTest`、`ContextualSpeakingViewModelTest` (11)、`ToeicReadingSystemTest` (14)、`ToeicReadingExamTest`、`ToeicUsageManagerTest`、`AnnouncementManagerTest` (10) 全數通過。

## 2. 品質檢查紀錄
- **修復過程發現之回歸**：初期在 `TtsManager` 新增 `speakManuallyExample` 時導致 `DailyLearningAutoSpeakTest` 與 `ContextualSpeakingViewModelTest` 的測試子類別未攔截到呼叫（2 項失敗），已於 `TtsManager.speakManuallyExample` 加入子類別偵測並委派至 `speakManually(text, locale)`，修復後重跑完整 584 項測試全數通過。
- **保護區檢查**：`git diff --stat EnglishCoach/` 為空（iOS 零修改）；未觸動任何受保護 Billing、AdMob、Gradle 及 Room v6 `@Entity` Schema。
