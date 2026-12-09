---
name: aevora-codebase-map
description: Use when locating Aevora targets, modules, services, models, tests, website files, integrations, or validation scripts.
---

# Aevora codebase map

- Start with `CODEBASE_MAP.md`; refresh it using `python3 scripts/generate-codebase-map.py`.
- Treat generated paths as navigation aids only. Confirm current definitions, target membership, call sites, and behavior in source before changing code.
- The map is deliberately compact and generated from present paths. Extend its generator only for a recurring navigation need, not to duplicate source contents.
- Read project contracts in `AGENTS.md` and the relevant architecture/validation docs after locating the owner.

References: `CODEBASE_MAP.md`, `AGENTS.md`, `PROJECT_CONTEXT.md`.
