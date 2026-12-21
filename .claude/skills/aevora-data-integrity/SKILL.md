---
name: aevora-data-integrity
description: Use when changing SwiftData models or migrations, timer snapshots, archives, imports, history attribution, deletion, or restore behavior.
---

# Aevora data integrity

- Identify identity, ownership, local-day attribution, schema/version, tombstone, and rollback rules before changing storage code.
- Preserve `pomodoro.activeTimer.v1`, snapshot format 4 and legacy decoders/counters. Never erase data to recover from decode, disk, migration, or CloudKit errors.
- Validate archive format, size, identities, and relationships before mutation. Merge additively by identity; absence never means delete. Block import/restore during an active interval.
- Keep completed-session identity stable across retries and title/project edits; preserve duration, date, and Calendar event identity. Trash is excluded from totals and exports.
- Use synthetic fixtures and in-memory stores. For migrations, inspect the current schema and migration tests; do not broaden schema or sync changes unless necessary.

References: `CLAUDE.md`, `PROJECT_CONTEXT.md`, `ROADMAP.md`, `VALIDATION.md`.
