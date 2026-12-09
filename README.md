<div align="center">
  <img src="Aevora/Assets.xcassets/AppIcon.appiconset/AppIcon-mac-128@1x.png" width="100" alt="Aevora app icon">
  <h1>Aevora</h1>
  <p>A native focus timer and activity journal for Mac, iPhone, and iPad.</p>
  <p><em>Quiet Sophistication — Minimal on the surface. Powerful underneath.</em></p>
  <p><strong>macOS · iOS · iPadOS</strong></p>
  <p>Source version <strong>3.4 (18)</strong> · release distribution is not confirmed.</p>
</div>

**Current validation (9 December 2026):** Xcode 27.2 builds with Swift 6.4.2 in Swift 6 language mode and complete strict concurrency on all four Xcode targets. Debug macOS and generic iOS builds passed through MCP Xcode; unsigned Release macOS and iOS builds passed from an unrestricted local shell. SwiftPM passed **162 tests in 21 suites**. Xcode ran **417 tests: 411 passed, 3 UI tests failed before starting the timer, and 3 iPhone/iPad rendering tests had no result**. The UI failure was also present before the migration. CoreSimulator and physical CloudKit/EventKit validation remain unavailable. Details and limits are in [VALIDATION.md](VALIDATION.md).

Latest follow-up: Xcode strict concurrency exposed and fixed an unsafe `ModelContext` transfer in scene lifecycle work and a nonisolated observer cleanup in the Mac mini window. No CloudKit Production deployment, Xcode Cloud run, or distribution occurred.

Aevora helps you plan focused work, record manual sessions, and understand where your time went. It combines a deadline-based Pomodoro timer, a searchable activity journal, optional private iCloud sync, and optional Apple integrations. The timer and local history work without iCloud, Calendar, or notifications.

## Features

- **Focus timer.** Start a 1–180 minute focus interval or short/long break. Pause, resume, adjust the remaining time, and choose whether to save a completed interval. Cycles and automatic starts are optional and default to off.
- **Session notes.** Keep a note while preparing or working, then retain it with the saved session. Notes can sync in the private iCloud archive. Calendar export is a separate opt-in; notes are excluded from CSV exports and public system surfaces.
- **Manual sessions.** Add work completed outside the timer to History with its title, start time, duration, optional project, and notes. Calendar logging is a separate, explicit action.
- **Organization.** Group work with categories, activities, projects, tasks, profiles, and goals. Associations are chosen explicitly.
- **History and review.** Browse sessions, charts, activity breakdowns, and goals. Correct a saved session, use Trash to recover a deletion, and export CSV or a restorable JSON archive.
- **Multi-device use.** Aevora has native Mac, iPhone, and iPad interfaces. Widgets and Live Activities reflect the same timer engine; they do not run a separate timer.
- **Accessibility.** Native controls support keyboard and assistive technologies, Dynamic Type, light and dark appearance, and Reduce Motion. Layouts adapt to compact and expanded device sizes.

## iCloud and shared sessions

iCloud is optional and uses the user's private CloudKit data. The archive can synchronize supported history, organization, notes, and preferences across devices. Changes are queued locally while offline and reconciled when the app can connect again. A sync run does not replace the active timer or an unfinished edit; destructive archive restore remains guarded during an interval.

Shared-session continuity is part of the iCloud experience. Shared Focus uses a versioned CloudKit protocol, revision checks, and durable command receipts. A command remains pending until the server confirms it; retrying a completed command must not create duplicate history. When iCloud is enabled, devices can continue a shared focus session through the same authority as the timer. The status stays quiet during normal synchronization and surfaces actionable information for a blocking error or conflict.

CloudKit notifications and foreground polling help refresh state, but Apple controls background delivery and network timing. The project has simulator-backed tests; real multi-device latency, offline recovery, and background behavior still require device validation. No fixed sync time or continuous background execution is promised.

## Calendar and other Apple integrations

Calendar and notifications are optional. Calendar access is requested only for a user-selected integration. Aevora can log sessions and supports an explicit action to add a historical or manual session. Session notes are included in a new or explicitly updated event only when the separate Calendar note setting is enabled. People with access to a shared calendar may see those notes. Turning the setting off does not rewrite existing events. Calendar and local history are separate stores, so an EventKit failure does not erase the saved session.

| Integration | Platforms and behavior |
| --- | --- |
| Calendar and notifications | EventKit and local timer notifications on Mac, iPhone, and iPad; permission is optional. |
| Widgets | WidgetKit surfaces on Mac, iPhone, and iPad. Timer commands route through the app and its shared state. |
| Live Activities | Supported iPhone and iPad configurations; Dynamic Island on compatible iPhones. Open Aevora after a force quit to reconcile state. |
| Shortcuts and App Intents | Focus actions and selectable profiles, projects, and tasks where supported by the OS. |
| macOS surfaces | Menu bar and Mini Player controls use the same app command path as the main window. |

## Languages

