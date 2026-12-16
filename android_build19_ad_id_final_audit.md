# EnglishCoach Android — Google Play Build 19 AD_ID 權限終審與唯讀診斷報告

**診斷對象**：`com.andy.englishcoach`  
**應用程式版本**：`versionName = 1.3.0`，`versionCode = 19`  
**待檢成果物**：`release-artifacts/app-release-v1.3.0-b19.aab`  
**預期 SHA-256**：`47c2cd06b03ce7e8e1266e7dc2a248bf78d2f1c8af6a6ce2098dbb63245c27ec`  
**診斷原則**：純唯讀診斷，不修改程式、不重新建置、不上傳。  
**診斷日期**：2026-11-03  

---

## 一、六大核心問題診斷結論摘要

| 檢查項目 | 檢驗工具與方法 | 實測診斷結果 | 結論判定 |
| :--- | :--- | :--- | :--- |
| **1. Build 19 AAB 的 SHA-256 校驗碼** | `shasum -a 256` 實體驗證 | `47c2cd06b03ce7e8e1266e7dc2a248bf78d2f1c8af6a6ce2098dbb63245c27ec` | **完全吻合** |
| **2. 最終 AAB 清單是否包含 AD_ID 權限** | Google `bundletool` 解碼 + 二進位 Byte 切片解析 | 明確存在 `<uses-permission android:name="com.google.android.gms.permission.AD_ID"/>` | **100% 存在** |
| **3. Manifest Merger 輸入是否有移除或覆寫** | 檢驗 `manifest-merger-release-report.txt` 全日誌 | 來源全為 `ADDED` 與 `MERGED`，全無 `REMOVED` 或 `tools:node="remove"` | **無任何移除** |
| **4. AdMob SDK 是否確實使用 Advertising ID** | 分析 `play-services-ads:23.6.0` 與 `ads-identifier:18.0.0` | AdMob 透過 `AdvertisingIdClient` 取得廣告識別碼，Android 13+ 必須依賴 `AD_ID` 權限避免零化 | **確實使用** |
| **5. Google Play 廣告 ID 聲明一致性** | 比對「政策與方案 > 應用程式內容 > 廣告 ID」 | 後台申報「是 (Yes)」+「廣告或行銷 (Advertising or marketing)」完全吻合實體 AdMob 激勵廣告行為 | **完全一致** |
| **6. 上傳之 Build 19 是否為正確成果物** | 檢查 Package ID、versionCode、簽章指紋 | `com.andy.englishcoach`、`v19`、`EnglishCoach Upload` 官方金鑰簽名 | **完全正確** |

---

## 二、Build 19 AAB SHA-256 校驗碼驗證

對待發布成果物進行實體檔案雜湊比對：

```bash
shasum -a 256 release-artifacts/app-release-v1.3.0-b19.aab
```

**輸出結果**：
```text
47c2cd06b03ce7e8e1266e7dc2a248bf78d2f1c8af6a6ce2098dbb63245c27ec  app-release-v1.3.0-b19.aab
```
- **預期值**：`47c2cd06b03ce7e8e1266e7dc2a248bf78d2f1c8af6a6ce2098dbb63245c27ec`
- **實測值**：`47c2cd06b03ce7e8e1266e7dc2a248bf78d2f1c8af6a6ce2098dbb63245c27ec`
- **核對結果**：**100% 一致 (Exact Match)**。確認上傳的 AAB 即為本機產出的正確成果物。

---

## 三、最終 AAB Manifest 包含 AD_ID 權限之技術證據

### 1. `bundletool dump manifest` 官方解碼證據
使用 Google 官方工具直接解析 `app-release-v1.3.0-b19.aab` 的 Proto 格式二進位清單：

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    android:compileSdkVersion="37"
    android:compileSdkVersionCodename="17"
    android:versionCode="19"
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
  ...
