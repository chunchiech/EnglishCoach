# M21 Remaining Gaps & Google Play Console Manual Steps

## 1. Google Play Console / Testing Track Setup (Manual Action Required)
Because `"這一版的應用程式未提供 Google Play 結帳功能。如需更多資訊，請查閱說明中心。"` is enforced by the Google Play Store client for sideloaded or unconfigured builds, verify these Play Console steps before testing real subscription checkout on `Pixel 8a`:
1. **Upload Signed AAB to Internal Testing**: Upload a Play-signed Release AAB (`versionCode >= 19`) to **Google Play Console -> Testing -> Internal testing** (when ready for Release AAB).
2. **Verify Active Subscriptions**: In **Monetize with Play -> Products -> Subscriptions**, ensure `com.andy.englishcoach.premium.monthly` and `com.andy.englishcoach.premium.annual` each have an **Active** base plan in the target country/region (e.g., Taiwan).
3. **Add License Testers & Internal Testers**: Add the `Pixel 8a` Google account under **Play Console -> Setup -> License testing** AND under the **Internal testing** tester email list.
4. **Install via Play Store Opt-In Link**: Open the Internal Testing opt-in URL on `Pixel 8a`, accept testing, and **install/update the app from Google Play Store** (do not sideload over it with `adb install` for billing QA).

## 2. Pending Final Confirmation
- **Release AAB**: Intentionally withheld in M21 pending final user confirmation.
- **Interactive On-Device Audio/Mic/Mail Verification**: Ready on `Pixel 8a` with the installed M21 `app-debug.apk`.