The catalogs cover ten languages: English (`en`), French (`fr`), German (`de`), Spanish (`es`), Dutch (`nl`), Vietnamese (`vi`), Simplified Chinese (`zh-Hans`), Brazilian Portuguese (`pt-BR`), Japanese (`ja`), and Korean (`ko`). The `pt-BR`, `ja`, and `ko` translations were machine-generated and still need review by native speakers. Catalog compilation does not establish that the wording or layout has been reviewed on each platform and at different text sizes.

## Architecture

The app is written in Swift and SwiftUI. SwiftData stores local history and organization data with versioned migrations. One deadline-based timer runtime is the authority for the app, widgets, and Live Activities. Focus commands go through a shared command path to either the local runtime or the revisioned private CloudKit authority. Stable identities make completion persistence and retries idempotent. EventKit is used only for optional, user-authorized Calendar actions.

```text
SwiftUI app · Menu Bar · Mini Player · App Intents · Widgets / Live Activities
                              │
                       Focus commands
                        /           \
             Local timer runtime   Shared Focus authority
                        \           /       (private CloudKit)
                     Confirmed completion
                              │
                    SwiftData history
                       /           \
             iCloud archive     Optional EventKit
```

| Repository path | Contents |
| --- | --- |
| `Aevora/Features/` · `Aevora/DesignSystem/` | App screens, feature flows, and shared UI tokens/components |
| `Aevora/Models/` · `Aevora/Services/` | Data models, timer commands, persistence, synchronization, and Apple integrations |
| `Aevora/Assets.xcassets/` · `Aevora/Localizable.xcstrings` | App assets and localized strings |
| `AevoraWidgets/` | Widgets, App Intents, and Live Activities |
| `AevoraTests/` · `AevoraUITests/` | Integration and UI test targets |
| `Package.swift` | Independent SwiftPM harness for `AevoraCore` |
| `Aevora.xcodeproj/` · `Configuration/` | Xcode targets, build settings, entitlements, and export configuration |
| `website/` | Static product and support website |
| `docs/` · `Delivery/` | Project documentation and App Store materials |
| `scripts/` · `ci_scripts/` | Local validation, release preflight, and Xcode Cloud scripts |

## Build and run locally

### Requirements

- A Mac with Xcode 27.2 or later and the Apple platform SDKs selected by the project.
- Open `Aevora.xcodeproj`, choose the **Aevora** scheme, then select **My Mac**, an iOS simulator, or a provisioned device and use **Product → Run**.
- For signed device builds, configure the existing team, app identifiers, entitlements, and matching app group. For CloudKit development, use the Development environment and test data.

### SwiftPM checks

The standalone core test harness has no external package dependencies:

```sh
CLANG_MODULE_CACHE_PATH=/private/tmp/aevora-validation/cache \
SWIFTPM_MODULECACHE_OVERRIDE=/private/tmp/aevora-validation/cache \
swift test --disable-sandbox --scratch-path /private/tmp/aevora-validation/build
```

In Xcode, use **Product → Test** or select affected suites in the Test navigator. Example command for the macOS scheme:

```sh
xcodebuild -project Aevora.xcodeproj -scheme Aevora \
  -destination 'platform=macOS' test
```

`./ci_scripts/ci_post_clone.sh` checks build assets for the existing Xcode Cloud workflow; it does not launch a Cloud build. A successful build, a simulator test, a rendered preview, and a real-device integration check are distinct evidence. See [Local development](LOCAL_DEVELOPMENT.md) and [Validation](VALIDATION.md) for procedures and current results.

## Roadmap

- Complete final visual and accessibility checks on physical Mac, iPhone, and iPad, including large Dynamic Type sizes.
- Run real CloudKit and EventKit recipes across devices, including offline recovery, account changes, permission denial, and Calendar edits.
- Profile Release builds with large History datasets and record memory and responsiveness results.
- Extract focused adapters progressively from `SharedFocusController` and `CalendarCoordinator` where this reduces coupling and improves testability.
- Keep all four Xcode targets in Swift 6 language mode with complete strict concurrency; resolve new diagnostics without unsafe escape hatches.
- Continue native UI and widget refinements based on device review and accessibility findings.

## Project status and references

Aevora's source is prepared as version 3.4 (18); Git release status is recorded in [Validation](VALIDATION.md). Local builds and test suites, real-device checks, and distribution each have separate status. CloudKit Production deployment and Xcode Cloud execution are outside this source release. The app has a native Mac inspector, editable in-session notes, widgets and Live Activities backed by the same timer engine, and a quiet iCloud continuity state. Its static site now pairs the product previews with scroll-revealed storytelling, a pinned Focus/Tasks/History device stage, and interactive timer, sync, notes, and statistics examples. See the [Roadmap](ROADMAP.md) and [Validation](VALIDATION.md) for what remains.

- [Current state](CURRENT_STATE.md)
- [Validation record and open device checks](VALIDATION.md)
- [3.3 enhancement brief](3.3enhance.md)
- [Roadmap](ROADMAP.md)
- [Design system](DESIGN_SYSTEM.md)
- [Project context](PROJECT_CONTEXT.md)
- [Release workflow](RELEASE_WORKFLOW.md)
- [Transformation progress](TRANSFORMATION_PROGRESS.md)

Aevora is maintained in a private repository; no open-source license is published here.