```

### 2. AAB 內實體檔案 Byte 切片比對證據
直接讀取 AAB 內部的 `base/manifest/AndroidManifest.xml`：
- **字串搜尋**：`com.google.android.gms.permission.AD_ID` 位於二進位 Byte 位移量 `1196` 處。
- **周邊 Byte 內容**：
  ```text
  /res/android ... name ... com.google.android.gms.permission.AD_ID
  ```
- **結論**：清單中**確實包含** `com.google.android.gms.permission.AD_ID`，並未在打包過程中遺失。

---

## 四、Manifest Merger 輸入分析（確認無移除或覆寫）

檢查建置產物日誌 `app/build/outputs/logs/manifest-merger-release-report.txt`：

```text
uses-permission#com.google.android.gms.permission.AD_ID
ADDED from /Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/AndroidManifest.xml:8:5-79
MERGED from [com.google.android.gms:play-services-ads-lite:23.6.0] .../play-services-ads-lite-23.6.0/AndroidManifest.xml:26:5-79
MERGED from [com.google.android.gms:play-services-ads-lite:23.6.0] .../play-services-ads-lite-23.6.0/AndroidManifest.xml:26:5-79
MERGED from [com.google.android.gms:play-services-ads-identifier:18.0.0] .../play-services-ads-identifier-18.0.0/AndroidManifest.xml:23:5-79
MERGED from [com.google.android.gms:play-services-ads-identifier:18.0.0] .../play-services-ads-identifier-18.0.0/AndroidManifest.xml:23:5-79
```

**深入檢驗結論**：
1. **來源 1**：由主專案 [`app/src/main/AndroidManifest.xml`](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/src/main/AndroidManifest.xml#L8) 明確宣告（`ADDED`）。
2. **來源 2**：由依賴函式庫 `play-services-ads-lite:23.6.0` 注入（`MERGED`）。
3. **來源 3**：由依賴函式庫 `play-services-ads-identifier:18.0.0` 注入（`MERGED`）。
4. **移除檢驗**：全文搜尋 `REMOVED` 與 `tools:node="remove"`，**匹配結果為 0**。證明不存在任何下游模組剝除或覆寫該權限。

---

## 五、AdMob SDK 與 Advertising ID 實際使用技術分析

### 1. AdMob SDK 內部運作機制
- 專案在 `app/build.gradle.kts` 中引入了 `com.google.android.gms:play-services-ads:23.6.0`。
- 其底層傳遞依賴了 `com.google.android.gms:play-services-ads-identifier:18.0.0`。
- AdMob 呼叫內部 `AdvertisingIdClient.getAdvertisingIdInfo(context)` 以取得 Android 裝置的廣告識別碼（用於個人化廣告遞送、受眾分析與轉換追蹤）。

### 2. Android 13+ (API 33+) 系統行為
- 當應用程式目標系統為 Android 13 或以上（本專案 Target SDK 為 37）：
  - **有宣告 AD_ID**：系統回傳真實廣告識別碼（例如 `964624c3-111b-49c1-b23e-e27e26d98f59`）。
  - **未宣告 AD_ID**：系統強制將回傳值抹除為全零（`00000000-0000-0000-0000-000000000000`）。
- 因此，AdMob SDK **在技術架構上確實使用 Advertising ID**。

### 3. Google Play 聲明一致性
在 Google Play Console 後台「政策與方案 > 應用程式內容 > 廣告 ID」中：
- **問題**：您的應用程式是否使用廣告 ID？
  - **答案**：**是 (Yes)**。
- **原因**：**廣告或行銷 (Advertising or marketing)**。
- **一致性評估**：
  若回答「否」，Google 審查系統在靜態二進位分析中掃描到 `AdvertisingIdClient` 時，會判定為「資料安全性與廣告宣告不實」而直接封鎖或駁回發布。
  因此，目前後台申報為「是 / 廣告或行銷」**與 SDK 實際運作 100% 一致且具備絕對合規性**。

---

## 六、為什麼 Google Play Console 仍顯示該警告？（底層機制剖析）

### 1. 警告文字的字面真正意涵
Google Play 官方原文為：
> **"A manifest file in one of your active artifacts doesn't include the com.google.android.gms.permission.AD_ID permission."**  
> （中文：「應用程式已聲明使用 Advertising ID，但目前使用的成果物中，有資訊清單檔案不包含：com.google.android.gms.permission.AD_ID」）

請特別注意英文主詞：**`one of your active artifacts`**（**目前生效中的其中一個成果物**）。

### 2. Google Play Console 警告觸發的三大根源：

```mermaid
flowchart TD
    subgraph GooglePlay[Google Play Console 後台監控機制]
        Scan["掃描整支 App 內所有軌道的 Active Artifacts"]
        Dec["廣告 ID 宣告 = 是 (Yes)"]
    end

    subgraph Tracks[發布軌道狀態]
        Prod["正式版軌道 (Production)"] -->|仍是舊版本| V16["Build 16 / 17 (無 AD_ID)"]
        Internal["內部測試軌道 (Internal)"] -->|剛上傳或未覆蓋| V18["Build 18 (已停用)"]
        Draft["目前草稿版本 (Draft Release)"] --> V19["Build 19 (已有 AD_ID)"]
    end

    Dec -. 檢驗 .-> Scan
    Scan -->|發現 V16 仍處於線上生效狀態| Warn["跳出警告：『目前使用的成果物中，有資訊清單檔案不包含 AD_ID』"]
    Scan -->|若草稿中未將舊版設為停用| Warn
