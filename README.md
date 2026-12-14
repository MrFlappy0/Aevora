<div align="center">
  <img src="Aevora/Assets.xcassets/AppIcon.appiconset/AppIcon-mac-128@1x.png" width="88" alt="Aevora app icon">
  <h1>Aevora</h1>
  <p><strong>Make room for focused work.</strong></p>
  <p>A native focus timer and time journal for Mac, iPhone, and iPad.</p>
  <p><a href="https://aevora.mrflappy.com/">Product site</a> · <a href="https://aevora.mrflappy.com/privacy.html">Privacy</a> · <a href="https://aevora.mrflappy.com/support.html">Support</a></p>
  <p><code>Source version 3.6 (19) — development candidate</code> · Public App Store availability has not been confirmed.</p>
</div>

## A calmer way to keep your time

Aevora helps individual Apple users start a focused interval, keep the next task close, and understand the time they chose to spend. It works as a lightweight personal workspace for study, independent work, and creative projects—not as a full project-management suite.

<div align="center">
  <img src="website/assets/visual-renaissance-focus-iphone.jpg" width="145" alt="Aevora Focus screen ready to start on iPhone">
  <img src="website/assets/visual-renaissance-focus-ipad.jpg" width="210" alt="Aevora Focus screen ready to start on iPad">
  <img src="website/assets/tasks-ipad.jpg" width="210" alt="Aevora task list on iPad with sample tasks">
  <img src="website/assets/history-mac.jpg" width="260" alt="Aevora History on Mac with sample session data">
  <p><sub>Current product captures. The sample names and session records shown are illustrative.</sub></p>
</div>

## What you can do

- **Focus:** Start a 1–180 minute focus interval or choose a short or long break. Pause, resume, or adjust the remaining time without losing the time already focused. Cycles and automatic starts are optional and off by default.
- **Keep context nearby:** Prepare a task, project, activity, profile, or private session note. Tasks provide just enough direction for a focus block; they do not turn Aevora into a general task manager.
- **Record work manually:** Add a session to History when the work happened outside the timer, with its start time, duration, and optional project or note.
- **Understand your rhythm:** Review saved sessions, summaries, charts, activity breakdowns, and progress goals. Correct a saved entry, restore it from Trash, or export CSV or a restorable JSON backup.
- **Continue across Apple devices:** Optional private iCloud sync can carry supported history, organization, notes, and settings. Shared Focus continuity is for compatible devices using the same Apple Account; it is not team collaboration. A command remains pending until Aevora receives confirmation.

## Platforms and integrations

| Surface | What it provides |
| --- | --- |
| **Mac** | Native Focus and History screens, menu bar controls, Mini Player, and an in-session note editor. |
| **iPhone** | Native Focus, Tasks, and History, widgets, and Live Activities on supported devices. |
| **iPad** | Native Focus, Tasks, and History, widgets, and Live Activities on supported devices. |
| **Shortcuts and App Intents** | Focus actions and selectable profiles, projects, and tasks where supported by the system version. |
| **Calendar and notifications** | Optional system integrations. Calendar access is requested only when the user enables or invokes a Calendar action. |

The local timer and History remain available without iCloud or Calendar. CloudKit delivery depends on the network, the device, and Apple’s services; Aevora does not promise instant or uninterrupted background sync. Normal polling stays quiet, while actionable errors and conflicts can be surfaced.

Calendar is a separate destination from local History. A session note is added to a Calendar event only through an explicit action and setting; people with access to that calendar may see it. CSV exports exclude notes. JSON backups can contain private notes, so choose their save location carefully.

The app has localization catalogs for English, French, German, Spanish, Dutch, Vietnamese, Simplified Chinese, Brazilian Portuguese, Japanese, and Korean. Brazilian Portuguese, Japanese, and Korean are machine-translated and still need native-speaker review.

## Privacy and accessibility

