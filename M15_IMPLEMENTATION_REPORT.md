# M15 Word Example & Contextual Translation — Implementation Report

## 1. Summary
Ported iOS `WordContextPracticeSheet` (`EnglishCoach/Views/WordCardView.swift`) to Android Jetpack Compose as `WordContextPracticeScreen`, integrated directly into the Daily Learning vocabulary workflow (`DailyLearningScreen` + `DailyLearningViewModel`).

## 2. Modified & Added Android Files
- **Added** `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/learning/WordContextPracticeScreen.kt`
  - Implements `WordContextPracticeScreen`, `WordHeaderCard`, `ExampleSentenceCard`, `ActionButtonsGrid` (2×2 Grid), `TranslationErrorCard`, `Sm2ReviewDetailsCard`, and `TranslationComparisonCard`.
- **Modified** `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/speaking/ContextualSpeakingModels.kt`
  - Added `WordExampleContextUiState` holding sheet open state, `TranslationDirection`, translation loading/result/error state, and read-only SM-2 display fields.
- **Modified** `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/data/repository/DailyLearningRepository.kt`
  - Added read-only `getWordProgress(word: String): WordProgressEntity?` helper without creating or mutating SM-2 records.
- **Modified** `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/learning/DailyLearningViewModel.kt`
  - Added optional `translationService: TranslationService? = null` constructor/factory parameter (backwards-compatible).
  - Added `wordExampleState`, `currentlySpeakingText`, `openWordExampleSheet()`, `closeWordExampleSheet()`, `toggleWordExampleDirection()`, `toggleSpeakWordExampleSentence()`, `openSpeakingFromWordExample()`, `translateExampleSentence()`, and `toggleWordExampleReviewDetails()`.
- **Modified** `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/learning/DailyLearningScreen.kt`
  - Wired `"情境翻譯・口說練習"` on `WordCardView` back face to `viewModel.openWordExampleSheet()`, rendering `WordContextPracticeScreen` when `wordExampleState.isOpen && !speakingState.isPracticeOpen`.
- **Modified** `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/MainActivity.kt`
  - Passed shared `MlKitTranslationService` (`translationService`) into `DailyLearningViewModel`.
- **Added Tests**:
  - `Android/EnglishCoachAndroid/app/src/test/java/com/andy/englishcoach/ui/learning/WordExampleContextViewModelTest.kt`
  - `Android/EnglishCoachAndroid/app/src/androidTest/java/com/andy/englishcoach/ui/learning/WordContextPracticeUiTest.kt`

## 3. Safety & Scope Compliance
- iOS codebase (`EnglishCoach/`, `EnglishCoach.xcodeproj`, `EnglishCoachTests/`): **unmodified (read-only)**.
- Protected Android files (Billing, AdMob, Premium entitlement, Room Schema v6, `app/build.gradle.kts`, M13 OCR): **unmodified**.
- No `git reset`, `git clean`, `git rebase`, `git commit`, `git push`, or Release AAB build executed.
