# M11 Test Report

## 1. 實際執行之測試命令與結果

### A. Android Unit Tests + Debug APK Build
- **執行命令**：
  ```bash
  cd Android/EnglishCoachAndroid && JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home" ./gradlew :app:testDebugUnitTest :app:assembleDebug --offline -q
  ```
- **結果**：`BUILD SUCCESSFUL`（exit code `0`）
- **統計**：`Suites = 50`, `Tests = 584`, `Failures = 0`, `Errors = 0`, `Skipped = 0`

### B. Compose UI Instrumented Tests（Emulator `emulator-5554` / `Pixel_8_API_35`）
- **執行命令**：
  ```bash
  cd Android/EnglishCoachAndroid && JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home" ./gradlew :app:connectedDebugAndroidTest --offline -q
  ```
- **結果**：`BUILD SUCCESSFUL`（exit code `0`）
- **統計**：`Tests = 42`, `Failures = 0`, `Errors = 0`, `Skipped = 0`
- **涵蓋套件**：`AnnouncementCenterUiTest`、`ContextualSpeakingUiTest`、`M9ParityUiTest`、`PaywallUxUiTest`、`PhotoTranslationUiTest`、`ToeicReadingUiTest`、`ToeicListeningSentenceUiTest`、`ExampleInstrumentedTest`

## 2. 關鍵回歸確認
- **SM-2 / Daily Learning / Quiz / Review**：`SM2EngineTest`、`DailyLearningRepositoryTest`、`QuizRepositoryTest`、`ReviewRepositoryTest`、`DailyLearningAutoSpeakTest`、`ContextualSpeakingViewModelTest`、`M10ParityMigrationTest` 全數通過。
- **TOEIC Listening / Reading**：`ToeicAudioPlayerLifecycleTest`、`ToeicReadingSystemTest`、`ToeicReadingExamTest`、`ToeicUsageManagerTest`、`ToeicListeningHubViewModelTest`、`ToeicPracticeViewModelTest` 全數通過。
- **Billing / AdMob / Room v6**：`GooglePlayBillingFoundationTest`、`GooglePlayPurchaseLifecycleTest`、`GooglePlaySubscriptionEndToEndTest`、`PurchaseTokenServerVerificationTest`、`AdConfigurationTest`、`DailyRewardQuotaCrossFeatureTest`、`RoomDatabaseTest` 全數通過；Room Schema v6 未變動。
