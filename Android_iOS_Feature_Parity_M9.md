# EnglishCoach M9 — iOS / Android 跨平台功能一致性盤點報告 (Feature Parity Audit)

> **建立日期**：2026-12-03  
> **基準平台（唯讀參考）**：iOS (`/Users/andy/EnglishCoach/EnglishCoach/`, Xcode Project `EnglishCoach.xcodeproj`, v1.2.4 build 18)  
> **開發平台（唯一修改目標）**：Android (`/Users/andy/EnglishCoach/Android/EnglishCoachAndroid/`, `com.andy.englishcoach`, v1.3.0 versionCode 19, Room Schema v6)  
> **盤點方式**：直接逐檔閱讀 iOS Swift/SwiftUI 與 Android Kotlin/Jetpack Compose 實際原始碼、資料資產（CSV/JSON）及測試碼。

---

## 0. 保護區與平台約束聲明

以下高風險核心在 M9 階段**嚴格唯讀保護，禁止修改**：
- **iOS 全專案零修改**：不修改任何 `.swift`、`.json`、`.plist`、`.xcassets`、`EnglishCoach.xcodeproj`、`EnglishCoachTests`。
- **Android 版本與識別碼保留**：`applicationId = com.andy.englishcoach`、`versionName = 1.3.0`、`versionCode = 19`。
- **Room Database Schema 保留 v6**：不新增 Table/Column、不異動 Schema Migration。
- **Billing 核心保護（唯讀比對）**：`GooglePlayBillingRepository.kt`、`BillingRepository.kt`、`PremiumEntitlementProvider.kt`、`PremiumProduct.kt`、`GooglePlayProductDetailsMapper.kt`、商品 ID、購買/恢復流程與既定權益判斷。
- **AdMob 核心保護（唯讀比對）**：`AdManager.kt`、`AdConfiguration.kt`、`AdMobIdValidator.kt`、`DailyRewardQuotaManager.kt`。
- **資料資產保留**：TOEIC 3,600 單字 CSV、既有 SM-2 資料、TOEIC Reading 286 題 JSON、TOEIC Listening 102 題 JSON。

---

## 1. 狀態圖例與盤點總覽

| 狀態標記 | 定義 |
|---|---|
| `BOTH-PASS` | 雙平台功能邏輯與資料完整一致 |
| `ANDROID-PARTIAL` | Android 已實作部分功能，但存在差異、缺漏或缺陷 |
| `ANDROID-MISSING` | Android 尚未實作該項功能 |
| `IOS-PARTIAL` | iOS 本身僅部分完成（Android 或持平或領先；iOS 僅記錄不修改） |
| `DIFFERENT-BY-DESIGN` | 合理的平台或商業化設計差異 |
| `NEEDS-DEVICE-QA` | 需於 Pixel 8a 實體裝置驗證之系統整合/感測/權限/音訊行為 |

### 關鍵 P0 嚴重問題總覽（本階段優先修復）

| 編號 | 領域 | 問題摘要 | 影響程度 |
|---|---|---|---|
| **P0-1** | B. SM-2 | 單字卡 `onNextCard()` 先寫入 `rep=1, interval=1`，緊接著測驗答對直接跳到 `rep=2, interval=6`，跳過 Day-1 複習 | 資料正確性 |
| **P0-2** | B. Review | `ReviewRepository.commitReviewQuizSession()` 誤呼叫 `recordPracticeQuestions()`，免費智慧複習會污染每日學習額度並跳過今日單字/測驗 | 資料正確性 |
| **P0-3** | B. SM-2 | `SM2Engine.calculate()` 缺少 `isFinite()`、`max(1, interval)` 與 `[1, 36500]` 上限保護 | 資料安全 |
| **P0-4** | E / F | `AndroidManifest.xml` (`targetSdk=37`) 缺少 `<queries>` 宣告 `RecognitionService` 與 `TTS_SERVICE`，Android 11+ 實機可能回傳無語音辨識服務 | 實機功能失效 |
| **P0-5** | E. Speaking | `stopSpeakingRecording()` 立即失效 token 丟棄延遲到達的 `onResults()`；空白結果或 `ERROR_CLIENT` 會讓 UI 永久卡在 `LISTENING` | 功能失效 |
| **P0-6** | A. Daily | `DailyLearningScreen` 同時存在 `LaunchedEffect(isCompleted)` 與 `onCompleteSession`，直接跳過 `CompletionScreen`、可能雙重觸發 `onStartQuiz()` 且與非同步 DB 寫入競態 | 流程與競態 |
| **P0-7** | A / C / E / F | 共用 `TtsManager` 語速遭 TOEIC Listening 污染（停在 0.5x/1.5x）；TTS 與 `SpeechRecognizer` 互斥不足；`VoiceTranslation` 語音與 TTS 未於 `MainActivity.onStop()/onDestroy()` 停止；`VoiceTranslationViewModel.onCleared()` 誤關共用 `MlKitTranslationService` | 音訊互斥與洩漏 |
| **P0-8** | F. Voice | 手動停止錄音後同時立即翻譯與收集 `finalResult`，導致單句重複翻譯並扣 2 次額度 | 額度正確性 |
| **P0-9** | F / G | `MlKitTranslationService` 使用 `requireWifi()` 假設會拋錯，實務上在行動網路會無限等待 Wi-Fi 卡死且無 timeout | 實機卡死 |
| **P0-10** | G. Photo | `PhotoTranslationViewModel` 更新 State 後立即同步 `bitmap.recycle()`，Compose RenderThread 仍在繪製時會引發 `Canvas: trying to use a recycled bitmap` 崩潰 | 原生崩潰 |
| **P0-11** | C. Listening | `ToeicUsageManager` 在 Main Thread 執行 Room 查詢/寫入，被 `try/catch` 靜默吞掉 `IllegalStateException`，導致 Room 解鎖表在正式環境失效；且 Hub `QuotaBanner` 餘額漏計獎勵題數 | 資料持久化 |
| **P0-12** | D / G / I | `MainActivity` 未透過 `ViewModelProvider` 管理 ViewModel 且 `currentScreen` 用 `remember` 而非 `rememberSaveable`，旋轉/組態變更或相機返回重建會清除閱讀限時測驗、拍照 URI 與當前畫面 | 生命週期 |

