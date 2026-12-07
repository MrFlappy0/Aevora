---
name: aevora-apple-design
description: Design, review and refine Aevora's native iOS 27, iPadOS 27 and macOS interfaces in SwiftUI.
---

# Aevora Apple Design

Use this skill for native Aevora interface work. Follow `AGENTS.md`, `DESIGN_SYSTEM.md`, established components and platform conventions. Preserve the calm neutral palette, blue identity, single timer authority, localization, and existing persistence/sync paths. Consult the local `swiftui-specialist` and `swiftui-whats-new-27` references for relevant APIs; never assume an SDK 27 API without checking its source reference.

## Interaction and layout
- No pop-ups or blocking alerts for iCloud sharing, “Connecting to the shared session…” or stats confirmation. Prefer quiet inline status only while pending or actionable.
- Reserve a stable-height status area above the Focus dial across states; status changes must not move the dial vertically.
- On Mac, active-session notes are directly editable inline and remain attached to the canonical session identity and existing save/sync path.
- Adapt to iPhone, iPad and Mac widths, keyboard, pointer, VoiceOver and focus. Respect Reduce Motion, increased contrast and Dynamic Type at minimum, default and maximum/accessibility sizes; reflow or scroll instead of truncating.
- Use native SwiftUI `Shape`, `Path` or `Canvas` for bespoke vector diagrams and explanatory illustrations. Give informative art accessible labels; hide decorative art from accessibility.
- Motion is brief and purposeful, with no idle animation. Preserve view identity and avoid layout shifts.

## Workflow
Inspect the owning view, model and persistence route before editing. Make the smallest local change and keep copy localizable. Validate affected builds/tests only when requested or required by the task; distinguish simulator/build evidence from physical CloudKit, EventKit and cross-device recipes.

## Apple HIG and SwiftUI 27
Use `apple-design-skill/references/hig-lookup.md` to route reviews to current Apple guidance (accessibility, layout, typography, color, platform design, motion, feedback, collaboration/sharing and text input). Review purpose, agency, responsibility, familiarity, flexibility, simplicity, craft and delight; keep delight functional rather than decorative. Adapt to available space and input method, use semantic system colors and system text scaling, and preserve native navigation. Before using any SDK 27 API, consult the matching file under `xcode27-skills/swiftui-whats-new-27/references/`; never infer an API signature or availability. For general view or data-flow work, consult the relevant `swiftui-specialist/references/` page.

## Motion and stability
Reserve the status region's geometry across idle, loading, pending and error states; switch content within that region without changing the dial's vertical position. Use short spring transitions only for meaningful state changes, disable or simplify them for Reduce Motion, and avoid continuous idle motion. Validate Dynamic Type at minimum, default and maximum/accessibility sizes.
