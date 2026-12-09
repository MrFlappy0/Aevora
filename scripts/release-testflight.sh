#!/bin/sh
set -eu

# Reusable hardened TestFlight release trigger for Aevora (CI-002).
# Usage:
#   ./scripts/release-testflight.sh --dry-run [options] [version]
#   ./scripts/release-testflight.sh [options] [version]
#
# Options:
#   --dry-run, -n         Execute all local & remote preflight checks and print preview without mutating Git/files.
#   --build <N>           Explicit next CURRENT_PROJECT_VERSION integer (> current & > remote tags; VERSION-001).
#   --confirm <TAG>       Explicit non-interactive authorization matching computed tag (or AEVORA_CONFIRM_RELEASE).
#   --with-tests          Also run SwiftPM tests during --dry-run (always run on real release).
#   --with-xcode-tests    Also run the xcodebuild macOS (My Mac) test suite during preflight.
#   -h, --help            Show help.

DRY_RUN=0
WITH_TESTS=0
WITH_XCODE_TESTS=0
EXPLICIT_BUILD=""
CONFIRM_TAG="${AEVORA_CONFIRM_RELEASE:-}"
RAW_VERSION=""

print_usage() {
    cat <<'EOF'
Usage: ./scripts/release-testflight.sh [options] [version]

Options:
  --dry-run, -n         Contrôle complet (Git, remote, parité, versions, tags) sans aucune écriture ni push.
  --build <N>           Force le prochain CURRENT_PROJECT_VERSION (entier strictement supérieur aux builds existants).
  --confirm <TAG>       Autorisation explicite non interactive égale au tag calculé (ou env AEVORA_CONFIRM_RELEASE).
  --with-tests          Exécute swift test même en mode --dry-run (toujours exécuté en release réelle).
  --with-xcode-tests    Exécute aussi la suite xcodebuild macOS (My Mac) durant le préflight.
  -h, --help            Affiche cette aide.

Exemples:
  ./scripts/release-testflight.sh --dry-run
  ./scripts/release-testflight.sh --dry-run 3.0
  ./scripts/release-testflight.sh --dry-run --build 12 3.0
  git release 3.0
EOF
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --dry-run|-n)
            DRY_RUN=1
            shift
            ;;
        --with-tests)
            WITH_TESTS=1
            shift
            ;;
        --with-xcode-tests)
            WITH_XCODE_TESTS=1
            shift
            ;;
        --build)
            if [ "$#" -lt 2 ]; then
                echo "Erreur : --build attend un entier." >&2
                exit 1
            fi
            EXPLICIT_BUILD="$2"
            shift 2
            ;;
        --build=*)
            EXPLICIT_BUILD="${1#--build=}"
            shift
            ;;
        --confirm)
            if [ "$#" -lt 2 ]; then
                echo "Erreur : --confirm attend le nom exact du tag." >&2
                exit 1
            fi
            CONFIRM_TAG="$2"
            shift 2
            ;;
        --confirm=*)
            CONFIRM_TAG="${1#--confirm=}"
            shift
            ;;
        -h|--help)
            print_usage
            exit 0
            ;;
        -*)
            echo "Erreur : option inconnue '$1'." >&2
            print_usage >&2
            exit 1
            ;;
        *)
            if [ -n "$RAW_VERSION" ]; then
                echo "Erreur : trop d'arguments ($1)." >&2
                exit 1
            fi
            RAW_VERSION="$1"
            shift
            ;;
    esac
done

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

PBXPROJ="Aevora.xcodeproj/project.pbxproj"
if [ ! -f "$PBXPROJ" ]; then
    echo "Erreur : fichier projet introuvable ($PBXPROJ)." >&2
    exit 1
fi

BLOCKERS=0
MUTATED=0
TAG=""

pass() {
    printf '  [OK]      %s\n' "$1"
}

fail_check() {
    printf '  [BLOQUÉ]  %s\n' "$1" >&2
    BLOCKERS=$((BLOCKERS + 1))
}

info_note() {
    printf '  [INFO]    %s\n' "$1"
}