---

## 2. 跨平台功能一致性矩陣 (Domains A–J)

### A. 每日單字學習 (Daily Learning)

| 功能項目 | iOS 狀態 | Android 狀態 | 標記 |
|---|---|---|---|
| A1. 每日學習目標（Free 10 / PRO 5–100 / BottomSheet） | `DailyPracticeManager.swift:8-18`, `DashboardView.swift:494-508` | `DailyTargetPolicy.kt:15-33`, `DailyTargetBottomSheet.kt:41-162` | `BOTH-PASS` |
| A2. TOEIC 3,600 單字 CSV 完整性 | `Resources/toeic_3600.csv` (3,600 筆, SHA1 一致) | `assets/toeic_3600.csv` (3,600 筆, SHA1 一致) | `BOTH-PASS` |
| A3. Basic / Advanced / Gold 分級隔離 | `DatabaseManager.swift:408-412` (Free 鎖 750+/860+) | `DailyLearningRepository.kt:182-187` (Free 可自由切換分級) | `DIFFERENT-BY-DESIGN` |
| A4. 情境加權抽題（A-Res 權重抽樣） | `DatabaseManager.swift:589-606`, `PersonalizedOnboardingPreferences.swift:221-299` | `DailyLearningRepository.kt:120-124` 僅按 `id ASC` 抽題，未使用情境設定 | `ANDROID-MISSING` |
| A5. 中文解釋、詞性、例句、音標 | `WordCardView.swift:90-250` | `WordCardView.kt:120-394` | `BOTH-PASS` |
| A6. 單字卡 3D 翻牌動畫與操作 | `WordCardView.swift:60-76` | `WordCardView.kt:60-116` | `BOTH-PASS` |
| A7. 發音、自動朗讀與 TTS 隔離 | `SoundPlayer.swift:239-268` (每句獨立 rate、播放狀態顯示) | `TtsManager.kt:137-151` 遭 Listening 語速污染；缺少播放中指示；Settings 無自動朗讀開關 | `ANDROID-PARTIAL` |
| A8. 收藏單字與字庫 (Library / Saved Words) | `LibraryView.swift`, `PersonalSavedWordsView.swift` (未掛載於主 Tab) | 未實作（且 Room v6 不可新增表） | `IOS-PARTIAL` |
| A9. 每日單字卡逐張進度與斷點續學 | `DailyPracticeManager.swift:332-347`, `DailyLearningView.swift:300` | 無逐張計數；Dashboard 以測驗數推估且退出重進回第 1 張 | `ANDROID-PARTIAL` |
| A10. 課後完成畫面、分級完成 CTA 與學習導引 | `DailyLearningView.swift:386-706` | 最後一張跳過 `CompletionScreen` (P0-6)；`TierCompletedScreen` 缺複習 CTA；缺初次導引 | `ANDROID-PARTIAL` |

### B. SM-2 智慧複習 (Smart Review)

