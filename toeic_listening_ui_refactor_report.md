# EnglishCoach iOS / Android TOEIC 聽力訓練介面優化報告

## 1. 執行目標與規範確認
依據使用者指示，針對 iOS 與 Android 的 TOEIC 聽力模組進行使用者介面文案與定位微調：
1. **移除教材卡片右側文字**：徹底移除教材卡片右側出現的「原生語音合成」標籤。
2. **消除技術專有名詞**：避免在一般使用者介面展示 `TTS`、`AVSpeechSynthesizer` 或「原生語音合成」等底層技術術語。
3. **確立功能定位**：將原「TOEIC 聽力訓練」等文字統一改以「英文聽力練習」作為功能定位。
4. **統一播放控制文字**：統一使用「播放聽力」等容易理解的文案，將原先「播放題目聽力」、「播放題幹聽力」、「暫停播音」、「播放聽力音訊」等不一致用詞整併。
5. **合規真實性要求**：不得暗示教材是真人錄音或專業錄音（移除「預載高品質音訊」等可能引起誤解的文案）。
6. **架構最小變更原則**：保留現有語音播放技術、102 道題目/教材內容、PRO 付費解鎖、每日免費額度與 Rewarded Ad 廣告獎勵邏輯，不修改資料結構與非相關功能。
7. **嚴格禁止自動發布**：所有修改皆在本地驗證完成，不執行任何自動上傳或發布操作。

---

## 2. 現有實作檢查與文字來源分析