on_exit() {
    code=$?
    if [ "$code" -ne 0 ] && [ "$MUTATED" -eq 1 ]; then
        echo "" >&2
        echo "ATTENTION : interruption pendant la phase de mutation/push." >&2
        echo "Aucun reset/suppression automatique effectué afin de préserver la traçabilité." >&2
        echo "État local actuel :" >&2
        git status --short >&2 || true
        echo "Dernier commit local : $(git rev-parse --short HEAD 2>/dev/null || echo 'inconnu')" >&2
        if [ -n "$TAG" ]; then
            echo "Tag attendu : $TAG (vérifier git tag -l '$TAG' et git ls-remote origin 'refs/tags/$TAG')" >&2
        fi
    fi
}
trap on_exit EXIT

echo "=== Aevora TestFlight Preflight (CI-002) ==="

# 1. Branch & Git index/worktree cleanliness
BRANCH="$(git symbolic-ref --short HEAD 2>/dev/null || true)"
if [ "$BRANCH" = "main" ]; then
    pass "Branche courante : main"
else
    fail_check "Branche courante '${BRANCH:-HEAD détachée}' != 'main' (place-toi sur main)."
fi

if git diff --quiet; then
    pass "Arbre de travail (unstaged) propre"
else
    fail_check "Modifications non indexées détectées dans l'arbre de travail."
fi

if git diff --cached --quiet; then
    pass "Index Git (staged) vide et propre"
else
    fail_check "Modifications déjà indexées (git diff --cached) présentes — à isoler ou préserver avant release."
fi

UNTRACKED="$(git ls-files --others --exclude-standard)"
if [ -z "$UNTRACKED" ]; then
    pass "Aucun fichier non suivi hors .gitignore"
else
    fail_check "Fichiers non suivis présents dans le dépôt."
fi

# 2. App/Extension parity & localizations
if cmp -s "Aevora/Services/TimerSurfaceSnapshot.swift" "AevoraWidgets/TimerSurfaceSnapshot.swift"; then
    pass "Parité TimerSurfaceSnapshot.swift vérifiée (lecture seule)"
else
    fail_check "TimerSurfaceSnapshot.swift diverge entre Aevora/Services et AevoraWidgets."
fi

L10N_CHECK="$(python3 - <<'PY'
import json, pathlib
catalogs = [
    "Aevora/Localizable.xcstrings",
    "Aevora/Aevora-InfoPlist.xcstrings",
    "Aevora/AppShortcuts.xcstrings",
    "AevoraWidgets/Localizable.xcstrings",
    "AevoraWidgets/InfoPlist.xcstrings",
]
target_langs = ["en", "vi", "es", "nl", "de", "zh-Hans"]
issues = []
total_keys = 0

def has_new_state(node):
    if isinstance(node, dict):
        su = node.get("stringUnit")
        if isinstance(su, dict) and su.get("state") == "new":
            return True
        return any(has_new_state(v) for v in node.values())
    if isinstance(node, list):
        return any(has_new_state(v) for v in node)
    return False

for rel in catalogs:
    p = pathlib.Path(rel)
    if not p.exists():
        issues.append(f"{rel} manquant")
        continue
    data = json.loads(p.read_text(encoding="utf-8"))
    strings = data.get("strings", {})
    total_keys += len(strings)
    for key, entry in strings.items():
        if entry.get("shouldTranslate") is False:
            continue
        locs = entry.get("localizations", {})
        for lang in target_langs:
            item = locs.get(lang)
            if not item:
                issues.append(f"{rel}:{key}:{lang} absent")
                continue
            if has_new_state(item):
                issues.append(f"{rel}:{key}:{lang} state=new")

if issues:
    print("FAIL:" + "; ".join(issues[:5]))
else:
    print(f"OK:{total_keys}")
PY
)" || L10N_CHECK="FAIL:erreur script python"

case "$L10N_CHECK" in
    OK:*)
        pass "Catalogues .xcstrings complets sur 7 langues (${L10N_CHECK#OK:} clés)"
        ;;
    *)
        fail_check "Localisations .xcstrings incomplètes (${L10N_CHECK#FAIL:})"
        ;;
esac

# 3. Validate pbxproj version uniformity & signing invariants
PBX_CHECK="$(python3 - "$PBXPROJ" <<'PY'
import re, sys
path = sys.argv[1]
text = open(path, "r", encoding="utf-8").read()
vers = re.findall(r'\bMARKETING_VERSION = ([^;\n]+);', text)
builds = re.findall(r'\bCURRENT_PROJECT_VERSION = ([^;\n]+);', text)
styles = set(re.findall(r'\bCODE_SIGN_STYLE = ([^;\n]+);', text))
teams = set(re.findall(r'\bDEVELOPMENT_TEAM = ([^;\n]+);', text))
if not vers or not builds:
    print("FAIL:versions introuvables")
