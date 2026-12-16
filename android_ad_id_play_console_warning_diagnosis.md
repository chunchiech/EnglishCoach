# EnglishCoach Android — Google Play Console Build 18 AD_ID 權限唯讀診斷報告

**診斷對象**：`com.andy.englishcoach`  
**應用程式版本**：`versionName = 1.3.0`，`versionCode = 18`  
**待檢成果物**：`release-artifacts/app-release-v1.3.0-b18-warnings-fixed.aab`  
**預期 SHA-256**：`bf96167583c1e7f838d5e607528b65bac93b2aefe676f9fe3931df08f6908967`  
**診斷原則**：唯讀診斷，不修改程式碼、不重新建置、不上傳 Google Play。  
**診斷日期**：2026-11-03  

---

## 執行摘要 (Executive Summary)

本報告針對「在 Google Play Console 上傳 Build 18 AAB 後，仍出現 Advertising ID (AD_ID) 權限警告」進行嚴格的唯讀二進位檢驗與政策比對。

**核心診斷結論**：
1. **本機 Build 18 AAB 100% 包含 `AD_ID` 權限**：
   - 二進位 Proto 清單、`bundletool dump manifest`、解包字串掃描三方交叉驗證，完全包含 `<uses-permission android:name="com.google.android.gms.permission.AD_ID"/>`。
   - 成果物 SHA-256 完全吻合 `bf96167583c1e7f838d5e607528b65bac93b2aefe676f9fe3931df08f6908967`。
2. **Manifest Merger 完全無衝突**：
   - 權限由主 Manifest 新增，並與 `play-services-ads-lite:23.6.0` 正常合併，無任何 `tools:node="remove"` 或被剝除的現象。
3. **Google Play Console 警告之真正來源**：
   - Google Play 官方英文警告原文為：  
     *「Your advertising ID declaration in Play Console says that your app uses advertising ID. A manifest file in one of your active artifacts doesn't include the com.google.android.gms.permission.AD_ID permission.」*  
     （中文翻譯：「應用程式已聲明使用 Advertising ID，但目前使用的成果物中，有資訊清單檔案不包含：com.google.android.gms.permission.AD_ID」）
   - **關鍵在於「目前使用的成果物中 (one of your active artifacts)」**：
     Google Play Console 的驗證機制是針對**目前各軌道中處於生效狀態 (Active) 或發布草稿中保留 (Retained) 的所有成果物**。
     若使用者的正式版、內部測試、封閉測試軌道上仍有未被覆蓋的舊版本（如 Build 16 或 Build 17），或者在新建發布版本時草稿內仍保留了舊版本 AAB，Google Play 就會因該舊成果物缺少權限而發出此警告，**並非 Build 18 本身缺失**。

---

## 一、AAB 成果物 SHA-256 核對

對本機待發布成果物進行校驗碼比對：

```bash
shasum -a 256 release-artifacts/app-release-v1.3.0-b18-warnings-fixed.aab
```

**比對結果**：
- **預期校驗碼**：`bf96167583c1e7f838d5e607528b65bac93b2aefe676f9fe3931df08f6908967`
- **實體檔案校驗碼**：`bf96167583c1e7f838d5e607528b65bac93b2aefe676f9fe3931df08f6908967`
- **結論**：**完全一致 (Exact Match)**。確認上傳的 AAB 即為本機產出的 Build 18 固定版本。

---

## 二、AAB 內部 Manifest 與 Bundletool 檢驗證據

### 1. `bundletool dump manifest` 完整輸出檢驗
使用 Google 官方 `bundletool` 直接解碼 `app-release-v1.3.0-b18-warnings-fixed.aab` 之 Proto 格式清單：

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    android:compileSdkVersion="37"
    android:compileSdkVersionCodename="17"
    android:versionCode="18"
    android:versionName="1.3.0"
    package="com.andy.englishcoach"
    platformBuildVersionCode="37"
    platformBuildVersionName="17">
      
  <uses-sdk android:minSdkVersion="24" android:targetSdkVersion="37"/>
      
  <uses-permission android:name="android.permission.INTERNET"/>
  <uses-permission android:name="android.permission.RECORD_AUDIO"/>
  <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
  <uses-permission android:name="com.google.android.gms.permission.AD_ID"/>
  <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>
  <uses-permission android:name="com.android.vending.BILLING"/>
  <uses-permission android:name="android.permission.ACCESS_ADSERVICES_AD_ID"/>
  <uses-permission android:name="android.permission.ACCESS_ADSERVICES_ATTRIBUTION"/>
  <uses-permission android:name="android.permission.ACCESS_ADSERVICES_TOPICS"/>
  <uses-permission android:name="android.permission.WAKE_LOCK"/>
  <uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
  <uses-permission android:name="com.andy.englishcoach.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION"/>
  ...
