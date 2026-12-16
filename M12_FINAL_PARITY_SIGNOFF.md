# M12 Final Parity Sign-Off

> 嚴格分類標準：`FULL PARITY`（實作與驗收均已通過）、`PARTIAL PARITY`、`NOT IMPLEMENTED`、`PLATFORM LIMITATION`、`DEVICE QA PENDING`。

| # | 模組 | 最終簽核分類 | 驗收依據與備註 |
|---|---|---|---|
| 1 | Dashboard / Home | **PARTIAL PARITY** | 目標分級 Paywall 閘門、獨立單字卡進度、首頁廣告按鈕、聖誕賀卡與捷徑均已透過 Cua GUI 驗收；採 Android 單頁式導覽（非 iOS 3-Tab）。 |
| 2 | Daily Vocabulary Learning | **FULL PARITY** | 4 步首次導覽、`?` 重開、A-Res 權重抽樣、每日配額與連續發音已通過 Unit + Cua GUI 驗收。 |
| 3 | Vocabulary Flashcards | **FULL PARITY** | 3D 翻轉、音標／詞性／中文／例句與前後切換已通過驗收。 |
| 4 | TTS Pronunciation | **FULL PARITY** | 單字 `0.86f` / 例句 `0.81f`、語系 fallback 與 6 模組授權閘門已通過 `TtsAuthorizationLifecycleTest`（實機音訊焦點列於 Device QA）。 |
| 5 | Daily Quiz | **FULL PARITY** | 進場上限閘門、補充題池、單一交易寫入與 Study Streak 已通過 `QuizRepositoryTest`（16 tests）。 |
| 6 | Smart Review & SM-2 | **FULL PARITY** | 全等級載入、`SM2Engine` 公式與錯題隔離已通過 `SM2EngineTest` & `ReviewRepositoryTest` & Cua GUI。 |
| 7 | Wrong Answer Management | **PARTIAL PARITY** | 單字、Reading、Listening 三類錯題已完全隔離；Reading 畫面 Part 篩選膠囊與 Listening 獨立錯題複習 UI 待補。 |
| 8 | TOEIC Listening Part 1–4 | **PARTIAL PARITY** | Part 1–4 練習、5 段語速、逐句腳本與 `ToeicListeningWrongStore` 已通過測試與 Cua GUI；獨立交卷模擬測驗 UI 待補。 |
| 9 | TOEIC Reading Part 5–7 & Timed Exam | **FULL PARITY** | 100 題題庫、7 步免費導讀、統計、錯題佇列與 15 分鐘限時模擬測驗已通過 `ToeicReadingSystemTest` (14) & `ToeicReadingUiTest`。 |
| 10 | Contextual Speaking | **PARTIAL PARITY** | 雙向切換、翻譯展開、SM-2 狀態卡與 LCS+F1 比對已通過 `ContextualSpeakingViewModelTest` (11) & Cua GUI；實機麥克風收音列於 **DEVICE QA PENDING**。 |
| 11 | Voice Translation | **DEVICE QA PENDING** | 邏輯、ML Kit 管線、配額與教學已通過 `VoiceTranslationTest` & Cua GUI；實機麥克風與語音辨識須於 Pixel 8a 驗收。 |
| 12 | Photo / Screenshot Translation | **PARTIAL PARITY** | Latin + 中文 Bundled OCR（10 案印刷體離線實測通過）、雙向切換、段落／全文切換、文字選取、雙指縮放、單字收藏、配額／廣告、隱私與相機權限已完成；實機相機／相簿列於 **DEVICE QA PENDING**。 |
| 13 | Announcement Center | **FULL PARITY** | 分類篩選、已讀持久化與聖誕置頂公告已通過 `AnnouncementManagerTest` (10) & `AnnouncementCenterUiTest` & Cua GUI。 |
| 14 | Christmas Gift Campaign | **FULL PARITY** | `ChristmasThemeManager`（12/1–12/31 台北時區）、首頁賀卡、分享解鎖與成功慶祝頁已通過 `M10ParityMigrationTest` & Cua GUI。 |
| 15 | PRO Membership & Billing | **PLATFORM LIMITATION** | 受保護 `GooglePlayBillingRepository` 通過 `GooglePlayBillingFoundationTest` (17)、`GooglePlayPurchaseLifecycleTest` (30) 等；實機 Play Sandbox 列於 **DEVICE QA PENDING**。 |
| 16 | User Settings | **FULL PARITY** | 個人化、學習目標、提醒、自動朗讀、震動、外觀主題與翻譯隱私授權管理已通過 `SettingsViewModelTest` (10) & Cua GUI。 |
| 17 | Notification / Reminder | **FULL PARITY** | 19:00 預設、台北時區、`AlarmManager` 與權限檢查已對齊。 |
| 18 | Avatar / Mascot (波波) | **PARTIAL PARITY** | 官方 `R.drawable.purple_parrot` 與 `PurpleParrotCompanion` 已通過 Cua GUI 驗收；進階逐幀聖誕帽／圍巾／眨眼特效未移植。 |
| 19 | Dark Mode / Theme | **FULL PARITY** | 全 App 畫面透過 `EnglishCoachColors` 語意色票適配 Light / Dark Mode，並經 14 張 Cua Driver 深色截圖逐張視覺驗收通過。 |
| 20 | Vocabulary Library & Saved Words | **FULL PARITY** | 3,600 字搜尋 + `id > 300` PRO 鎖定、個人收藏新增／刪除與獨立 SM-2 複習已通過 `M10ParityMigrationTest` & Cua GUI。 |
| 21 | Study Streak | **FULL PARITY** | 台北時區與全學習／測驗完成點接線已通過 `StudyStreakManagerTest`。 |
| 22 | GentleRecommendationManager | **NOT IMPLEMENTED** | 各練習單元完成後之溫和 PRO 推薦卡尚未移植。 |

---

## 最終簽核結論
- **Android 程式碼與自動化回歸**：**SIGNED OFF（584/584 Unit Tests PASS、42/42 Compose UI Tests PASS、Debug APK Build SUCCESS、Cua Driver Emulator GUI PASS）**。
- **實體設備與商店沙盒**：**DEVICE QA PENDING（待連接 Pixel 8a 依 `M12_DEVICE_QA_REPORT.md` 完成實機收音／相機／Play Sandbox 驗收）**。
- **Release AAB / 上架**：本階段依安全規則**未產生 Release AAB，未發布至 Google Play**。
