---
name: aevora-quality
description: Use when adding or reviewing Aevora tests, release readiness evidence, accessibility validation, localization, or cross-platform quality.
---

# Aevora quality

- Map each requirement to the owning implementation and focused test. Prefer existing XCTest/Swift Testing harnesses, synthetic data, and memory-backed stores.
- Keep proofs distinct: compile, unit/integration test, rendered UI, simulator, signed device, and multi-device service recipe are not interchangeable.
- Test retries, identity, lifecycle, boundary values, error recovery, and legacy compatibility when affected. Do not write tests that assert undocumented timing guarantees.
- Check localized catalogs and accessibility at the changed surface. Record exact commands, counts, target, and limitations in `VALIDATION.md` as required by `CLAUDE.md`.
- Do not run broad suites unless requested or needed by project instructions; do not touch private user data.

References: `CLAUDE.md`, `VALIDATION.md`, `ROADMAP.md`, `LOCAL_DEVELOPMENT.md`.
