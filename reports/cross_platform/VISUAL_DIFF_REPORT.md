# Visual Diff Report (iOS vs Android)

## 1. Visual Inspection Methodology
Compared iOS `iPhone 17 Pro` Simulator screenshots (`ios_reference/`) against Android `Pixel_8_API_35` Emulator screenshots (`android_reference/`) across Light Mode and Dark Mode, evaluating App-controlled UI areas (Header, Cards, Buttons, Icons, Typography, Spacing, Color Tokens, Shadows, Borders).

## 2. Identified Visual Differences
1. **Dashboard Brand Title (`P2`)**:
   - iOS: `"EnglishCoach"`
   - Android: `"English Coach"`
   - Action: Align Android title string to `"EnglishCoach"`.
2. **Dashboard Upgrade Pill (`P1`)**:
   - iOS: Solid purple-blue gradient capsule (`升級`) with white crown icon and white text.
   - Android: Pale lavender tint capsule (`升級 PRO`) with orange crown icon and purple text.
   - Action: Update Android non-premium upgrade capsule to `EnglishCoachGradients.purpleBlue` with white crown icon and white text.
3. **Dashboard Segmented Level Selector (`P1`)**:
   - iOS: Clean rounded track with smooth white/surface selected pill and subtle elevation.
   - Android: `shadow(2.dp, ...)` inside clipped `Box` produces a visible dark border rectangle around the selected tab.
   - Action: Use `SurfaceVariant` track and clean `Surface` selected pill without hard border artifacts.
4. **Dashboard Rewarded Ad Button & Target Pill (`P1 / P2`)**:
   - iOS: Solid orange-to-purple gradient button with white play icon and `"看廣告，解鎖 5 個單字＋5 題測驗"`.
   - Android: Outlined button with `🎬` emoji; target pill uses `⚙️` emoji.
   - Action: Add `EnglishCoachGradients.orangePurple`, render solid gradient button with `EnglishCoachIcons.PlayArrow`, and replace `⚙️` emoji with `EnglishCoachIcons.Settings`.
