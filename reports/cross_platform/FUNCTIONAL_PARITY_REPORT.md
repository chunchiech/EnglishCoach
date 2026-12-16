# Cross-Platform Functional Parity Report

## 1. Core Learning & Interactive Flows Verified
| Flow | Implementation & Verification | Status |
|---|---|---|
| **Onboarding → Dashboard** | 4-step personalized onboarding (`Placement` / `Target` / `Scenarios` / `Notification`) completes cleanly into Dashboard on Pixel 8a | Verified |
| **Dashboard Level Switch & CTA** | `550+ 基礎` / `750+ 進階` / `860+ 金證` segmented selector, daily progress ring, `開始今日練習`, and rewarded ad CTA | Verified |
| **Daily Learning & 3D Word Card** | `WordCardView` 3D flip, TTS word pronunciation, TTS example playback, `"情境翻譯・口說練習"` entry | Verified |
| **Word Example & Contextual Translation (M15)** | Real word/phonetic/POS/meaning, bidirectional `英 ➔ 中` / `中 ➔ 英` switch, `TtsManager.speakManuallyExample` (`en-US` / `zh-TW`), real `MlKitTranslationService` translation + error retry, read-only SM-2 status, `"完成"` return | Verified |
| **Contextual Speaking Practice** | Reuses `ContextualSpeakingPracticeContent` + `AndroidSpeechRecognizerManager` + `SpeakingTextComparisonEngine` | Verified |
| **Smart Review Center** | `ReviewCenterScreen` displays due SM-2 words without data loss or duplicate records | Verified |

## 2. Preserved Protections
- **iOS Source Code**: 0 files modified.
- **Billing / IAP / AdMob / Room Schema v6 / Version Metadata**: 0 files modified.
- **SM-2 & User Progress**: Preserved intact; M15 SM-2 lookup is strictly read-only.
