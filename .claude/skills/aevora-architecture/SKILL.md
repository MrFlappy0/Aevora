---
name: aevora-architecture
description: Use when changing Aevora app structure, service boundaries, platform integration, or Swift 6 isolation across targets.
---

# Aevora architecture

- Start with `CODEBASE_MAP.md` (regenerate with `python3 scripts/generate-codebase-map.py` if uncertain), then inspect the owning source and relevant section of `PROJECT_CONTEXT.md`.
- Keep one shared timer engine and the existing app/services/models boundaries. Widgets and Live Activities project the main engine; they never own a competing timer.
- Preserve Swift 6 strict concurrency, current target isolation, existing system APIs, deployment targets, and Xcode project conventions. Avoid new packages and broad abstractions without a demonstrated need.
- Treat project contracts in `CLAUDE.md` and current implementation as higher priority than generic upstream skill guidance. Verify SDK APIs with Xcode documentation when uncertain.
- After a code change, compile and run only the focused checks required by `CLAUDE.md`; record evidence and limits in `VALIDATION.md` and update state/progress summaries.

References: `CLAUDE.md`, `PROJECT_CONTEXT.md`, `LOCAL_DEVELOPMENT.md`, `CODEBASE_MAP.md`.
