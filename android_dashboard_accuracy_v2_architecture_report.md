# EnglishCoach Android — Dashboard Accuracy V2 架構優化驗收報告

**報告日期**：2026-11-03  
**專案名稱**：EnglishCoach Android  
**套件名稱**：`com.andy.englishcoach`  
**應用版本**：`versionName = 1.3.0` (`versionCode = 16`)  
**Room 資料庫版本**：`version = 6` (升級自 `version = 5`，支援 `v5 → v6` 安全遷移)  
**目標實機**：Google Pixel 8a (`43251JEKB07720`, Android 17, API 37)  
**驗收狀態**：✅ **ALL PASS (架構重構、完整測試、真機驗收、Release Build 全數通過)**

---

## 一、專案目標與重構核心

為徹底解決舊版升級後，舊有 `word_progress` 歷史答題數據（11 正確 / 4 錯誤，即 73.3%）在全新安裝或 Onboarding 後被誤計入 Dashboard 首頁測驗正確率之架構缺陷，本次實施產品級 **Dashboard Accuracy V2** 架構重構：

1. **三套資料層級嚴格分離**：
   - **正式測驗紀錄**：僅限 `DAILY_QUIZ`（每日測驗）與 `REVIEW_QUIZ`（複習測驗）。
   - **舊版歷史遷移紀錄**：`LEGACY_MIGRATION` 獨立保留於 `quiz_sessions`，但永不計入正式測驗正確率。
   - **單字學習進度與記憶排程**：`word_progress` 掌管 SM-2 間隔複習演算法，不作為正式測驗正確率來源。
2. **新增 TOEIC 等級隔離維度 (`level_id`)**：
   - 測驗紀錄支援 `toeic_basic`（550+ 基礎）、`toeic_advanced`（750+ 進階）、`toeic_gold`（860+ 金證）。
   - Daily Quiz 寫入對應 TOEIC 等級。
   - Review Quiz 採用多等級自動拆分架構，將跨等級單字原子化拆分寫入對應等級子 Session，杜絕跨等級污染。
3. **Dashboard 統計區域 UI 優化**：
   - 首頁測驗正確率依目前選取的 TOEIC 等級即時計算。
   - 無正式測驗：顯示 `--`，副標題「`尚無測驗紀錄`」。
   - 有正式測驗：顯示百分比，副標題「`正式測驗總體正確率`」。
   - 歷史統計：當存在 Legacy 資料時，於專屬獨立區塊顯示「`舊版歷史學習統計`」；無 Legacy 資料時不顯示，不偽裝。
4. **零資料遺失 (Zero Data Loss) 與 iOS 零觸碰 (Zero Touch)**：
   - 不刪除使用者既有 `word_progress`。
   - 不重置 SM-2 `easiness_factor`、`interval_days`、`repetition_count`、`next_review_date`。
   - 不修改 iOS 任何程式碼或資源。

---

## 二、架構變更與技術細節

### 1. 資料庫模型更新 (`QuizSessionEntity.kt`)
在 `quiz_sessions` 表中新增 `level_id` 欄位與雙重複合索引，保持可為空性（Legacy 記錄為 `NULL`）：
```kotlin
@Entity(
    tableName = "quiz_sessions",
    indices = [
        Index(value = ["quiz_type"]),
        Index(value = ["date"]),
        Index(value = ["timestamp_ms"]),
        Index(value = ["level_id"]),
        Index(value = ["level_id", "quiz_type"])
    ]
)
data class QuizSessionEntity(
    @PrimaryKey
    @ColumnInfo(name = "id")
    val id: String,

    @ColumnInfo(name = "quiz_type")
    val quizType: String,

    @ColumnInfo(name = "timestamp_ms")
    val timestampMs: Long = System.currentTimeMillis(),

    @ColumnInfo(name = "date")
    val date: String,

    @ColumnInfo(name = "correct_count")
    val correctCount: Int,

    @ColumnInfo(name = "wrong_count")
    val wrongCount: Int,

    @ColumnInfo(name = "total_count")
    val totalCount: Int,

    @ColumnInfo(name = "level_id")
    val levelId: String? = null
)
```

### 2. DAO 統計查詢完全隔離 (`QuizSessionDao.kt`)
- `getOfficialAccuracySummaryByLevel(levelId: String)`：
  ```sql
  SELECT 
      COALESCE(SUM(correct_count), 0) AS totalCorrect,
      COALESCE(SUM(wrong_count), 0) AS totalWrong,
      COALESCE(SUM(total_count), 0) AS totalAttempts,
      COUNT(*) AS sessionCount
  FROM quiz_sessions
  WHERE quiz_type IN ('DAILY_QUIZ', 'REVIEW_QUIZ') AND level_id = :levelId
  ```
