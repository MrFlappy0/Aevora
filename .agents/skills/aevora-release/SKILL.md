---
name: aevora-release
description: Use when preparing Aevora versioning, signing, TestFlight, App Store, Xcode Cloud, CloudKit Production, or website delivery.
---

# Aevora release

- Read `RELEASE_WORKFLOW.md` first and inspect branch, upstream, worktree, index, diff, version settings, and remote trigger consequences.
- Separate ordinary development commit/push from version bump, tag, signed archive, TestFlight, App Store, Xcode Cloud, CloudKit Production, and website deployment. Each milestone/channel needs explicit authorization.
- Use existing scripts and documented workflow only. Preserve version/build identifiers, signing, triggers, and private CloudKit configuration unless that exact release step authorizes a change.
- Confirm which exact files belong to the release lot; stage only those files. Do not include unrelated user changes or deleted skills.
- Record validation and unresolved physical/device/service checks accurately. A source push does not prove a remote build, app distribution, or site deployment.

References: `RELEASE_WORKFLOW.md`, `LOCAL_DEVELOPMENT.md`, `VALIDATION.md`, `AGENTS.md`.
