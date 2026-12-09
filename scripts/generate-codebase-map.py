#!/usr/bin/env python3
"""Generate a compact navigation map from the current Aevora checkout."""

from __future__ import annotations

import re
import subprocess
import hashlib
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "CODEBASE_MAP.md"


def files_under(*patterns: str) -> list[Path]:
    found: set[Path] = set()
    for pattern in patterns:
        found.update(
            path for path in ROOT.glob(pattern)
            if path.is_file() and ".build" not in path.parts and path.name != ".DS_Store"
        )
    return sorted(found)


def swift_files(*patterns: str) -> list[Path]:
    return [path for path in files_under(*patterns) if path.suffix == ".swift"]


def symbols(paths: list[Path], pattern: str) -> list[str]:
    found: list[str] = []
    expression = re.compile(pattern, re.MULTILINE)
    for path in paths:
        source = path.read_text(encoding="utf-8")
        for match in expression.finditer(source):
            found.append(f"`{match.group(1)}` — `{path.relative_to(ROOT).as_posix()}`")
    return sorted(set(found))


def listing(paths: list[Path]) -> str:
    return "\n".join(f"- `{path.relative_to(ROOT).as_posix()}`" for path in paths) or "- Aucun fichier repéré"


def bullets(items: list[str]) -> str:
    return "\n".join(f"- {item}" for item in items) or "- Aucun symbole repéré"


def git_value(*args: str, fallback: str = "indisponible") -> str:
    try:
        return subprocess.check_output(["git", *args], cwd=ROOT, text=True, stderr=subprocess.DEVNULL).strip()
    except (OSError, subprocess.CalledProcessError):
        return fallback


all_swift = swift_files("Aevora/**/*.swift", "AevoraWidgets/**/*.swift")
app_files = swift_files("Aevora/**/*.swift")
project_text = (ROOT / "Aevora.xcodeproj/project.pbxproj").read_text(encoding="utf-8")
target_names = sorted(set(re.findall(r'PBXNativeTarget "([^"]+)"', project_text)))
if not target_names:
    target_names = ["Aevora", "AevoraTests", "AevoraUITests", "AevoraWidgets"]

package = (ROOT / "Package.swift").read_text(encoding="utf-8")
package_targets = re.findall(r'\.target\(\s*name:\s*"([^"]+)"', package)
package_tests = re.findall(r'\.testTarget\(name:\s*"([^"]+)"', package)
package_deps = re.findall(r'\.target\(\s*name:\s*"([^"]+)"\s*,\s*dependencies:\s*\[([^]]*)\]', package, re.S)
test_deps = re.findall(r'\.testTarget\(name:\s*"([^"]+)"\s*,\s*dependencies:\s*\[([^]]*)\]', package)
swiftpm_edges = [f"SwiftPM `{name}` dépend de `{deps.strip() or 'aucun module externe déclaré'}`." for name, deps in package_deps]
swiftpm_edges.extend(f"SwiftPM tests `{name}` dépendent de `{deps.strip() or 'aucun module déclaré'}`." for name, deps in test_deps)

actors = symbols(all_swift, r"^\s*(?:nonisolated\s+)?actor\s+(\w+)")
models = symbols(app_files, r"@Model\s*(?:\n\s*)?(?:final\s+)?(?:class|struct)\s+(\w+)")
intents = symbols(all_swift, r"(?:struct|class)\s+(\w+)\s*:\s*(?:AppIntent|AppEntity|AppShortcutsProvider)")
migrations = symbols(app_files, r"(?:enum|struct|class)\s+(\w+)\s*:\s*SchemaMigrationPlan")
app_entry = [path for path in app_files if re.search(r"@main\s+struct\s+\w+\s*:\s*App", path.read_text(encoding="utf-8"))]
route_files = [path for path in app_files if any(token in path.name for token in ("AppSceneCoordinator", "ContentView", "FocusPresentation"))]
service_files = [path for path in app_files if path.parent.name == "Services"]
feature_files = [path for path in app_files if "Features" in path.parts]
model_files = [path for path in app_files if "Models" in path.parts]
test_files = files_under("AevoraTests/**/*.swift", "AevoraUITests/**/*.swift")
catalogs = files_under("Aevora/**/*.xcstrings", "AevoraWidgets/**/*.xcstrings")
design_files = files_under("Aevora/DesignSystem/**/*.swift", "Aevora/DesignLab/**/*.swift")
widget_files = files_under("AevoraWidgets/**/*.swift")
website_files = files_under("website/**/*")
tool_files = files_under("scripts/*", "ci_scripts/*")
reference_docs = [ROOT / name for name in (
    "AGENTS.md", "ACTIVE_SESSION_PROTOCOL.md", "CURRENT_STATE.md", "DESIGN_SYSTEM.md",
    "ICLOUD_PRODUCTION.md", "LOCAL_DEVELOPMENT.md", "PROJECT_CONTEXT.md", "RELEASE_WORKFLOW.md",
    "ROADMAP.md", "VALIDATION.md", "DEVELOPER_TOOLCHAIN.md",
) if (ROOT / name).is_file()]