elif len(set(vers)) != 1:
    print(f"FAIL:MARKETING_VERSION incohérentes ({sorted(set(vers))})")
elif len(set(builds)) != 1 or not re.fullmatch(r'[0-9]+', builds[0]):
    print(f"FAIL:CURRENT_PROJECT_VERSION incohérentes ({sorted(set(builds))})")
elif len(vers) != len(builds):
    print(f"FAIL:nombre de versions ({len(vers)}) != nombre de builds ({len(builds)})")
else:
    print(f"OK:{vers[0]}:{builds[0]}:{len(vers)}:{','.join(sorted(styles))}:{','.join(sorted(teams))}")
PY
)" || PBX_CHECK="FAIL:lecture pbxproj impossible"

CURRENT_VERSION=""
CURRENT_BUILD=""
PBX_COUNT=0
case "$PBX_CHECK" in
    OK:*)
        IFS=':' read -r _pfx CURRENT_VERSION CURRENT_BUILD PBX_COUNT SIGN_STYLES SIGN_TEAMS <<EOF
$PBX_CHECK
EOF
        pass "Cohérence $PBXPROJ : ${PBX_COUNT} cibles/configs à $CURRENT_VERSION ($CURRENT_BUILD), signature [$SIGN_STYLES / $SIGN_TEAMS]"
        ;;
    *)
        fail_check "Incohérence versions dans $PBXPROJ (${PBX_CHECK#FAIL:})"
        ;;
esac

# Compute next version & build
NEXT_VERSION="${CURRENT_VERSION:-0}"
if [ -n "$RAW_VERSION" ]; then
    CLEAN_VERSION="$(printf '%s' "$RAW_VERSION" | sed -E 's/^[vV]//')"
    if printf '%s' "$CLEAN_VERSION" | grep -Eq '^[0-9]+$'; then
        NEXT_VERSION="${CLEAN_VERSION}.0"
    elif printf '%s' "$CLEAN_VERSION" | grep -Eq '^[0-9]+\.[0-9]+(\.[0-9]+)?$'; then
        NEXT_VERSION="$CLEAN_VERSION"
    else
        fail_check "Version invalide '$RAW_VERSION' (exemples valides : 2.1, 3.0, v3, 3.0.1)."
        NEXT_VERSION="INVALID"
    fi
fi

NEXT_BUILD=""
if [ -n "$CURRENT_BUILD" ]; then
    if [ -n "$EXPLICIT_BUILD" ]; then
        if printf '%s' "$EXPLICIT_BUILD" | grep -Eq '^[0-9]+$' && [ "$EXPLICIT_BUILD" -gt "$CURRENT_BUILD" ]; then
            NEXT_BUILD="$EXPLICIT_BUILD"
        else
            fail_check "--build '$EXPLICIT_BUILD' invalide (doit être un entier > $CURRENT_BUILD)."
            NEXT_BUILD="$((CURRENT_BUILD + 1))"
        fi
    else
        NEXT_BUILD="$((CURRENT_BUILD + 1))"
    fi
    TAG="testflight-${NEXT_VERSION}-b${NEXT_BUILD}"
fi

# 4. Remote origin sync, tag uniqueness & monotonic build check
if ! git remote get-url origin >/dev/null 2>&1; then
    fail_check "Remote 'origin' absent."
