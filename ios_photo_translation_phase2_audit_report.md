# EnglishCoach iOS Photo Translation — Phase 2 功能差距稽核與補強完成報告

**報告日期**: 2026-11-25  
**目標平臺**: iOS 16.0+ (SwiftUI, SQLite3, Apple Vision, Apple Translation Framework)  
**稽核與開發狀態**: 全部差距補強完畢，單元測試與建置 100% 通過  

---

## 一、Phase 2 功能差距稽核與落實對照表

| 需求項目 | Phase 1 差距現況 | Phase 2 補強實作成果 | 狀態 |
| :--- | :--- | :--- | :--- |
| **1. 一般英文單字收藏** | 僅支援 TOEIC 3,600 字庫單字比對，無法收藏一般非 TOEIC 生詞 | 支援 TOEIC 與非 TOEIC 一般單字收藏；未知單字不捏造中文解釋，保留來源句子與上下文翻譯；支援取消收藏與大小寫去重防重複收藏 | **已完成** |
| **2. 個人收藏與 SM-2 資料隔離** | 直接寫入 `words` 表覆寫原始 TOEIC `learned` 與 `easiness_factor` | 建立專屬 `user_saved_words` 表，獨立 EF、interval、repetition、next_review_date；取消收藏與複習完全不影響 TOEIC 3,600 題庫 | **已完成** |
| **3. 個人收藏複習介面** | 缺乏個人收藏單字庫與獨立複習頁面 | 實作 `PersonalSavedWordsView`，支援即時搜尋、滑動刪除、待複習計數、卡片正反面翻轉、中文釋義、語音朗讀、答對/答錯更新獨立 SM-2 | **已完成** |
| **4. 照片翻譯紀錄** | 翻譯完成離開頁面即消失，無任何紀錄保存 | 建立 `photo_translation_history` 資料表，翻譯成功無感自動保存原文、譯文與時間；提供 `PhotoTranslationHistoryView` 檢視、複製與單筆/全部刪除；預設不儲存原始照片 | **已完成** |
| **5. 隱私與資料庫相容性** | 需確認向前相容與隱私保護 | 純本機 Apple Vision 與 Translation，無第三方 AI API，未上傳照片；SQLite 採 `CREATE TABLE IF NOT EXISTS` 具備冪等性；TOEIC 3,600 單字庫 100% 完整 | **已完成** |
| **6. 測試覆蓋** | 需驗證 12 項關鍵指標 | 新增 `PhotoTranslationPhase2Tests`，12 項測試全數通過；結合既有測試共 41 項測試全數綠燈 | **已完成** |

---

## 二、未完成項目 (Unfinished Items)

- **無**。所有使用者指定的 6 大功能需求（一般單字收藏、SM-2 資料隔離、複習介面、翻譯紀錄、隱私與資料庫檢查、完整測試覆蓋）已全部開發完成並經測試驗證。

---

## 三、實際修改與新增檔案清單

| 檔案路徑 | 異動類型 | 說明 |
| :--- | :--- | :--- |
| `EnglishCoach/Models/Word.swift` | 修改 | 新增 `UserSavedWord`（個人收藏模型）與 `PhotoTranslationHistoryItem`（翻譯歷史模型）資料結構 |
| `EnglishCoach/Database/DatabaseManager.swift` | 修改 | 建立 `user_saved_words` 與 `photo_translation_history` 兩張資料表與索引；實作收藏 CRUD、獨立 SM-2 演算法更新、到期查詢、翻譯歷史管理 |
| `EnglishCoach/Views/ScreenshotTranslationView.swift` | 修改 | 擴充內文英文單字擷取（TOEIC 與一般單字並列）；支援點擊收藏/取消收藏（串接隔離 API）；翻譯成功自動寫入歷史；導覽列整合歷史紀錄與收藏庫快捷入口 |
| `EnglishCoach/Views/PersonalSavedWordsView.swift` | 新增 | 個人收藏單字清單檢視、關鍵字搜尋、待複習篩選、卡片翻面複習、發音朗讀、SM-2 答題更新與手動收藏功能 |
| `EnglishCoach/Views/PhotoTranslationHistoryView.swift` | 新增 | 照片翻譯歷史紀錄檢視清單、全文展開對照、一鍵複製原文/譯文、滑動刪除單筆與清空歷史功能（符合無照片暫存之隱私規範） |
| `EnglishCoachTests/PhotoTranslationPhase2Tests.swift` | 新增 | 包含 TOEIC/非 TOEIC 收藏、去重、取消收藏、搜尋、獨立 SM-2、TOEIC 題庫隔離、到期複習、翻譯歷史保存/刪除、Migration 冪等性、3,600 題庫完整性等 12 項單元測試 |
| `EnglishCoach.xcodeproj/project.pbxproj` | 修改 | 註冊 `PersonalSavedWordsView.swift`、`PhotoTranslationHistoryView.swift` 與 `PhotoTranslationPhase2Tests.swift` 至 Xcode 專案建置目標 |

