# Google Play Upload Readiness Checklist — EnglishCoach Android 1.3.1 (20)

**Target Artifact**: `/Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/build/outputs/bundle/release/app-release.aab`  
**Status**: **READY FOR MANUAL UPLOAD** (Do not roll out to Production until Play Console checks below are confirmed)

---

## 1. Release AAB Integrity & Identity Verification
| Check Item | Status | Observed Value / Evidence |
|------------|--------|---------------------------|
| AAB File Exists & Size | **PASS** | `/Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/build/outputs/bundle/release/app-release.aab` (`73M`) |
| SHA-256 Checksum | **PASS** | `95dd2a14394902fea212d5ef4b144c13ea22543b2fed39164dfc1b3b0de205c4` |
| Application ID | **PASS** | `com.andy.englishcoach` |
| Version Name & Code | **PASS** | `versionName = "1.3.1"`, `versionCode = 20` |
| Release Signing | **PASS** | `jarsigner -verify app-release.aab` -> `jar verified.` (signed via `key.properties`; no credentials exposed) |
| R8 / ProGuard & Symbols | **PASS** | `isMinifyEnabled = true`, `isShrinkResources = true`, `debugSymbolLevel = "FULL"`, `proguard.map` bundled in AAB |

## 2. Production Configuration & Zero-Test-Leak Audit
| Check Item | Status | Observed Value / Evidence |
|------------|--------|---------------------------|
| Release AdMob App ID | **PASS** | `ca-app-pub-9011851536297498~4978485116` present in AAB binary `AndroidManifest.xml` |
| Release AdMob Rewarded Unit | **PASS** | `ca-app-pub-9011851536297498/4914905930` (`IS_ADMOB_TEST_ENVIRONMENT = false` in `release`) |
| Test AdMob ID Absent | **PASS** | `ca-app-pub-3940256099942544` absent from AAB binary `AndroidManifest.xml` |
| No Debug/Fake/Mock Wiring | **PASS** | `MainActivity.kt` has zero `FakeBillingRepository` / `MockTranslationService` references |
| Billing Product IDs | **PASS** | `com.andy.englishcoach.premium.monthly`, `com.andy.englishcoach.premium.annual`, `com.andy.englishcoach.premium.lifetime` (legacy restore) |

## 3. Store Listing & Release Notes Ready
- **Store Listing Assets** (`/Users/andy/EnglishCoach/Android/distribution/play-store/`):
  - `app_name.txt`, `short_description.txt`, `full_description.txt`, `app_icon_512x512.png`, `feature_graphic_1024x500.png`, `STORE_LISTING_METADATA.md`
- **Suggested Release Notes (`zh-TW`) for `1.3.1 (20)`**:
  ```text
  • 優化 TOEIC 聽力（Part 1–4）與閱讀（Part 5–7）選項卡片視覺與深色模式體驗
  • 升級 PRO 會員方案頁，清楚呈現月訂閱／年訂閱方案價值與即時價格
  • 修復 TOEIC 聽力語音播放授權與每日一句情境翻譯穩定性
  • 優化設定頁商店評價開啟流程與意見回饋郵件確認體驗
  ```

## 4. Manual Steps in Google Play Console (Human Action Required)
1. Confirm highest existing `versionCode` in Play Console is `< 20`.
2. Upload `app-release.aab` (`SHA-256: 95dd2a14394902fea212d5ef4b144c13ea22543b2fed39164dfc1b3b0de205c4`) to **Internal testing** first (recommended) or **Production** draft.
3. Verify `com.andy.englishcoach.premium.monthly` and `com.andy.englishcoach.premium.annual` subscriptions & base plans are **Active** and test live checkout via Play Store Internal Testing with a License Tester account.
4. Confirm Data Safety (`RECORD_AUDIO`, `AD_ID`), Privacy Policy URL (`https://chunchiech.github.io/EnglishCoach/privacy-policy.html`), and release notes before manually confirming rollout.
