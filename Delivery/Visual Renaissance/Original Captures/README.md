# Original captures

All images here are screenshots of the app running in XCTest with isolated defaults and storage. Generated content contains no personal task or session data. Device clocks are visible in simulator status bars.

- iPhone 18 Pro and iPad Air 13-inch (M4), iOS/iPadOS 27.2: `testCaptureVisualKitFocusStates()` and `testCaptureVisualKitWorkspaceScreens()` write the screenshots directly under their device/runtime/language folders.
- Mac, macOS 27.2.1: the same tests attach screenshots of `XCUIApplication.windows.firstMatch` to the `.xcresult`, rather than the whole desktop. `testCaptureVisualKitFocusStates()` produces `focus-ready.png`; `testCaptureVisualKitWorkspaceScreens()` produces `tasks-overview.png`, `history-overview.png`, `history-sessions.png` and `settings-overview.png`.
- Extract named Mac screenshots with `Delivery/Visual Renaissance/scripts/extract-mac-ui-captures.py`. The exporter uses `xcrun xcresulttool`; it refuses to overwrite a different existing capture.

## Product reinvention captures

The current mobile set is under `Product Reinvention Final 2026-12-10 v5/{Light,Dark}` for iPhone 18 Pro and iPad Air 13-inch (M4). `testCaptureProductReinventionScreens()` captures Focus, Tasks, History and the weekly review with synthetic fixtures. Appearance is set in an isolated defaults suite and the standard defaults argument domain; the test refuses to overwrite captures. Earlier v1–v4 attempts are preserved as iteration evidence.

Earlier `Product Reinvention Follow-up` and `Product Reinvention AX5 Responsive` folders preserve the iterative layout and accessibility checks. The current mobile gallery and App Store/Press provenance point to v5. The mobile app source did not change after those capture tests; the subsequent macOS-only adjustments are recorded in v7.

The current Mac window set is `Product Reinvention Final 2026-12-10 v7/Mac`. `testCaptureVisualKitFocusStates()` records the ready Focus state; `testCaptureVisualKitWorkspaceScreens()` records Tasks, History, History sessions and Settings. The active runtime used an activated 918 × 766 pt window; the test asserts all three Tasks rows, the first-row inspector action and Focus Start, and verifies the singular History count. The successful combined run is `/private/tmp/Aevora-UI-Mac-v7-c.xcresult` (3/3). v5 and v6 captures remain preserved as earlier iterations.

`assets.json` and `ASSET_INVENTORY.md` record dimensions, appearance, capture method, app version and SHA-256. Inventory-generation source hashes describe the current checkout, not a guaranteed build identity for each older original. These are simulator/UI-test captures, not physical-device photos or a full-desktop Mac recording.
