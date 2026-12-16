# M16 — Photo & Screenshot Translation iOS-to-Android Parity Matrix

**iOS Source of Truth (Read-Only)**:
- `EnglishCoach/Views/DashboardView.swift` (Lines 718–785: 英文翻譯工具區)
- `EnglishCoach/Views/ScreenshotTranslationView.swift` (Lines 775–1085: 照片與截圖翻譯主畫面)
- `EnglishCoach/Views/PhotoTranslationHistoryView.swift` (Lines 1–251: 歷史紀錄)
- `EnglishCoach/Utils/PhotoTranslationUsageManager.swift` (每日 10 次免費 + 廣告 +10 次 + PRO 無限)

**Android Target**:
- `DashboardScreen.kt`, `PhotoTranslationScreen.kt`, `PhotoTranslationViewModel.kt`, `PhotoTranslationModels.kt`

| # | Area / Element | iOS Reference | Android Current State (Pre-M16) | M16 Parity Action |
|---|---|---|---|---|
| 1 | **Dashboard Section Header** | `sparkles` icon + `"英文翻譯工具"` + `"口說・截圖・例句"` pill | Missing section header & pill | Add `"英文翻譯工具"` header with `EnglishCoachIcons.Sparkles` / `Star` and `"口說・截圖・例句"` purple pill |
| 2 | **Dashboard Card 1** | `"照片截圖即時翻譯"` + `"推薦"` badge + `"拍照或匯入截圖，快速辨識英文內容並翻譯成繁體中文，還能將重要單字加入複習。"` | `"照片翻譯"` + `"OCR"` badge + short 1-line subtitle | Align title, `"推薦"` badge, full description, purple-blue gradient circle icon, chevron |
| 3 | **Dashboard Card 2** | `"雙向語音即時翻譯"` + `"英文 ⇄ 繁體中文即時口說辨識、雙向翻譯與自然發音"` | `"雙向語音即時翻譯"` standalone card | Align inside Translation Tools section with indigo-purple gradient icon & matching layout |
| 4 | **Dashboard Card 3** | `"單字例句情境翻譯"` + `"今日單字商務職場例句・情境翻譯與口說練習"` | `"單字例句情境翻譯"` compact shortcut | Align inside Translation Tools section with teal-blue gradient icon & matching subtitle |
| 5 | **Photo Header** | Inline `"照片與截圖翻譯"`, left `"關閉"`, right history icon + `"PRO"` crown pill | `"照片翻譯"`, left back arrow, right history + `"EN→繁中 ⇄"` pill | Align to `CenterAlignedTopAppBar` `"照片與截圖翻譯"`, left `"關閉"`, right history icon + `"PRO"` crown pill (when non-PRO) |
| 6 | **Info / Direction / Quota Card** | White 16dp card: camera icon circle + `"照片與截圖翻譯"` + `"目前僅支援繁體中文與英文互相翻譯。其他語言暫不支援。"` + `"目前方向：..."` + `"自動偵測中"` + `"今日免費翻譯：X / 10"` + `"觀看廣告・增加 10 次"` | Separate compact quota bar, no info/direction card | Implement unified iOS-parity white rounded `headerCard` with direction toggle (`繁體中文 → 英文` / `英文 → 繁體中文`), `"自動偵測中"` badge, and `PhotoTranslationUsageManager` quota + `"觀看廣告・增加 10 次"` |
| 7 | **Empty Image Picker Box** | Purple-tinted dashed rounded border box (`photo.badge.plus`, `"選取或拍攝照片以開始翻譯"`, `"支援相機直接拍攝或相簿匯入..."`, side-by-side `"相機拍攝"` gradient + `"相簿選取"` outlined buttons) | Solid card with stacked `"從相簿選擇圖片"` + `"使用相機拍照"` | Implement dashed purple rounded border box with side-by-side `"相機拍攝"` (purple-indigo gradient) and `"相簿選取"` (purple tinted/outlined) buttons |
| 8 | **OCR & Translation** | Bilingual OCR + Translation + Edit + Copy + Speak + Detected Words + Smart Review | M13 Latin+Chinese bundled OCR + `MlKitTranslationService` + `ChineseConverter` + Zoom + Copy + Save Word | Preserve M13 OCR & ML Kit translation; ensure direction switch updates OCR/translation direction |
| 9 | **History View** | `"照片翻譯歷史紀錄"` + `"關閉"` + trash clear + list + tap row for detail sheet | `AlertDialog` `"翻譯歷史（僅文字）"` | Upgrade to iOS-parity History modal with row tap detail view, copy, single delete, clear all, and empty state (no Room Schema v6 changes) |
