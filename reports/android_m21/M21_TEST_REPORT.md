# M21 Test Report

## 1. Full Android Unit Test Suite (JVM + Robolectric)
- **Command**: `./gradlew :app:testDebugUnitTest --offline -q`
- **Result**: **603 tests completed, 0 failures, 0 errors, 0 skipped**
- **M21 Unit Tests** ([M21ReleaseFixesUnitTest.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/test/java/com/andy/englishcoach/M21ReleaseFixesUnitTest.kt)):
  - `translation_freshInstallDownloadsModelOnceAndTranslates_noLoopAfterSuccess`
  - `translation_installedModelSkipsDownloadAndTranslates`
  - `translation_downloadFailureNetworkTimeoutAndRetryCap_noInfiniteLoop`
  - `translation_rapidClicksAndUserCancellationAndReentry_handledCleanly`
  - `billingMapper_extractsSubsLocalizedPriceAndNonTrialOfferToken`
- **Related Regression Suites Passed**: `M20ListeningTtsAndDailyContextTest`, `M19FeedbackShareReviewTest`, `TtsAuthorizationLifecycleTest`, `AppReviewManagerTest`, `ChristmasGiftUnlockSuccessScreenTest`.

## 2. Physical Device Compose UI Tests (`Pixel 8a`, Android 17)
- **M20 UI Suite**: `ANDROID_SERIAL=adb-43251JEKB07720-urTThX._adb-tls-connect._tcp ./gradlew :app:connectedDebugAndroidTest --offline -q -Pandroid.testInstrumentationRunnerArguments.class=com.andy.englishcoach.ui.M20DailyContextUiTest`
  - **Result**: **2 tests completed, 0 failures, 0 errors, 0 skipped**
- **M21 UI Suite**: `ANDROID_SERIAL=adb-43251JEKB07720-urTThX._adb-tls-connect._tcp ./gradlew :app:connectedDebugAndroidTest --offline -q -Pandroid.testInstrumentationRunnerArguments.class=com.andy.englishcoach.ui.M21ReleaseUiTest`
  - **Result**: **4 tests completed, 0 failures, 0 errors, 0 skipped** (`TEST-Pixel 8a - 17.xml`):
    - `christmasShareUnlockDialog_laterButtonDismissesCleanly`
    - `christmasGiftSuccessScreen_darkMode_reviewAndFeedbackButtonsWork`
    - `wordContextPracticeScreen_translatingAndResults_lightMode`
    - `paywallBottomSheet_rendersMonthlyAndAnnualLocalizedPrices`

## 3. Debug APK Build
- **Command**: `./gradlew :app:assembleDebug --offline -q`
- **Result**: `BUILD SUCCEEDED`
- **Output**: `/Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/build/outputs/apk/debug/app-debug.apk` (`146M`)
- **Release AAB**: Not generated (per M21 scope).
