# খরচ • Kharcha (iOS)

SwiftUI version of the BDT daily expense tracker. Money is stored as Int64 paisa (100 paisa = 1 BDT).

## Features
- Add expense: amount in BDT, category, note, date (defaults to today)
- Daily grouped list with per-day subtotals; swipe to delete
- Today's total vs. an optional daily budget, with a progress bar and over-budget warning
- Month-to-date total and top category
- Data is local: JSON in the app's Documents directory, budget in UserDefaults

## Build
Native iOS compilation requires macOS/Xcode. This repo builds on a GitHub Actions `macos-15` runner:

1. Push to `main`, or run the **Build iOS** workflow manually in the Actions tab.
2. The workflow installs `xcodegen`, generates `Kharcha.xcodeproj` from `project.yml`, then runs `xcodebuild` for the iOS Simulator with `CODE_SIGNING_ALLOWED=NO`.
3. The simulator `.app` and generated project are uploaded as a workflow artifact.

A simulator build proves compilation only. The workflow also builds for `iphoneos` with signing disabled and packages an **unsigned `.ipa`** artifact. An unsigned IPA cannot be installed on a stock iPhone as-is: re-sign it with a free Apple ID via AltStore/Sideloadly (7-day certificate, weekly refresh) or with a paid Apple Developer certificate. To install directly or publish, add an Apple Developer membership, a certificate + provisioning profile stored as GitHub Secrets, and an `xcodebuild archive` / `exportArchive` step.
