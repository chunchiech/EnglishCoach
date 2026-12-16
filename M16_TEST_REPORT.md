# M16 — Photo & Screenshot Translation Test Report

## 1. Unit Tests
**Command**:
```bash
JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home" \
  ./gradlew :app:testDebugUnitTest --offline -q --tests "com.andy.englishcoach.phototranslation.*"
```
**Result**: **PASS** (Exit code 0).

## 2. Debug Build
**Command**:
```bash
JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home" \
  ./gradlew :app:assembleDebug --offline -q
```
**Result**: **PASS** (Exit code 0; `app-debug.apk` size: `146M`).

## 3. Compose UI Tests (`Pixel_8_API_35` Emulator)
**Command**:
```bash
ANDROID_SERIAL=emulator-5554 JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home" \
  ./gradlew :app:connectedDebugAndroidTest --offline -q \
  -Pandroid.testInstrumentationRunnerArguments.class=com.andy.englishcoach.ui.phototranslation.PhotoTranslationUiTest,com.andy.englishcoach.ui.M9ParityUiTest
```
**Result**: **PASS** (29s, Exit code 0).
- `PhotoTranslationUiTest`: 6/6 tests passed (Dashboard 3 Translation Tool cards, Empty state with header/direction/quota/picker, OCR loading, translating preview, multi-block success, error & retry).
- `M9ParityUiTest`: PASS (no regressions).
