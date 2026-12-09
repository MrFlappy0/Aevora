#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VALIDATION_ROOT="/private/tmp/aevora-validation"
LOG_DIR="$VALIDATION_ROOT/logs"
SWIFT_SCRATCH="$VALIDATION_ROOT/swift-build"
DERIVED_DATA="$VALIDATION_ROOT/derived-data"
IOS_DEVICE='platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2'
IPAD_DEVICE='platform=iOS Simulator,name=iPad (A16),OS=27.2'

usage() {
    cat <<'EOF'
Usage:
  ./scripts/validate.sh quick
  ./scripts/validate.sh standard
  ./scripts/validate.sh full
  ./scripts/validate.sh release-preflight <version> <build-number>

Levels:
  quick             identity, static integrity checks, diff check and SwiftPM tests
  standard          quick plus Debug builds and macOS/iPhone/iPad simulator tests
  full              standard plus Release builds, benchmark and CI configuration checks
  release-preflight  full plus the existing non-mutating release dry run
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

record_identity() {
    local log="$LOG_DIR/validation-identity.txt"
    {
        printf 'started=%s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
        printf 'branch=%s\n' "$(git branch --show-current)"
        printf 'head=%s\n' "$(git rev-parse HEAD)"
        printf 'tracked_diff_sha256=%s\n' "$(git diff HEAD --binary | shasum -a 256 | awk '{print $1}')"
        printf 'untracked_files_sha256=%s\n' "$(git ls-files --others --exclude-standard -z | python3 -c 'import hashlib, pathlib, sys; paths=sorted(p for p in sys.stdin.buffer.read().split(bytes([0])) if p); h=hashlib.sha256(); [(h.update(p), h.update(bytes([0])), h.update(pathlib.Path(p.decode()).read_bytes()), h.update(bytes([0]))) for p in paths]; print(h.hexdigest())')"
    } > "$log"
    cat "$log"
}

quick() {
    record_identity
    run_step diff-check git diff --check
    run_step static-integrity python3 scripts/validate-static.py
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
    run_step xcode-unit-tests-macos xcodebuild \
        -project Aevora.xcodeproj -scheme Aevora \
        -destination 'platform=macOS' \
        -derivedDataPath "$DERIVED_DATA" \
        -parallel-testing-enabled NO \
        -only-testing:AevoraTests \
        CODE_SIGNING_ALLOWED=NO test
    run_step xcode-unit-tests-iphone xcodebuild \
        -project Aevora.xcodeproj -scheme Aevora \
        -destination "$IOS_DEVICE" \
        -derivedDataPath "$DERIVED_DATA" \
        -parallel-testing-enabled NO \
        -only-testing:AevoraTests \
        CODE_SIGNING_ALLOWED=NO test
    run_step xcode-unit-tests-ipad xcodebuild \
        -project Aevora.xcodeproj -scheme Aevora \
        -destination "$IPAD_DEVICE" \
        -derivedDataPath "$DERIVED_DATA" \
        -parallel-testing-enabled NO \
        -only-testing:AevoraTests \
        CODE_SIGNING_ALLOWED=NO test
    run_step xcode-ui-tests-iphone xcodebuild \
        -project Aevora.xcodeproj -scheme Aevora \
        -destination "$IOS_DEVICE" \
        -derivedDataPath "$DERIVED_DATA" \
        -parallel-testing-enabled NO \
        -only-testing:AevoraUITests \
        CODE_SIGNING_ALLOWED=NO test
    run_step xcode-ui-tests-ipad xcodebuild \
        -project Aevora.xcodeproj -scheme Aevora \
        -destination "$IPAD_DEVICE" \
        -derivedDataPath "$DERIVED_DATA" \
        -parallel-testing-enabled NO \
        -only-testing:AevoraUITests \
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
    run_step release-benchmark env \
        CLANG_MODULE_CACHE_PATH="$VALIDATION_ROOT/cache" \
        SWIFTPM_MODULECACHE_OVERRIDE="$VALIDATION_ROOT/cache" \
        POMODORO_BENCHMARK=1 AEVORA_PHASE09_BENCHMARK=1 \
        swift test -c release --disable-sandbox \
        --scratch-path "$VALIDATION_ROOT/swift-release-build" \
        --filter HistoryPerformanceTests
    run_step ci-configuration python3 scripts/test-cloud-test-configuration.py
    local test_bundle="$VALIDATION_ROOT/swift-release-build/out/Products/Release/AevoraTests.xctest"
    local trace_path="$VALIDATION_ROOT/history-release-$(date -u '+%Y%m%dT%H%M%SZ').trace"
    [[ -d "$test_bundle" ]] || { printf 'Release XCTest bundle absent: %s\n' "$test_bundle" >&2; return 1; }
    run_step time-profiler xcrun xctrace record \
        --template 'Time Profiler' --output "$trace_path" --time-limit 120s \
        --env POMODORO_BENCHMARK=1 --env AEVORA_PHASE09_BENCHMARK=1 \
        --launch -- "$(xcrun --find xctest)" "$test_bundle"
    printf '    Trace: %s\n' "$trace_path"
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
        full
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