---

## 四、SQLite 資料庫 Migration 架構設計

本階段新增兩張獨立資料表，於 `DatabaseManager.createTables()` 中採向前相容且具冪等性之語法執行：

```sql
-- 1. 個人單字收藏表（與 TOEIC 3,600 題庫 words 表完全隔離）
CREATE TABLE IF NOT EXISTS user_saved_words (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    word TEXT NOT NULL UNIQUE,
    phonetic TEXT DEFAULT '',
    translation TEXT DEFAULT '',
    source_sentence TEXT DEFAULT '',
    source_translation TEXT DEFAULT '',
    toeic_word_id INTEGER,
    is_toeic_word INTEGER DEFAULT 0,
    easiness_factor REAL DEFAULT 2.5,
    interval_days INTEGER DEFAULT 0,
    repetition_count INTEGER DEFAULT 0,
    next_review_date TEXT,
    correct_count INTEGER DEFAULT 0,
    wrong_count INTEGER DEFAULT 0,
    created_at TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_user_saved_words_next_review ON user_saved_words (next_review_date);
CREATE INDEX IF NOT EXISTS idx_user_saved_words_word ON user_saved_words (word);

-- 2. 照片翻譯歷史紀錄表（符合隱私保護，預設不永久保存相片檔案）
CREATE TABLE IF NOT EXISTS photo_translation_history (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    original_text TEXT NOT NULL,
    translated_text TEXT NOT NULL,
    created_at TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_photo_trans_created_at ON photo_translation_history (created_at);
```

### SM-2 演算法隔離規範
個人收藏單字採用與既有系統完全相同之 SuperMemo SM-2 標準演算法：
- 答對時品質參數 $q = 4$，答錯時 $q = 1$。
- 若 $q < 3$：重設 $repetition\_count = 0$，$interval = 1$ 天。
- 若 $q \ge 3$：依 $repetition\_count$ 依序給予 1 天、6 天或 $\text{round}(interval \times EF)$。
- 難度係數更新：$EF' = EF + (0.1 - (5 - q) \times (0.08 + (5 - q) \times 0.02))$，並限制 $EF \ge 1.3$。
- **資料隔離保證**：所有更新僅作用於 `user_saved_words` 資料表，`words` 表的 `learned`、`easiness_factor`、`interval_days`、`correct_count` 等欄位保持 100% 不受干擾。

---

## 五、測試數量與驗證結果

