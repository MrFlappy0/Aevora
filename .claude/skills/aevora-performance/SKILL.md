---
name: aevora-performance
description: Use when investigating SwiftUI responsiveness, CPU or memory use, archive throughput, energy, hangs, or website performance.
---

# Aevora performance

- State the symptom, target, reproduction, and build configuration. Review the smallest relevant code path first; profile only when code evidence cannot answer the question.
- For SwiftUI, use Instruments/xctrace and Xcode performance diagnostics. Keep measurements build/device/OS-specific; distinguish synthetic fixture totals from app-only memory and real network cost.
- Preserve one timer engine, transition-based widget/activity updates, suspended/background lifecycle rules, and data integrity while optimizing.
- For the website, measure the current static build; check Core Web Vitals and accessibility with installed/available tooling without introducing a framework.
- Report baseline, method, result, and uncertainty. Never present an unrepresentative sample as a hotspot or guarantee.

References: `LOCAL_DEVELOPMENT.md`, `VALIDATION.md`, `ROADMAP.md`, `CLAUDE.md`.
