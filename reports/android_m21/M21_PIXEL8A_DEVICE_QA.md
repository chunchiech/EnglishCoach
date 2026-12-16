# M21 Pixel 8a Physical Device QA Report

**Device**: `Pixel_8a` (`adb-43251JEKB07720-urTThX._adb-tls-connect._tcp`, Android 17)  
**APK**: `app-debug.apk` (`146M`)

## 1. Automated & Installation Verification on `Pixel 8a`
- **Compose UI Instrumentation**:
  - `M20DailyContextUiTest`: **2/2 passed** on `Pixel 8a`.
  - `M21ReleaseUiTest`: **4/4 passed** on `Pixel 8a` (Light & Dark Mode, Christmas Share `"稍後再說"`, Christmas Success Store Review + Shared Feedback Sheet, Daily Context Translation Progress/Cancel + Spoken/Translated Results, Paywall Monthly/Annual `localizedPrice`).
- **Install & Launch**:
  - `adb install -r app-debug.apk`: `Success`.
  - App launched cleanly on `Pixel 8a`.

## 2. Interactive Manual Flows Requiring On-Device Human / Play Console Verification
- **Google Play Monthly / Annual Subscription Checkout**: Cannot complete live Google Play billing on a sideloaded `adb install` Debug APK; requires installation from a **Google Play Console Internal/Closed Testing track** with a **License Tester** Google account on `Pixel 8a`.
- **Interactive Audio / Mic / Mail App Handoff**: Physical speaker TTS output (TOEIC Listening & Daily Context), live `RECORD_AUDIO` speech dictation, and external mail app compose handoff (`mailto:chunchiech@gmail.com`) require interactive manual confirmation on `Pixel 8a` by the user.
