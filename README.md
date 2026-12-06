# খরচ • Kharcha (iOS)

SwiftUI version of the BDT daily expense tracker. Money is stored as Int64 paisa (100 paisa = 1 BDT).

## Features (v2 redesign)
- Four-tab SwiftUI navigation: Home, Activity, Insights and Settings, with a floating Add button
- Home dashboard: today's spending with daily-budget progress and warning threshold, monthly overview (expenses, income, previous-month comparison, top category), quick actions and recent transactions
- Add Transaction sheet: expense/income selector, large ৳ amount field, category icon grid, note, date picker, payment method, validation and Undo
- Activity: search, type/category/date filters, sorting, edit and delete with confirmation and Undo
- Insights: Swift Charts with week/month/year periods, daily bars, six-month trend, category donut and honest empty states
- Budgets: daily, monthly and per-category limits with a configurable alert threshold
- Settings: light/dark/system themes, digit grouping, category management, CSV export and JSON backup/restore
- Local data: JSON in the app's Documents directory, preferences in UserDefaults; v1 records migrate without loss

Money is stored as Int64 **paisa** (100 paisa = 1 BDT).

## Build
Native iOS compilation requires macOS/Xcode. This repo builds on a GitHub Actions `macos-15` runner:

1. Push to `main`, or run the **Build iOS** workflow manually in the Actions tab.
2. The workflow installs `xcodegen`, generates `Kharcha.xcodeproj` from `project.yml`, then runs `xcodebuild` for the iOS Simulator with `CODE_SIGNING_ALLOWED=NO`.
3. The simulator `.app` and generated project are uploaded as a workflow artifact.

A simulator build proves compilation only. The workflow also builds for `iphoneos` with signing disabled and packages an **unsigned `.ipa`** artifact. An unsigned IPA cannot be installed on a stock iPhone as-is: re-sign it with a free Apple ID via AltStore/Sideloadly (7-day certificate, weekly refresh) or with a paid Apple Developer certificate. To install directly or publish, add an Apple Developer membership, a certificate + provisioning profile stored as GitHub Secrets, and an `xcodebuild archive` / `exportArchive` step.
