#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VALIDATION_ROOT="/private/tmp/aevora-validation"
LOG_DIR="$VALIDATION_ROOT/logs"
SWIFT_SCRATCH="$VALIDATION_ROOT/swift-build"
DERIVED_DATA="$VALIDATION_ROOT/derived-data"

usage() {
    cat <<'EOF'
Usage:
  ./scripts/validate.sh quick
  ./scripts/validate.sh standard
  ./scripts/validate.sh full
  ./scripts/validate.sh release-preflight <version> <build-number>

Levels:
  quick             SwiftPM tests and git diff check
  standard          quick plus Debug builds and Xcode tests on My Mac
  full              standard plus unsigned Release builds and Xcode Cloud asset check
  release-preflight  Xcode Cloud asset check and the existing non-mutating release dry run
EOF
}

if [[ $# -lt 1 ]]; then
    usage >&2
    exit 2
fi

mkdir -p "$LOG_DIR" "$VALIDATION_ROOT/cache"
cd "$ROOT"

run_step() {
    local name="$1"
    shift
    local log="$LOG_DIR/$name.log"
    printf '==> %s\n' "$name"
    if "$@" >"$log" 2>&1; then
        rg -n 'Test run with|Executed [0-9]+ tests|BUILD SUCCEEDED|Aevora CI check OK|Préflight|PRE-FLIGHT|\[OK\]' "$log" | tail -n 8 || true
        printf '    Log: %s\n' "$log"
    else
        local status=$?
        tail -n 80 "$log" >&2
        printf '    Échec (%s). Log: %s\n' "$status" "$log" >&2
        return "$status"
    fi
}

quick() {
    run_step diff-check git diff --check
    run_step swiftpm-tests env \
        CLANG_MODULE_CACHE_PATH="$VALIDATION_ROOT/cache" \
        SWIFTPM_MODULECACHE_OVERRIDE="$VALIDATION_ROOT/cache" \
        swift test --disable-sandbox --scratch-path "$SWIFT_SCRATCH"
}

debug_builds() {
    run_step debug-macos xcodebuild \
        -project Aevora.xcodeproj -scheme Aevora \
        -destination 'platform=macOS' \
        -derivedDataPath "$DERIVED_DATA" \
        CODE_SIGNING_ALLOWED=NO build
    run_step debug-ios xcodebuild \
        -project Aevora.xcodeproj -scheme Aevora \
        -destination 'generic/platform=iOS' \
        -derivedDataPath "$DERIVED_DATA" \
        CODE_SIGNING_ALLOWED=NO build
}

standard() {
    quick
    debug_builds
    run_step xcode-tests-macos xcodebuild \
        -project Aevora.xcodeproj -scheme Aevora \
        -destination 'platform=macOS' \
        -derivedDataPath "$DERIVED_DATA" \
        -parallel-testing-enabled NO \
        CODE_SIGNING_ALLOWED=NO test
}

full() {
    standard
    run_step release-macos xcodebuild \
        -project Aevora.xcodeproj -scheme Aevora \
        -configuration Release -destination 'generic/platform=macOS' \
        -derivedDataPath "$DERIVED_DATA" \
        CODE_SIGNING_ALLOWED=NO build
    run_step release-ios xcodebuild \
        -project Aevora.xcodeproj -scheme Aevora \
        -configuration Release -destination 'generic/platform=iOS' \
        -derivedDataPath "$DERIVED_DATA" \
        CODE_SIGNING_ALLOWED=NO build
    run_step xcode-cloud-assets ./ci_scripts/ci_post_clone.sh
}

case "$1" in
    quick)
        [[ $# -eq 1 ]] || { usage >&2; exit 2; }
        quick
        ;;
    standard)
        [[ $# -eq 1 ]] || { usage >&2; exit 2; }
        standard
        ;;
    full)
        [[ $# -eq 1 ]] || { usage >&2; exit 2; }
        full
        ;;
    release-preflight)
        [[ $# -eq 3 ]] || { usage >&2; exit 2; }
        run_step xcode-cloud-assets ./ci_scripts/ci_post_clone.sh
        run_step release-dry-run ./scripts/release-testflight.sh \
            --dry-run --build "$3" "$2"
        ;;
    -h|--help)
        usage
        ;;
    *)
        usage >&2
        exit 2
        ;;
esac
