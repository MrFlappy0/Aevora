# App Store Creative Kit

## Product reinvention set — 10 December 2026

The nine English-language iPhone, iPad and Mac compositions for Focus, Tasks and History use v6 mobile Focus/Tasks captures and v7 History/Mac XCTest captures from the current checkout. The iPhone History composition uses the current Sessions list; iPad uses the full Summary view. The older Mac compositions are archived under `../Archive/App Store Kit/Compositions/Mac/`; the active Mac images are composed from the activated native window at 918 × 766 pt.

- iPhone 18 Pro: 1206 × 2622 px, JPEG without alpha.
- iPad Air 13-inch (M4): 2048 × 2732 px, JPEG without alpha.
- Mac: 2560 × 1600 px JPEG compositions use the current runtime screenshots and match Apple's listed Mac 16:10 sizes.

Apple's current [screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications) list the iPhone 18 Pro size, both accepted iPad 13-inch sizes and the Mac 16:10 sizes above. The mobile screenshots use synthetic isolated state and simulator status bars; none are physical-device captures. Composition text and final product-page presentation still need owner review. No App Store Connect upload occurred.

## Reproduction

From the repository root:

    CLANG_MODULE_CACHE_PATH=/private/tmp/aevora-visual-renewal-cache \
    SWIFTPM_MODULECACHE_OVERRIDE=/private/tmp/aevora-visual-renewal-cache \
    swift "Delivery/Visual Renaissance/scripts/render-app-store.swift"
    swift "Delivery/Visual Renaissance/scripts/render-mac-app-store.swift"
    python3 "Delivery/Visual Renaissance/scripts/generate-app-store-gallery.py"

`render-app-store.swift` composes the mobile Focus and Tasks JPEGs from `Product Reinvention Final 2026-12-10 v6/Light` and History from `Runtime Visual Kit 2026-12-10 v7`. `render-mac-app-store.swift` composes three Mac JPEGs from `Product Reinvention Final 2026-12-10 v7/Mac` XCTest screenshots. The gallery generator records source paths, dimensions, SHA-256 hashes and review status in `compositions.json`, and writes `Gallery/index.html`. Historical Mac compositions and their manifest remain in `../Archive/App Store Kit/`.

To regenerate the five Mac originals from an XCTest result bundle, run both capture tests in the same Xcode test action:

    python3 "Delivery/Visual Renaissance/scripts/extract-mac-ui-captures.py" \
      /path/to/Aevora.xcresult \
      "Delivery/Visual Renaissance/Original Captures/MacBook Pro/macOS 27.2.1/en/Product Reinvention Final 2026-12-10 v7/Mac"

The iPhone/iPad source test is `AevoraUITests.testCaptureProductReinventionScreens()` and uses isolated storage. Its v6 captures are stored separately from earlier sets. The Mac extractor reads `focus-ready` from `testCaptureVisualKitFocusStates()` and the workspace screens from `testCaptureVisualKitWorkspaceScreens()`; it refuses to overwrite different existing PNGs.