| 功能項目 | iOS 狀態 | Android 狀態 | 標記 |
|---|---|---|---|
| B1. Easiness Factor / Interval / Rep / Next Review 數學公式 | `DatabaseManager.swift:912-989` (含 `isFinite`、`max(1,interval)`、`[1,36500]` 保護) | `SM2Engine.kt:41-98` 缺防禦性 clamp 與 `max(1,interval)` (P0-3) | `ANDROID-PARTIAL` |
| B2. 首次學習 → 首次測驗 SM-2 演進 | 單字卡不寫 `learned=1`，首測答對 `rep 0→1, interval=1` | 單字卡先寫 `rep=1, interval=1`，首測答對跳 `rep 1→2, interval=6` (P0-1) | `ANDROID-PARTIAL` |
| B3. 到期複習查詢與排序 | `DatabaseManager.swift:823-826` (跨全分級) | `VocabularyDao.kt:50-66` (依目前分級過濾) | `DIFFERENT-BY-DESIGN` |
| B4. 錯題與複習測驗紀錄（獨立額度） | `ReviewView.swift:402-414` 不扣每日額度 | `ReviewRepository.kt:331` 誤呼叫 `recordPracticeQuestions` 污染每日額度 (P0-2) | `ANDROID-PARTIAL` |
| B5. 每日測驗抽題洗牌與離頁停止 TTS | `QuizView.swift:434` 洗牌題序 | `QuizRepository.kt:87-140` 未洗牌；`QuizScreen` 未於 `onDispose` 停 TTS | `ANDROID-PARTIAL` |
| B6. 跨日資料保存與時區一致性 | Quota/Streak 用 `Asia/Taipei` | `DailyRewardQuotaManager` 用 `Asia/Taipei`，其餘用系統時區 + `Locale.getDefault()` | `ANDROID-PARTIAL` |

### C. TOEIC Listening Part 1–4

| 功能項目 | iOS 狀態 | Android 狀態 | 標記 |
|---|---|---|---|
| C1. 題庫與題型（102 題 + Part 1 25 張圖片） | `TOEICPart1..4Data.swift` + `part1_01..25.png` | `toeic_listening_102.json` + `drawable/part1_01..25.png` (100% 一致) | `BOTH-PASS` |
| C2. 學習模式定位 | 現行主流程為純聽力精讀（無測驗選項） | 現行主流程為題庫作答練習模式（含詳解） | `DIFFERENT-BY-DESIGN` |
| C3. 音訊播放、TTS 語速與即時切換 | 5 段語速 `[0.5,0.75,1.0,1.25,1.5]`，切換立即重播當句 | 亂序 `[0.8,1.0,1.2,0.5,1.5]`，切換不重播當句 | `ANDROID-PARTIAL` |
| C4. 多聲道男女聲（Part 3）與英美口音 | Part 3 區分男/女聲並支援 `en-US`/`en-GB` | 全程單一 `Locale.US` 預設語音，無男女聲區分 | `ANDROID-MISSING` |
| C5. 逐句重播、從頭重播與文字同步自動捲動 | 從頭重播按鈕、點句續播、高亮並自動捲動 | 無從頭重播按鈕、點句僅單句、無自動捲動 | `ANDROID-PARTIAL` |
| C6. Part 3/4 原文防劇透與選項格式 | 舊測驗模式作答後才顯示原文 | Part 3/4 作答前即露出全文；選項出現 `A` + `(A)` 重複前綴 | `ANDROID-PARTIAL` |
| C7. 作答紀錄、分數計算與歷史保存 | `TOEICTestHistoryManager` 保存完整作答對照 | `previousQuestion()` 可重複作答膨脹分數；`answersJson="{}"`；僅最後一題才存檔 | `ANDROID-PARTIAL` |
| C8. 錯題複習（聽力） | 雙方皆未提供聽力專屬錯題複習 | 未提供 | `BOTH-PASS` |
| C9. 聽力進度、解鎖持久化與額度顯示 | `TOEICListeningUsageManager` | Room 主執行緒查詢異常遭吞沒 (P0-11)；Hub 餘額漏計獎勵；廣告未就緒無提示；購 PRO 未刷新 | `ANDROID-PARTIAL` |
| C10. 音訊生命週期與互斥 | `AVAudioSession` 中斷處理 | `TtsManager.onStop` 未通知 `ToeicAudioPlayer`；`onCleared()` 釋放單例風險 | `NEEDS-DEVICE-QA` |

### D. TOEIC Reading Part 5–7

| 功能項目 | iOS 狀態 | Android 狀態 | 標記 |
|---|---|---|---|
| D1. 題庫數量與 JSON 內容（286 題） | `toeic_reading_bank.json` (286 題, SHA256 一致) | `toeic_reading_bank.json` (286 題, SHA256 一致) | `BOTH-PASS` |
| D2. Part 5 單句填空練習 | 恢復上次進度、題號跳轉、重置 | 額外有題型篩選；未恢復進度、缺題號跳轉、缺換題回頂 | `ANDROID-PARTIAL` |
| D3. Part 6 短文填空與文章脈絡 | `[131]` 當前空格高亮、文章收合、句子插入徽章 | 缺當前空格高亮、缺文章收合、缺單元完成標記 | `ANDROID-PARTIAL` |
| D4. Part 7 單篇/雙篇/三篇 | 單/雙/三篇切換、文章收合、多篇分頁、恢復進度 | 有篩選與多篇分頁；缺文章收合、單元完成標記、換題回頂 | `ANDROID-PARTIAL` |
| D5. 限時測驗模式與生命週期 | 僅無倒數 Test Mode | 完整倒數計時模擬考（含自動交卷、題號導覽、檢討）；但旋轉即遺失狀態 (P0-12) 且每次固定抽前 N 題 | `IOS-PARTIAL` |
| D6. 錯題佇列與複習流程 | 跨 Part + Part 篩選 + 空狀態 + 再複習剩餘 N 題 | 跨 Part + 複習中心入口；缺 Part 篩選、再複習按鈕、手動加入狀態回饋 | `ANDROID-PARTIAL` |
| D7. 詳解與選項翻譯 | 完整詳解 + 4 選項解析 | 完整詳解 + 選項內嵌中譯（Android 領先） | `BOTH-PASS` |
| D8. 弱點統計與歷史成績 | Part 7 單/雙/三篇正確率、Top 8 弱點含正確率、近 15 筆含模式/時間 | 缺 Part 7 分組統計、Top 5 僅錯題數、近 10 筆無模式/時間 | `ANDROID-PARTIAL` |
| D9. 閱讀導讀與完成頁 | 7 步驟導讀頁、完整完成選擇頁 | 缺導讀頁；完成頁 `correctCount/answeredCount` 與 `scorePercentage` 分母不一致 | `ANDROID-PARTIAL` |

