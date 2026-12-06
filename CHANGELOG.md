# Changelog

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
