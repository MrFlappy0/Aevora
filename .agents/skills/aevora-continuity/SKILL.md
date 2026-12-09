---
name: aevora-continuity
description: Use when changing CloudKit sync, Shared Focus, APNs invalidation, retry, polling, leases, receipts, or offline commands.
---

# Aevora continuity

- Trace the canonical authority, versioned protocol, receipt, lease/fence, retry deadline, and account/container activation path before editing.
- Preserve private optional CloudKit, server `retryAfter`, monotonic scheduling, notification invalidation plus polling fallback, pending offline commands until receipt, and explicit reactivation after account/container changes.
- Do not infer convergence, latency, delivery, or background execution from simulations. Separate unit evidence from signed Development, two-device, APNs, and Production evidence.
- Keep archive mutation and CloudKit write boundaries idempotent and fenced. Never clear a zone, record, cache, or user preference to recover from an error.
- Check the current source, `ACTIVE_SESSION_PROTOCOL.md`, `ICLOUD_PRODUCTION.md`, and relevant `VALIDATION.md` recipes; consult Xcode documentation for SDK behavior.

References: `AGENTS.md`, `ACTIVE_SESSION_PROTOCOL.md`, `ICLOUD_PRODUCTION.md`, `LOCAL_DEVELOPMENT.md`, `VALIDATION.md`.