### E. Contextual Speaking (情境口說練習)

| 功能項目 | iOS 狀態 | Android 狀態 | 標記 |
|---|---|---|---|
| E1. 語音辨識引擎與即時音量 | `SFSpeechRecognizer` + 5 秒靜音超時 + 即時音量條 | 缺 `<queries>` (P0-4)、停止錄音丟失 `onResults` (P0-5)、未繪製音量條 | `ANDROID-PARTIAL` |
| E2. TTS 與語音辨識互斥 | 序列化 `AVAudioSession` 並等待 TTS 結束 | 開啟口說未停卡片 TTS；共用語速污染 (P0-7) | `NEEDS-DEVICE-QA` |
| E3. 相似度計算與回饋 | 僅顯示原始辨識文字 | LCS 詞對齊 + Dice/F1 相似度 + 漏字膠囊（Android 領先） | `IOS-PARTIAL` |
| E4. 麥克風權限與設定導引 | 拒絕後顯示「前往設定」按鈕 | 拒絕後僅顯示文字，缺「前往系統設定」按鈕 | `ANDROID-PARTIAL` |
| E5. 入口與背景生命週期 | 每日學習 + 複習單字卡 + 首頁入口；`onDisappear` 清理 | 僅每日學習入口；`ON_STOP`/`onDispose` 清理完整 | `ANDROID-PARTIAL` |

### F. Voice Translation (語音翻譯)

| 功能項目 | iOS 狀態 | Android 狀態 | 標記 |
|---|---|---|---|
| F1. 雙向語音翻譯與語言切換 | `zh-TW <-> en-US` 互換、取消舊請求 | 完整對應 | `BOTH-PASS` |
| F2. 語音輸入、音量波形與停止競態 | 5 秒靜音超時 + 9 柱波形 | 缺 `<queries>` (P0-4)、無波形顯示、手動停止重複翻譯扣 2 次額度 (P0-8) | `ANDROID-PARTIAL` |
| F3. 翻譯引擎、繁中轉換與模型下載 | Apple Translation（原生繁中）+ 12 秒超時 + 缺模型橫幅 | ML Kit 17.0.3 + 靜態字典缺常見字；`requireWifi()` 行動網路卡死 (P0-9)；缺超時 | `ANDROID-PARTIAL` |
| F4. 原文與譯文 TTS 播放及互斥 | 原文 + 譯文雙朗讀、播放/停止切換 | 缺「朗讀原文」按鈕、`_isSpeaking` 無效、`speakTranslation` 未停麥克風、`onStop/onDestroy` 未停止 (P0-7) | `ANDROID-PARTIAL` |
| F5. 每日免費額度與獎勵跨日 | 10 次/日 + 獎勵 10 次（獎勵跨日保留） | 10 次/日 + 獎勵 10 次（跨日歸零 + `Locale.getDefault()` 風險） | `ANDROID-PARTIAL` |
| F6. 隱私同意聲明與使用教學 | 強制隱私同意書 + 設定撤銷 + 5 步驟教學 | 有完整 5 步驟教學；缺隱私同意書與設定頁撤銷 | `ANDROID-PARTIAL` |

### G. Photo / Screenshot Translation (拍照/截圖翻譯)