### iOS 實作文字來源
1. **[TOEICListeningModels.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Models/TOEICListeningModels.swift#L75-L82)**：
   - `AudioGenerationStatus.localizedDescription` 原實作為：
     - `.ready` 返回 `"預載高品質音訊"`
     - `.synthesized` 返回 `"原生語音合成"`
   - 此處為「原生語音合成」與「高品質音訊」之核心來源。
2. **[TOEICListeningHomeView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICListeningHomeView.swift#L377-L382)**：
   - 導航列標題原為 `"TOEIC 聽力訓練"`。
   - 頂部 Banner 標題原為 `"TOEIC 聽力專屬學習庫"`。
   - `materialCard` 底部 HStack 右側顯式調用 `Text(material.audioGenerationStatus.localizedDescription)`。
3. **[TOEICListeningDetailView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICListeningDetailView.swift#L306-L387)**：
   - 語音播放控制與 VoiceOver 無障礙提示混用「朗讀」、「開始朗讀」、「暫停朗讀」、「點擊播放開始聆聽」、「全段朗讀結束」。
4. **[TOEICLearningView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICLearningView.swift#L232)**：
   - 播放按鈕文字原為 `audioPlayer.isPlaying ? "暫停聽力" : "播放題目聽力"`。
5. **[TOEICTestView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICTestView.swift#L192)**：
   - 播放按鈕文字原為 `audioPlayer.isPlaying ? "暫停播音" : "播放題幹聽力"`。
6. **[TOEICHomeView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICHomeView.swift#L37)**：
   - 導航標題原為 `"TOEIC 聽力專區"`，主標題為 `"TOEIC 聽力全四大 Part 精準訓練"`。
7. **[DashboardView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/DashboardView.swift#L738)**：
   - 主儀表板快捷卡片標題原為 `"TOEIC 聽力訓練"`。

### Android 實作文字來源
1. **[ToeicListeningHubScreen.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/toeic/ToeicListeningHubScreen.kt#L228)**：
   - TopBar 標題原為 `"TOEIC 聽力訓練"`。
   - HeaderBanner 主標原為 `"TOEIC 聽力專屬學習庫"`。
2. **[ToeicPracticeScreen.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/toeic/ToeicPracticeScreen.kt#L139)**：
   - 播放控制按鈕文字原為 `if (isPlaying) "暫停播放" else "播放聽力音訊"`。
   - 返回按鈕原為 `"返回聽力專區"`。
3. **[DashboardScreen.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/dashboard/DashboardScreen.kt#L704)**：
   - 主儀表板卡片 Icon contentDescription 與標題 Text 原為 `"TOEIC 聽力訓練"`。

---

## 3. 調整方案與最小範圍修改詳情

### A. 移除卡片「原生語音合成」文字與去除技術術語
- **[EnglishCoach/Views/TOEIC/TOEICListeningHomeView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICListeningHomeView.swift#L364-L376)**：
  - 移除卡片底部右側之 `Spacer()` 及 `Text(material.audioGenerationStatus.localizedDescription)`。卡片底行僅保留主題 Tag 與句數資訊，排版更聚焦且不再展示技術術語。
- **[EnglishCoach/Models/TOEICListeningModels.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Models/TOEICListeningModels.swift#L75-L81)**：
  - 維持 `AudioGenerationStatus` 之 Enum Case 與 Codable RawValue（保留資料相容性）。
  - 將 `.ready` 與 `.synthesized` 之 `localizedDescription` 皆改為中性名詞 `"英文聽力"`，徹底消除「預載高品質音訊」與「原生語音合成」。

### B. 功能定位改為「英文聽力練習」
- **iOS [TOEICListeningHomeView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICListeningHomeView.swift#L41)**：
  - 導航標題更新為 `navigationTitle("英文聽力練習")`。
  - HeaderBanner 主標更新為 `Text("英文聽力練習")`。
- **iOS [DashboardView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/DashboardView.swift#L738)**：
  - 入口卡片標題更新為 `Text("英文聽力練習")`。
- **iOS [TOEICHomeView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICHomeView.swift#L37)**：
  - 導航標題更新為 `navigationTitle("英文聽力練習")`。
  - 橫幅標題更新為 `Text("英文聽力全四大 Part 精準練習")`。
- **Android [ToeicListeningHubScreen.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/toeic/ToeicListeningHubScreen.kt#L228)**：
  - TopBar 標題更新為 `Text("英文聽力練習")`。
  - HeaderBanner 標題更新為 `Text("英文聽力練習")`。
- **Android [DashboardScreen.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/dashboard/DashboardScreen.kt#L704-L724)**：
  - 圖示 contentDescription 更新為 `"英文聽力練習"`。
  - 卡片標題更新為 `Text("英文聽力練習")`。
- **Android [ToeicPracticeScreen.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/toeic/ToeicPracticeScreen.kt#L139)**：
  - 返回按鈕由「返回聽力專區」改為「返回聽力練習」。

### C. 播放控制統一使用「播放聽力」
- **Android [ToeicPracticeScreen.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/toeic/ToeicPracticeScreen.kt#L761-L765)**：
  - 按鈕文案統一為：`if (isPlaying) "暫停播放" else "播放聽力"`。
- **iOS [TOEICLearningView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICLearningView.swift#L232)**：
  - 按鈕文案統一為：`audioPlayer.isPlaying ? "暫停聽力" : "播放聽力"`。
- **iOS [TOEICTestView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICTestView.swift#L192)**：
  - 替換原「暫停播音 / 播放題幹聽力」為：`audioPlayer.isPlaying ? "暫停聽力" : "播放聽力"`。
- **iOS [TOEICListeningDetailView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICListeningDetailView.swift#L306-L387)**：
  - 播放控制按鈕無障礙標籤由「暫停朗讀 / 開始朗讀」改為「暫停播放 / 播放聽力」。
  - 狀態列提示由「點擊播放開始聆聽」改為「點擊播放聽力」；「全段朗讀結束」改為「全段播放結束」；「朗讀第 X 句」改為「播放第 X 句」。
  - 逐句點播無障礙提示更新為「點擊即可單獨精聽此句並接續播放」與「（目前正在播放）」。

---

## 4. 變更檔案清單

| 平臺 | 檔案路徑 | 變更項目 |
|---|---|---|
| iOS | [TOEICListeningModels.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Models/TOEICListeningModels.swift) | 消除 `localizedDescription` 之技術術語與高品質錄音暗示 |
| iOS | [TOEICListeningHomeView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICListeningHomeView.swift) | 移除教材卡片右側語音合成文字、改以「英文聽力練習」定位 |
| iOS | [TOEICListeningDetailView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICListeningDetailView.swift) | 播放控制統一「播放聽力」、提示文案平實化 |
| iOS | [TOEICLearningView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICLearningView.swift) | 播放按鈕文字統一為「播放聽力」 |
| iOS | [TOEICTestView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICTestView.swift) | 移除「播音」用語，統一為「暫停聽力 / 播放聽力」 |
| iOS | [TOEICHomeView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/TOEIC/TOEICHomeView.swift) | 標題與橫幅更新為「英文聽力練習」 |
| iOS | [DashboardView.swift](file:///Users/andy/EnglishCoach/EnglishCoach/Views/DashboardView.swift) | 儀表板入口卡片改為「英文聽力練習」 |
| Android | [ToeicListeningHubScreen.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/toeic/ToeicListeningHubScreen.kt) | TopBar 與橫幅定位改為「英文聽力練習」 |
| Android | [ToeicPracticeScreen.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/toeic/ToeicPracticeScreen.kt) | 播放按鈕統一為「播放聽力」，導航回退文字統一為「返回聽力練習」 |
| Android | [DashboardScreen.kt](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/dashboard/DashboardScreen.kt) | 儀表板快捷卡片與無障礙標籤改為「英文聽力練習」 |

---

## 5. 測試與建置驗證結果

### iOS 驗證
- **建置指令**：`xcodebuild build-for-testing -project EnglishCoach.xcodeproj -scheme EnglishCoach -destination 'platform=iOS Simulator,name=iPhone 17' -quiet`
- **結果**：`** BUILD SUCCEEDED **`（Exit code: 0），所有 Swift 檔案與 SwiftUI 介面無編譯錯誤。

### Android 驗證
- **單元測試指令**：`./gradlew testDebugUnitTest`
- **結果**：`BUILD SUCCESSFUL in 38s`（Exit code: 0，46 actionable tasks 全部通過，所有 Room 資料庫架構與 TOEIC Listening Hub ViewModel 測試無迴歸）。
- **除錯建置指令**：`./gradlew assembleDebug`
- **結果**：`BUILD SUCCESSFUL`（Exit code: 0，APK 產出正常）。

---

## 6. 合規性與上線保護
- **無自動發布**：本任務未調用任何上傳或發布指令（包括 fastlane, Play Console API, App Store Connect API）。
- **零業務邏輯破壞**：原有語音合成播放引擎、102 題題庫載入、每日免費限額、廣告獎勵領取及 PRO 會員權限判定邏輯 100% 保持不變。
