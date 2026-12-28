# Aevora: facts, commands, contracts

## Facts
- Native Swift 6 / SwiftUI app for macOS, iOS, iPadOS; local SwiftData storage; private CloudKit sync; EventKit, WidgetKit, ActivityKit, App Intents.
- `Aevora/` (Features, Services, Models, DesignSystem, localized resources), `AevoraWidgets/`, `AevoraTests/`, `AevoraUITests/`.
- `Package.swift`: dependency-free SwiftPM harness for `AevoraCore`. `Configuration/`, `ci_scripts/`, `scripts/`.
- `website/`: English static site, single source. `Delivery/`: App Store kits. `docs/`: documentation media.
- References: CURRENT_STATE, TRANSFORMATION_PROGRESS, ROADMAP, VALIDATION, PROJECT_CONTEXT, DESIGN_SYSTEM, LOCAL_DEVELOPMENT, RELEASE_WORKFLOW, ACTIVE_SESSION_PROTOCOL, ICLOUD_PRODUCTION (`.md`).

## Commands
- Run: `open -a Xcode Aevora.xcodeproj`, scheme `Aevora`.
- Build: xcode MCP `BuildProject` (CLI fallback: `xcodebuild -project Aevora.xcodeproj -scheme Aevora -destination 'platform=macOS' build`).
- Tests: `swift test` for the SwiftPM harness; Xcode: `xcodebuild -project Aevora.xcodeproj -scheme Aevora -destination 'platform=macOS' test`.
- Static validation: `python3 scripts/validate-static.py`. Xcode Cloud assets: `./ci_scripts/ci_post_clone.sh`.

## Conventions
- Views split by feature; shared services in `Services/`; components and tokens in `DesignSystem/`; SF Symbols; neutral palette with blue accent; strings in `.xcstrings`.
- Synthetic data and in-memory storage for checks; no personal data. Prefer system APIs already used.
- Preserve existing changes, indexed third-party files, historical identifiers and user preferences.

## Contracts to preserve
- One shared timer engine; the deadline is authoritative, suspensions freeze the remainder, breaks are not focused time; an end-of-session save keeps its identity and retries never duplicate.
- Durations: focus 1–180 min, short break 1–30, long 1–60; cycles and auto-start off by default; never overwrite an existing preference with a default.
- Preserve `pomodoro.activeTimer.v1`, snapshot format 4 and old decoders and counters; schema migrations are tested; a storage error never justifies erasing storage.
- SwiftData follows the existing V1 → V2 → V3 schemas. Never modify historical versions or trigger a data or CloudKit migration as a side effect of a development task.
- History assigns a whole session to its local start day; keep duration, date, identity and Calendar event when correcting title or project; trashed items count in neither totals nor exports.
- Archives validate format, size, identities and relations before mutation; merge is additive by identity, no deletion by absence; import and restore are blocked during an interval. Documented exception: undoing a merge (Settings `BackupScreen`) may delete sessions absent from the "before" archive, only if the current snapshot is identical to the state right after the merge; it passes `protectedSessionIDs` (timer attribution and Shared Focus) and those are never deleted.
- CloudKit stays private, optional and consented; account or container changes require re-activation; notifications speed up invalidation, polling remains the fallback. Never send source, secrets or personal data to an external service.
- iCloud V3 migration: respect the markers and authority in `CURRENT_STATE.md`, `ROADMAP.md`, `ICLOUD_PRODUCTION.md`. The V1/V2 archive reader is read-only and only used before cutover proof. Shared Focus V2 stays canonical until the validated atomic V3 marker; after it, the V2 fence prevents an old client from coming back. No real cutover, Production change or deletion inferred from absence without explicit authorization.
- Shared Focus keeps its versioned protocol, canonical authority and receipts; an offline command stays pending until confirmed; never silently re-enable an old consent.
- Calendar and notifications are optional; a refusal never blocks the timer; calendar capture at start; automatic checking without new permission, event write or implicit draft save.
- Widgets and ActivityKit mirror the main engine and own no competing timer; publish on transitions, not every second; after force quit, reconcile on open without promising background work.
- Broad UI changes follow `DESIGN_SYSTEM.md` and DS-004; local reliability and accessibility fixes need no general visual approval.

## Validation and delivery
- Calendar, CloudKit, permissions and resume also need the hardware checks in `VALIDATION.md`; mark them "to do", never validated automatically. A build or preview proves neither CloudKit convergence, device behaviour nor publication.
- Record results in `VALIDATION.md`, then `CURRENT_STATE.md` and `TRANSFORMATION_PROGRESS.md`. Change `PROJECT_CONTEXT.md` only for significant architecture changes.
- A new important document is referenced in the Xcode root group without target or build phase. `HANDOFF.md` stays local, not referenced.
- Read `RELEASE_WORKFLOW.md` before any versioning or delivery.
