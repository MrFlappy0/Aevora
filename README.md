<div align="center">
  <img src="Aevora/Assets.xcassets/AppIcon.appiconset/AppIcon-mac-128@1x.png" width="100" alt="Aevora app icon">
  <h1>Aevora</h1>
  <p>A native focus timer and activity journal for Mac, iPhone, and iPad.</p>
  <p><em>Quiet Sophistication — Minimal on the surface. Powerful underneath.</em></p>
  <p><strong>macOS · iOS · iPadOS</strong> &nbsp;·&nbsp; <strong>Internal TestFlight</strong></p>
  <p>Distributed baseline <strong>3.0 (12)</strong> &nbsp;·&nbsp; Release candidate <strong>3.1</strong></p>
</div>

## Make time for focused work

Aevora helps you plan a study block, concentrate on a work task, or build a personal routine. Start with a duration and an optional title, then use the journal to see where your time went. Categories, recurring activities, projects and tasks are available when you need more structure. Your focus history remains usable offline, and optional iCloud features let your Apple devices share data and control a session.

<p align="center">
  <img src="docs/assets/screenshots/ipad-focus.jpg" width="390" alt="Aevora Focus on iPad, showing the 300-degree timer dial and interval controls">
  <img src="docs/assets/screenshots/iphone-review.jpg" width="180" alt="Aevora History on iPhone, showing daily and weekly goals and a seven-day chart">
</p>

## Focus and organization

- **Focus.** Set 1–180 minutes on the signature 300° dial, pick a quick duration of 20, 30, 60 or 90 minutes, or apply a custom profile. Pause, resume, adjust by −5 or +5 minutes, or end a session and choose whether to keep the focused time. Start directly with a free-form title, a recent or pinned title, or an explicitly selected task. Add private notes to give sessions context.
- **Breaks.** Set short and long breaks, enable optional cycles and configure independent auto-start preferences for focus and breaks. Outside custom cycles, Aevora suggests a 10- or 15-minute break after 90 minutes of focused time, with an option to defer.
- **Organization.** Group work into categories, reusable activities, flexible projects and optional tasks. Choose associations explicitly and pin frequently used titles. Track daily and weekly goals, with configurable rest days.
- **History.** Review individual sessions and correct their details. Explore the weekly review, charts, activity and category breakdowns, and an annual contribution-style calendar. Deleted sessions stay in Trash until restored or permanently removed. Export CSV for analysis or JSON for backup and restoration.
- **Experience.** A guided welcome introduces the timer and recommends optional iCloud and Calendar setup through separate consent choices. The Getting Started guide stays available afterward. Native layouts support light and dark appearance, Dynamic Type and Reduce Motion. Liquid Glass is limited to selected floating controls, with opaque alternatives where needed.

<p align="center">
  <img src="docs/assets/screenshots/ipad-organization.jpg" width="340" alt="Aevora task workspace with project filters and task progress">
  <img src="docs/assets/screenshots/iphone-settings.jpg" width="145" alt="Aevora Settings in dark appearance">
  <img src="docs/assets/screenshots/ipad-guide.jpg" width="240" alt="Getting Started guide on iPad in dark appearance">
</p>

*Controlled renders of Aevora's app views using sample data. The guide shown here is available after onboarding.*

## Apple Continuity

In 3.1, participating devices on the same iCloud account can show and control one logical session when Shared Focus is enabled on each device. Start on one device, pause or resume on another, adjust the remaining time or end the session. The app confirms each change against the shared revision. A stale action requires a refresh and a new choice, and a pending action can remain unconfirmed while offline. Confirmed finishes carry a stable identity so a retry can recover a lost response without duplicating history. Local-only focus remains available when Shared Focus is disabled.

Version 3.0 uses an independent read-only projection. For an existing V1 archive, 3.1 keeps edits on the device until you choose **Upgrade iCloud Archive** in Settings. Update your devices before confirming. After conversion, a device still on 3.0 keeps working locally and can merge its edits after updating, while same-item conflicts remain subject to review. Production transport between physical devices remains to be verified. [Shared Focus protocol](ACTIVE_SESSION_PROTOCOL.md) · [CloudKit compatibility](ICLOUD_PRODUCTION.md)

## Data and privacy

- **On device.** SwiftData stores history and organization data. The timer can run without Calendar, notifications or iCloud. Recovery preserves the existing store if opening it fails.
- **Optional iCloud sync.** The private archive carries history and Trash, categories, activities, projects, tasks, private notes, profiles, pinned titles, goals and supported preferences such as timer durations, cycles, appearance and history defaults. A three-way merge preserves independent edits and presents conflicts for review. Changes remain local while offline and reconcile after reconnection. Shared Focus uses a separate private CloudKit zone.
- **Device settings.** Permissions, the Calendar destination, integration opt-outs, system-surface privacy choices, navigation, window geometry and hardware settings stay on each device. The archive excludes the active timer and draft preparation. Restoring is blocked during an interval.
- **Notes and exports.** Notes are available inside Aevora and travel in opted-in iCloud sync and JSON backups. They are excluded from CSV, Calendar events and public system surfaces. CSV is intended for analysis and protects text fields against spreadsheet formula interpretation. JSON is a restorable backup and should be stored privately.

## Apple integrations

