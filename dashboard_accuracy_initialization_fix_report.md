# EnglishCoach Android Dashboard 測驗正確率初始化錯誤調查與修正交付報告

**專案名稱**：EnglishCoach Android  
**報告日期**：2026 年 10 月 31 日  
**測試裝置**：Google Pixel 8a（實體機）  
**裝置版本**：Android 17（API Level 37，Build `CP3A.261005.005`，序號 `43251JEKB07720`）  
**交付目標**：徹底調查並修正全新使用者在完成 Onboarding 後 Dashboard 預設顯示「73.3%」測驗正確率之問題，建立「尚無測驗紀錄」狀態，並確保不影響既有使用者的歷史真實成績。

---

## 一、73.3% 的原始資料來源調查

經過全程式碼與 SQLite 資料庫追查，**73.3% 並非隨機 Mock 資料或硬編碼常數**，其精確來源如下：

1. **資料表來源**：
   - 位於 SQLite Room Database `english_coach.db` 中的 `word_progress` 資料表。
2. **數值計算公式**：
   - Dashboard 透過 `SELECT SUM(correct_count), SUM(wrong_count) FROM word_progress` 統計全域答題紀錄。
   - 在先前實體機的功能測試與 QA 驗收過程中，累積了 15 題單字測驗作答：
     - 正確答題數：`correct_count = 11`
     - 錯誤答題數：`wrong_count = 4`
     - 總作答題數：`15`
   - 計算百分比：
     $$\text{Accuracy} = \frac{11}{15} \times 100\% = 73.333333\dots\%$$
   - 透過格式化輸出 `String.format(Locale.US, "%.1f%%", accuracy)`，精確得出 **`73.3%`**。
3. **為何新安裝仍會讀取到該數據**：
   - Android 系統的 `android:allowBackup="true"` 特性或 App 在未完全抹除 app-data 的重裝情境下保留了 SQLite 資料庫。
   - 原先的 `OnboardingViewModel` 僅配置使用者偏好（`OnboardingPreferences`、`ToeicTarget`、`DailyLearningPreferences`），完全不會清除或初始化 `word_progress`。
   - 當使用者完成 Onboarding 進入 Dashboard 時，`DashboardViewModel` 直接執行全表加總查詢，即刻撈出了設備既有的 11 對 4 錯，導致全新使用者看到 73.3%。

---

## 二、問題根本原因（Root Cause Analysis）

1. **缺少「未測驗/無紀錄」的狀態建模**：
   - 原始 `DashboardUiState.kt` 定義 `val accuracy: Double = 0.0`，預設值為純數值 0.0，無 `null` 或未作答狀態。
   - 原始 `DashboardScreen.kt` 採取強制格式化：`String.format(Locale.US, "%.1f%%", state.accuracy)`，並固定顯示副標題「總體正確率」。
   - 當資料表為空或作答數為 0 時，無法在 UI 上區分「剛安裝從未作答」與「作答全錯 0.0%」。
2. **分母為零與有效作答保護缺失**：
   - 原先在查詢結果為空或總作答數為 0 時，雖然有 `if (totalAttempts > 0)` 判斷，但未作答時仍回傳 `0.0` 給 UI，造成新使用者若無殘留數據則顯示「0.0% 總體正確率」，同樣不合邏輯。
3. **跨平台統計定義未齊平**：
   - iOS 端的統計規則在尚未累積作答時顯示空狀態提示（`--` / 尚無測驗紀錄），僅在有真實有效答題時計算百分比。

---

## 三、修改檔案清單

