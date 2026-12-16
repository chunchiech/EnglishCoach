# Android Comparison Report (Pre-Fix Baseline)

## 1. Test Environment
- **Emulator**: `Pixel_8_API_35` (`emulator-5554`)
- **Physical Device**: Pixel 8a (connected via wireless ADB)
- **App**: `com.andy.englishcoach` (`1.3.0`, `versionCode = 19`)

## 2. Captured Android Reference Screenshots (`reports/cross_platform/android_reference/`)
| File | Screen / State | Mode |
|---|---|---|
| `01_dashboard_light.png` | Dashboard (`English Coach`, Segmented Control, Daily Practice Card, Christmas Card, Stats) | Light |
| `01_dashboard_dark.png` | Dashboard | Dark |
| `02_settings_light.png` | Settings (`設定`) | Light |
| `03_daily_learning_light.png` | Daily Learning (`今日單字`, `village` front card) | Light |
| `04_word_card_back_light.png` | Word Card Back (`village`, example, `"情境翻譯・口說練習"`) | Light |
| `05_word_example_light.png` | Word Example & Contextual Translation (`單字例句・情境翻譯`, M15) | Light |
| `06_review_center_light.png` | Smart Review Center (`智慧複習中心`) | Light |

## 3. Key Observations
- **M15 Word Example & Contextual Translation**, **Daily Learning**, **Word Card**, **Review Center**, and **Settings** already achieve high structural and color-token parity with iOS in both Light Mode and Dark Mode.
- **Dashboard (`DashboardScreen.kt`)** shows 4 concrete visual parity gaps compared to `ios_reference/02_dashboard_light.png`:
  1. **P1 — Upgrade Pill**: Android uses a pale lavender tint with purple text instead of iOS's solid purple-blue gradient pill with white crown icon and white text.
  2. **P1 — Rewarded Ad CTA**: Android uses an outlined white button with orange text and `🎬` emoji instead of iOS's solid orange-to-purple gradient button with white play icon and white text.
  3. **P1 — Segmented Control**: Android's selected tab shadow/stroke renders a visible dark border box inside the track, whereas iOS uses a smooth pill without hard border artifacts.
  4. **P2 — Brand Title & Emoji**: Android displays `"English Coach"` (with space) instead of `"EnglishCoach"`, and uses `⚙️` emoji in `"⚙️ 調整每日學習量：10 題"` instead of a formal vector icon.
