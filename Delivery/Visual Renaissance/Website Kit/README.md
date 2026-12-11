# Website Creative Kit

## Authentic visuals

The homepage hero and product journey use four optimized JPEGs derived from isolated XCTest captures:

- `website/assets/visual-renaissance-focus-iphone.jpg` — iPhone 18 Pro Focus ready.
- `website/assets/visual-renaissance-focus-ipad.jpg` — iPad Air 13-inch (M4) Focus ready from the 10 December v6 capture; the iPhone asset also uses the v6 capture.
- `website/assets/tasks-ipad.jpg` — iPad Tasks with three synthetic tasks.
- `website/assets/history-ipad.jpg` — iPad History with one synthetic 25-minute session.

The unused pre-reinvention Mac image is preserved under `Delivery/Visual Renaissance/Archive/Website Assets/`. Current Mac runtime captures are retained in the original-captures gallery; the website kit remains mobile-only. All original PNGs remain unmodified under `Delivery/Visual Renaissance/Original Captures/`. Their dimensions, appearance, provenance and SHA-256 are in `Delivery/Visual Renaissance/assets.json` and `ASSET_INVENTORY.md`. The static homepage journey presents authentic screens for Focus, Tasks and History; the continuity and interactive history illustrations are labelled as demonstrations, not captures or live sync.

Recreate the four active JPEGs from the repository root with:

    "Delivery/Visual Renaissance/scripts/generate-website-assets.sh"
    python3 scripts/generate-visual-assets.py

The static site uses only local files and existing CSS/JavaScript. No image service or new dependency is required. Alternate localized captures and more states for the website journey are not included. The Mac PNG is a window-level XCTest capture, not a desktop screenshot.