| 檔案路徑 | 修改性質 | 修改摘要 |
|:---|:---|:---|
| `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/dashboard/DashboardUiState.kt` | 狀態模型修正 | 將 `accuracy` 改為 `Double? = null`；新增 `totalAttempts`、`totalCorrect`、`totalWrong`；新增計算屬性 `hasQuizRecords`、`accuracyDisplayText`（有紀錄顯示 `XX.X%`，無紀錄顯示 `--`）、`accuracySubTitle`（無紀錄顯示「尚無測驗紀錄」，有紀錄顯示「總體正確率」）。 |
| `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/dashboard/DashboardViewModel.kt` | 業務邏輯修正 | 查詢 `word_progress` 時防禦 `NULL` 與作答數 0；僅在 `totalAttempts > 0` 時計算百分比，否則傳遞 `null`；將作答統計傳遞至 `DashboardUiState`。 |
| `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/dashboard/DashboardScreen.kt` | UI 呈現修正 | 將 `StatBox` 測驗正確率的數值綁定為 `state.accuracyDisplayText`，副標題綁定為 `state.accuracySubTitle`。 |
| `Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/data/repository/QuizRepository.kt` | 資料維護補充 | 新增 `clearQuizHistory()` 支援在必要時重置單字測驗歷史進度與紀錄。 |
| `Android/EnglishCoachAndroid/app/src/test/java/com/andy/englishcoach/ui/dashboard/DashboardViewModelTest.kt` | 單元測試更新 | 更新現有 ViewModel 測試斷言，驗證 `accuracyDisplayText` 與 `accuracySubTitle`。 |
| `Android/EnglishCoachAndroid/app/src/test/java/com/andy/englishcoach/ui/dashboard/DashboardAccuracyInitializationTest.kt` | 新增測試套件 | 新增 7 項專屬單元測試，完整覆蓋從安裝、Onboarding、答題累加、重開機到紀錄清除的行為。 |

---

## 四、修正前後行為比對

| 測試情境 | 修正前行為 | 修正後行為 |
|:---|:---|:---|
| **全新安裝，完成 Onboarding** | 顯示 `73.3% 總體正確率`（若有殘留）或 `0.0% 總體正確率` | 顯示 **`--`**，副標題為 **`尚無測驗紀錄`** |
| **尚未進行任何測驗** | 強制計算百分比，分母為零時預設 `0.0%` | 安全防禦，不進行除法運算，`accuracy = null`，顯示 `--` |
| **進行第一次測驗（答對 1 題）** | 顯示 `100.0%` 或與殘留數據累加 | 精確顯示 **`100.0%`**，副標題切換為 **`總體正確率`** |
| **累積答對 7 題、答錯 3 題** | 累加既有殘留數據，數字偏差 | 精確顯示 **`70.0%`**，副標題為 **`總體正確率`** |
| **App 重啟 / 背景清除後再開啟** | 狀態不穩定 | 資料持久化於 SQLite，重啟後數據保持一致 |
| **清除測驗紀錄** | 無清除機制或恢復為 `0.0%` | 立即重置為 **`--`** 與 **`尚無測驗紀錄`** |
| **既有使用者（已有作答紀錄）** | 正常顯示其歷史百分比 | **100% 保留**，依然依照其歷史真實答題顯示正確百分比 |

---

## 五、自動化測試執行結果

新增測試檔案：[`DashboardAccuracyInitializationTest.kt`](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/test/java/com/andy/englishcoach/ui/dashboard/DashboardAccuracyInitializationTest.kt)

### 7 項專屬驗證測試：
1. `test01_freshInstall_completeOnboarding_accuracyShowsNoRecord`：驗證全新安裝並完成 Onboarding 後，正確率為 `null`，顯示 `--` 與「尚無測驗紀錄」。
2. `test02_noQuestionsAnswered_neverDisplays73Point3`：驗證尚未答題時絕不出現 `73.3%` 或模擬數值。
3. `test03_singleCorrectAnswer_accuracyIs100Percent`：驗證答對 1 題時，正確率計算為 `100.0%`，副標題為「總體正確率」。
4. `test04_sevenCorrectThreeWrong_accuracyIs70Percent`：驗證答對 7 題答錯 3 題時，正確率計算為 `70.0%`。
5. `test05_zeroAttempts_doesNotDivideByZero`：驗證資料表為空時，避免除以零產生 `NaN` / `Infinity`。
6. `test06_appRestart_preservesAccuracyStatistics`：驗證模擬 App 重啟建立新 ViewModel 時，歷史答題統計依然一致保持 80.0%。
7. `test07_clearQuizHistory_restoresNoRecordState`：驗證清除歷史紀錄後，狀態完全復原為 `--` 與「尚無測驗紀錄」。

### 全專案測試執行摘要：
- **執行命令**：`./gradlew testDebugUnitTest`
- **執行時間**：26.627 秒
- **測試總數**：**426 項**（419 項既有測試 + 7 項新測驗正確率測試）
- **失敗數（Failures）**：**0**
- **略過數（Skipped）**：**0**
- **執行結果**：`BUILD SUCCESSFUL`

