
# Selavu Diary

An original, free money-diary app for iOS 17, built with SwiftUI by Workflow Tamizha.

Selavu Diary explores a familiar category — everyday income and expense tracking — with its own name, design, and code. No third-party app name, design, assets, or code are copied.

**Free. No login. No payments. No account. No tracking.**

## Features

- Home dashboard: total balance, this month's income and expenses, today's spending
- Monthly budget with progress bar and remaining amount
- Add, edit, and delete income and expense entries
- Categories with icons: Food, Groceries, Travel, Bills, Shopping, Health, Education, Entertainment, Rent, Salary, Business, Freelance, and more
- Accounts: Cash, UPI, Bank, Card, Wallet — with per-account balances
- History with search and filters by type, category, or account
- Stats: this month by category with percentages, last-6-months income vs expense, saved-this-month summary
- Monthly recurring flag on entries
- Currency symbol picker: ₹, $, €, £
- CSV export through the iOS share sheet
- Local-only storage using `UserDefaults` — data never leaves the device
- Sample entries on first launch so the app is explorable immediately

## Requirements

- iOS 17 or later
- Xcode 15 or later (to build locally)
- XcodeGen to generate the Xcode project from `project.yml`

## Build locally

```
brew install xcodegen
xcodegen generate
open SelavuDiary.xcodeproj
```

Then run the `SelavuDiary` scheme on an iOS 17 simulator or device.

## Continuous integration

`.github/workflows/build.yml` runs on every push to `main` on a macOS runner. It installs XcodeGen, generates the project, builds an unsigned Release app for iPhoneOS, and uploads `SelavuDiary-unsigned.zip` as a workflow artifact.

The unsigned build is for inspection and CI verification. Installing on a physical device requires signing with your own Apple ID / developer team in Xcode (for example through AltStore sideloading, which refreshes every 7 days with a free Apple ID).

## Project structure

```
.
├── project.yml                  # XcodeGen project definition (iOS 17)
├── SelavuDiaryApp.swift         # App entry point
├── ContentView.swift            # Models, store, Home/History/Stats/More, editor
└── .github/workflows/build.yml  # macOS unsigned build + artifact
```

## Privacy

There is no sign-in, no payment flow, no analytics, and no network code. Entries are stored only in `UserDefaults` on the device.

## Release

- **v1.0.0** — first public release: balance dashboard, monthly budget, income/expense entries, categories, accounts, search and filters, category and 6-month stats, CSV export, and local storage.
