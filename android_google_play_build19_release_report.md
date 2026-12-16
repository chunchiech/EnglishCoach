# EnglishCoach Android — Google Play Build 19 (versionCode 19) 發布成果報告

**專案名稱**：EnglishCoach Android  
**套件名稱 (Package ID)**：`com.andy.englishcoach`  
**應用程式版本**：`versionName = 1.3.0`，`versionCode = 19` (由 18 最小遞增)  
**目標系統 (Target SDK)**：`37` (Android 16 Developer Preview) / `minSdk = 24` (Android 7.0)  
**建置時間**：2026-11-03  
**簽章別名**：`EnglishCoach Upload` (`SHA-256: 20:98:E6:67:12:CF:BA:99:8B:5B:3D:85:DF:2D:07:15:D6:2B:D8:BC:59:1C:86:0C:A6:0C:AC:90:0F:AD:16:96`)  
**發布狀態**：成果物建置與驗證完成，**未執行任何 Google Play 自動上傳或發布，等待人工確認**。

---

## 一、修改範圍確認（最小必要修改）

本次修改嚴格遵循**最小必要原則**，僅更新版本代碼以解決 Google Play Console 版本代碼衝突：

1. **唯一修改檔案**：[`Android/EnglishCoachAndroid/app/build.gradle.kts`](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/build.gradle.kts#L31)
   ```diff
   - versionCode = 18
   + versionCode = 19
     versionName = "1.3.0"
   ```
2. **零副作用保證 (Zero Inadvertent Modification)**：
   - **Dashboard Accuracy V2**：完全保留，各等級獨立過濾、Legacy 隔離、新使用者 `--` 邏輯不受任何影響。
   - **Room 資料庫與 Migration**：維持 Room v6 結構與 `MIGRATION_5_6`，不修改既有使用者單字進度與 SM-2 排程。
   - **SM-2 演算法**：完全不受任何影響。
   - **AdMob 生產環境配置**：維持生產 App ID (`ca-app-pub-9011851536297498~4978485116`) 與 Rewarded Ad Unit ID (`ca-app-pub-9011851536297498/4914905930`)。
   - **Google Play Billing**：維持 Monthly Subscription 與 In-App Purchase 完整架構。
   - **iOS 程式碼**：零更動。

---

## 二、AAB Manifest、AD_ID 權限與簽章檢驗

使用 Google 官方 `bundletool` 直接解碼全新產出之 `app-release-v1.3.0-b19.aab`：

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

### 檢驗結果摘要
- **Package ID**：`com.andy.englishcoach` (完全一致)
- **versionCode**：`19` (成功遞增)
- **versionName**：`1.3.0` (完全一致)
- **AD_ID 權限**：`<uses-permission android:name="com.google.android.gms.permission.AD_ID"/>` 確認在清單內，政策合規。
- **AAB 簽章**：經 `jarsigner -verify` 驗證，由 `EnglishCoach Upload` 簽名，驗證狀態為 `jar verified`。
- **APK 簽章**：經 `apksigner verify` 驗證，採用 APK Signature Scheme v2，SHA-256 指紋為 `20:98:E6:67:12:CF:BA:99:8B:5B:3D:85:DF:2D:07:15:D6:2B:D8:BC:59:1C:86:0C:A6:0C:AC:90:0F:AD:16:96`。

---

## 三、Native Debug Symbols 驗證 (Build 19)

針對 Build 19，已重新將 4 種 ABI 的動態函式庫完整打包至 `native-debug-symbols-v1.3.0-b19.zip`：

```text
Archive:  release-artifacts/native-debug-symbols-v1.3.0-b19.zip
  Length      Date    Time    Name
---------  ---------- -----   ----
        0  11-02-2026 20:59   armeabi-v7a/
 11608808  11-02-2026 20:59   armeabi-v7a/libtranslate_jni.so
     7252  11-02-2026 20:59   armeabi-v7a/libandroidx.graphics.path.so
        0  11-02-2026 20:59   x86/
 17258012  11-02-2026 20:59   x86/libtranslate_jni.so
     9284  11-02-2026 20:59   x86/libandroidx.graphics.path.so
        0  11-02-2026 20:59   arm64-v8a/
 16361048  11-02-2026 20:59   arm64-v8a/libtranslate_jni.so
    10096  11-02-2026 20:59   arm64-v8a/libandroidx.graphics.path.so
        0  11-02-2026 20:59   x86_64/
 17371632  11-02-2026 20:59   x86_64/libtranslate_jni.so
    10760  11-02-2026 20:59   x86_64/libandroidx.graphics.path.so
---------                     -------
 62636892                     12 files
```

---

## 四、單元測試成果 (Unit Test Suite)

執行命令：`./gradlew testDebugUnitTest`  
- **測試結果**：**100% successful** (0 失敗, 0 錯誤)。
- **涵蓋範圍**：DashboardViewModel、Accuracy Initialization、SM-2 Engine、QuizRepository、Billing Foundation & End-to-End、AdMob Rewarded Combo、Voice Translation 等全功能模組。

---

## 五、正式發布成果物清單與 SHA-256 校驗碼

所有檔案已生成並妥善存放於 [`Android/EnglishCoachAndroid/release-artifacts/`](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/release-artifacts/)：

| 檔案名稱 | 檔案大小 | SHA-256 校驗碼 | 說明 |
| :--- | :--- | :--- | :--- |
| **`app-release-v1.3.0-b19.aab`** | 53.07 MB | `47c2cd06b03ce7e8e1266e7dc2a248bf78d2f1c8af6a6ce2098dbb63245c27ec` | Google Play 正式上傳用 App Bundle (versionCode 19) |
| **`app-release-v1.3.0-b19.apk`** | 82.19 MB | `b5d73defe66e4105395aeb74beb35cb9a654e49082a3234595fc2a39f8feaef5` | 實機測試與側載用 Release Universal APK |
| **`native-debug-symbols-v1.3.0-b19.zip`** | 25.80 MB | `1343d5d75438a5d1915866b6d538e20915b44df0667d5295539ecd6157dc5f05` | 4 種 ABI 原生偵錯符號歸檔包 |
| **`output-metadata-v1.3.0-b19.json`** | 712 B | `7d627667ae3e8a438a159ee5219bba66d1eae0e3c8ae41fc36fae032f8d73f02` | AGP 建置中繼資訊，註記 versionCode: 19 |

---

## 六、Google Play Console 上傳操作指引

1. 前往 Google Play Console 的發布軌道（正式版或測試版）。
2. 在「應用程式套件」區塊點擊上傳，選擇：  
   [`Android/EnglishCoachAndroid/release-artifacts/app-release-v1.3.0-b19.aab`](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/release-artifacts/app-release-v1.3.0-b19.aab)
3. 若 Google Play Console 要求手動上傳符號檔，上傳：  
   [`Android/EnglishCoachAndroid/release-artifacts/native-debug-symbols-v1.3.0-b19.zip`](file:///Users/andy/EnglishCoach/Android/EnglishCoachAndroid/release-artifacts/native-debug-symbols-v1.3.0-b19.zip)
4. 確認「保留的成果物」中已無衝突版本，點擊「檢查發布版本」。
5. **目前維持未自動上傳狀態，待人工確認後即可手動上傳。**
