<div align="center">
  <img src="website/assets/icon.png" width="84" alt="">
  <h1>Aevora</h1>
  <p><strong>A daily planner, focus timer and time journal for Mac, iPhone and iPad.</strong></p>
  <p><a href="https://aevora.mrflappy.com/">Website</a> · <a href="#run-the-app">Build locally</a> · <a href="website/support.html">Support</a> · <a href="website/privacy.html">Privacy</a> · <a href="LICENSE">MPL-2.0</a></p>
</div>

## From a free half hour to a finished draft

You have a meeting at ten and a draft to finish. Open **Plan** to see the gap in your calendar. Drop the draft into that gap, set the dial to 25 minutes and start. At the end of the week, compare the time you actually spent writing with the time you set aside.

| In Aevora | What you can do |
| --- | --- |
| **Today** | Choose a task or project. Set 1–180 minutes with the circular dial or ruler. Pause, adjust the remaining time or take a break. Cycles and automatic starts are opt-in. |
| **Plan** | See timed calendar events, planned blocks and completed sessions together. Drag a task into a day or review a proposed schedule before saving it. |
| **Tasks** | Estimate work in sessions. Select items to transfer between Aevora and Apple Reminders. |
| **History** | Record work you did away from the timer, correct entries, restore sessions from Trash or export your data. |
| **Statistics** | Explore weekly totals, compare periods, filter by project and open the weekly review in the same workspace. |

On Mac, use the menu bar or Mini Player during a session. Press **⌘,** for Settings in the main window. On iPhone and iPad, widgets and Live Activities show the running timer on supported devices. The Apple Watch companion mirrors the phone timer.

## Where your work goes

Aevora works locally without an account. Each integration is optional.

- **Apple Calendar** — In Plan, enable Calendar and choose where new blocks go. A block saved to an Apple calendar lives in that calendar. Moving or deleting its event changes what appears in Plan. Existing local blocks stay in Aevora. Task and project links are device-local and depend on the event identifier.
- **Apple Reminders** — Choose a list, items and transfer direction. The manual exchange copies titles and completion status. Notes and deadlines stay in their original app.
- **iCloud** — Enable private CloudKit sync for supported records and settings across your own devices. Shared Focus commands wait for confirmation. See [sync troubleshooting](https://aevora.mrflappy.com/support.html#sync).
- **Exports** — CSV excludes private notes. A restorable JSON backup can include them. Keep backups somewhere private.

## Aevora Plus

The timer, manual planning, tasks, Calendar, Reminders, weekly statistics, history and exports are free. Plus adds automatic scheduling, project budgets, weekly reviews and monthly and yearly statistics.

The **Aevora Plus Local** scheme uses [a StoreKit configuration](Configuration/Aevora.storekit) with a €19.99 lifetime purchase for development. The public price and release date are unconfirmed. Existing eligible users retain access. See the [product and pricing notes](CURRENT_STATE.md).

## Run the app

This repository contains the **3.6 (19) development build**. Use Xcode 27.2 with the macOS, iOS or iPadOS 27.2 SDK. Open the project, select **Aevora**, choose **My Mac** or an iPhone or iPad simulator, then press **⌘R**.

```sh
open Aevora.xcodeproj
```

For command-line checks from the repository root, run the static validator and build the destinations you need.

```sh
python3 scripts/validate-static.py
xcodebuild -project Aevora.xcodeproj -scheme Aevora \
  -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO build
xcodebuild -project Aevora.xcodeproj -scheme Aevora \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

Signed device builds need provisioning for the app, extensions and shared containers. Use synthetic data and CloudKit Development for integration checks. [Validation](VALIDATION.md) tracks which device and purchase flows still need verification.

## Find your way around

| Location | Contents |
| --- | --- |
| [Features](Aevora/Features) and [DesignSystem](Aevora/DesignSystem) | SwiftUI screens, controls and adaptive layouts |
| [Models](Aevora/Models) and [Services](Aevora/Services) | SwiftData records, timer runtime, EventKit, StoreKit and CloudKit |
| [Widgets](AevoraWidgets) and [Watch](AevoraWatch%20Watch%20App) | Companion surfaces for the shared timer |
| [Package.swift](Package.swift) | Standalone AevoraCore harness. Build the app in Xcode. |
| [Website](website) | Static product, support and privacy pages. Preview with `python3 -m http.server 8000 --bind 127.0.0.1 --directory website`. |

[Local development](LOCAL_DEVELOPMENT.md) · [Design system](DESIGN_SYSTEM.md) · [Roadmap](ROADMAP.md) · [iCloud schema](ICLOUD_PRODUCTION.md) · [Release workflow](RELEASE_WORKFLOW.md)

## License

Aevora source code is available under the [Mozilla Public License 2.0](LICENSE). Third-party assets retain their own licenses. The Aevora name, logo and trademarks are separate from the source license.
