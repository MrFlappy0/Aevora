# Changelog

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

- 3.0 archive sync stops when it encounters a 3.1 V2 archive on the same CloudKit record. Local data remains available. 3.0 does not participate in the Shared Focus command protocol.
- Real CloudKit and EventKit, personal-data migration, interactive VoiceOver and device permissions remain to be verified. BUG-004 remains without a reproducible case.

## 3.0 (12)

Previous internal TestFlight baseline. [Distribution history](CURRENT_STATE.md)