- `getLegacyAccuracySummary()`：
  ```sql
  SELECT 
      COALESCE(SUM(correct_count), 0) AS totalCorrect,
      COALESCE(SUM(wrong_count), 0) AS totalWrong,
      COALESCE(SUM(total_count), 0) AS totalAttempts,
      COUNT(*) AS sessionCount
  FROM quiz_sessions
  WHERE quiz_type = 'LEGACY_MIGRATION'
  ```

### 3. Room 安全遷移 (`MIGRATION_5_6`)
```kotlin
val MIGRATION_5_6 = object : Migration(5, 6) {
    override fun migrate(db: SupportSQLiteDatabase) {
        db.execSQL("ALTER TABLE `quiz_sessions` ADD COLUMN `level_id` TEXT")
        db.execSQL("CREATE INDEX IF NOT EXISTS `index_quiz_sessions_level_id` ON `quiz_sessions` (`level_id`)")
        db.execSQL("CREATE INDEX IF NOT EXISTS `index_quiz_sessions_level_id_quiz_type` ON `quiz_sessions` (`level_id`, `quiz_type`)")
    }
}
```
- 資料庫版本由 5 升級為 6，已加入 `ALL_MIGRATIONS`。
- 舊有 `legacy_session_v4` 欄位 `level_id` 自動為 `NULL`，確保既有資料完整保留，且完全不被任何等級的正式測驗查詢命中。

### 4. Repository 等級綁定與 Review 多等級拆分策略
- **Daily Quiz (`QuizRepository.kt`)**：
  在 `commitQuizSession(results, sessionId, targetLevel)` 提交時，將 `levelId = targetLevel.rawLevel` 一併寫入 `quiz_sessions`，並在資料庫交易中完成。
- **Review Quiz (`ReviewRepository.kt`)**：
  若複習題目跨越多個等級（如包含 `toeic_basic` 與 `toeic_advanced`），自動依單字等級分組：
  - 單一等級：寫入 `sessionId` 與該等級 `levelId`。
  - 多個等級：原子化寫入 `${resolvedSessionId}_$level` 各等級獨立子 Session，等冪性校驗涵蓋父與子 Session ID，確保複習統計嚴密隔離且絕不重複累計。

### 5. Dashboard UI 與 ViewModel
- `DashboardViewModel.kt`：針對當前選擇的 `target.rawLevel` 查詢等級正式正確率；獨立查詢 Legacy 統計。
- `DashboardUiState.kt`：
  - `accuracySubTitle`：有正式測驗為「`正式測驗總體正確率`」，無測驗為「`尚無測驗紀錄`」。
  - `hasLegacyStats` / `legacyAccuracyDisplayText`：獨立承載舊版歷史彙總。
- `DashboardScreen.kt`：
  - 主統計卡片：顯示當前等級的已學習單字與正式測驗正確率。
  - 獨立歷史卡片：僅在 `hasLegacyStats == true` 時渲染「`舊版歷史學習統計`」，標註「`舊版歷史彙總：X.X% (N 題)`」，無 Legacy 時完全隱藏。

---

## 三、驗收測試矩陣

新增並執行全部 17 項專屬架構驗證測試，100% 通過：

| 編號 | 測試項目 | 驗證場景 | 預期結果 | 測試狀態 |
|---|---|---|---|---|
| **01** | `test01_freshInstall_noOfficialQuiz_showsNoRecord` | 全新安裝無正式測驗 | 正確率顯示 `--`，副標題「尚無測驗紀錄」 | ✅ PASS |
| **02** | `test02_completingOnboardingOnly_stillShowsNoRecord` | 僅完成 Onboarding 評估 | quiz_sessions 筆數為 0，正確率仍為 `--` | ✅ PASS |
| **03** | `test03_completingDailyQuiz_calculatesCorrectAccuracy` | 完成每日測驗 (8對2錯) | 80.0%，副標題「正式測驗總體正確率」 | ✅ PASS |
| **04** | `test04_completingReviewQuiz_includesValidReviewResults` | 完成複習測驗後累計 | 正確累計 Daily + Review 正確率 | ✅ PASS |
| **05** | `test05_legacyMigration_preservesExistingUserAccuracyInLegacySummary` | 僅有 Legacy 73.3% 歷史 | 正式測驗顯示 `--`，歷史統計獨立顯示 73.3% | ✅ PASS |
| **06** | `test06_backupRestoration_atomicPreferencesAndDbConsistency` | 備份還原與快閃卡學習 | 未產生測驗時正確率絕不虛構 | ✅ PASS |
| **07** | `test07_repeatedQuizCommit_preventsDuplicateStatistics` | 每日測驗重複提交/快速連點 | 等冪性保護，不重複累計 Attempts 與 Correct | ✅ PASS |
| **08** | `test08_existingSm2Progress_preservesSpacedRepetitionState` | SM-2 演算法驗證 | EF、Interval、NextReviewDate 運算完全正常 | ✅ PASS |
| **09** | `test09_clearQuizHistory_restoresNoRecordState` | 清除測驗紀錄 | 正確率立即恢復為 `--` | ✅ PASS |
| **10** | `test10_repeatedReviewQuizCommit_preventsDuplicateStatistics` | 複習測驗重複提交 | 等冪性保護，不重複累計 | ✅ PASS |
| **11** | `test11_transactionInterruption_atomicRollback` | 交易中斷模擬 | 交易原子性，中斷時完全回滾零殘留 | ✅ PASS |
| **12** | `test12_realFileSqliteMigration_v4ToV5` | 實體 SQLite v4 → v5 遷移 | 欄位與索引建立正常，Legacy 彙總寫入 | ✅ PASS |
| **13** | `test13_legacyPlusDailyQuizInBasic_officialAccuracyScopedToLevel` | Legacy 73.3% + 基礎等級 Daily Quiz (9對1錯) | 基礎等級顯示 90.0%，切換進階顯示 `--`，Legacy 73.3% 獨立顯示 | ✅ PASS |
| **14** | `test14_reviewQuizMultiLevelSplit_isolatesAccuracyPerLevel` | 複習測驗混合等級 (基礎2對，進階1對1錯) | 基礎 100.0%，進階 50.0%，金證 `--`，互不污染 | ✅ PASS |
| **15** | `test15_dashboardDynamicLevelSwitching` | 切換 TOEIC 等級 (550+ / 750+ / 860+) | Dashboard 依選取等級即時切換正確率 | ✅ PASS |
| **16** | `test16_reviewQuizMultiLevelIdempotency` | 混合等級複習測驗重複提交 | 多等級子 Session ID 等冪性保護，不重複累計 | ✅ PASS |
| **17** | `test17_realFileSqliteMigration_v5ToV6` | 實體 SQLite v5 → v6 磁碟遷移 | 新增 level_id 及索引成功，legacy session 保持 null | ✅ PASS |