| 功能項目 | iOS 狀態 | Android 狀態 | 標記 |
|---|---|---|---|
| G1. 相簿與相機擷取 | `PhotosPicker` + `UIImagePickerController` | `PickVisualMedia` + `TakePicture`；旋轉/重建遺失 `pendingCameraUri` (P0-12) | `NEEDS-DEVICE-QA` |
| G2. OCR 與雙向語言辨識 | Apple Vision（中英多語）+ 自動偵測 + 手動互換 | ML Kit Latin OCR（僅英翻中），缺中文 OCR 與方向互換 | `ANDROID-PARTIAL` |
| G3. ML Kit 翻譯與繁體中文轉換 | Apple Translation + 12 秒超時 | 共用 ML Kit（受 P0-9 `requireWifi()` 卡死與字典缺字影響） | `ANDROID-PARTIAL` |
| G4. 圖片縮放、EXIF 與記憶體安全 | 2048px 降採樣 | 1600px + EXIF 校正優秀，但同步 `bitmap.recycle()` 導致 RenderThread 崩潰 (P0-10) | `ANDROID-PARTIAL` |
| G5. 隱私與暫存檔清除 | 記憶體處理 | `PhotoTempFileManager` 清除機制嚴謹；缺隱私同意視窗 | `BOTH-PASS` |
| G6. TTS 朗讀、編輯原文與雜訊過濾 | 全文/逐段 TTS、編輯原文、雜訊過濾、完整/對照模式 | 缺 TTS 朗讀、缺編輯原文、缺雜訊過濾、缺完整雙語複製 | `ANDROID-PARTIAL` |
| G7. 翻譯歷史與單字擷取收藏 | 文字歷史紀錄 + Phase 14 單字擷取 | 尚未實作（Room v6 保護，歷史可改用輕量偏好/JSON） | `ANDROID-MISSING` |
| G8. 每日額度與 PRO 權益 | 10 次/日 + 獎勵廣告 + PRO 無限 | 目前完全免費無限（`PaywallPresentationModel` 已如實標示） | `DIFFERENT-BY-DESIGN` |

### H. Announcement Center (公告中心)

| 功能項目 | iOS 狀態 | Android 狀態 | 標記 |
|---|---|---|---|
| H1. 公告分類、排序與置頂 | 5 類 + `isPinned` → `publishedAt` → `id` | 完整一致 | `BOTH-PASS` |
| H2. 新公告紅點/未讀數與持久化 | `AnnouncementManager` + 已讀儲存 | 完整一致 | `BOTH-PASS` |
| H3. 有效期限與時間窗口過濾 | `Asia/Taipei` 期限過濾與詳情徽章 | 完整一致 | `BOTH-PASS` |
| H4. CTA 導航與公告內容時效性 | 支援拍照翻譯、閱讀、聽力等 CTA | 仍留有過期「照片截圖翻譯（即將推出）」且 `cta=null`，缺 `PHOTO_TRANSLATION`/`TOEIC_READING` 路由 | `ANDROID-PARTIAL` |
| H5. 公告詳情圖片橫幅 | 支援 `imageAssetName` | Model 有 `imageResName` 但 UI 未繪製 | `ANDROID-MISSING` |

### I. Dashboard / Learning Analytics / Settings / Onboarding

| 功能項目 | iOS 狀態 | Android 狀態 | 標記 |
|---|---|---|---|
| I1. 導覽架構 | 3 Tab (`TabView`) | 單一 Dashboard 中樞（`currentScreen` 未 `rememberSaveable`） | `DIFFERENT-BY-DESIGN` |
| I2. 首頁學習進度環與每日目標 | 進度環 + 單字/測驗/口說進度 + PRO 入口膠囊 + 廣告獎勵按鈕 | 進度環完整；頂部皇冠徽章不可點；未顯示獎勵後上限 (`15`) 與完成推薦卡 | `ANDROID-PARTIAL` |
| I3. 連續學習天數 (Study Streak) | `StudyStreakManager` (`Asia/Taipei`) + 首頁 2×2 統計卡 + 慶祝頁徽章 | 未實作 | `ANDROID-MISSING` |
| I4. 慶祝頁與完成後跨模組推薦 | 連續天數 + 聽力/閱讀推薦卡 + 紫鸚鵡 | 缺連續天數與聽力/閱讀推薦卡 | `ANDROID-PARTIAL` |
| I5. 深淺色模式 (Dark / Light Mode) | 語意系統色自動適配 | `Theme.kt` 隨系統切換 Dark Scheme 與白色狀態列，但各頁面硬編碼淺色常數，造成深色模式下狀態列字不可見 | `ANDROID-PARTIAL` |
| I6. 設定頁功能完整性 | 震動開關、意見回饋、恢復購買、系統設定、隱私資料管理、任意時間提醒 | `haptic`/`autoSpeak` 已寫於 VM 卻未顯示 UI；缺意見回饋入口（元件已存在）、缺恢復購買捷徑、提醒文字錯誤且缺 Android 13+ 權限請求與開機重排 | `ANDROID-PARTIAL` |
| I7. 新手引導與 20 題程度測驗 | 20 題測驗 + 分級判定 + 6 情境 + 提醒 | 20 題與演算法完全一致 | `BOTH-PASS` |

### J. Monetization（高風險保護區 — 僅唯讀盤點，M9 不修改核心）

