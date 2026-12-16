# M11 Implementation Report

## 1. 安全與保護邊界確認
- **iOS 唯讀**：`EnglishCoach/` 目錄完全未修改。
- **受保護模組零異動**：`GooglePlayBillingRepository.kt`、`BillingRepository.kt`、`PremiumEntitlementProvider.kt`、`PremiumProduct.kt`、`GooglePlayProductDetailsMapper.kt`、`AdConfiguration.kt`、`AdManager.kt`、`DailyRewardQuotaManager.kt`、`app/build.gradle.kts` 及 Room `EnglishCoachDatabase.kt`（Schema v6）均未修改。
- **Git 安全**：保留既有 worktree，未執行 `git reset / clean / rebase / commit / push`，未產生 Release AAB。

---

## 2. M11 補完實作內容

### A. Phase 2 — Photo Translation 補完
1. **`PhotoTranslationModels.kt` & `PhotoTranslationViewModel.kt`**：
   - 新增雙向翻譯方向 `TranslationDirection`（`ENGLISH_TO_CHINESE` ↔ `CHINESE_TO_ENGLISH`）與 `toggleDirection()`、`toggleDisplayMode()`（`段落對照` / `全文對照`）。
   - 整合 `PhotoTranslationUsageManager`（10 次/日免費、獎勵廣告 +10 次、PRO 無限），於翻譯完成時扣減額度並於超過上限時阻擋並引導廣告／PRO。
   - 新增 `extractEnglishWords()`，自動從原文或譯文提取 `[a-zA-Z]{3,}` 英文單字供點擊發音與收藏。
2. **`PhotoTranslationScreen.kt` & `MainActivity.kt`**：
   - 新增翻譯隱私同意閘門 `TranslationPrivacyConsentDialog`（經 `TranslationPrivacyManager` 持久化）。
   - 新增動態 `Manifest.permission.CAMERA` 相機權限申請與拒絕後前往系統設定引導對話框。
   - 新增頂部方向切換膠囊（`EN→繁中 ⇄` / `繁中→EN ⇄`）、剩餘額度卡片（`看廣告 +10` / `PRO 無限`）、`段落對照` / `全文對照` 切換、`ZoomableImagePreviewDialog` 雙指縮放與拖曳檢視，以及偵測單字膠囊（點擊可發音並透過 `SavedWordsStore` 加入個人收藏）。
3. **依賴邊界說明**：
   - 經檢查 `app/build.gradle.kts` 僅宣告 `libs.mlkit.text.recognition`（Latin v2），因 `app/build.gradle.kts` 為受保護檔案且以 `--offline` 模式編譯，未擅自新增 `com.google.mlkit:text-recognition-chinese`；圖片 OCR 維持本機 Latin 辨識，雙向 `繁中 → 英文` 翻譯可透過編輯／輸入中文原文或注入中文 OCR 實作無縫運作。

### B. Phase 3 — Dark Mode 全面補完
1. **`Color.kt` & `Theme.kt`**：
   - 將 `EnglishCoachColors.Background`、`Surface`、`SurfaceVariant`、`TextPrimary`、`TextSecondary`、`Border`、`CardBorder` 改為 `@Composable @ReadOnlyComposable` 語意屬性，直接映射 `MaterialTheme.colorScheme.*`。
   - `EnglishCoachLightColorScheme` 改用 `BackgroundLight` / `SurfaceLight` 等靜態淺色常數；`EnglishCoachDarkColorScheme` 使用 `#000000` / `#1C1C1E` / `#2C2C2E` 深色常數。
   - 全 App 所有既有 Compose 畫面（Dashboard、Daily Learning、WordCardView、Smart Review、Listening、Reading、Timed Exam、Speaking、Voice Translation、Photo Translation、Library、Saved Words、Announcement、Settings、Paywall、Onboarding）立即統一支援 Light Mode 與 Dark Mode，且紫色波波 `R.drawable.purple_parrot` 與圖片維持原色不失真。
2. **`SettingsScreen.kt` & `MainActivity.kt`**：
   - 於設定頁「關於」區塊新增「外觀主題」切換（跟隨系統 / 深色模式 / 淺色模式），`MainActivity` 透過 `OnSharedPreferenceChangeListener` 即時套用主題切換。