else
    if ! git ls-remote --exit-code origin refs/heads/main >/dev/null 2>&1; then
        fail_check "Impossible d'interroger origin (réseau ou authentification requis)."
    else
        REMOTE_MAIN_SHA="$(git ls-remote origin refs/heads/main | awk 'NR==1 {print $1}')"
        LOCAL_HEAD_SHA="$(git rev-parse HEAD)"
        if [ -n "$REMOTE_MAIN_SHA" ] && [ "$REMOTE_MAIN_SHA" = "$LOCAL_HEAD_SHA" ]; then
            pass "Synchronisation origin/main vérifiée ($LOCAL_HEAD_SHA)"
        else
            fail_check "HEAD local (${LOCAL_HEAD_SHA:-?}) != origin/main (${REMOTE_MAIN_SHA:-?}) — fetch/rebase/push ordinaire requis."
        fi

        if [ -n "$TAG" ]; then
            if git rev-parse -q --verify "refs/tags/$TAG" >/dev/null 2>&1; then
                fail_check "Le tag '$TAG' existe déjà localement."
            else
                pass "Tag '$TAG' absent localement"
            fi

            REMOTE_TAG_MATCH="$(git ls-remote --tags origin "refs/tags/$TAG")"
            if [ -z "$REMOTE_TAG_MATCH" ]; then
                pass "Tag '$TAG' absent sur origin"
            else
                fail_check "Le tag '$TAG' existe déjà sur origin."
            fi

            ALL_TAGS_LIST="$(printf '%s\n%s\n' "$(git tag -l 'testflight-*')" "$(git ls-remote --tags origin 'refs/tags/testflight-*' | awk '{sub("^refs/tags/","",$2); sub("\\^\\{\\}$","",$2); print $2}')")"
            MAX_REMOTE_BUILD="$(printf '%s\n' "$ALL_TAGS_LIST" | sed -n 's/^testflight-.*-b\([0-9][0-9]*\)$/\1/p' | sort -n | tail -n 1)"
            if [ -n "$MAX_REMOTE_BUILD" ] && [ "$NEXT_BUILD" -le "$MAX_REMOTE_BUILD" ]; then
                fail_check "Collision/régression de build : prochain build '$NEXT_BUILD' <= tag existant '*-b$MAX_REMOTE_BUILD' (utiliser --build > $MAX_REMOTE_BUILD)."
            else
                pass "Build monotone '$NEXT_BUILD' au-dessus des tags testflight-*-b* existants (${MAX_REMOTE_BUILD:-aucun})"
            fi
        fi
    fi
fi

# 5. Optional or release-mandatory local test execution
RUN_SWIFTPM=0
if [ "$DRY_RUN" -eq 0 ] || [ "$WITH_TESTS" -eq 1 ]; then
    RUN_SWIFTPM=1
fi

if [ "$RUN_SWIFTPM" -eq 1 ]; then
    if [ "$BLOCKERS" -gt 0 ] && [ "$DRY_RUN" -eq 0 ]; then
        info_note "Tests SwiftPM ignorés car des blocages de préflight existent déjà."
    else
        echo "Exécution des tests SwiftPM (AevoraCore)..."
        if CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-/private/tmp/aevora-validation/cache}" \
           SWIFTPM_MODULECACHE_OVERRIDE="${SWIFTPM_MODULECACHE_OVERRIDE:-/private/tmp/aevora-validation/cache}" \
           swift test --package-path . --disable-sandbox \
           --scratch-path "${AEVORA_SWIFTPM_SCRATCH:-/private/tmp/aevora-validation/swift-build}"; then
            pass "Tests SwiftPM réussis"
        else
            fail_check "Échec des tests SwiftPM (AevoraCore)."
        fi
    fi
else
    info_note "Tests SwiftPM non lancés en --dry-run (passer --with-tests pour les inclure)."
fi

if [ "$WITH_XCODE_TESTS" -eq 1 ]; then
    if [ "$BLOCKERS" -gt 0 ] && [ "$DRY_RUN" -eq 0 ]; then
        info_note "Tests Xcode ignorés car des blocages de préflight existent déjà."
    else
        echo "Exécution des tests Xcode (My Mac)..."
        if xcodebuild test -project Aevora.xcodeproj -scheme Aevora -destination 'platform=macOS'; then
            pass "Tests Xcode macOS réussis"
        else
            fail_check "Échec des tests Xcode macOS."
        fi
    fi
else
    info_note "Vérification humaine requise avant envoi : suites Xcode Mac/iOS/iPad, Release signées et campagne R1–R7 (VALIDATION.md)."
fi

echo ""
echo "Résumé release TestFlight :"
echo "  Version : ${CURRENT_VERSION:-?} -> ${NEXT_VERSION:-?}"
echo "  Build   : ${CURRENT_BUILD:-?} -> ${NEXT_BUILD:-?}"
echo "  Tag     : ${TAG:-?}"
echo "  Commit  : chore(release): prepare TestFlight ${NEXT_VERSION:-?} (${NEXT_BUILD:-?})"
echo "  Push    : git push --atomic origin main refs/tags/${TAG:-?}"
echo "  Note    : VERSION-001 — Xcode Cloud attribue son propre CI_BUILD_NUMBER sur serveur (contrôler ASC avant envoi)."