| 功能項目 | iOS 狀態 | Android 狀態 | 標記 |
|---|---|---|---|
| J1. 月訂閱 / 年訂閱 / Lifetime 歷史恢復 | StoreKit 2（月/年 + 舊 Lifetime 優先恢復） | Google Play Billing 9.1.0（月/年 + 舊 Lifetime 優先恢復，含升降級 `SubscriptionUpdateParams`） | `BOTH-PASS` *(保護區)* |
| J2. Paywall 顯示與合規性 | 含 fallback 價格與預選方案 | 嚴格使用 Play `localizedPrice`、不預選方案（更符合 Play 政策）；僅比較表漏列已上線的 TOEIC 閱讀 | `DIFFERENT-BY-DESIGN` *(核心保護)* |
| J3. 各模組 Free/PRO 額度 | 750+/860+ 需 PRO；聽力全區 1/日；照片 10/日 | 750+/860+ 免費；聽力每 Part 1/日；照片與閱讀全免費 | `DIFFERENT-BY-DESIGN` *(唯讀觀察)* |
| J4. 會員管理與 Restore Purchases | Paywall + Settings 皆可直接恢復購買 | Paywall 內完整支援；Settings 缺快捷列（僅 UI 呼叫既有 callback） | `ANDROID-PARTIAL` |
| J5. AdMob Rewarded Ads 與 UMP | UMP 同意管理 + 僅 Rewarded Ads（停用插頁） | AdMob 23.6.0 Fail-open + PRO 免廣告；無 UMP SDK（屬保護區，列入後續評估） | `ANDROID-PARTIAL` *(保護區)* |

---

## 3. 差異詳細分析與修復計畫

### P0 模組（資料正確性、生命週期安全、音訊/語音互斥）

#### 1. SM-2 與複習額度正確性（Domain A & B）
- **iOS 位置**：`EnglishCoach/Views/DailyLearningView.swift:479-500`、`EnglishCoach/Database/DatabaseManager.swift:728-772, 912-989`、`EnglishCoach/Views/ReviewView.swift:402-414`
- **Android 位置**：`DailyLearningViewModel.kt:307-309`、`WordProgressDao.kt:45-68`、`ReviewRepository.kt:331`、`SM2Engine.kt:41-98`
- **功能差異**：
  1. Android 翻卡時先將單字寫成 `rep=1, interval=1`，隨後測驗答對立刻跳為 `rep=2, interval=6`，跳過第 1 天複習。
  2. `ReviewRepository.commitReviewQuizSession()` 寫入 `recordPracticeQuestions()`，導致做免費智慧複習會耗盡今日學習額度。
  3. `SM2Engine` 缺 `isFinite()`、`max(1, interval)` 與 `[1, 36500]` 保護。
- **對使用者影響**：新單字 6 天後才首次複習影響記憶曲線；先複習錯題會導致當天無法學習新單字。
- **修復方案**：
  - 保留 `markWordAsLearned()` 相容性但寫入 `intervalDays = 0, repetitionCount = 0`（或僅於測驗結算進入 `rep=1, interval=1`），確保首次測驗答對精確落於 `rep=1, interval=1`。
  - 移除 `ReviewRepository.commitReviewQuizSession()` 中 `preferences.recordPracticeQuestions()` 呼叫，確保複習中心與每日學習額度完全隔離。
  - 在 `SM2Engine.calculate()` 補齊與 iOS 完全一致的 `isFinite()`、`maxOf(1, interval)`、`coerceIn(1, 36500)` 與 `repCount.coerceIn(0, 10000)` 防禦。
- **修改風險**：低（不改 Room Schema v6，僅修正業務與純數學邏輯）。
- **測試方式**：新增/更新 `SM2EngineTest`、`DailyLearningRepositoryTest`、`ReviewRepositoryTest` 與整合流程測試。

#### 2. 每日學習完成流程與共用 TTS 語速/互斥保護（Domain A & E）
- **iOS 位置**：`DailyLearningView.swift:491-587`、`SoundPlayer.swift:239-268`
- **Android 位置**：`DailyLearningScreen.kt:127-133, 239-259`、`DailyLearningViewModel.kt:287-367`、`TtsManager.kt:137-228`、`QuizScreen.kt`、`ReviewCenterScreen.kt`
- **功能差異**：最後一張卡跳過 `CompletionScreen` 並競態觸發兩次測驗；TOEIC Listening 改變 `TtsManager` 語速後污染全 App 單字發音；翻回正面、換頁或離開測驗/複習頁未停止 TTS。
- **對使用者影響**：看不到完成畫面與獎勵按鈕、測驗可能重複初始化、單字發音忽快忽慢、切換頁面聲音不停。
- **修復方案**：
  - `DailyLearningViewModel.onNextCard()` 先停 TTS、在 IO 完成進度持久化後再設 `isCompleted = true`；移除 `DailyLearningScreen` 重複跳轉，保留 `CompletionScreen` 明確按鈕（或確保不重複觸發）。
  - 為 `TtsManager.speak()`/`speakWithCallbacks()` 支援單次 `speechRate: Float = 1.0f` 與 `onStop` 回呼，避免跨模組語速殘留並同步通知 `ToeicAudioPlayer`。
  - 補齊 `WordCard` 翻回正面、切換卡片、開啟/關閉口說、離開 `QuizScreen`/`ReviewCenterScreen` 停止 TTS。
- **修改風險**：低。
- **測試方式**：單元測試驗證 Listening 改速後單字發音仍為 `1.0f`、卡片與口說切換停止 TTS、`CompletionScreen` 正確呈現。

