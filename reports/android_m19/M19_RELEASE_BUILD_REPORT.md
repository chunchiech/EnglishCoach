# M19 Release Build Report

**Build Command**:
```bash
cd /Users/andy/EnglishCoach/Android/EnglishCoachAndroid && JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home" ./gradlew :app:assembleRelease :app:bundleRelease --offline -q
```

**Result**: `BUILD SUCCEEDED` (exit code `0`, duration `2m13s`)

## Generated Artifacts
- **Release APK**: `/Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/build/outputs/apk/release/app-release.apk` (`124M`)
- **Release AAB**: `/Users/andy/EnglishCoach/Android/EnglishCoachAndroid/app/build/outputs/bundle/release/app-release.aab` (`73M`)

## Release Configuration Verified
- `applicationId`: `com.andy.englishcoach`
- `versionCode`: `19`
- `versionName`: `1.3.0`
- `isMinifyEnabled`: `true`
- `isShrinkResources`: `true`
- Signing credentials and keystore passwords are intentionally omitted from all logs and reports.
- No artifacts were uploaded to Google Play.