Aevora stores your work locally and uses your private CloudKit space only when you enable iCloud sync. Calendar, notifications, and system surfaces remain optional. Read the [privacy policy](https://aevora.mrflappy.com/privacy.html) for storage, permissions, exports, Calendar notes, and support contact details.

The app uses native SwiftUI controls and adapts to supported screen sizes and text settings. Physical VoiceOver, large-text, haptics, and full keyboard reviews are still part of release validation; this README does not claim those device checks are complete.

## Availability and current validation

Version **3.6 (19)** is a development candidate and has not been distributed. A public App Store listing or download link has not been confirmed. This GitHub repository is public. Aevora source code is licensed under the Mozilla Public License 2.0 (MPL-2.0); see [LICENSE](LICENSE). Repository visibility is separate from licensing.

The latest recorded validation is from **14 December 2026**, on the local 3.6 candidate:

- Xcode on My Mac: **532 passed, 1 failed, 3 not run**; the failed UI assertion observed a 1,512-point window where the test expects 900–918 points.
- macOS Release and iOS Simulator `buildForTesting`: **passed**. iOS UI suite: **5 passed, 1 failed** because a capture fixture refuses to overwrite an existing screenshot.
- SwiftPM: **209 tests passed in 24 suites**.
- CloudSync and Shared Focus targeted suites: **73/73 passed**.
- Real paired-device CloudKit/APNs delivery, offline convergence, account changes, and server quota or `retryAfter` behavior: **not validated**.

No CloudKit Production action, TestFlight upload, App Store submission, GitHub Release, or physical-device recipe was part of this candidate validation. See [VALIDATION.md](VALIDATION.md) for evidence and limits, and [ROADMAP.md](ROADMAP.md) for remaining product work.

## License

The Aevora source code is licensed under MPL-2.0. When redistributing covered source files or executables built from them, provide the corresponding covered source and modifications under the same license. Separate files that contain no MPL-covered code may use other terms. The license does not grant rights to the Aevora name, logos, or trademarks; third-party code and assets remain under their own licenses.

## Build and run

### Requirements

- macOS 27.2 or later for Mac; iOS/iPadOS 27.2 or later for iPhone and iPad.
- Xcode 27.2 or later. The verified toolchain is Xcode 27.2 with Swift 6.4.2; the project uses Swift 6 language mode and complete strict concurrency on all four Xcode targets.
- Open `Aevora.xcodeproj`, choose the **Aevora** scheme, then select **My Mac**, an iOS simulator, or a provisioned device and choose **Product → Run**.

For a signed device build, use the existing team, bundle identifiers, entitlements, and App Group. CloudKit Development uses test data separate from Production; real-service validation requires an authorized Development account and devices.

### SwiftPM core checks

`Package.swift` is a standalone, dependency-free harness for `AevoraCore`. It does not build the SwiftUI app or Xcode UI tests.

```sh
AevoraValidation="${TMPDIR:-/tmp}/aevora-validation"
CLANG_MODULE_CACHE_PATH="$AevoraValidation/cache" \
SWIFTPM_MODULECACHE_OVERRIDE="$AevoraValidation/cache" \
swift test --disable-sandbox --scratch-path "$AevoraValidation/build"
```

### Xcode build and tests

```sh
xcodebuild -project Aevora.xcodeproj -scheme Aevora \
  -destination 'platform=macOS' build

xcodebuild -project Aevora.xcodeproj -scheme Aevora \
  -destination 'platform=macOS' test
```

Use an explicit iOS destination for an iOS build or test. `./ci_scripts/ci_post_clone.sh` validates Xcode Cloud build assets; it does not start a Cloud build. A compile, a simulator test, a screenshot, and a real-device or CloudKit transaction are different evidence.

## How the code is organized

```text
SwiftUI app · widgets · Live Activities · App Intents
                         │
              Shared Focus command path
                         │
                 TimerRuntime
                         │
                  SwiftData history
                /          |          \
        CloudKit archive  EventKit    local use
        (optional)       (optional)

Shared Focus authority and receipts use the private CloudKit container when enabled.
```

| Path | Responsibility |
| --- | --- |
| `Aevora/Features/` · `Aevora/DesignSystem/` | App screens, feature flows, and shared UI components. |
| `Aevora/Models/` · `Aevora/Services/` | SwiftData models, timer commands, synchronization, and Apple integrations. |
| `AevoraWidgets/` | Widgets, App Intents, and Live Activities backed by the app timer state. |
| `AevoraTests/` · `AevoraUITests/` | Integration and interface test targets. |
| `Package.swift` | Independent SwiftPM harness for `AevoraCore`. |
| `Aevora.xcodeproj/` · `Configuration/` | Xcode targets, build settings, entitlements, and export configuration. |
| `website/` | Static product, support, and privacy pages; mirrored to the dedicated website repository. |
| `docs/` · `Delivery/` | Project documentation and App Store materials. |
| `scripts/` · `ci_scripts/` | Validation and release-preflight tools. |

## Project references

- [Current project state](CURRENT_STATE.md)
- [Validation record](VALIDATION.md)
- [Roadmap](ROADMAP.md)
- [Design system](DESIGN_SYSTEM.md)
- [Local development](LOCAL_DEVELOPMENT.md)
- [iCloud Production schema record](ICLOUD_PRODUCTION.md)
- [Project context](PROJECT_CONTEXT.md)
- [Release workflow](RELEASE_WORKFLOW.md)
- [Transformation progress](TRANSFORMATION_PROGRESS.md)
- [Support and common questions](https://aevora.mrflappy.com/support.html)
- [Privacy policy](https://aevora.mrflappy.com/privacy.html)
