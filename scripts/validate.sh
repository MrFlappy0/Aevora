#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VALIDATION_ROOT="/private/tmp/aevora-validation"
LOG_DIR="$VALIDATION_ROOT/logs"
DERIVED_DATA="$VALIDATION_ROOT/derived-data"

usage() {
    cat <<'EOF'
Usage:
  ./scripts/validate.sh quick
  ./scripts/validate.sh standard
  ./scripts/validate.sh full
  ./scripts/validate.sh release-preflight <version> <build-number>

Levels:
  quick             identity, static integrity checks and diff check
  standard          quick plus Debug builds
  full              standard plus Release builds and CI configuration checks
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
    run_step ci-configuration python3 scripts/test-cloud-test-configuration.py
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
