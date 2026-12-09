---
name: aevora-deep-clean
description: Use for focused Aevora dead-code or maintenance audits, source cleanup, dependency review, or repetitive validation work.
---

# Aevora maintenance and cleanup

- Establish `git status`, index, and diff before changes. Preserve all pre-existing staged, unstaged, untracked, and deleted user work.
- Trace references across Xcode targets, SwiftPM source lists, widgets, App Intents, localization, scripts, and documentation before calling a symbol/file dead.
- Prefer read-only analyzers and focused changes. A tool finding is a lead, not authorization to delete; check behavior, compatibility, persistence, and product history.
- Avoid mass formatting, lockfile churn, dependency additions, generated-file rewrites, and cleanup mixed with functional work.
- Validate the narrow affected surface and review the final diff. Never reset, clean, or stage the entire repository.

References: `AGENTS.md`, `CODEBASE_MAP.md`, `LOCAL_DEVELOPMENT.md`, `RELEASE_WORKFLOW.md`.
