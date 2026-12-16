# M12 Final QA Report

## 1. 安全與合規檢查
- **iOS 唯讀 (`EnglishCoach/`)**：M10–M12 全程未修改任何 iOS Swift / SwiftUI / 資源 / Xcode 檔案。
- **Android 受保護模組**：`GooglePlayBillingRepository.kt`、`BillingRepository.kt`、`PremiumEntitlementProvider.kt`、`PremiumProduct.kt`、`GooglePlayProductDetailsMapper.kt`、`AdConfiguration.kt`、`AdManager.kt`、`DailyRewardQuotaManager.kt`、`app/build.gradle.kts` 及 Room `EnglishCoachDatabase.kt`（Schema v6）均保持原狀。
- **Git 與發布安全**：保留既有 worktree，未執行 `git reset / clean / rebase / commit / push`，未產生 Release AAB，未上傳 Google Play。

---

## 2. 測試與驗收總覽

### A. Android Unit Tests & Debug APK Build（M11/M12 實際執行）
- **完整 Unit Test 套件**：`./gradlew :app:testDebugUnitTest :app:assembleDebug --offline -q`
  - **Suites**：`50`｜**Tests**：`584`｜**Failures**：`0`｜**Errors**：`0`｜**Skipped**：`0`
  - **Debug APK**：`Android/EnglishCoachAndroid/app/build/outputs/apk/debug/app-debug.apk` 編譯成功。
- **Billing / AdMob / Room v6 專項回歸**：`./gradlew :app:testDebugUnitTest --offline -q --tests "com.andy.englishcoach.billing.*" --tests "com.andy.englishcoach.ad.*" --tests "com.andy.englishcoach.data.database.RoomDatabaseTest"` → 執行通過。

### B. Compose UI & M13 OCR Instrumented Tests（Emulator `emulator-5554`）
- **命令**：`./gradlew :app:connectedDebugAndroidTest --offline -q`
- **結果**：`Tests = 43`, `Failures = 0`, `Errors = 0`, `Skipped = 0`（含 42 項 Compose UI 測試與 M13 10 案離線繁中/英文/混排 OCR 實測）。

### C. Cua Driver Emulator GUI 驗收（`Pixel_8_API_35`）
- 已透過 Cua Driver `0.73.3` 擷取並視覺確認：
  - Onboarding → Dashboard（含聖誕波波賀卡、首頁廣告按鈕、`750+` Paywall 閘門）
  - Daily Learning（4 步指南、`?` 鈕、單字卡、連續發音列）
  - Contextual Speaking（雙向切換、`翻譯這句`、`複習這個單字`）
  - TOEIC Listening Part 1–4 Hub & Part 1 練習
  - TOEIC Reading 7 步導讀與題庫
  - Smart Review、Voice Translation 教學、Photo Translation（配額、方向切換、雙指縮放）
  - Announcement Center（含聖誕置頂公告）、Library 3,600 字搜尋、Personal Saved Words、Settings（外觀主題切換與隱私授權）、Light / Dark Mode 與 App 背景／恢復。

---

## 3. Google Play Billing 人工測試指引（Play Console / License Tester）
因不得執行真實付款且 Emulator 無 Play 商店正式帳號，以下須由測試人員於實體 Pixel 8a（搭配 Play Console License Tester 帳號）執行：
1. 確認 Google Play Console 內測試軌道已上傳對應 `versionCode = 19` 之測試版並加入 License Tester Email。
2. 於 Pixel 8a 登入 License Tester Google 帳號，開啟 EnglishCoach → 點擊「升級 PRO」或切換 `750+`。
3. 確認 Paywall 顯示由 Google Play `ProductDetails.localizedPrice` 取得之當地貨幣價格（非寫死字串）。
4. 使用 Play 測試卡完成「月訂／年訂」訂閱流程，驗證 `acknowledgePurchase` 與 PRO 權益即時生效（Daily Target 解鎖 `5–100`、Listening / Voice / Photo 無限）。
5. 取消測試訂閱並測試「恢復購買 (`restorePurchases`)」，確認狀態與權限正確同步。
