---
name: aevora-app-showcase-web
description: Create and evolve Aevora's distinctive, accessible static product showcase in website/.
---

# Aevora App Showcase Web

Extend the existing static `website/` structure, shared assets and support/privacy routes. Keep product claims accurate and label browser demos as simulations separate from the app.

## Design and content
- Build a distinctive Apple-like product story around Aevora's real Mac, iPhone and iPad experience, focus timer, private optional iCloud continuity, notes, history/statistics and Calendar integration.
- Use a deliberate visual system, clear hierarchy and restrained decoration. Make the product itself the memorable visual element.
- Draw detailed bespoke SVG illustrations/diagrams for device architecture, sync, notes and product flows; avoid generic placeholders. Add accessible SVG titles/descriptions or mark decorative SVG as hidden.
- Make previews meaningfully interactive and complete with keyboard, touch and assistive technology; clearly distinguish simulated behavior from real app behavior.

## Motion, responsive behavior and quality
- Prefer lightweight CSS and vanilla JavaScript; keep motion purposeful, compositor-friendly and smooth. Honor `prefers-reduced-motion` and avoid heavy dependencies.
- Verify phone, tablet and desktop layouts; prevent overflow, layout shift, missing assets and inaccessible contrast/focus states.
- Preserve semantic HTML, landmarks, skip links, labels, keyboard access and visible focus.
- Optimize assets and scripts, progressively enhance, and protect initial render performance.

## Workflow
Inspect existing pages and CSS/JS before changing them. Preserve every route and asset reference. Check JavaScript syntax, local links, accessibility basics and `git diff --check`. Report source checks separately from browser visual review; never claim an unperformed visual check.

## Design and quality references
Apply local `anthropic-skills/skills/frontend-design` guidance: lead with a product-specific visual idea, choose typography and layout deliberately, keep motion purposeful, use plain user-centered copy, and critique/remove decoration before delivery. Consult `web-quality-skills/skills/accessibility`, `performance` and `core-web-vitals` for relevant checks. Separate source hypotheses from measured browser results; do not claim Core Web Vitals without runtime measurements. Preserve explicit media dimensions, keyboard operation and visible focus, labels and meaningful image alternatives; honor reduced motion and responsive layouts.

Use scroll storytelling with a small number of choreographed reveals, not repeated generic entrance animations. Keep interactions self-contained in light CSS/vanilla JavaScript, responsive at phone/tablet/desktop sizes, and functional without heavy libraries. Detailed SVGs should explain real product behavior and have accessible titles/descriptions or be decorative-hidden.
