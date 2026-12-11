# Press & Launch Kit

This is the preserved 9 December Visual Renaissance set. Its iPhone, iPad and Mac Focus captures predate the final product reinvention. The current iPhone/iPad kit is in `../../Product Reinvention Press Kit/`; no current Mac runtime capture is available.

## Draft launch assets

Three JPEG compositions are available under `Exports`:

- Horizontal press visual: 2400 × 1350 px, authentic Mac, iPad and iPhone Focus captures.
- Square launch visual: 1600 × 1600 px, authentic iPhone Focus capture.
- Vertical social visual: 1080 × 1920 px, authentic iPhone Focus capture.

The editable Swift/AppKit source is `Delivery/Visual Renaissance/scripts/render-press-kit.swift`. The horizontal composition combines a dark-mode historical Mac window with light iPad/iPhone simulator captures; no screen was invented or distorted. The source PNGs remain intact in `../Original Captures/`. The iOS simulator status-bar clock is visible.

The local gallery is `Gallery/index.html`; checksums and source paths are in `exports.json`. Recreate the files with:

    CLANG_MODULE_CACHE_PATH=/private/tmp/aevora-visual-renewal-cache \
    SWIFTPM_MODULECACHE_OVERRIDE=/private/tmp/aevora-visual-renewal-cache \
    swift "Delivery/Visual Renaissance/scripts/render-press-kit.swift"
    python3 "Delivery/Visual Renaissance/scripts/generate-press-gallery.py"

These are launch drafts. Brand copy needs owner review. They do not include logo or app-icon source packages, a press release or localized variants. No external distribution or site deployment was performed.
