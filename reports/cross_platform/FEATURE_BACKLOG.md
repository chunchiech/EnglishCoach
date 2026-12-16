# EnglishCoach — Feature Backlog

**Rule**: Features enter this backlog only after iOS specification & design approval. Android must not start implementation until an approved spec exists in `cross_platform/specs/`.

| ID | Feature | Target Platform | Spec Status | Planned Release | Notes |
|---|---|---|---|---|---|
| FB-01 | Remaining Screen Dark Mode Parity Captures (`Daily Learning`, `Word Card`, `Quiz`, `Review`, `Voice Translation`, `Settings`) | Android (Read-Only Capture + Parity Check) | Pending | Next Maintenance | Complete `NOT VERIFIED` screenshot items from Round 2 audit |
| FB-02 | Dashboard `單字例句情境翻譯` Shortcut Direct-to-WordExample Parity | Android (`DashboardScreen.kt`) | Pending Owner Approval | Next Maintenance | Currently routes to `DailyLearning`; iOS `DashboardView.swift` L775 opens `WordContextPracticeSheet(firstWord)` directly |
