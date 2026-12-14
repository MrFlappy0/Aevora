# Changelog

## 3.6 (19) — development candidate (not distributed)

- Add the iCloud V3 archive transport, durable journal, content-addressed shards and cutover proof while retaining a read-only V1/V2 path until cutover validation.
- Integrate Shared Focus V3 migration behind an atomic marker; V2 remains canonical until the marker and migration evidence are verified.
- Preserve timer/session identities and local records through failed writes, retry and restore paths; reject stale Widget and Live Activity command tokens.
- Validate synthetic migration, archive and Shared Focus paths; real CloudKit Development convergence, physical-device checks and production cutover remain unverified.

## Earlier quality consolidation (development notes)

- Preserve invalid or future timer snapshots for raw export; do not silently replace the saved bytes.
- Recover abandoned Shared Focus archive reservations with a versioned lease and fencing token; the real multi-device CloudKit Development recipe remains open.
- Reduce idle Shared Focus polling and back off transient failures while retaining event and foreground refresh paths.
- Add a separate opt-in for Calendar note export. Existing installations that had already enabled Calendar keep their previous behavior; new installations keep notes out of Calendar by default.
- The macOS app suite passed 276/276 tests across 32 suites; the generic unsigned iOS build passed. Real CloudKit, EventKit, simulator UI and device checks remain separate. This section does not confirm distribution.

## 3.4 (18) — source milestone (distribution unconfirmed)

- Added the native Mac Focus inspector, a quiet normal sync state, responsive History refinements and clearer Settings/Calendar recovery actions.
- Added manual History sessions, editable session notes and safer Calendar note updates while preserving session identity.
- Updated the source site to describe the 3.4 app; a source push does not confirm a public site deployment.

## 3.3 — source milestone (distribution unconfirmed)

- Unified shared-session commands behind the versioned private CloudKit authority, with durable receipts and explicit consent.
- Added private archive support for session notes and workspace organization, plus manual History sessions and explicit Calendar actions.
- Retained offline commands for later confirmation and kept Calendar, notification and iCloud permissions optional.

## 3.2 — internal candidate

- Unified Shared Focus continuity, archive validation for current Calendar statuses, and CloudKit notification invalidation with polling fallback.
- Clearer pending/confirmed commands, preference conflicts and iCloud status.
- History date selection on Mac requires a click and keeps the chart available on empty dates.
- Revised Settings navigation, contrast and icons; automatic verification of existing Calendar links without implicit event writes or permission requests.
- CSV protection for leading line breaks and updated English App Store materials.

Real multi-device CloudKit/APNs convergence and Calendar permissions remain separate hardware checks. iCloud remains optional.

## 3.1 — candidate

### Added

- Shared Focus for cross-device control, with revision checks, command receipts and recovery after interrupted connections.
- Categories, recurring activities, private session notes, weekly goals and rest days.
- Weekly review, historical session corrections, a guided welcome and a persistent Getting Started guide.

### Improved

- Private iCloud archive now carries supported preferences, profiles, notes and the expanded workspace. JSON backups preserve the expanded data and can import the earlier format.
- Calendar shows logging status and supports adding a historical session explicitly. Focus adds the −5 minute command and refreshed profile recommendations.
- Compact history actions and the Mac Settings sidebar have targeted UI coverage. Widget and Live Activity controls reject stale commands and surface bridge unavailability.

### Known limitations

- An existing iCloud archive upgrades to V2 only after confirmation in Settings. Devices still on 3.0 keep their edits locally after conversion and can merge them after updating. Shared Focus requires 3.1.
- Real CloudKit and EventKit, personal-data migration, interactive VoiceOver and device permissions remain to be verified. BUG-004 remains without a reproducible case.

## 3.0 (12)

Previous internal TestFlight baseline. [Distribution history](CURRENT_STATE.md)
