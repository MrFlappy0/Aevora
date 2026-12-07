<div align="center">
  <img src="Aevora/Assets.xcassets/AppIcon.appiconset/AppIcon-mac-128@1x.png" width="100" alt="Aevora app icon">
  <h1>Aevora</h1>
  <p>A native focus timer and activity journal for Mac, iPhone, and iPad.</p>
  <p><em>Quiet Sophistication — Minimal on the surface. Powerful underneath.</em></p>
  <p><strong>macOS · iOS · iPadOS</strong></p>
  <p>3.3 development work is in progress. The configured app version remains <strong>3.2 (16)</strong>.</p>
</div>

Aevora helps you plan focused work, record manual sessions, and understand where your time went. It combines a deadline-based Pomodoro timer, a searchable activity journal, optional private iCloud sync, and optional Apple integrations. The timer and local history work without iCloud, Calendar, or notifications.

## Features

- **Focus timer.** Start a 1–180 minute focus interval or short/long break. Pause, resume, adjust the remaining time, and choose whether to save a completed interval. Cycles and automatic starts are optional and default to off.
- **Session notes.** Keep a note while preparing or working, then retain it with the saved session. Notes stay private to Aevora and are excluded from CSV exports and public system surfaces.
- **Manual sessions.** Add work completed outside the timer to History with its title, start time, duration, optional project, and notes. Calendar logging is a separate, explicit action.
- **Organization.** Group work with categories, activities, projects, tasks, profiles, and goals. Associations are chosen explicitly.
- **History and review.** Browse sessions, charts, activity breakdowns, and goals. Correct a saved session, use Trash to recover a deletion, and export CSV or a restorable JSON archive.
- **Multi-device use.** Aevora has native Mac, iPhone, and iPad interfaces. Widgets and Live Activities reflect the same timer engine; they do not run a separate timer.
- **Accessibility.** Native controls support keyboard and assistive technologies, Dynamic Type, light and dark appearance, and Reduce Motion. Layouts adapt to compact and expanded device sizes.

## iCloud and shared sessions

iCloud is optional and uses the user's private CloudKit data. The archive can synchronize supported history, organization, notes, and preferences across devices. Changes are queued locally while offline and reconciled when the app can connect again. A sync run does not replace the active timer or an unfinished edit; destructive archive restore remains guarded during an interval.

The 3.3 work brings shared-session continuity into the iCloud experience instead of presenting it as a separate user opt-in. Shared Focus uses a versioned CloudKit protocol, revision checks, and durable command receipts. A command remains pending until the server confirms it; retrying a completed command must not create duplicate history. When iCloud is enabled, devices can continue a shared focus session through the same authority as the timer.

CloudKit notifications and foreground polling help refresh state, but Apple controls background delivery and network timing. The project has simulator-backed tests; real multi-device latency, offline recovery, and background behavior still require device validation. No fixed sync time or continuous background execution is promised.

## Calendar and other Apple integrations

Calendar and notifications are optional. Calendar access is requested only for a user-selected integration. Aevora can log sessions and supports an explicit action to add a historical or manual session. Session notes can be included in the details of a newly written or explicitly updated event; existing events are not rewritten in bulk. Calendar and local history are separate stores, so an EventKit failure does not erase the saved session.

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

The app is written in Swift 6 and SwiftUI. SwiftData stores local history and organization data with versioned migrations. One deadline-based timer runtime is the authority for the app, widgets, and Live Activities. Focus commands go through a shared command path to either the local runtime or the revisioned private CloudKit authority. Stable identities make completion persistence and retries idempotent. EventKit is used only for optional, user-authorized Calendar actions.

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

## Project status and references

Aevora 3.3 (17) is the finalized source version. Visual and physical validation for the website, Mac, iPhone, iPad, EventKit, iCloud continuity, status stability, inline Mac notes, and Dynamic Type was confirmed by the owner and recorded in VALIDATION.md. This source tag does not imply a TestFlight/App Store distribution, Xcode Cloud run, or CloudKit Production deployment. The latest full macOS run (18:17:50) passed **273/273 tests**, with 0 failures and 0 skipped. The note workflow that failed in earlier runs passes in the complete suite; the sidebar test that failed once also passed in the final run. A generic iOS build after the localization changes and catalog compilation with `xcstringstool` passed. The iPhone test could not start because its device ID was absent from the compatible `xcodebuild` destinations. The source preview now includes an interactive illustrative history panel and three bespoke SVG diagrams; static checks pass, but the local browser rendering has not been verified. Focus status height can still vary on compact mobile layouts and needs visual validation. CloudKit Production deployment, Xcode Cloud launch, tags, and distribution are separate actions and are not implied by this README.

- [Current state](CURRENT_STATE.md)
- [Validation record and open device checks](VALIDATION.md)
- [3.3 enhancement brief](3.3enhance.md)
- [Roadmap](ROADMAP.md)
- [Design system](DESIGN_SYSTEM.md)
- [Project context](PROJECT_CONTEXT.md)
- [Release workflow](RELEASE_WORKFLOW.md)
- [Transformation progress](TRANSFORMATION_PROGRESS.md)

Aevora is maintained in a private repository; no open-source license is published here.