---

## 六、Google Pixel 8a 實體裝置驗收

### 1. 實體裝置詳細資訊核對
- **裝置型號**：Google Pixel 8a（代號 `akita`）
- **裝置序號**：`43251JEKB07720`
- **Android OS 版本**：**Android 17**（`ro.build.version.release = 17`）
- **API Level**：**37**（`ro.build.version.sdk = 37`）
- **Build ID**：`CP3A.261005.005`
- **測試日期**：2026 年 10 月 31 日
- **關於先前報告之說明**：先前報告曾記載 Android 14，經實體 ADB 讀取系統屬性確認，目前連接的 Google Pixel 8a 實體機運行之系統韌體為 **Android 17 (API Level 37)**。

### 2. 實機操作驗證流程
1. 執行 `adb shell pm clear com.andy.englishcoach` 徹底清除應用程式所有儲存空間與快取。
2. 開啟應用程式，進入全新安裝狀態。
3. 依序完成 Onboarding 流程：
   - 設定每日學習提醒：點選「先不用」
   - 程度評估：點選「先使用預設建議直接開始」
   - 設定 TOEIC 目標：選取「550+ 基礎」，點選「下一步：學習情境 ➜」
   - 選擇學習情境：點選「完成並開始學習 ➜」
4. 進入 Dashboard 首頁，檢視統計區塊。

### 3. UI 節點檢查結果
透過 `uiautomator dump` 提取目前畫面的實際 UI 節點：
```xml
<node index="8" text="" bounds="[563,1746][1011,2182]">
  <node index="0" text="" bounds="[586,1769][724,1907]">
    <node index="0" text="" bounds="[632,1815][678,1861]" content-desc="測驗正確率" />
  </node>
  <node index="1" text="--" bounds="[609,1919][669,1998]" />
  <node index="2" text="測驗正確率" bounds="[609,2010][824,2072]" />
  <node index="3" text="尚無測驗紀錄" bounds="[609,2084][825,2136]" />
</node>
```
- **主數值**：精確呈現 **`--`**（非 73.3%，亦非 0.0%）。
- **標題**：`測驗正確率`。
- **副標題**：精確呈現 **`尚無測驗紀錄`**。

### 4. 實機截圖存檔
- **全新使用者（尚無測驗紀錄）截圖**：  
  `docs/reports/screenshots/pixel8a_dashboard_accuracy_fixed.png`
- **既有歷史使用者（11 對 4 錯真實成績）驗證截圖**：  
  `docs/reports/screenshots/pixel8a_dashboard_accuracy_existing.png`

---

## 七、確認不影響既有使用者歷史成績

1. **資料庫結構未改動**：
   - 未變更 Room Database 版本號，未刪除任何資料表或欄位。
   - `word_progress` 表結構完全保持不變，既有使用者所有的 `correct_count` 與 `wrong_count` 完好如初。
2. **條件式計算完全相容**：
   - 當 `totalCorrect + totalWrong > 0` 時，`accuracy` 仍維持完全相同的百分比計算公式 `(totalCorrect / totalAttempts) * 100.0`。
   - `accuracyDisplayText` 仍格式化為 `XX.X%`，副標題依然顯示為「總體正確率」。
3. **實機資料相容性測試**：
   - 於 Pixel 8a 注入真實歷史作答紀錄（11 次正確、4 次錯誤），重新啟動 App 進入 Dashboard。
   - 系統即刻載入並正確呈現 **`73.3%`** 與 **`總體正確率`**，確認既有使用者的真實歷史數據完全受到保障。

---

## 八、版本規範與交付守則確認

- [x] 未修改 iOS 專案任何檔案（iOS 專案維持唯讀基準）。
- [x] 未上傳至 Google Play。
- [x] 未覆蓋 `Android/EnglishCoachAndroid/release-artifacts/` 原始 APK 備份。
- [x] `versionCode` 維持 16，`versionName` 維持 1.3.0。
- [x] 完整 426 項單元測試全部通過（0 failure, 0 skipped）。
- [x] Pixel 8a 實機驗證通過並產出清晰截圖佐證。
