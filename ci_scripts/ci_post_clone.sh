#!/bin/sh
set -eu

# Xcode Cloud post-clone guard for Aevora.
# Ensures the shared TimerSurfaceSnapshot contract stays byte-for-byte identical
# between the main app and the widget extension before building or archiving.

REPO_ROOT="${CI_PRIMARY_REPOSITORY_PATH:-$(cd "$(dirname "$0")/.." && pwd)}"

APP_SNAPSHOT="$REPO_ROOT/Aevora/Services/TimerSurfaceSnapshot.swift"
WIDGET_SNAPSHOT="$REPO_ROOT/AevoraWidgets/TimerSurfaceSnapshot.swift"

if ! cmp -s "$APP_SNAPSHOT" "$WIDGET_SNAPSHOT"; then
    echo "error: TimerSurfaceSnapshot.swift differs between Aevora/Services and AevoraWidgets." >&2
    exit 1
fi

echo "Aevora CI check OK: TimerSurfaceSnapshot.swift parity verified."

# Each Cloud action has its own checkout. Never change the production rights.
# Apple: environment-variable-reference (CI_XCODE_CLOUD, platform, action).
CLOUD_TEST_CONFIG="$REPO_ROOT/Configuration/Aevora-CloudTests.generated.xcconfig"
rm -f "$CLOUD_TEST_CONFIG"
if [ "${CI_XCODE_CLOUD:-}" = "TRUE" ] &&
   [ "${CI_PRODUCT_PLATFORM:-}" = "macOS" ] &&
   [ "${CI_XCODEBUILD_ACTION:-}" = "build-for-testing" ]; then
    echo 'AEVORA_MACOS_ENTITLEMENTS = Configuration/Aevora-macOS-CloudTests.entitlements' > "$CLOUD_TEST_CONFIG"
    echo "Aevora CI: macOS Cloud test entitlements selected (Debug only)."
fi
