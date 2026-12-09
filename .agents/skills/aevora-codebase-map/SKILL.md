---
name: aevora-codebase-map
description: Use when locating Aevora targets, modules, services, models, tests, website files, integrations, or validation scripts.
---

# Aevora codebase map

- Start with `CODEBASE_MAP.md`; refresh it using `python3 scripts/generate-codebase-map.py` when its input fingerprint or freshness does not match the current tree.
- Use its entry points, services, models, actors, intents, localization catalogs, UI tokens, tests, scripts, and reference docs to locate the owning source.
- Treat generated paths and symbol matches as navigation aids only. Confirm definitions, target membership, call sites, ownership, and behavior in source before changing code.
- The map labels SwiftPM-declared relationships separately from search-derived symbols; it does not claim to generate a complete Swift call graph. Extend the generator only for a repeated navigation need, not to duplicate source contents.
- Read project contracts in `AGENTS.md` and the relevant architecture/validation docs after locating the owner.

References: `CODEBASE_MAP.md`, `AGENTS.md`, `PROJECT_CONTEXT.md`.