if [ "$BLOCKERS" -gt 0 ]; then
    echo "" >&2
    echo "Préflight BLOQUÉ ($BLOCKERS erreur(s)). Aucune modification effectuée." >&2
    exit 1
fi

if [ "$DRY_RUN" -eq 1 ]; then
    echo ""
    echo "[dry-run] Préflight validé sans blocage. Aucune modification ni push effectué."
    exit 0
fi

# 6. Explicit external authorization gate
if [ "$CONFIRM_TAG" = "$TAG" ]; then
    pass "Autorisation explicite reçue pour $TAG"
elif [ -t 0 ]; then
    printf "\nConfirmer la release TestFlight vers origin (déclenchera Xcode Cloud) en saisissant exactement '%s' : " "$TAG"
    IFS= read -r USER_INPUT
    if [ "$USER_INPUT" != "$TAG" ]; then
        echo "Release annulée : confirmation non concordante." >&2
        exit 1
    fi
else
    echo "Erreur : exécution non interactive refusée sans autorisation explicite (--confirm '$TAG' ou AEVORA_CONFIRM_RELEASE='$TAG')." >&2
    exit 1
fi

# 7. Update all targets consistently in project.pbxproj (only version/build keys)
MUTATED=1
python3 - "$PBXPROJ" "$NEXT_VERSION" "$NEXT_BUILD" "$PBX_COUNT" <<'PY'
import re, sys
path, next_ver, next_build, expected_count = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4])
with open(path, "r", encoding="utf-8") as f:
    text = f.read()
text, n_ver = re.subn(r'(\bMARKETING_VERSION = )[^;\n]+(;)', rf'\g<1>{next_ver}\g<2>', text)
text, n_bld = re.subn(r'(\bCURRENT_PROJECT_VERSION = )\d+(;)', rf'\g<1>{next_build}\g<2>', text)
if n_ver != expected_count or n_bld != expected_count:
    sys.exit(f"Erreur mise à jour pbxproj (ver={n_ver}, build={n_bld}, attendu={expected_count})")
with open(path, "w", encoding="utf-8") as f:
    f.write(text)
print(f"Mis à jour {path} ({n_ver} versions, {n_bld} builds).")
PY

# Verify no unexpected diff outside MARKETING_VERSION / CURRENT_PROJECT_VERSION
UNEXPECTED_DIFF="$(git diff -- "$PBXPROJ" | grep -E '^[+-][^+-]' | grep -Ev '^[+-][[:space:]]*(MARKETING_VERSION|CURRENT_PROJECT_VERSION) =' || true)"
if [ -n "$UNEXPECTED_DIFF" ]; then
    echo "Erreur : diff inattendu dans $PBXPROJ (signature/droits préservés obligatoires)." >&2
    echo "$UNEXPECTED_DIFF" >&2
    exit 1
fi

# 8. Conventional Commit, annotated tag, and atomic push
git add -- "$PBXPROJ"
AEVORA_SKIP_AUTOPUSH=1 git commit -m "chore(release): prepare TestFlight ${NEXT_VERSION} (${NEXT_BUILD})"
git tag -a "$TAG" -m "Aevora ${NEXT_VERSION} (${NEXT_BUILD}) — TestFlight"

set +e
git push --atomic origin main "refs/tags/$TAG"
PUSH_STATUS=$?
set -e

if [ "$PUSH_STATUS" -ne 0 ]; then
    echo "" >&2
    echo "ERREUR : git push --atomic a échoué (code $PUSH_STATUS)." >&2
    echo "Grâce à --atomic, origin n'a subi aucun push partiel (ni main seul, ni tag seul)." >&2
    echo "Vérification distante actuelle :" >&2
    git ls-remote origin refs/heads/main "refs/tags/$TAG" >&2 || true
    echo "Ne relance pas 'git release' automatiquement (commit et tag locaux déjà créés)." >&2
    echo "Après diagnostic réseau/droits, vérifie 'git log -2' et achève manuellement si autorisé." >&2
    exit "$PUSH_STATUS"
fi

MUTATED=0
echo ""
echo "Push atomique réussi (main + '$TAG' sur origin)."
echo "Commit : $(git rev-parse HEAD)"
echo "Suivre l'exécution Xcode Cloud puis TestFlight (App Store Connect) selon RELEASE_WORKFLOW.md."
