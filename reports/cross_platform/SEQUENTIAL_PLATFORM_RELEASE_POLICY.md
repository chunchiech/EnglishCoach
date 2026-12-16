# EnglishCoach — Sequential Platform Release Policy

## Core Principle
One platform completes and releases first; the second platform follows the released version.

## 1. Release Cycle A — iOS First
1. Define the complete iOS release scope and implement all approved features.
2. Complete UI, functional, regression, and compatibility testing; resolve release-blocking defects.
3. Freeze the release scope and publish the approved version to the **Apple App Store**.
4. The released iOS version becomes the product specification baseline for Android synchronization.

## 2. Release Cycle B — Android Second
1. Read the released iOS implementation and approved product specifications (`cross_platform/specs/`).
2. Reproduce the same user-facing features, UI behavior, workflows, and business rules using native Android technologies (Kotlin + Jetpack Compose).
3. Do not independently introduce new product features.
4. Complete Android Unit Tests, Compose UI Tests, regression tests, Debug/Release Builds, and physical-device acceptance.
5. Resolve release-blocking defects and publish the approved version to **Google Play**.

## 3. Release Cycle C — Next Version
Only after Android synchronization and release are completed:
1. Return to iOS development, define and implement the next release, test, and publish iOS.
2. Synchronize the released iOS version to Android and repeat the sequential release cycle.

## 4. Platform Isolation
- **During Android development**: iOS source code is **READ-ONLY**; never modify iOS for Android compatibility; perform only read-only protection checks on iOS (`IOS_PROTECTION_REPORT.md`).
- **During iOS development**: Android is not independently expanded; record future requirements in `FEATURE_BACKLOG.md` without premature implementation.

## 5. Feature, Resource & Git Governance
- No unapproved feature expansion, duplicate parallel development, or premature Android implementation of unreleased iOS features.
- Reuse existing code and components; preserve database schemas, billing, signing, and release configurations.
- Never perform destructive Git operations (`reset`, `clean`, `commit`, `push`) without explicit approval.

## 6. Completion Criteria
- A platform is considered complete **only after** its required tests pass **and** its release is published or explicitly approved for publication.
- A successful build alone does not constitute release acceptance.
