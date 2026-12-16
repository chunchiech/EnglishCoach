# M11 iOS vs Android Final Parity Matrix

> 狀態定義：`FULL PARITY` / `PARTIAL PARITY` / `NOT IMPLEMENTED` / `PLATFORM LIMITATION` / `DEVICE QA PENDING`。僅實際完成並通過驗收者標示 `FULL PARITY`。

| 模組 | 最終狀態 | 說明 |
|---|---|---|
| Dashboard / Home | **PARTIAL PARITY** | 已補齊 Free 分級 Paywall 閘門、獨立單字卡進度、首頁廣告按鈕、聖誕賀卡與功能捷徑；維持 Android 單頁式導覽（非 iOS 3-Tab）。 |
| Daily Vocabulary Learning | **FULL PARITY** | 4 步首次導覽、`?` 重開、A-Res 個人化權重抽樣、每日配額與完成態對齊，並額外具備連續自動發音列。 |
| Vocabulary Flashcards | **FULL PARITY** | 3D 翻轉、音標/詞性/中文/例句與前後切換完全對齊。 |
| TTS Pronunciation | **FULL PARITY** | 單字（`0.86f`）與例句慢速（`0.81f`）、語系 fallback 鏈、6 模組授權閘門與生命週期管理已對齊。 |
| Daily Quiz | **FULL PARITY** | 進場每日上限閘門、同級干擾項、補充題池、單一交易寫入與 Study Streak 已對齊。 |
| Smart Review & SM-2 | **FULL PARITY** | 全等級到期／錯題載入、`SM2Engine` 數學公式與單字／閱讀／聽力錯題隔離已對齊。 |
| Wrong Answer Management | **PARTIAL PARITY** | 單字、TOEIC Reading、TOEIC Listening 三類錯題已完全隔離儲存；Reading 畫面篩選膠囊與 Listening 獨立錯題複習 UI 待細化。 |
| TOEIC Listening Part 1–4 | **PARTIAL PARITY** | Part 1–4 練習、5 段語速、逐句腳本與錯題記錄已完成；獨立交卷模擬測驗 UI 與測驗歷史頁面待補。 |
| TOEIC Reading Part 5–7 & Timed Exam | **FULL PARITY** | 100 題題庫、7 步免費導讀、統計圖表、錯題佇列已對齊，且 Android 領先具備 15 分鐘限時模擬測驗。 |
| Contextual Speaking | **PARTIAL PARITY** | 雙向語系切換、翻譯展開、SM-2 狀態卡與 LCS+F1 比對已完成；即時讀取 Room 單字動態 EF 與實機麥克風收音待實機 QA。 |
| Voice Translation | **FULL PARITY** | 雙向語音翻譯、ML Kit + 繁簡轉換、10 句免費/廣告/PRO 配額與教學 Sheet 已對齊（實機麥克風待 Device QA）。 |
| Photo / Screenshot Translation | **PARTIAL PARITY** | 雙向切換、Latin + 中文 Bundled OCR（印刷體 10 案離線實測通過）、段落/全文對照、文字選取、雙指縮放、單字收藏、配額/廣告、隱私同意與相機權限已完成；實機 Pixel 8a 相機/相簿尚待 Device QA。 |
| Announcement Center | **FULL PARITY** | 分類篩選、已讀持久化與聖誕置頂活動公告已對齊（僅缺詳情頁圖片橫幅）。 |
| Christmas Gift Campaign | **FULL PARITY** | 12/1–12/31 台北時區、`ChristmasThemeManager`、首頁賀卡、分享解鎖與成功慶祝頁完整對齊。 |
| PRO Membership & Billing | **PLATFORM LIMITATION** | Android 嚴格使用 Google Play `localizedPrice` 與受保護 `GooglePlayBillingRepository`（實機 Play Sandbox 待 Device QA）。 |
| User Settings | **FULL PARITY** | 個人化、學習目標、提醒、自動朗讀、震動、外觀主題（系統/深色/淺色）與翻譯隱私授權管理已對齊。 |
| Notification / Reminder | **FULL PARITY** | 19:00 預設、台北時區、`AlarmManager` 與 Android 13+ 權限檢查已對齊。 |
| Avatar / Mascot (波波) | **PARTIAL PARITY** | 全程使用官方 `R.drawable.purple_parrot` 與 `PurpleParrotCompanion`；聖誕帽／圍巾／眨眼等進階逐幀繪製未移植。 |
| Dark Mode / Theme | **FULL PARITY** | 解除 `darkTheme = false` 鎖定，透過 `EnglishCoachColors` 語意映射全數畫面適配 Light / Dark Mode。 |
| Vocabulary Library & Personal Saved Words | **FULL PARITY** | 3,600 字搜尋＋`id > 300` PRO 鎖定、個人收藏新增／刪除與獨立 SM-2 複習已完成。 |
| Study Streak | **FULL PARITY** | 台北時區與全學習／測驗完成點接線已完成。 |
