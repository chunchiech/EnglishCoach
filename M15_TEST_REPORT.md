# M15 Word Example & Contextual Translation — Test Report

## 1. Unit Tests (Robolectric)
**Command**:
```bash
JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home" \
  ./gradlew :app:testDebugUnitTest --offline -q \
  --tests "com.andy.englishcoach.ui.learning.WordExampleContextViewModelTest" \
  --tests "com.andy.englishcoach.ui.learning.ContextualSpeakingViewModelTest" \
  --tests "com.andy.englishcoach.ui.learning.DailyLearningAutoSpeakTest"
```
**Result**: **28 tests completed, 0 failed** (Exit code 0).
- `WordExampleContextViewModelTest` (4 tests):
  - `openWordExampleSheet_loadsRealWordAndSm2ProgressWithoutMutatingDatabase`: PASS
  - `toggleDirection_updatesDirectionAndUsesCorrectTtsLocale`: PASS
  - `translateExampleSentence_callsTranslationServiceAndHandlesFailure`: PASS
  - `openSpeakingFromWordExample_passesWordDirectionAndTargetSentence`: PASS
- `ContextualSpeakingViewModelTest` & `DailyLearningAutoSpeakTest`: PASS (no regressions).

## 2. Debug Build
**Command**:
```bash
JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home" \
  ./gradlew :app:assembleDebug --offline -q
```
**Result**: **PASS** (Exit code 0).

## 3. Compose UI Tests (Physical Pixel 8a via Wireless ADB)
**Command**:
```bash
JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home" \
  ./gradlew :app:connectedDebugAndroidTest --offline -q \
  -Pandroid.testInstrumentationRunnerArguments.class=com.andy.englishcoach.ui.learning.WordContextPracticeUiTest,com.andy.englishcoach.ui.learning.ContextualSpeakingUiTest
```
**Result**: **PASS** (Exit code 0).
- `WordContextPracticeUiTest`:
  - `wordExampleScreen_rendersRealWordHeaderSentenceAndFourActions`: PASS
  - `wordExampleScreen_darkMode_rendersSm2AndTranslationResultCards`: PASS
- `ContextualSpeakingUiTest`: PASS (no regressions).
