# M15 Word Example & Contextual Translation — iOS-to-Android Parity Matrix

**Source of Truth (iOS Read-Only)**: `EnglishCoach/Views/WordCardView.swift` (`WordContextPracticeSheet`, lines 288–981)
**Android Target**: `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/learning/WordContextPracticeScreen.kt`, `DailyLearningScreen.kt`, `DailyLearningViewModel.kt`, `ContextualSpeakingModels.kt`

| # | UI / Functional Element | iOS Reference (`WordCardView.swift`) | Android Implementation (M15) | Status |
|---|---|---|---|---|
| 1 | Navigation Header | `.navigationTitle("單字例句・情境翻譯")`, `.inline`, trailing `"完成"` purple bold button | `CenterAlignedTopAppBar` `"單字例句・情境翻譯"`, trailing `"完成"` `EnglishCoachColors.Purple` bold 16sp | Verified |
| 2 | Background & Card Shape | `Color(.systemGroupedBackground)` + `Color(.secondarySystemGroupedBackground)` 16pt rounded cards | `EnglishCoachColors.Background` (`#F2F2F7` Light / `#000000` Dark) + `EnglishCoachColors.Surface` (`16.dp` rounded cards) | Verified |
| 3 | Word Header Card | `word.word` (26pt bold), `word.phonetic` (14pt serif purple pill), `word.partOfSpeech` (12pt grey pill), `word.translation` (18pt), right circular purple speaker button | `WordHeaderCard`: real `word.word`, `word.phonetic`, `word.partOfSpeech`, `word.translation`, right `40.dp` purple circular speaker button | Verified |
| 4 | Example Sentence Card | `🇺🇸 英文例句` / `🇹🇼 中文句意` + `英 ➔ 中` / `中 ➔ 英` toggle pill, primary sentence, `Divider()`, `🇹🇼 繁中翻譯` / `🇺🇸 英文譯文`, secondary sentence | `ExampleSentenceCard`: identical headers, flags, direction toggle pill (`word_example_direction_toggle`), `HorizontalDivider`, and real bidirectional sentence swap | Verified |
| 5 | Action 1: 聆聽例句 | Purple solid button (`聆聽例句` / `朗讀中...`), `SoundPlayer.speakSentence` with active sentence | `EnglishCoachColors.Purple` button (`word_example_listen_button`), calls `TtsManager.speakManuallyExample(sentence, locale)` (`Locale.US` / `Locale.TAIWAN`) | Verified |
| 6 | Action 2: 開始口說練習 | Indigo solid button, SpeechRecognizer flow | `EnglishCoachColors.Indigo` button (`word_example_speaking_button`), navigates to existing `ContextualSpeakingPracticeContent` with current `word`, `direction`, and `targetSentence` | Verified |
| 7 | Action 3: 翻譯這句 | Light purple tinted button, displays translation result | `EnglishCoachColors.Purple.copy(alpha = 0.12f)` button (`word_example_translate_button`), calls real `TranslationService.translate(...)` (`MlKitTranslationService`), shows loading, result card with copy, and error retry card | Verified |
| 8 | Action 4: 複習這個單字 | Light orange tinted button, toggles SM-2 details card without mutating SM-2 records | `EnglishCoachColors.Orange.copy(alpha = 0.12f)` button (`word_example_review_button`), reads `WordProgressDao.getProgress(word)` read-only, displays `EF`, `複習間隔`, `連續正確`, `下次複習日`, and `"前往智慧複習中心"` | Verified |
| 9 | Light Mode & Dark Mode | System semantic colors | `EnglishCoachAndroidTheme` Light & Dark semantic tokens | Verified |
| 10 | Formal Vector Icons | SF Symbols (`speaker.wave.2.fill`, `mic.fill`, `arrow.triangle.swap`, `book.closed.fill`, `doc.on.doc`) | `EnglishCoachIcons` Material vector icons (no emoji used for functional icons; flags kept only in sentence headers) | Verified |