### 1. Phase 2 專屬單元測試 (`PhotoTranslationPhase2Tests.swift`)
執行指令：`xcodebuild test-without-building ... -only-testing:EnglishCoachTests/PhotoTranslationPhase2Tests`
| 測試項目 | 測試涵蓋目標 | 結果 |
| :--- | :--- | :--- |
| `testSaveToeicWord_preservesOfficialDefinitionAndSetsToeicFlag` | 驗證 TOEIC 單字收藏與官方釋義保存 | **PASSED** (0.122s) |
| `testSaveGeneralNonToeicWord_doesNotFabricateTranslation_preservesContext` | 驗證非 TOEIC 單字不捏造中文釋義並保存來源上下文 | **PASSED** (0.003s) |
| `testPreventDuplicateCollection` | 驗證大小寫去重與防重複收藏機制 | **PASSED** (0.009s) |
| `testRemoveUserSavedWord` | 驗證取消收藏與移出個人字庫 | **PASSED** (0.005s) |
| `testSearchSavedWords` | 驗證單字、中文釋義與例句關鍵字即時搜尋 | **PASSED** (0.007s) |
| `testUserSavedWordSM2_correctAndWrongUpdates` | 驗證獨立 SM-2 答對/答錯間隔與難度係數更新計算 | **PASSED** (0.005s) |
| `testToeicSM2DataIsolation_savedWordActionsDoNotMutateWordsTable` | 驗證收藏與複習操作對 `words` 表零副作用之資料隔離性 | **PASSED** (0.212s) |
| `testGetSavedWordsDueForReview` | 驗證到期單字查詢篩選與待複習計數 | **PASSED** (0.010s) |
| `testAddPhotoTranslationHistory_preservesFullTextAndTimestamp` | 驗證翻譯歷史文字儲存與時間戳記 | **PASSED** (0.031s) |
| `testDeletePhotoTranslationHistory` | 驗證翻譯歷史單筆刪除與清空功能 | **PASSED** (0.004s) |
| `testSQLiteMigration_idempotentAndSafe` | 驗證 SQLite Migration 冪等性與多次執行無錯誤 | **PASSED** (0.209s) |
| `testToeicVocabulary3600Integrity` | 驗證 TOEIC 3,600 題庫單字總數與各級分類完整無損 | **PASSED** (0.107s) |

**小結**：`Executed 12 tests, with 0 failures in 0.724 seconds` (**PASSED**)。

### 2. Phase 1 OCR 測試 (`PhotoTranslationOCRTests.swift`)
- 涵蓋空間排序、大圖縮放、低信心判定、段落對照等 10 項測試。
- **小結**：`Executed 10 tests, with 0 failures in 0.215 seconds` (**PASSED**)。

### 3. 語音翻譯模組回歸測試 (`SpeechTranslationTests.swift`)
- 涵蓋語音辨識、方向切換、離線翻譯、錯誤復原等 19 項測試。
- **小結**：`Executed 19 tests, with 0 failures in 1.327 seconds` (**PASSED**)。

**總計**：合計 41 項單元測試，全數通過（0 failures, 0 errors）。

---

## 六、完整 Build 結果

- **建置指令**：`xcodebuild build-for-testing -project EnglishCoach.xcodeproj -scheme EnglishCoach -destination 'platform=iOS Simulator,name=iPhone 17' -quiet`
- **建置狀態**：`** TEST BUILD SUCCEEDED **`（Exit code: 0）
- **相容性檢查**：
  - Android 專案零異動（`git diff Android` 僅保留使用者先前未提交之修改，未新增任何更動）。
  - 未執行 Git commit、Git push、或 App Store Connect 上傳發布。
  - Bundle ID、IAP Product ID、StoreKit 設定保持 100% 原始狀態。

---

## 七、尚存風險評估與因應對策 (Residual Risks & Mitigation)

| 風險項目 | 潛在影響 | 現行因應對策與防禦機制 |
| :--- | :--- | :--- |
| **1. 實機相機權限遭拒** | 使用者在系統設定中關閉相機權限導致無法拍照 | 實作 `AVCaptureDevice.authorizationStatus` 判斷，主動彈出友善導引對話框，提供「前往設定」直達按鈕，並引導使用者切換至相簿選取。 |
| **2. 長期使用累積大量翻譯文字** | 頻繁翻譯造成 `photo_translation_history` 筆數膨脹 | 建立 `idx_photo_trans_created_at` 索引以保障高速查詢；提供「清空紀錄」功能並嚴格遵循不儲存實體相片，單筆紀錄僅佔數百 bytes，儲存開銷微小。 |
| **3. 非 TOEIC 單字無釋義** | 使用者收藏專業或冷僻單字時缺乏中文解釋 | 嚴格禁止捏造虛假釋義，預設標記「暫無官方詞典釋義」，並完整保存該單字於圖片文章中出現的來源句子與句子譯文，協助使用者依上下文高效複習。 |
| **4. Apple Translation 語言套件離線狀態** | 在無網路且未預先下載 iOS 18 離線翻譯套件的實機上翻譯可能延遲 | `TranslationService` 內建超時與降級對照機制，並提供重試按鈕與操作指引。 |