| Surface | What Aevora supports |
| --- | --- |
| Calendar and notifications | Optional EventKit and local timer notifications on Mac, iPhone and iPad. Calendar supports consent-based logging and an explicit historical add flow. |
| Widgets | Small and medium WidgetKit widgets on Mac, iPhone and iPad. Focus controls are implemented on iOS/iPadOS. Starts and commands are routed through the app and depend on a valid app-group snapshot. |
| Live Activities and Dynamic Island | Live Activities on supported iPhone and iPad configurations, with Dynamic Island on compatible iPhones. Open the app after a force quit to reconcile session state. |
| App Intents, Siri and Shortcuts | Main-app actions expose focus commands and selectable profiles, projects and tasks. Availability and presentation depend on the OS and the intent's declared mode. |
| Spotlight, Handoff and Focus filters | Spotlight routes indexed organization items back into Aevora. Handoff carries a lightweight app destination. A Focus filter selects a preferred profile and project where the system exposes it. Shared session control uses its own iCloud protocol. |
| Menu Bar and Mini Player | macOS provides a menu-bar command center and compact or expanded Mini Player backed by the same app command path as the main window. |

## What's new in 3.1

- Shared Focus adds cross-device start, pause, resume, adjustments and finish, with revision checks and durable receipts.
- iCloud sync expands to profiles, notes, goals and portable preferences. SwiftData and backup readers support migration from earlier local data.
- Categories, recurring activities and historical corrections give sessions more context. The weekly review brings goals and time breakdowns together.
- Calendar gains status tracking and an explicit way to add completed sessions. Focus gains new recommended profiles and a −5 minute command.
- A guided welcome, a persistent Getting Started guide and revised Settings improve discovery. Targeted fixes cover compact iPhone history actions and the macOS Settings sidebar.

[Changelog](CHANGELOG.md) · [Validation record](VALIDATION.md)

## Architecture

Aevora uses Swift and SwiftUI, SwiftData with versioned migrations, and Swift Charts for the review screens. A deadline-based timer tracks active segments. The shared command path routes work to the local runtime or the revisioned CloudKit authority. Completion persistence is idempotent and uses stable identities. EventKit handles optional Calendar side effects after confirmation. App Intents, WidgetKit and ActivityKit expose app state and commands through shared contracts. App and extension share design tokens and a versioned surface snapshot.

    Main UI · Menu Bar · Mini Player · App Intents · Widget bridge
                           │
                    Focus commands
                      /         \
          Local timer runtime   Shared Focus (private CloudKit)
                      \         /
                Confirmed completions
                           │
            SwiftData history and organization
                      /         \
             iCloud archive     Optional EventKit

| Path | Contents |
| --- | --- |
| `Aevora/Features` · `Aevora/DesignSystem` | Native app screens and shared presentation |
| `Aevora/Models` · `Aevora/Services` | Persistence, timer, commands and Apple integrations |
| `AevoraWidgets/` · `Configuration/` | System surfaces, entitlements and signing configuration |
| `AevoraTests/` · `AevoraUITests/` · `Package.swift` | Xcode test targets and independent SwiftPM validation module |
| `scripts/` · `ci_scripts/` | Release preflight and Xcode Cloud checks |

## Development and validation

Use Xcode 27.2 and open `Aevora.xcodeproj` with the **Aevora** scheme. The project targets macOS, iOS and iPadOS 27.2 or later. Choose **My Mac**, an iOS simulator or a provisioned device and use **Product → Run**. Keep automatic signing with the configured project team and matching app/extension App Group. Use a provisioned test device and the **Development** CloudKit environment for iCloud development.

Use **Product → Test** for the scheme's Xcode suites or select the affected tests in the Test navigator. The standalone SwiftPM suite and the repository's preflight checks are documented in the development guide.

```sh
CLANG_MODULE_CACHE_PATH=/private/tmp/aevora-validation/cache SWIFTPM_MODULECACHE_OVERRIDE=/private/tmp/aevora-validation/cache swift test --disable-sandbox --scratch-path /private/tmp/aevora-validation/build
./ci_scripts/ci_post_clone.sh
```

SwiftPM covers core logic and data contracts. Xcode suites cover migrations, app integration, system-surface contracts and UI flows with isolated data. Simulated transport and controlled renders cover specific behaviors. Physical migration, interactive VoiceOver, permissions, EventKit and real multi-device CloudKit remain separate validation gates. Use synthetic data for destructive tests and retain a backup before testing a migration on a personal device. [Local development](LOCAL_DEVELOPMENT.md) · [Validation record](VALIDATION.md)

**Languages.** English, French, German, Spanish, Dutch, Vietnamese and Simplified Chinese (`zh-Hans`).

## Distribution and project references

The existing **Default** Xcode Cloud workflow builds, tests and archives iOS and macOS for the **Testeur Interne** group. Approved releases use the repository preflight and a `testflight-*` tag. The candidate remains pending internal distribution. A Git tag, a completed archive, Apple processing and availability to testers are separate milestones. [Release workflow](RELEASE_WORKFLOW.md) · [Current state](CURRENT_STATE.md)

[Project context](PROJECT_CONTEXT.md) · [Design system](DESIGN_SYSTEM.md) · [Roadmap](ROADMAP.md) · [Transformation log](TRANSFORMATION_PROGRESS.md)

Aevora is maintained in a private repository. No open-source license is published here.
