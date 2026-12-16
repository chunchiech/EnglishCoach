# M22 Test Report

## 1. Full Android Unit Test Suite (JVM + Robolectric)
- **Command**: `./gradlew :app:testDebugUnitTest --offline -q`
- **Result**: **606 tests completed, 0 failures, 0 errors, 0 skipped**
- **New M22 Unit Tests** ([M22UpgradeAndFixesUnitTest.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/test/java/com/andy/englishcoach/M22UpgradeAndFixesUnitTest.kt)):
  - `openPlayStoreListing_prioritizesMarketUriAndFallsBackToHttpsWithoutCrashing` (`market://` priority, `https://` fallback, `BuildConfig.APPLICATION_ID`, safe handling when no handler exists)
  - `paywallPresentationMapper_computesRealAnnualValueWithoutHardcodedPrices` (`NT$150` / `NT$990` -> `年度 PRO・省 45%`, `平均每月約`, `現省`)
  - `paywallPresentationMapper_errorOrEmptyCatalog_disablesPurchaseAndShowsNoFakePrices`
- **Updated Regression Test**: `PaywallPresentationAndUxTest.membershipBenefitsMatchActualImplementedGatesAndExcludeUnreleasedReading` updated to assert implemented `TOEIC 閱讀` / `Part 5` while keeping `assertFalse(allCopy.contains("NT$"))` and `assertFalse(allCopy.contains("省 58%"))`.

## 2. Physical Device Compose UI Tests (`Pixel 8a`, Android 17)
- **Command**: `ANDROID_SERIAL=adb-43251JEKB07720-urTThX._adb-tls-connect._tcp ./gradlew :app:connectedDebugAndroidTest --offline -q -Pandroid.testInstrumentationRunnerArguments.class=com.andy.englishcoach.ui.M22UpgradeAndFixesUiTest`
- **Result**: **2 tests completed, 0 failures, 0 errors, 0 skipped** (`TEST-Pixel 8a - 17.xml`):
  - `paywallSheetContent_lightMode_rendersUpgradedProValueAndSelectsAnnualAndMonthly`
  - `paywallSheetContent_darkMode_errorCatalogShowsRetryAndNoFakePrices`

## 3. Debug APK Build
- **Command**: `./gradlew :app:assembleDebug --offline -q`
- **Result**: `BUILD SUCCEEDED`
- **Output**: `/Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/build/outputs/apk/debug/app-debug.apk` (`146M`)
- **Release AAB**: Not generated (per M22 instructions).
