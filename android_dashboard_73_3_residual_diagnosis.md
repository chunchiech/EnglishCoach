# EnglishCoach Android — Dashboard 73.3% 殘留問題實機唯讀診斷報告

**診斷日期**：2026 年 11 月 3 日  
**診斷目標裝置**：Google Pixel 8a（實體機）  
* 序號：`43251JEKB07720`
* 系統版本：Android 17（API Level 37，Build `CP3A.261005.005`，代號 `akita`）  
* 目標 Package：`com.andy.englishcoach`  
**診斷性質**：**100% 嚴格唯讀診斷**（未清除資料、未異動任何 SQLite 資料表、未重置裝置、未修改任何程式碼）。

---

## 核心問題明確回答（Executive Summary）

| 問題 | 診斷結論 | 證據摘要 |
|:---|:---|:---|
| **1. 73.3% 的實際資料來源是什麼？** | 來自 SQLite 實體資料表 `quiz_sessions` 中的 `legacy_session_v4` 記錄。 | `correct_count = 11`, `wrong_count = 4`, `total_count = 15`，$\frac{11}{15} \times 100\% = 73.333\dots\% \longrightarrow \mathbf{73.3\%}$。 |
| **2. 是否存在 legacy_session_v4？** | **存在**（且目前資料庫中**僅此 1 筆** Session 記錄）。 | `SELECT id, quiz_type FROM quiz_sessions` 查得 `legacy_session_v4` / `LEGACY_MIGRATION`。 |
| **3. 目前手機安裝的版本是否包含修正？** | **包含修正代碼**，但安裝的是 **Debug 簽章建置**（`app-debug.apk`），而非生產環境之 Release 簽章建置。 | DEX 解譯確認包含 `quiz_sessions` 表與 `MIGRATION_4_5`；APK 簽名者為 `CN=Android Debug`。 |
| **4. 為什麼已學習數量是 0，正確率卻仍是 73.3%？** | **統計維度隔離（Level-scoped vs Global-scoped）所致**：<br>①「已學習單字」依目前所選之 `550+ 基礎`（`toeic_basic`）統計，該等級無作答紀錄，故顯示 **0**。<br>② 歷史累積的 15 筆單字全部屬於 `750+ 進階`（`toeic_advanced`）。<br>③「測驗正確率」為全域跨等級彙總，加總了 `legacy_session_v4` 的 15 題，故顯示 **73.3%**。 | `SELECT word, level FROM words WHERE word IN (...)` 證實 15 個單字全為 `toeic_advanced`；`countUnlearnedWordsByLevel('toeic_basic')` 查得 0 已學。 |
| **5. 應該修正安裝流程、資料遷移，還是 Dashboard 顯示邏輯？** | 詳見本報告第六章：根源在於「實機保留了 2026-10-26 歷史資料庫」與「Onboarding 備份排除」兩者疊加，觸發了為舊用戶設計的「零資料遺失合成遷移機制」。 | 實機 `englishcoach_preferences.xml` 確鑿記錄 2026-10-26 曾答題 15 題。 |

---

## 一、目前安裝版本與 APK 狀態驗證

### 1. 套件版本查詢（`dumpsys package com.andy.englishcoach`）
```
codePath=/data/app/~~V19PLfwFGCWsx_KiSFjH9A==/com.andy.englishcoach-qWPd2D0wVx43YJ3rphOgtg==
versionCode=16 minSdk=24 targetSdk=37
versionName=1.3.0
firstInstallTime=2026-11-03 12:26:04
lastUpdateTime=2026-11-03 12:26:04
```

### 2. APK 雜湊比對與簽章審核
透過 `apksigner` 與 SHA-256 雜湊檢查目前手機上執行的 `/data/app/.../base.apk`：
* **裝置上 APK SHA-256**：
  `1e8417b6eda5f38c11a66e5eb38bde128a754bf1a080254b7377c29bf40eac02`
* **比對結果**：與本機 `Android/EnglishCoachAndroid/app/build/intermediates/apk/debug/app-debug.apk` 完全一致。
* **簽章檢驗（`apksigner verify --print-certs`）**：
  ```
  Signer #1 certificate DN: C=US, O=Android, CN=Android Debug
  Signer #1 certificate SHA-256 digest: a5596e155bbfa17967bf3e75f0078c8032d31868b69e640f15d15d799897f3d0
  ```
* **結論**：目前執行的確包含本次架構修正之字節碼（DEX 內含 `quiz_sessions`、`QuizSessionDao`、`MIGRATION_4_5`），但安裝的是 **Debug APK**，非正式簽署之 Release APK。

---

## 二、實際 Room 資料庫（Live SQLite）數據直接查驗

以唯讀方式直接擷取裝置當前 `databases/english_coach.db` 執行 SQL 查詢：

### 1. 資料庫版本
```sql
sqlite> PRAGMA user_version;
5
```
確認資料庫結構已由版本 4 升級至版本 5。

