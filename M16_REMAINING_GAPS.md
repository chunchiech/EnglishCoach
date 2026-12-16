# M16 — Remaining Gaps & Unverified Items

## 1. Items Not Verified in Emulator Run
- **Physical Camera Capture (`TakePicture`)**: Emulator does not replace physical camera hardware QA; real camera capture + ML Kit OCR on physical Pixel 8a remains **NOT VERIFIED** in this session (Pixel 8a screen was locked during `connectedDebugAndroidTest`).
- **Live AdMob Rewarded Ad Fill & Real Google Play Billing**: Protected monetization flows were not triggered with real ads/purchases (**NOT VERIFIED** on live network).
- **Dashboard `單字例句情境翻譯` Direct-to-Sheet Entry**: Currently routes to `DailyLearning`; aligning to open `WordContextPracticeScreen` directly for `todayWords.first` is tracked in `reports/cross_platform/FEATURE_BACKLOG.md` (`FB-02`).

## 2. Minor Visual Notes
- `docs/reference/` did not contain uploaded iOS screenshot files; visual parity was audited directly against iOS SwiftUI source (`DashboardView.swift`, `ScreenshotTranslationView.swift`, `PhotoTranslationHistoryView.swift`).