fingerprint = hashlib.sha256()
fingerprint_paths = files_under(
    "Aevora/**/*.swift", "Aevora/**/*.xcstrings", "AevoraWidgets/**/*.swift",
    "AevoraWidgets/**/*.xcstrings", "AevoraTests/**/*.swift", "AevoraUITests/**/*.swift",
    "scripts/*", "ci_scripts/*", "website/**/*",
) + [ROOT / "Aevora.xcodeproj/project.pbxproj", ROOT / "Package.swift", *reference_docs]
for path in sorted(set(fingerprint_paths)):
    if path.is_file() and path != OUTPUT:
        fingerprint.update(path.relative_to(ROOT).as_posix().encode("utf-8"))
        fingerprint.update(b"\0")
        fingerprint.update(path.read_bytes())
        fingerprint.update(b"\0")

try:
    dirty = bool(git_value("status", "--porcelain", "--untracked-files=no", fallback="").strip())
except Exception:
    dirty = False

sections = [
    "# Carte du code Aevora",
    "",
    "Générée par `python3 scripts/generate-codebase-map.py`. Cette carte facilite la navigation; confirmez toute responsabilité ou relation dans les fichiers sources et tests avant de modifier le comportement.",
    "",
    "## Fraîcheur et provenance",
    "",
    f"- Générée en UTC : `{datetime.now(timezone.utc).isoformat(timespec='seconds')}`.",
    f"- Checkout : branche `{git_value('branch', '--show-current')}`, commit `{git_value('rev-parse', '--short=12', 'HEAD')}`, arbre de travail {'modifié' if dirty else 'propre'} (état des fichiers suivis au moment du scan).",
    f"- Empreinte SHA-256 des entrées cartographiées : `{fingerprint.hexdigest()}` (hors `CODEBASE_MAP.md`, donc vérifiable après commit).",
    "- Provenance : noms de cibles et groupes synchronisés depuis `Aevora.xcodeproj/project.pbxproj`; modules, symboles et chemins depuis les fichiers présents; liens SwiftPM déclarés depuis `Package.swift`.",
    "",
    "## Cibles et modules",
    "",
    *[f"- Cible Xcode : `{target}`" for target in target_names],
    *[f"- Cible SwiftPM : `{target}`" for target in package_targets],
    *[f"- Cible de tests SwiftPM : `{target}`" for target in package_tests],
    "- Groupes synchronisés Xcode : `Aevora/`, `AevoraWidgets/`, `AevoraTests/`, `AevoraUITests/` (déclarés dans le projet; vérifier les exceptions et réglages par cible avant d’en déduire une compilation).",
    "",
    "## Entrées, état et navigation",
    "",
    listing(sorted(set(app_entry + route_files + files_under("Aevora/ContentView.swift")))),
    "",
    "## Services, continuité et synchronisation",
    "",
    listing([p for p in service_files if any(word in p.name.lower() for word in ("timer", "focus", "cloud", "calendar", "backup", "notification", "migration", "archive"))]),
    "",
    "### Déclarations d’acteurs repérées",
    "",
    bullets(actors),
    "",
    "## Modèles et persistance",
    "",
    listing(model_files),
    "",
    "### Modèles SwiftData et migrations repérés",
    "",
    bullets(models + migrations),
    "",
    "## Fonctionnalités, interface et identité visuelle",
    "",
    listing(feature_files + design_files),
    "",
    "## Widgets, App Intents et localisations",
    "",
    listing(widget_files + catalogs),
    "",
    "### Types App Intents repérés",
    "",
    bullets(intents),
    "",
    "## Tests, scripts et site",
    "",
    listing(test_files + tool_files + website_files),
    "",
    "## Relations démontrées et limites",
    "",
    *[f"- {edge}" for edge in swiftpm_edges],
    "- Les relations entre symboles Swift, l’injection d’état, les frontières d’acteur et la portée effective des targets Xcode ne sont pas déduites des noms de fichiers. Vérifier les définitions, appels, phases et exceptions dans le code ou Xcode.",
    "- Les listes repérées par symbole/nom sont des pointeurs de navigation, pas une analyse exhaustive du graphe d’appels.",
    "",
    "## Documents de contrat",
    "",
    listing(reference_docs),
    "",
]
OUTPUT.write_text("\n".join(sections), encoding="utf-8")
print(f"Generated {OUTPUT.relative_to(ROOT)}")