### 2. `quiz_sessions` 資料表完整記錄查詢
```sql
sqlite> SELECT id, quiz_type, timestamp_ms, date, correct_count, wrong_count, total_count 
        FROM quiz_sessions;
```
**查詢結果**：
| id | quiz_type | timestamp_ms | date | correct_count | wrong_count | total_count |
|:---|:---|:---:|:---:|:---:|:---:|:---:|
| `legacy_session_v4` | `LEGACY_MIGRATION` | 0 | `legacy` | 11 | 4 | 15 |

* **確認**：資料庫中**確確實實存在 `legacy_session_v4`**，且全表僅有此 1 筆記錄。
* **數學驗算**：
  $$\text{Accuracy} = \frac{11}{15} \times 100\% = 73.333333\dots\% \longrightarrow \mathbf{73.3\%}$$
  Dashboard 顯示的 73.3% 100% 來自此筆 `legacy_session_v4`！

---

## 三、為什麼「已學習是 0」，正確率卻是「73.3%」？（深度架構剖析）

這正是造成畫面看起來「矛盾」的關鍵所在。

### 1. 查詢 15 筆已作答單字的實際內容與等級
```sql
sqlite> SELECT wp.word, wp.learned, wp.correct_count, wp.wrong_count, w.level 
        FROM word_progress wp 
        JOIN words w ON wp.word = w.word;
```
**查詢結果（完整 15 筆）**：
| 單字 | learned | correct_count | wrong_count | 所屬等級 (level) |
|:---|:---:|:---:|:---:|:---|
| `energy` | 1 | 1 | 0 | **toeic_advanced (750+ 進階)** |
| `enjoyed` | 1 | 1 | 0 | **toeic_advanced (750+ 進階)** |
| `enjoys` | 1 | 1 | 0 | **toeic_advanced (750+ 進階)** |
| `enough` | 1 | 1 | 0 | **toeic_advanced (750+ 進階)** |
| `entire` | 1 | 1 | 0 | **toeic_advanced (750+ 進階)** |
| `errors` | 1 | 1 | 0 | **toeic_advanced (750+ 進階)** |
| `events` | 1 | 1 | 0 | **toeic_advanced (750+ 進階)** |
| `exactly` | 1 | 1 | 0 | **toeic_advanced (750+ 進階)** |
| `example` | 1 | 1 | 0 | **toeic_advanced (750+ 進階)** |
| `except` | 1 | 1 | 0 | **toeic_advanced (750+ 進階)** |
| `excite` | 1 | 0 | 1 | **toeic_advanced (750+ 進階)** |
| `excited` | 1 | 0 | 1 | **toeic_advanced (750+ 進階)** |
| `excuse` | 1 | 1 | 0 | **toeic_advanced (750+ 進階)** |
| `experts` | 1 | 0 | 1 | **toeic_advanced (750+ 進階)** |
| `facing` | 1 | 0 | 1 | **toeic_advanced (750+ 進階)** |

**統計小計**：
* 總題數：15 題
* 正確題數：11 題
* 錯誤題數：4 題
* **所屬等級：全部 15 題皆為 `toeic_advanced`（750+ 進階）**。

