#!/bin/sh
set -eu

# Reusable TestFlight release trigger for Aevora.
# Usage:
#   ./scripts/release-testflight.sh              # Same version, build +1
#   ./scripts/release-testflight.sh 2.0          # Version 2.0, build +1
#   ./scripts/release-testflight.sh v2           # Normalized to 2.0, build +1
#   ./scripts/release-testflight.sh --dry-run v2 # Preview without changing anything

DRY_RUN=0
RAW_VERSION=""

for arg in "$@"; do
    case "$arg" in
        --dry-run|-n)
            DRY_RUN=1
            ;;
        -h|--help)
            echo "Usage: $0 [--dry-run] [version]"
            echo "Examples:"
            echo "  $0             # Incrémente le build (ex: 1.0 (1) -> 1.0 (2))"
            echo "  $0 1.1         # Passe en 1.1 et incrémente le build"
            echo "  $0 v2          # Passe en 2.0 et incrémente le build"
            exit 0
            ;;
        *)
            if [ -n "$RAW_VERSION" ]; then
                echo "Erreur : trop d'arguments ($arg)." >&2
                exit 1
            fi
            RAW_VERSION="$arg"
            ;;
    esac
done

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

PBXPROJ="Aevora.xcodeproj/project.pbxproj"

# 1. Verify branch and clean tree (unless dry-run)
BRANCH="$(git symbolic-ref --short HEAD 2>/dev/null || true)"
if [ "$BRANCH" != "main" ] && [ "$DRY_RUN" -eq 0 ]; then
    echo "Erreur : place-toi sur la branche 'main' avant de publier (actuelle : $BRANCH)." >&2
    exit 1
fi

if [ -n "$(git status --porcelain)" ] && [ "$DRY_RUN" -eq 0 ]; then
    echo "Erreur : l'espace de travail contient des modifications non commitées." >&2
    echo "Commite tes changements avant de lancer une release TestFlight." >&2
    exit 1
fi

# 2. Verify snapshot parity
./ci_scripts/ci_post_clone.sh

# 3. Compute current and next version / build
CURRENT_VERSION="$(sed -n 's/^[[:space:]]*MARKETING_VERSION = \([^;]*\);/\1/p' "$PBXPROJ" | head -n 1)"
CURRENT_BUILD="$(sed -n 's/^[[:space:]]*CURRENT_PROJECT_VERSION = \([0-9][0-9]*\);/\1/p' "$PBXPROJ" | head -n 1)"

if [ -z "$CURRENT_VERSION" ] || [ -z "$CURRENT_BUILD" ]; then
    echo "Erreur : impossible de lire MARKETING_VERSION ou CURRENT_PROJECT_VERSION dans $PBXPROJ." >&2
    exit 1
fi

if [ -n "$RAW_VERSION" ]; then
    CLEAN_VERSION="$(printf '%s' "$RAW_VERSION" | sed -E 's/^[vV]//')"
    if printf '%s' "$CLEAN_VERSION" | grep -Eq '^[0-9]+$'; then
        NEXT_VERSION="${CLEAN_VERSION}.0"
    elif printf '%s' "$CLEAN_VERSION" | grep -Eq '^[0-9]+\.[0-9]+(\.[0-9]+)?$'; then
        NEXT_VERSION="$CLEAN_VERSION"
    else
        echo "Erreur : version invalide '$RAW_VERSION' (exemples valides : 1.1, 2.0, v2, 2.1.3)." >&2
        exit 1
    fi
else
    NEXT_VERSION="$CURRENT_VERSION"
fi

NEXT_BUILD=$((CURRENT_BUILD + 1))
TAG="testflight-${NEXT_VERSION}-b${NEXT_BUILD}"

if git rev-parse -q --verify "refs/tags/$TAG" >/dev/null 2>&1; then
    echo "Erreur : le tag '$TAG' existe déjà localement." >&2
    exit 1
fi

echo "Release TestFlight préparée :"
echo "  Version : $CURRENT_VERSION -> $NEXT_VERSION"
echo "  Build   : $CURRENT_BUILD -> $NEXT_BUILD"
echo "  Tag     : $TAG"

if [ "$DRY_RUN" -eq 1 ]; then
    echo "[dry-run] Aucune modification ni push effectué."
    exit 0
fi

# 4. Update all targets consistently in project.pbxproj
python3 - "$PBXPROJ" "$NEXT_VERSION" "$NEXT_BUILD" <<'PY'
import re, sys
path, next_ver, next_build = sys.argv[1], sys.argv[2], sys.argv[3]
with open(path, "r", encoding="utf-8") as f:
    text = f.read()
text, n_ver = re.subn(r'(\bMARKETING_VERSION = )[^;]+(;)', rf'\g<1>{next_ver}\g<2>', text)
text, n_bld = re.subn(r'(\bCURRENT_PROJECT_VERSION = )\d+(;)', rf'\g<1>{next_build}\g<2>', text)
if n_ver == 0 or n_bld == 0:
    sys.exit(f"Erreur mise à jour pbxproj (ver={n_ver}, build={n_bld})")
with open(path, "w", encoding="utf-8") as f:
    f.write(text)
print(f"Mis à jour {path} ({n_ver} versions, {n_bld} builds).")
PY

# 5. Commit, push main, tag and push tag (triggers Xcode Cloud)
git add "$PBXPROJ"
AEVORA_SKIP_AUTOPUSH=1 git commit -m "Release TestFlight ${NEXT_VERSION} (${NEXT_BUILD})"
git tag -a "$TAG" -m "Aevora ${NEXT_VERSION} (${NEXT_BUILD}) — TestFlight"
git push origin main "$TAG"

echo "Tag '$TAG' poussé sur origin : Xcode Cloud va lancer les tests, l'archive et TestFlight."
