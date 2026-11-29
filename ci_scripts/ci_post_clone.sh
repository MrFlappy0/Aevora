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