**全單元測試套件執行結果**：
```bash
./gradlew testDebugUnitTest --rerun-tasks
BUILD SUCCESSFUL in 23s (35 test classes, 100+ tests all passed)
```

---

## 四、Android 實機 (Pixel 8a) 真實運作驗證

在 Google Pixel 8a 實機（`43251JEKB07720`）上安裝最新 Release APK 並實際操作：

1. **安裝最新 Release APK**：
   ```bash
   adb -s 43251JEKB07720 install -r Android/EnglishCoachAndroid/app/build/outputs/apk/release/app-release.apk
   # Output: Success
   ```
2. **啟動並完成 Onboarding**：
   - 啟動 App，進入初次引導。
   - 選擇預設建議起點（550+ 基礎）並完成 Onboarding 設定。
3. **檢查 Dashboard 首頁顯示**（透過 `uiautomator dump` 擷取即時視圖階層）：
   - **已學習**：`0`（共 1200 個單字）
   - **測驗正確率**：`--`
   - **副標題**：`尚無測驗紀錄`
   - **確認無 73.3% 殘留**：先前的「已學習 0，測驗正確率卻顯示 73.3%」問題已徹底消失。
4. **實機截圖存證**：
   已保存截圖至 `Android/EnglishCoachAndroid/dashboard_v2_fixed.png`。

---

## 五、打包產出與簽章狀態

| 產出物 | 路徑 | 檔案大小 | 簽章狀態 | 版本資訊 |
|---|---|---|---|---|
| **Debug APK** | `app/build/outputs/apk/debug/app-debug.apk` | 103 MB | Debug Keystore | `versionCode=16`, `versionName=1.3.0` |
| **Release APK** | `app/build/outputs/apk/release/app-release.apk` | 82 MB | Release Keystore (v2 Scheme: **true**) | `versionCode=16`, `versionName=1.3.0` |
| **Release AAB** | `app/build/outputs/bundle/release/app-release.aab` | 53 MB | Release Keystore | `versionCode=16`, `versionName=1.3.0` |
| **封存 APK** | `release-artifacts/app-release-v1.3.0-b16-accuracy-v2.apk` | 82 MB | Verified | `versionCode=16`, `versionName=1.3.0` |
| **封存 AAB** | `release-artifacts/app-release-v1.3.0-b16-accuracy-v2.aab` | 53 MB | Verified | `versionCode=16`, `versionName=1.3.0` |

---

## 六、結論

本次 **Dashboard Accuracy V2** 架構重構已徹底根除「73.3% Legacy 混入正式測驗正確率」之問題：
- 正式測驗、舊版歷史遷移、單字記憶排程三層架構完全解耦。
- 新增 `level_id` 欄位與多等級自動拆分機制，實現 TOEIC 基礎、進階、金證三大等級的嚴格隔離。
- 資料庫順暢升級至 v6，完整保留舊版使用者學習歷史，零資料遺失。
- Android 實機已實測驗證，全新或未測驗狀態正確呈現 `--` 與「尚無測驗紀錄」。
- Release APK 與 AAB 簽章與編譯完備，已具備正式發布與 Google Play 提交標準。
