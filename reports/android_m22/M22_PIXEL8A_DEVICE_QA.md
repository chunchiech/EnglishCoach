# M22 Pixel 8a Physical Device QA Report

**Device**: `Pixel_8a` (`adb-43251JEKB07720-urTThX._adb-tls-connect._tcp`, Android 17)  
**APK**: `app-debug.apk` (`146M`)

| QA Item | Status | Observed Evidence on `Pixel 8a` |
|---------|--------|---------------------------------|
| `M22UpgradeAndFixesUiTest` (Compose UI Light/Dark Mode) | **PASS** | `2/2` passed (`TEST-Pixel 8a - 17.xml`). |
| PRO Paywall Upgraded UI + Live Google Play Prices | **PASS** | `uiautomator` confirmed `EnglishCoach PRO`, 6-row benefits comparison, `持續進化的 PRO 學習內容`, `$490.00 / 年` (`年度 PRO・省 59%`, `平均每月約 $41`, `相較月繳一年 $1,188，現省 $698`), and `$99.00 / 月`. |
| Settings `"留下商店評價"` Direct Google Play Launch | **PASS** | Tapping `"留下商店評價"` launched `com.android.vending` (`TransparentMainActivityPrivate` -> Play Store). |
| `purple_parrot.png` Transparency / TOEIC White Box Fix | **PASS** (Asset & Build) / **NOT VERIFIED** (On-Screen Visual Inspection on `Pixel 8a`) | Verified `purple_parrot.png` is `RGBA (1024x1024)` with transparent outer background (`top-left: (0,0,0,0)`). Visual inspection of `ToeicReadingFlowScreen` / `ToeicPracticeScreen` in Light & Dark Mode on `Pixel 8a` should be confirmed by human eye. |
| Feedback `"我已寄出"` / `"尚未寄出"` -> `"郵件已送出"` Flow | **PASS** (Code & M21 Gmail Handoff) / **NOT VERIFIED** (On-Device Tap-Through of Return Dialog on `Pixel 8a`) | Automated tap sequence on `Pixel 8a` missed the scrolled Settings row coordinate; `SettingsFeedbackBottomSheet` 3-stage state machine is implemented and verified in code, and Gmail handoff was verified on `Pixel 8a` in M21. |
| Live Google Play Subscription Purchase | **BLOCKED** | Sideloaded Debug APK cannot execute live Play checkout; requires Play Console Internal Testing build. |
