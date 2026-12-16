# EnglishCoach Android — Google Play 最終發布就緒檢查報告

**檢驗日期**：2026-11-03  
**專案名稱**：EnglishCoach Android  
**發布包 ID (Package ID)**：`com.andy.englishcoach`  
**正式版本號**：`versionName = 1.3.0`  
**內部構建號**：`versionCode = 17`（升級自 `16`，徹底防止 Google Play Console 版本衝突）  
**目標 API 層級**：`targetSdkVersion = 37`（Android 17, Google Play 官方最新合規標準）  
**最低支援系統**：`minSdkVersion = 24`（Android 7.0 Nougat）  
**發布狀態**：🚀 **READY FOR GOOGLE PLAY CONSOLE UPLOAD (產物就緒，未執行上傳)**

---

## 一、發布版本與 VersionCode 審核

### 1. VersionCode 遞增與衝突防護
- **歷史背景查核**：先前已存在 `versionCode = 16` 的正式封包發布紀錄（`release-artifacts-synced-20261031/app-release-v1.3.0-b16-toeic-full-sync.apk` 及 `app-release-v1.3.0-b16-toeic-enabled.apk`）。
- **Google Play 規則要求**：Google Play Console 要求新上傳的 AAB `versionCode` 必須嚴格大於帳戶內曾經上傳或發布過的最高數字，重複使用 `versionCode = 16` 將遭到系統直接拒絕。
- **調整結果**：
  - `versionCode` 正式由 `16` 升級為 **`17`**。
  - `versionName` 維持為 **`1.3.0`**，與本次 Dashboard Accuracy V2 大版本號完全一致。
  - 修改位置：[`app/build.gradle.kts`](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/build.gradle.kts#L31-L32)。

### 2. 構建輸出中繼資料驗證 (`output-metadata.json`)
```json
{
  "version": 3,
  "artifactType": { "type": "APK", "kind": "Directory" },
  "applicationId": "com.andy.englishcoach",
  "variantName": "release",
  "elements": [
    {
      "type": "SINGLE",
      "filters": [],
      "attributes": [],
      "versionCode": 17,
      "versionName": "1.3.0",
      "outputFile": "app-release.apk"
    }
  ],
  "minSdkVersionForDexing": 24
}
```

---

## 二、Release AAB 簽章與金鑰安全查驗

由官方發布密鑰庫（`key.properties` 引導之生產用 KeyStore）完成正式簽章，經由 `jarsigner` 與 `openssl` 深入比對驗證：

| 檢驗維度 | 檢驗標準 | 實際輸出證據 | 查驗結果 |
|---|---|---|---|
| **簽署架構 (AAB)** | JAR Signing (v1 scheme) | `jar verified.`（由 `jarsigner -verify` 通過驗證） | ✅ 合規 |
| **證書主體 (Subject DN)** | 官方發布主體 | `CN=EnglishCoach Upload, OU=Mobile, O=EnglishCoach, L=Taipei, ST=Taiwan, C=TW` | ✅ 一致 |
| **證書頒發者 (Issuer DN)** | 官方根憑證 | `CN=EnglishCoach Upload, OU=Mobile, O=EnglishCoach, L=Taipei, ST=Taiwan, C=TW` | ✅ 一致 |
| **SHA-256 指紋** | 官方發布指紋 | `20:98:E6:67:12:CF:BA:99:8B:5B:3D:85:DF:2D:07:15:D6:2B:D8:BC:59:1C:86:0C:A6:0C:AC:90:0F:AD:16:96` | ✅ 完全匹配 |
| **SHA-1 指紋** | 官方發布指紋 | `5C:34:ED:15:BE:49:EE:46:5A:F4:E3:07:9C:18:A2:12:8E:A4:F6:5D` | ✅ 完全匹配 |
| **金鑰有效期限** | 長期有效 | `Not After : Feb 6 23:52:01 2054 GMT` (有效至 2054 年) | ✅ 有效期充裕 |

---

## 三、AAB 程式碼審計：Dashboard Accuracy V2 完整性

解編譯並萃取 `app-release.aab` 內部核心檔案 `base/dex/classes.dex`，確認經由 R8 混淆最佳化後，本次 V2 架構程式碼皆完整編譯並打包於正式 AAB 中：

1. **DAO 等級篩選查詢符號**：
   - `getOfficialAccuracySummaryByLevel` 符號存在。
   - `getLegacyAccuracySummary` 符號存在。
   - SQLite 查詢式：`WHERE quiz_type IN ('DAILY_QUIZ', 'REVIEW_QUIZ') AND level_id = ?` 存在。
2. **Room 遷移腳本與結構**：
   - `ALTER TABLE quiz_sessions ADD COLUMN level_id TEXT` 存在。
   - `CREATE INDEX IF NOT EXISTS index_quiz_sessions_level_id` 存在。
   - `CREATE INDEX IF NOT EXISTS index_quiz_sessions_level_id_quiz_type` 存在。
3. **資料表建構式**：
   - `CREATE TABLE IF NOT EXISTS quiz_sessions (id TEXT, quiz_type TEXT, timestamp_ms INTEGER, date TEXT, correct_count INTEGER, wrong_count INTEGER, total_count INTEGER, level_id TEXT, PRIMARY KEY(id))` 完整收錄 `level_id`。

---

## 四、核心業務模組零迴歸檢查

本次構建在提高 `versionCode` 至 17 的同時，嚴格遵守「**不修改已驗收之測驗架構、SM-2、廣告及 Billing**」指令：

- **SM-2 間隔複習演算法**：維持原有狀態機計算與排程公式，`easiness_factor`、`interval_days`、`next_review_date` 運作如常。
- **Google Play Billing**：採用 Google Play Billing Library v7，產品代碼與訂閱處理器完整保留。
- **AdMob 廣告設定**：
  - Release Build 綁定生產 AdMob App ID (`ca-app-pub-9011851536297498~4978485116`)。
  - 獎勵廣告單元 ID (`ca-app-pub-9011851536297498/4914905930`) 正常注入。
- **自動化測試套件**：
  ```bash
  ./gradlew testDebugUnitTest
  # 執行 28 個 task，全數測試 100% 通過（BUILD SUCCESSFUL in 21s）
  ```

---

## 五、正式發布產出物清單

全部產物已妥善打包並歸檔於專案 `release-artifacts/` 目錄：

| 檔案名稱 | 說明 | 大小 | SHA-256 完整校驗碼 |
|---|---|---|---|
| [`app-release-v1.3.0-b17-accuracy-v2.aab`](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/release-artifacts/app-release-v1.3.0-b17-accuracy-v2.aab) | **Google Play 上傳主檔 (AAB)** | 53.1 MB | `a0e813c4a6c41c509555da71e34b26e6190bd4f21f0e210fb26cee6d954e5038` |
| [`app-release-v1.3.0-b17-accuracy-v2.apk`](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/release-artifacts/app-release-v1.3.0-b17-accuracy-v2.apk) | 正式簽章 Release APK (實機安裝用) | 82.3 MB | `af84ee31a88c68cf12d547f0b5f595ea464385ca27beb1fa0b9b11e47debff56` |
| [`output-metadata-v1.3.0-b17.json`](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/release-artifacts/output-metadata-v1.3.0-b17.json) | 構建元資料描述檔 | 712 B | 記載 `versionCode=17`, `versionName=1.3.0` |

---

## 六、上傳指引與後續建議

本作業**未執行任何上傳或發布動作**，產物與檢驗已完備。後續由發布負責人於 Google Play Console 執行上傳時，可依循以下檢查點：

1. **上傳目標軌道**：建議優先上傳至 **內部測試軌道 (Internal Testing)** 或 **封閉測試軌道 (Closed Testing)**。
2. **上傳檔案**：選擇 [`release-artifacts/app-release-v1.3.0-b17-accuracy-v2.aab`](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/release-artifacts/app-release-v1.3.0-b17-accuracy-v2.aab)。
3. **版本資訊確認**：
   - 套件名稱：`com.andy.englishcoach`
   - 版本名稱：`1.3.0`
   - 版本代碼：`17`
   - API 目標：`37+`
4. **版本說明範本建議**：
   ```
   【版本 1.3.0 (Build 17) 更新內容】
   - 測驗正確率架構全新優化：嚴格依據 TOEIC 目標等級（550+ 基礎、750+ 進階、860+ 金證）獨立統計正確率。
   - 歷史學習數據隔離保護：完整保留舊版歷史學習紀錄，並於獨立統計區呈現。
   - 提升複習測驗與記憶排程穩定度。
   ```
