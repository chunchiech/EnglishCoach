# iOS Reference Report (Read-Only Baseline)

## 1. Reference Environment
- **Device**: `iPhone 17 Pro` Simulator (`AFC5E780-3E1B-49C0-9A1A-CC912914F945`)
- **Build**: `EnglishCoach` Scheme (`1.2.4`, Build `21`, Bundle ID `com.andy.EnglishCoach`)
- **Modification Policy**: Strictly read-only; zero Swift/SwiftUI source files or project settings modified.

## 2. Captured Reference Screenshots (`reports/cross_platform/ios_reference/`)
| File | Screen / State | Mode |
|---|---|---|
| `01_launch_light.png` | First-Launch Personalized Onboarding Sheet over Dashboard | Light |
| `01_launch_dark.png` | First-Launch Personalized Onboarding Sheet over Dashboard | Dark |
| `02_dashboard_light.png` | Dashboard (`EnglishCoach`, Level Segmented Control, Daily Practice Hero Card, Stats Grid, Tab Bar) | Light |
| `02_dashboard_dark.png` | Dashboard | Dark |
| `03_daily_learning_light.png` | Daily Learning Onboarding Guide (`EnglishCoach 學習指引`) | Light |
| `04_voice_translation_light.png` | Voice Translation (`即時語音翻譯`) | Light |
| `05_settings_light.png` | Settings (`設定`: Membership, Learning, Personalization, Support, Privacy & Data Management, About) | Light |

## 3. Source-Audited Reference Screens (`EnglishCoach/Views/`)
- **Dashboard**: `DashboardView.swift` — Greeting + `"EnglishCoach"` hero title, solid purple-blue gradient `"升級"` crown pill, clean segmented level selector, 110pt progress ring + `"每日練習"` stats + purple-blue `"開始今日練習"` CTA + orange-purple gradient `"看廣告，解鎖 5 個單字＋5 題測驗"` button.
- **Daily Learning & Word Card**: `DailyLearningView.swift` + `WordCardView.swift` — 380pt 3D flip card (`response: 0.5, dampingFraction: 0.75`), front (`38pt` word, `18pt` serif purple IPA pill, `13pt` POS chip, gradient speaker circle), back (meaning, example, `"情境翻譯・口說練習"` button).
- **Word Example & Contextual Translation**: `WordCardView.swift` (`WordContextPracticeSheet`, lines 288–981) — inline `"單字例句・情境翻譯"` title, trailing `"完成"` button, `wordHeaderCard`, `sentenceCard` (`🇺🇸 英文例句` / `🇹🇼 繁中翻譯` + `英 ➔ 中` toggle), 2×2 action grid (`聆聽例句`, `開始口說練習`, `翻譯這句`, `複習這個單字`), SM-2 details card, comparison card.
- **Quiz / Review / Settings / Paywall**: `QuizView.swift`, `ReviewView.swift`, `SettingsView.swift`, `PremiumView.swift`.