#### 3. 語音辨識、TTS 互斥、ML Kit 下載與 Bitmap 安全（Domain E, F, G）
- **iOS 位置**：`SpeechRecognizerManager.swift:218-505`、`TranslationService.swift:95-401`、`VoiceTranslationView.swift:462-480`、`ScreenshotOCRService.swift:293-322`
- **Android 位置**：`AndroidManifest.xml`、`AndroidSpeechRecognizerManager.kt`、`DailyLearningViewModel.kt:499-519`、`VoiceTranslationViewModel.kt:114-374`、`MlKitTranslationService.kt:89-126`、`PhotoTranslationViewModel.kt:144-451`、`MainActivity.kt:213-232, 773-796`
- **功能差異**：缺 `<queries>`；手動停錄在 Contextual Speaking 丟失最終結果或卡死 `LISTENING`、在 Voice Translation 造成重複翻譯扣 2 次額度；`MlKitTranslationService` 行動網路 `requireWifi()` 無限卡死；`PhotoTranslationViewModel` 同步 `bitmap.recycle()` 引發 RenderThread 崩潰；`MainActivity.onStop()/onDestroy()` 未清理 Voice Translation 麥克風與 TTS；`VoiceTranslationViewModel.onCleared()` 誤關共用 `MlKitTranslationService`。
- **對使用者影響**：Android 11+ 語音辨識失效、4G/5G 翻譯卡死、拍照翻譯崩潰、背景持續錄音、重複扣額度。
- **修復方案**：
  - `AndroidManifest.xml` 補 `<queries>` 宣告 `RecognitionService` 與 `TTS_SERVICE`。
  - `AndroidSpeechRecognizerManager` 加入 `listeningGeneration` 防呆、修復空結果/錯誤殘留狀態。
  - `DailyLearningViewModel` 與 `VoiceTranslationViewModel` 修復手動停錄競態（避免丟失 `finalResult` 與雙重扣額度）、加入 TTS 互斥取消錄音、移除 `VoiceTranslationViewModel.onCleared()` 關閉共用翻譯器。
  - `MainActivity` 追蹤 `voiceSpeechService` 與 `voiceTranslationViewModel`，於 `onStop()` 停止錄音與 TTS、`onDestroy()` 釋放。
  - `MlKitTranslationService` 依網路狀態決定 `DownloadConditions` 並加 `withTimeout`，避免行動網路無限等待。
  - `PhotoTranslationViewModel` 移除對已暴露給 UI 之 `previewBitmap` 的同步 `recycle()`。
- **修改風險**：低–中（需以 Unit Test + Pixel 8a 實機驗證）。
- **測試方式**：`ContextualSpeakingViewModelTest`、`VoiceTranslationTest`、`PhotoTranslationViewModelTest` + Pixel 8a 實機語音/拍照驗收。

#### 4. TOEIC Listening Room 主執行緒修正、額度/分數修正與 Reading 旋轉生命週期（Domain C & D）
- **iOS 位置**：`TOEICListeningHomeView.swift:155-213`、`TOEICReadingLearningView.swift`
- **Android 位置**：`ToeicUsageManager.kt:93-412`、`ToeicListeningHubScreen.kt:412-447`、`ToeicPracticeViewModel.kt:139-258, 354-358`、`MainActivity.kt:199-262, 725-754`
- **功能差異**：`ToeicUsageManager` 在 Main Thread 操作 Room；Hub 餘額漏加 `bonus`；`previousQuestion()` 重複計分；`answersJson` 永遠空白；`MainActivity` 旋轉重置 `currentScreen` 與清空 Reading 限時測驗 / 相機 `pendingCameraUri`。
- **對使用者影響**：聽力解鎖表未寫入 Room、餘額顯示錯誤、聽力分數破表、旋轉直接弄丟模擬考與拍照結果。
- **修復方案**：
  - `ToeicUsageManager` 將 Room 讀寫移至 IO CoroutineScope，並使用 `.apply()`；修正 Hub `QuotaBanner` 顯示 `totalAvailablePractice` 與 `MainActivity` 購買/恢復後刷新 Listening ViewModels。
  - `ToeicPracticeViewModel` 記錄 `submittedAnswers` 防止重複計分與寫入實際 `answersJson`；移除 `onCleared()` 的 `audioPlayer.release()` 改為 `stop()`。
  - `MainActivity` 將 `currentScreen` 改為 `rememberSaveable`，並透過 `ViewModelProvider`（或 Retained Holder）保留 Reading/Listening/Photo ViewModels 跨越組態變更，並持久化 `pendingCameraUri`。
- **修改風險**：中（涉及 `MainActivity`，嚴格不觸碰 Billing 與 AdMob 核心邏輯）。
- **測試方式**：Unit Tests + Instrumented/Compose UI Tests（含 `recreate()` 生命週期驗證）。

### P1 核心功能一致性模組