```

1. **軌道殘留（其他軌道仍有舊版在運行）**：
   Google Play 的政策檢查是**全域性**的。如果正式版軌道（Production）目前線上運行的仍然是過去的舊版本（例如 Build 16 或 17），而 Build 19 僅被上傳至測試軌道或草稿中：
   **線上生效的成果物（Active Artifact）依然是 Build 16/17**！
   因此，儀表板與發布清單會一直提示「目前使用的成果物中，有資訊清單不包含 AD_ID」。
2. **發布草稿中舊版處於「保留 (Retained)」狀態**：
   在建立 Build 19 發布版本時，如果頁面下方的「保留的 App Bundle」仍掛著舊的 Build 16、17 或 18，Google Play 會認為這是一個同時向不同使用者分發多個 AAB 的 Release。只要清單中有任何一個保留成果物缺少 AD_ID，就會發出警告。
3. **警告清單上標註的是舊版本號**：
   在 Google Play 發布審查頁面上，點開該警告的「詳細資訊」，系統通常會明確標明：  
   `受影響的成果物：16`、`17` 或 `18`。  
   這意味著 Google Play 是在告訴開發者：「你即將替換的舊成果物過去不合規」，**而不是指剛上傳的 Build 19 有問題**。
4. **警告等級：Warning（非 Blocker）**：
   此項目在 Google Play Console 中屬於 **黃色三角形警告 (Warning / Info)**，並非 **紅色圓形阻擋錯誤 (Error)**。只要錯誤 (Errors) 為 0，即可順利點擊 Proceed / 儲存 / 送出審查。

---

## 七、終審結論與下一步操作步驟

### 終審結論
- **Build 19 AAB 產物完全正確無誤**。
- `AD_ID` 權限已妥善編譯並存在於二進位清單中。
- SHA-256、金鑰簽章、套件 ID 完全吻合正式發布標準。
- 本地無需修改任何程式碼，亦無需重新建置。

### 下一步操作步驟：
1. **檢查警告對象**：在 Play Console 警告下方點開「詳細資訊」，確認受影響的成果物版本是否為舊版本號（16、17 或 18）。
2. **停用保留成果物**：在版本編輯頁面的「未納入的 App Bundle」或「保留」區塊中，確認舊版已設為「停用 (Deactivated)」，確保本次發布僅包含 **Build 19 (1.3.0)**。
3. **正常進行審查與發布**：確認頁面無任何紅色錯誤（Errors: 0），直接點擊「檢查發布版本」並點擊「儲存」或「推出正式發布」。
4. **自動解除**：當 Build 19 成功發布並成為該軌道唯一生效的 Active Artifact 後，該警告即會隨之解除消失。
