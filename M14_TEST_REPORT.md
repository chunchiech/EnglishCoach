# M14 Test Report

## 1. 實際執行命令與結果（皆於 `--offline` 模式執行）
- **命令**：
  ```bash
  cd Android/EnglishCoachAndroid && JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home" ./gradlew :app:testDebugUnitTest :app:assembleDebug :app:connectedDebugAndroidTest --offline -q
  ```
- **結果**：`BUILD SUCCESSFUL`（exit code `0`）

## 2. 測試明細
- **Android Unit Tests (`:app:testDebugUnitTest`)**：**584 / 584 PASS**（50 suites，0 failures，0 skipped）— 涵蓋 SM-2、Daily Learning、Quiz、Smart Review、TOEIC Listening/Reading、Billing、AdMob、Room v6、M10/M13 測試。
- **Compose UI & Instrumented Tests (`:app:connectedDebugAndroidTest` on `Pixel_8_API_35` Emulator)**：**43 / 43 PASS**（0 failures，0 skipped）— 涵蓋 `AnnouncementCenterUiTest`、`ToeicReadingUiTest`（11 tests）、`PaywallUxUiTest`、`PhotoTranslationUiTest`、`ContextualSpeakingUiTest`、`ToeicListeningSentenceUiTest`、`M9ParityUiTest` 及 `ChineseOcrInstrumentedTest`。
- **Debug APK Build (`:app:assembleDebug`)**：`app-debug.apk`（146 MB）編譯成功。