### 2. 程式碼邏輯對照
在 [`DashboardViewModel.kt`](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/java/com/andy/englishcoach/ui/dashboard/DashboardViewModel.kt#L169-L193)：
```kotlin
// 1. 已學習單字統計：按等級 (target.rawLevel) 隔離查詢
val totalWords = database.vocabularyDao().countWordsByLevel(target.rawLevel)
val unlearnedCount = database.vocabularyDao().countUnlearnedWordsByLevel(target.rawLevel)
val learnedWords = maxOf(0, totalWords - unlearnedCount)

// 2. 正確率統計：全域跨等級查詢 quiz_sessions
val summary = database.quizSessionDao().getQuizAccuracySummary()
val accuracy: Double? = if (hasValidAttempts && totalAttempts > 0) {
    (totalCorrect.toDouble() / totalAttempts.toDouble()) * 100.0
} else null
```
* **目前首頁所選等級**：使用者走完 Onboarding 後，預設停留在 `550+ 基礎`（`toeic_basic`）。
* **已學習計算**：`toeic_basic` 的 1200 個單字中，已學單字數為 **`0`**（因為歷史學習的 15 個字都在 `toeic_advanced`）。因此 UI 顯示：**`已學習：0`**。
* **正確率計算**：加總 `quiz_sessions` 全表，唯一一筆是 `legacy_session_v4`（11/15）。因此 UI 顯示：**`測驗正確率：73.3%`**。

---

## 四、目前裝置歷史與狀態還原（裝置歷史考古）

檢查實體機上的 `shared_prefs/englishcoach_preferences.xml`：
```xml
<map>
    <string name="daily_quiz_completed_count" value="15" />
    <int name="daily_practice_completed_count" value="15" />
    <string name="today_learning_completed_date">2026-10-26</string>
    <string name="today_quiz_completed_date">2026-10-26</string>
    <string name="daily_practice_date">2026-10-26</string>
    <string name="user_level">toeic_basic</string>
    <string name="daily_quiz_date">2026-10-26</string>
    <string name="englishcoach_today_words_ids_toeic_advanced">1166,1167,1169,1170,1155,1156,1157,1158,1159,1160</string>
</map>
```
與 `shared_prefs/englishcoach_onboarding_preferences.xml`：
```xml
<map>
    <boolean name="hasCompletedNotificationOnboarding" value="true" />
    <boolean name="hasCompletedPersonalizedOnboarding" value="true" />
</map>
```
時間戳記顯示：
* `englishcoach_onboarding_preferences.xml` 的檔案時間為 **`2026-11-03 12:27`**。
* 但 `englishcoach_preferences.xml` 內明確留存 **`2026-10-26`** 的舊測驗數據（15 題，11 對 4 錯）。

### 確鑿結論：
1. **這台裝置絕對不是「純淨全新設備」**：它帶有 2026 年 10 月 26 日累積的 SQLite 資料庫與一般偏好設定。
2. **發生了什麼事？**
   * 使用者於 12:26 安裝或覆蓋升級了 App。
   * 由於 `backup_rules.xml` 之前排除了 `englishcoach_onboarding_preferences.xml`（或被清除過 Onboarding 標記），App 啟動時發現 Onboarding 未完成，因此展示了引導畫面。
   * 使用者以為這是「全新安裝」，但背後的 `english_coach.db` **原封不動地保留了 10 月 26 日的舊資料**。
   * 系統在升級資料庫時，執行了 `MIGRATION_4_5`。
   * 依據需求規範「CRITICAL: Zero data loss，既有使用者升級必須 100% 保留歷史真實成績（11/15，73.3%）」，遷移程式碼非常正確地合成了 `legacy_session_v4`。
   * 使用者一點完 Onboarding 進入首頁，立刻看見了被合成保留的 73.3%！

---

## 五、為什麼 Release Candidate 測試能顯示 `--`？

在先前 Release Candidate 驗收中，為了測試「全新使用者」情境，曾執行過：
```bash
adb shell pm clear com.andy.englishcoach
```
* `pm clear` 會將裝置上舊的 `english_coach.db` 與所有 `shared_prefs` **全部徹底抹除**。
* 在資料庫為空的狀態下完成 Onboarding，`quiz_sessions` 筆數 = 0，`MIGRATION_4_5` 的 `HAVING ... > 0` 不成立，因此 Dashboard 確實完美顯示 **`--`** 與 **`尚無測驗紀錄`**。
* **差異核心**：
  * **真機乾淨狀態（Clean Install）**：`quiz_sessions` = 0 筆 $\longrightarrow$ 顯示 **`--`**。
  * **真機帶歷史升級狀態（Legacy Upgrade）**：`quiz_sessions` = 1 筆（合成 legacy） $\longrightarrow$ 顯示 **`73.3%`**。
  * 使用者目前所處的，正是**帶有舊資料的升級狀態**，而非乾淨狀態。

---

## 六、根本決策建議（Next Steps）

這是一個**業務規範與使用場景的認知對齊問題**，而非程式邏輯計算錯誤：

### 關鍵矛盾點：
1. 需求一方面要求：**「嚴禁刪除舊資料，舊用戶升級必須保留其真實累積的歷史正確率（11/15 = 73.3%）」**。
2. 另一方面使用者測試時卻預期：**「我重新看到 Onboarding，進去後應該是全新狀態（顯示 `--`）」**。

### 建議處理方案：

#### 方案 A：確認此 11 題 / 4 題是否為無價值的測試殘留資料
* 若這 15 題只是先前工程師或 QA 在該手機上的測試殘留數據，使用者並非真正的線上舊用戶：
  * 建議在實體機執行標準全新安裝清理（`adb shell pm clear com.andy.englishcoach`）。
  * 乾淨啟動後，Onboarding 評估測驗絕不寫入 Room，Dashboard 將保證穩定顯示 **`--`** 與 **`尚無測驗紀錄`**。

#### 方案 B：若業務判定「凡重走 Onboarding 就代表使用者要重新開始」
* 若產品規則定義「只要使用者重新走過 Onboarding，先前所有的舊單字進度與測驗正確率一律歸零重置」：
  * 可在 `OnboardingViewModel.completeOnboarding()` 中主動調用 `quizRepository.clearQuizHistory()`。
  * **權衡**：此做法會清空換機還原之付費用戶的歷史單字 SM-2 記憶進度。

#### 方案 C：若業務判定「正式發布前不保留任何 Pre-release 的 Legacy 合成資料」
* 若確定目前所有 Android 使用者均屬內部測試階段、無須保護線上舊用戶的 11/15 成績：
  * 可修改 `MIGRATION_4_5`，移除 `INSERT INTO quiz_sessions ... SELECT ... FROM word_progress` 合成邏輯，讓 `quiz_sessions` 一律由第一筆正式 Daily Quiz 開始記錄。
  * 如此一來，即使資料庫內有舊的 `word_progress`，`quiz_sessions` 也保持為空，Dashboard 必定顯示 **`--`**。

---

## 診斷限制遵循聲明
本報告全過程嚴格遵行唯讀規範：
* `com.andy.englishcoach` 應用程式資料完整未清除。
* SQLite `quiz_sessions` 與 `word_progress` 零刪除、零異動。
* SM-2 參數與複習排程保持原樣。
* 原始碼未作任何變更。