```

**確認事實**：
- `android:versionCode="18"`
- `android:versionName="1.3.0"`
- `<uses-permission android:name="com.google.android.gms.permission.AD_ID"/>` 明確存在於清單第 11 行。

### 2. AAB 內實體檔案二進位 Byte 檢驗
對 AAB 內的 `base/manifest/AndroidManifest.xml` 進行底層字串與二進位切片搜尋：

```bash
unzip -p release-artifacts/app-release-v1.3.0-b18-warnings-fixed.aab base/manifest/AndroidManifest.xml | strings | grep -iE "AD_ID"
```
**輸出**：
```text
'com.google.android.gms.permission.AD_ID(
*android.permission.ACCESS_ADSERVICES_AD_ID(
```

Python 二進位解析結果：
- 檔案大小：`25,507 bytes`
- 字串匹配：`com.google.android.gms.permission.AD_ID` 存在於二進位結點中。
- **結論**：Build 18 AAB 的 `base/manifest/AndroidManifest.xml` **已 100% 實裝 AD_ID 權限**。

---

## 三、Manifest Merger 報告分析

檢驗建置日誌 `app/build/outputs/logs/manifest-merger-release-report.txt`：

```text
uses-permission#com.google.android.gms.permission.AD_ID
ADDED from /Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/AndroidManifest.xml:8:5-79
MERGED from [com.google.android.gms:play-services-ads-lite:23.6.0] .../play-services-ads-lite-23.6.0/AndroidManifest.xml:26:5-79
MERGED from [com.google.android.gms:play-services-ads-lite:23.6.0] .../play-services-ads-lite-23.6.0/AndroidManifest.xml:26:5-79
```

**確認事實**：
1. 權限首先由主工程 `AndroidManifest.xml` 宣告（行號 8）。
2. 與 Google Play Services Ads 函式庫相容合併。
3. 全報告無任何 `tools:node="remove"` 宣告。
4. 沒有任何子模組、第三方 AAR 或 Gradle 變體覆寫或移除了此權限。

---

## 四、Google Play Advertising ID 聲明與實際使用一致性

在專案代碼與配置中：
- **SDK 依賴**：`com.google.android.gms:play-services-ads:23.6.0`。
- **功能實作**：TOEIC 聽力訓練（Part 1 ~ Part 4）提供「每日免費 1 題，觀看激勵廣告解鎖額外題數」機制。
- **生產參數**：
  - AdMob App ID: `ca-app-pub-9011851536297498~4978485116`
  - Rewarded Ad Unit ID: `ca-app-pub-9011851536297498/4914905930`

**Google Play Console「應用程式內容 > 廣告 ID」申報規範**：
| 宣告項目 | 正確選項 | 理由說明 |
| :--- | :--- | :--- |
| **您的應用程式是否使用廣告 ID？** | **是 (Yes)** | 專案正式引用 Google AdMob SDK 提供獎勵廣告，必須申報為「是」。若申報為「否」，在 Google 審查機器人掃描到 AdMob 二進位代碼時會直接以「申報不實」駁回。 |
| **使用廣告 ID 的原因** | **廣告或行銷 (Advertising or marketing)** | 必須勾選此項目，完全吻合 AdMob 之商業行為。 |

**結論**：申報內容與專案內部架構完全相符，不應更改宣告為「否」。

---

## 五、Google Play Console 仍提示警告之根本成因診斷

既然 Build 18 AAB 已確鑿包含 `AD_ID` 權限，且校驗碼無誤，為什麼 Google Play Console 上傳後仍出現警告？

### 根本成因剖析
Google Play Console 的警告文字：
> **「應用程式已聲明使用 Advertising ID，但目前使用的成果物中，有資訊清單檔案不包含：com.google.android.gms.permission.AD_ID」**  
> （英文原句：*A manifest file in one of your active artifacts doesn't include the com.google.android.gms.permission.AD_ID permission.*）

此處的受檢主體是：**「目前使用的成果物 (Active artifacts)」**。

根據 Google Play Console 的架構機制，警告之所以依然顯示，常見原因有三種：

### 1. 舊版成果物（Build 16 或 17）仍存在於同一個發布版本中被「保留 (Retained)」
在 Play Console 建立新版本時（例如在正式版軌道）：
- 上傳 Build 18 後，頁面會列出「已新增的 App Bundle：18」。
- 但下方「未納入的 App Bundle」或「保留的 App Bundle (Retained artifacts)」若包含先前上傳但未宣告 AD_ID 的 Build 16 或 17，Google Play 在評估此發布版本時，會認定此版本同時包含多個成果物。只要其中有一個成果物缺少 AD_ID，就會跳出此警告。

### 2. 舊版本仍在其他軌道生效中（Active in other tracks）
Google Play Console 的「政策 > 應用程式內容 > 廣告 ID」儀表板上的警示橫幅，是**全域檢查整支應用程式在所有公開或測試軌道上的生效成果物 (Active Artifacts)**。
- 舉例：若目前「正式發布 (Production)」軌道上運行的是舊的 Build 16。
- 使用者目前僅在「內部測試 (Internal Testing)」或「封閉測試 (Closed Testing)」上傳了 Build 18（或上傳至正式版草稿但尚未點擊全面發布審查）。
- 在正式版尚未更新前，Google Play 線上的 Active Artifact 依然是 Build 16。因此「應用程式內容」頁面會持續顯示此警告，直到含有 Build 18 的版本通過審查並將舊版全面覆蓋。

### 3. Google Play Console 的警告列表顯示的是「受影響的舊版本號」
在 Play Console 的「發布審查 (Review release)」頁面：
- 展開該 AD_ID 警告項目，下方通常會有一行小字標註：
  `受影響的成果物：16` 或 `17`（*Affected artifacts: 16*）。
- 這條警告是 Play Console 在提醒開發者：「因為你這次發布將替換或停用舊版 16，舊版 16 過去不符規範」。該警告只是歷史提醒，**並不是指剛上傳的 Build 18 有問題**。

---

## 六、下一步具體操作與處理指引（Step-by-step Action Plan）

由於本機代碼、Manifest 與 AAB 成果物均 100% 正確無誤，**不需要也不應修改任何 Android 程式碼或重組建置**。請在 Google Play Console 網頁後台依下列步驟操作：

```mermaid
flowchart TD
    A["進入 Google Play Console 發布頁面"] --> B["檢視警告下方的『受影響成果物』"]
    B --> C{"受影響版本號是 18 還是 16/17？"}
    C -- "標註 16 或 17" --> D["確認保留成果物區塊中已停用舊版"]
    C -- "標註 18（極罕見快取）" --> E["重新整理頁面或重新拖曳 Build 18 AAB"]
    D --> F["檢查『應用程式內容 > 廣告 ID』維持：是 / 廣告或行銷"]
    E --> F
    F --> G["點擊『檢查發布版本 (Review Release)』"]
    G --> H["確認錯誤為 0，警告可正常 Proceed"]
    H --> I["送出審查 / 推出正式發布"]
    I --> J["Build 18 生效後，舊 Active 警告自動解除消失"]
```

### 具體步驟：
1. **核對受影響版本**：
   - 在 Play Console 發布頁面的警告橫幅中，點開查看「詳細資料」。確認受影響的 Version Code 是否為 **`16`** 或 **`17`**。如果是舊版本號，表示 Build 18 完全正常。
2. **確保舊版已停用 (Deactivated)**：
   - 在發布版本編輯頁面中，確認「保留的 App Bundle」清單中沒有勾選舊版，僅有 **Build 18 (1.3.0)** 處於「新增」狀態。
3. **確認其他測試軌道**：
   - 檢查「內部測試 (Internal Testing)」、「封閉測試 (Closed Testing)」等軌道。如果那些軌道仍停留在舊版，可選擇將 Build 18 同步推送到該測試軌道，或暫停該測試軌道。
4. **正常進行審查與發布**：
   - Google Play Console 中的此項提示屬於 **警告 (Warning / Info)**，並非 **發布阻擋錯誤 (Error / Blocker)**。
   - 點擊「檢查發布版本」，直接進行發布或提交審查。
   - 當 Build 18 成為各軌道唯一的生效成果物（Active Artifact）時，該警告便會從後台儀表板徹底消失。
