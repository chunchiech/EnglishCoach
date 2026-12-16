# M23 Production Release Report

**Application ID**: `com.andy.englishcoach`  
**Final Version**: `versionName = "1.3.1"`, `versionCode = 20` (bumped from `1.3.0` / `19` to ensure strictly higher `versionCode` than previous builds)  
**iOS Status**: Strictly Read-Only (`EnglishCoach/` untouched)  
**Git Status**: Preserved dirty worktree; no `git reset`, `clean`, `rebase`, `commit`, or `push` executed.

---

## 1. Pre-Release & Version Management Summary
- **Version Bump Reason**: Includes M19 (Dashboard cleanup, Share), M20 (TOEIC Listening TTS authorization fix, Daily Contextual Translation), M21 (Christmas dialog/review/feedback fixes, Translation timeout/retry/cancel), M22 (Direct Play Store review, Mailto confirmation flow, `purple_parrot.png` transparency, Upgraded PRO Paywall), and M23 (Unified `ToeicOptionCard` UI polish across Listening Part 1–4 & Reading Part 5–7).
- **Protected Modules Preserved**: Room Schema v6, Billing core (`GooglePlayBillingRepository.kt`, `BillingRepository.kt`, `PremiumProduct.kt`, `GooglePlayProductDetailsMapper.kt`), AdMob core, SM-2 core.
- **Release Optimization**: `isMinifyEnabled = true`, `isShrinkResources = true`, `debugSymbolLevel = "FULL"`, `proguard-rules.pro` applied.

## 2. Build & Verification Results
- **Full Unit Tests**: `./gradlew :app:testDebugUnitTest --offline -q` -> **606 tests completed, 0 failures, 0 errors, 0 skipped**.
- **Compose UI Tests (M23, `Pixel 8a`)**: `M23ToeicOptionUiTest` -> **2/2 passed**.
- **Release Build & Bundle**: `./gradlew :app:assembleRelease :app:bundleRelease --offline -q` -> **`BUILD SUCCEEDED`** (`2m15s`).
  - **Release AAB**: `/Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/build/outputs/bundle/release/app-release.aab` (**`73M`**)
  - **Release APK**: `/Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/build/outputs/apk/release/app-release.apk` (**`124M`**)
- **Signature Verification**:
  - `jarsigner -verify app-release.aab`: **`jar verified.`** (signed via `key.properties`; no credentials exposed).
  - `apksigner verify app-release.apk`: **`apksigner: VERIFIED`**.
- **AAB Structure & Release Hygiene**:
  - `452` entries; `BundleConfig.pb` and `base/manifest/AndroidManifest.xml` present.
  - `base/dex/classes.dex` (`1` R8-minified DEX); `BUNDLE-METADATA/com.android.tools.build.obfuscation/proguard.map` included.
  - Native ABIs: `arm64-v8a`, `armeabi-v7a`, `x86`, `x86_64`.
  - Binary Manifest AdMob check: **Test AdMob ID (`3940256099942544`) = `False`**, **Production AdMob ID (`9011851536297498`) = `True`**.

## 3. Google Play Console Status & Manual Steps Required
- **Play Console API / CLI Access**: **NOT AVAILABLE IN WORKSPACE** (no `fastlane` / Google Play Developer API service account credentials in workspace). Live Play Console production/testing track state cannot be queried or uploaded automatically from CLI.
- **Store Listing Assets Available Locally**: `/Users/andy/EnglishCoach/Android/distribution/play-store/` (`STORE_LISTING_METADATA.md`, icons, feature graphics, descriptions).
- **Required Human Actions in Google Play Console** (do NOT roll out until reviewed):
  1. Confirm the highest existing `versionCode` in Google Play Console is `< 20` (if `>= 20`, bump `versionCode` in `app/build.gradle.kts` and rebuild).
  2. Upload `/Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/build/outputs/bundle/release/app-release.aab` to **Internal testing** first (recommended) or **Production** draft.
  3. Verify `com.andy.englishcoach.premium.monthly` and `com.andy.englishcoach.premium.annual` subscriptions & base plans are **Active**.
  4. Verify Privacy Policy URL, Data Safety form (`RECORD_AUDIO`, `AD_ID`), and release notes before manually confirming rollout.

## 4. Pre-Release Risk Checklist
1. **Google Play Console `versionCode` Check**: Verify `versionCode = 20` exceeds Play Console's highest uploaded version.
2. **Subscription Billing Live QA**: Must be verified via a Play-installed Internal Testing build with a License Tester account before Production rollout.
3. **Physical Speaker / Mic / Reading Part 5–7 Visual Spot-Check**: Recommended quick sanity check on the Internal Testing build from Play Store.
