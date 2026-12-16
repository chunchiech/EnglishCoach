# M10 Remaining Gaps & Status Classification

> 本文件嚴格區分「已完整移植」、「已部分移植」、「尚未移植」、「受平台限制無法完全一致」與「尚待人工驗收」，絕不將部分完成宣稱為完整移植。

---

## 1. 已完整移植（Full Parity）
- **SM-2 Spaced Repetition (`SM2Engine.kt`)**：數學公式、品質分數 (`4`/`1`) 與區間上限 (`[1, 36500]`) 與 iOS 100% 一致。
- **Notification / Reminder (`DailyReminderScheduler.kt`, `DailyReminderReceiver.kt`)**：19:00 預設時間、台北時區、權限檢查與提醒文案完整對齊。
- **Study Streak (`StudyStreakManager.kt`)**：已於 Daily Quiz、Smart Review、TOEIC Listening、TOEIC Reading 與 Celebration 全數接線記錄。
- **Announcement Center (`AnnouncementManager.kt`, `AnnouncementCenterScreen.kt`)**：分類篩選、全部已讀、已讀持久化及聖誕置頂公告 `christmas_share_2026` 均已對齊。
- **Christmas Gift Campaign (`ChristmasThemeManager.kt`, `ChristmasShareUnlockDialog.kt`, `ChristmasGiftUnlockSuccessScreen.kt`)**：12/1–12/31 台北時區啟用、行銷文案常數、分享永久解鎖閱讀與慶祝頁完整對齊。
- **Vocabulary Library & Personal Saved Words (`LibraryScreen.kt`, `PersonalSavedWordsScreen.kt`, `SavedWordsStore.kt`)**：3,600 字搜尋、`id > 300` PRO 鎖定、個人收藏新增／刪除與獨立 SM-2 閃卡複習已實作。
- **TOEIC Reading Tutorial (`ToeicReadingFlowScreen.kt`)**：首次 7 步免費導讀與工具列「導讀」入口已補齊。

---

## 2. 已部分移植（Partial Parity）
- **Dashboard / Home**：已補齊目標分級 Paywall 閘門、獨立單字卡進度、首頁廣告按鈕、聖誕賀卡與功能捷徑；尚有 `WordContextPractice` 直接彈窗（Android 導向單字學習內頁口說）與「TOEIC 學習中心」獨立 Hub 頁未拆出（Android 採直接進入 Listening / Reading 雙卡）。
- **Contextual Speaking**：Android 已領先具備 LCS + F1 比對引擎，並補齊雙向語系切換、「翻譯這句」與「SM-2 記憶狀態」展開卡；尚缺自動讀取實際 Room `WordProgressEntity` 之即時 EF/Interval 數值（目前顯示預設初始值）及前置 `TranslationPrivacyConsentDialog` 彈窗觸發。
- **Photo / Screenshot Translation**：已補齊 `PhotoTranslationUsageManager` 配額管理，且既有 `SafePhotoImageLoader` 與 ML Kit Latin OCR 運作正常；尚缺 **中文（繁中→英）雙向 OCR 辨識與切換**、**PhotoTranslationViewModel 實際綁定 `PhotoTranslationUsageManager` 扣額與廣告 UI**、**段落／全文對照切換**、**偵測單字點擊收藏（`DetectedWordDetailSheet`）** 與 **圖片雙指縮放預覽**。
- **TOEIC Listening Part 1–4**：已補齊 `ToeicListeningWrongStore` 錯題獨立記錄；Hub 靜態題數標籤、`QuotaBanner` 按鈕上限及「模擬測驗模式（延後交卷）」／「Listening 錯題複習專用 UI」尚待進一步補齊。
- **TOEIC Reading Wrong Review**：`ToeicReadingViewModel.startWrongAnswerReview(partFilter)` 已支援 Part 篩選，但 UI 尚未顯示 `全部 / Part 5 / Part 6 / Part 7` 篩選膠囊。
- **品牌吉祥物「波波」**：已建立 `PurpleParrotCompanion` 元件（使用 `R.drawable.purple_parrot`），但尚未全面嵌入至每一個子頁面（如 Smart Review、TOEIC Reading、Translation 空狀態），且慶祝頁聖誕波波未繪製動態聖誕帽／圍巾／眨眼特效。
- **Dark Mode**：`Theme.kt` 已解除 `darkTheme = false` 鎖定並支援跟隨系統，但多數舊有 Compose 畫面仍直接引用 `EnglishCoachColors.Background` / `Surface` / `TextPrimary` 固定淺色常數，尚待逐頁遷移至 `MaterialTheme.colorScheme.*`。

---

## 3. 尚未移植（Not Yet Implemented）
- **GentleRecommendationManager**：各練習單元完成後的「溫和 PRO 推薦卡」（每日／每單元限一次）。
- **Settings 任意時間 TimePicker**：目前維持 4 個預設提醒時段選項，尚未改為任意時分選擇器。
- **Announcement Detail 圖片橫幅**：公告詳情頁尚未渲染 `imageAssetName` 活動橫幅圖片。

---

## 4. 受平台限制無法完全一致（Platform Differences）
- **StoreKit 2 vs Google Play Billing**：Android 價格與訂閱狀態嚴格由 Google Play `ProductDetails.localizedPrice` 與受保護的 `GooglePlayBillingRepository` 管理，不使用 iOS 寫死的 `NT$` fallback 字串。
- **Apple Translation vs Google ML Kit**：Android 採用 ML Kit 裝置端翻譯＋`ChineseConverter` 繁簡轉換；iOS 採用 Apple Translation Framework。
- **Voice Translation 獎勵額度跨日**：Android `VoiceTranslationUsageManager` 依既有單元測試規格於每日台北時間午夜重設（不跨日保留未使用 bonus），iOS 則跨日保留。
- **TOEIC Reading Timed Exam**：Android 領先實作 15 分鐘混合／分部限時模擬測驗（iOS 無倒數計時）。

---

## 5. 尚待人工／實機驗收（Pending Manual / Device QA）
- 實體 **Pixel 8a** 上之麥克風語音辨識、實體相機拍照 OCR、TTS 連續播放與背景切換實測、Google Play 測試訂閱流程，以及系統深色模式實機視覺檢查。
