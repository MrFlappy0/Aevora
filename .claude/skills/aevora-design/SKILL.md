---
name: aevora-design
description: Use when designing or revising native Aevora SwiftUI screens, navigation, widgets, accessibility, or platform-specific presentation.
---

# Aevora native design

- Read `DESIGN_SYSTEM.md` and DS-004 before generalized UI work. A local accessibility or reliability correction may stay local.
- Follow Quiet Sophistication: restrained blue identity, precise hierarchy, native platform behavior, localization, Dynamic Type, VoiceOver, keyboard, reduced motion, and high contrast.
- Preserve the signature 300° timer dial and existing product semantics. Prefer existing design tokens and components; avoid speculative redesign and redundant cards.
- Design for macOS, iOS, and iPadOS separately where their interaction conventions differ. Use native Xcode previews or rendering only as evidence for the surfaces actually inspected.
- Confirm current SDK symbols with the Xcode documentation MCP; generic skills never override the project’s supported SDK or approved design decisions.

References: `DESIGN_SYSTEM.md`, `CLAUDE.md`, `VALIDATION.md`.