1. **Dashboard & Study Streak（Domain I & A）**：實作 SharedPreferences 版 `StudyStreakManager`（`Asia/Taipei`）、首頁 2×2 統計卡（加入核心單字庫 3,600 與連續學習天數）、完成後推薦聽力/閱讀卡、逐張單字進度記錄與斷點續學、獎勵後正確上限 (`15`)、首頁頂部可點擊升級/會員徽章、慶祝頁加入連續天數與聽力/閱讀推薦。
2. **Daily Learning & Review（Domain A & B）**：每日抽題整合 `OnboardingPreferences` 學習情境權重、每日測驗洗牌題序、`TierCompletedScreen` 補上「前往智慧複習中心」按鈕、Contextual Speaking 補上「前往系統設定」權限導引與即時音量條、修正 `DailyLearningScreen` 雙重呼叫獎勵領取。
3. **TOEIC Listening（Domain C）**：5 段語速 `[0.5x, 0.75x, 1.0x, 1.25x, 1.5x]` 並於播放中即時重播當句、補上從頭重播按鈕與當前句自動捲動、Part 3 男女聲 pitch/語音區分、Part 3/4 作答前收合防劇透、移除選項重複 `(A)` 前綴。
4. **TOEIC Reading（Domain D）**：修復完成頁百分比分母不一致、補上 Part 6 當前空格 `[NNN]` 高亮與 Part 6/7 文章收合、切題自動捲回頂部、補上單元完成徽章與 Part 5 題號跳轉、錯題複習補 Part 5/6/7 篩選與「再複習剩餘 N 題」、統計頁補 Part 7 單/雙/三篇正確率 + Top 8 弱點正確率 + 15 筆含模式與時間的紀錄、限時測驗補齊 Part 5/6/7 單項限時與未作答優先輪替。
5. **Voice & Photo Translation（Domain F & G）**：
   - Voice Translation：補「朗讀原文」按鈕、播放/停止狀態切換、即時音量波形、獎勵跨日保留與 `Locale.US` 日期格式化、擴充 `ChineseConverter`（API 29+ 結合系統 ICU `Simplified-Traditional` + 台灣詞彙優先表）、補隱私說明同意書與設定頁撤銷。
   - Photo Translation：補完整 TTS 朗讀（逐段原文/譯文與全文）、補複製完整雙語對照、補輕量 JSON 文字翻譯歷史（不改 Room v6）、補 OCR 雜訊過濾與編輯原文重翻。
6. **Announcement Center（Domain H）**：更新過期的「照片截圖翻譯（即將推出）」為上線公告並加入 `PHOTO_TRANSLATION` 與 `TOEIC_READING` CTA 路由，詳情頁補齊 `imageResName` 圖片橫幅渲染。

### P2 產品體驗模組

1. **Dark / Light 主題修復（Domain I）**：解決 `Theme.kt` 在深色模式下將狀態列反白但頁面仍硬編碼淺色的問題（建立主題感知色彩或安全對齊方案，確保深淺色皆清晰可讀）。
2. **Settings 體驗補齊（Domain I）**：接上已存在於 `SettingsViewModel` 的「震動回饋」與「自動朗讀」開關；接上已存在的 `InAppFeedbackBottomSheet` 意見回饋入口；補上「恢復購買」捷徑（呼叫既有 `onRestorePurchases` callback，不改 Billing 核心）、Android 系統設定捷徑、本機隱私保護說明與翻譯隱私撤銷；修復每日提醒通知文案、補 Android 13+ 通知權限請求/引導與開機重排 Receiver。
3. **小螢幕 / 大字體 / 動畫回饋**：確保 `AnimatedPurpleParrotHero` 尊重系統減弱動畫設定（`ANIMATOR_DURATION_SCALE`），各頁面換題/錯誤/空狀態清晰回饋。

### P3 商業化體驗（嚴格唯讀核心，僅安全文案微調）
- 僅於 `PaywallPresentationModel.kt`（UI 呈現層，非受保護 Billing 核心）將已免費上線的 TOEIC 閱讀列入比較說明，不修改任何 Billing/AdMob 核心或權益規則。

---

## 4. 延後項目（受保護區限制，M9 不處理）
1. **Personal Saved Words / `user_saved_words` SQLite 表**：需異動 Room Schema（受保護），且 iOS 現行 `MainTabView` 亦未開放入口。
2. **Photo Translation 每日額度/獎勵廣告與 750+/860+ PRO 鎖定**：涉及既有 Free/PRO 權益政策與 `DailyRewardQuotaManager`/`AdManager` 受保護核心，列為產品決策觀察項。
3. **AdMob UMP Consent SDK**：涉及受保護之 `AdManager.kt` 與廣告初始化流程，列為後續獨立階段評估。
4. **iOS 本身缺陷（僅記錄不修改）**：`VoiceTranslationView` 缺 `.onDisappear` 停音、`ScreenshotTranslationView` 未觸發隱私同意視窗、`LibraryView`/`PersonalSavedWordsView` 未掛載至主導覽、`SettingsView` 殘留舊「5 個單字」文案。
