# M19 Test Report

## 1. Agent Automated Unit Tests (JVM + Robolectric)
- **Command**: `./gradlew :app:testDebugUnitTest --offline -q`
- **Result**: **593 tests completed, 0 failures, 0 errors, 0 skipped**
- **New M19 Unit Tests** ([M19FeedbackShareReviewTest.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/test/java/com/andy/englishcoach/util/M19FeedbackShareReviewTest.kt)):
  - `buildFeedbackEmailIntent_containsMailtoRecipientSubjectAndBody`: Verifies `ACTION_SENDTO`, `mailto:chunchiech@gmail.com`, `EXTRA_SUBJECT`, category, trimmed body, and version metadata.
  - `buildShareChooserIntent_usesExactFiveLineChristmasMessage`: Verifies exact 5-line `CHRISTMAS_SHARE_MESSAGE`, `ACTION_SEND`, `text/plain`, and `ACTION_CHOOSER` wrapper.
  - `launchStoreReview_withoutActivity_fallsBackSafely`: Verifies graceful fallback when `Activity` is unavailable.
  - `launchStoreReview_whenInAppReviewFails_fallsBackToStore`: Verifies fallback when `ReviewManager.requestReviewFlow()` fails.
  - `launchStoreReview_withActivityAndFakeReviewManager_usesInAppReview`: Verifies `FakeReviewManager` path uses In-App Review.
- **Regression Coverage**: `AppReviewManagerTest`, `ChristmasGiftUnlockSuccessScreenTest`, and `Stage3JRewardedAdAndPart1ImageTest` all passed within the 593-test suite.

## 2. Emulator Status (`emulator-5554`)
- `emulator-5554` (`sdk_gphone64_arm64`) was listed by `adb devices -l`, but `connectedDebugAndroidTest` on `emulator-5554` timed out after 180s and `adb -s emulator-5554 shell getprop sys.boot_completed` stalled for 6s before completing.
- Instrumentation UI tests were therefore executed directly on the connected physical device (`Pixel 8a`).

## 3. Physical Device Compose UI Tests (`Pixel 8a`, Android 17)
- **Device**: `Pixel_8a` (`adb-43251JEKB07720-urTThX._adb-tls-connect._tcp`)
- **Command**: `ANDROID_SERIAL=adb-43251JEKB07720-urTThX._adb-tls-connect._tcp ./gradlew :app:connectedDebugAndroidTest --offline -q -Pandroid.testInstrumentationRunnerArguments.class=com.andy.englishcoach.ui.M19UiCleanupAndFeedbackTest`
- **Result**: **3 tests completed, 0 failures, 0 errors, 0 skipped** (`TEST-Pixel 8a - 17.xml`)
- **Cases Verified**:
  - `settingsFeedbackBottomSheet_displaysCategoriesAndValidatesInput`
  - `christmasShareUnlockDialog_displaysPassTitleAndCta`
  - `christmasShareMessage_matchesExactFiveLineSpec`

## 4. Physical Device Install & Launch Check (`Pixel 8a`)
- Installed `app-debug.apk` via `adb -s adb-43251JEKB07720-urTThX._adb-tls-connect._tcp install -r` (`Success`).
- Launched `com.andy.englishcoach` via `adb shell monkey`.
- `uiautomator dump` confirmed app launched without crash (landed on onboarding reminder prompt `設定每日學習提醒`), with `HAS_TOEIC_LIB: False` and `HAS_SAVED_WORDS: False`.
- **Note**: Interactive manual tapping through Settings -> Store Review / Mail App / LINE Share chooser on `Pixel 8a` requires interactive user confirmation on the device.
