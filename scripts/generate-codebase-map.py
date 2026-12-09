#!/usr/bin/env python3
"""Generate a compact, verifiable map of the Aevora checkout."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "CODEBASE_MAP.md"


def files_under(*patterns: str) -> list[str]:
    found: set[str] = set()
    for pattern in patterns:
        found.update(
            path.relative_to(ROOT).as_posix()
            for path in ROOT.glob(pattern)
            if path.is_file() and ".build" not in path.parts and path.name != ".DS_Store"
        )
    return sorted(found)


def first_matches(pattern: str, names: tuple[str, ...]) -> list[str]:
    matches = []
    for path in sorted(ROOT.glob(pattern)):
        if path.is_file() and any(name.lower() in path.name.lower() for name in names):
            matches.append(path.relative_to(ROOT).as_posix())
    return matches


def capped_matches(pattern: str, names: tuple[str, ...], limit: int = 18) -> list[str]:
    return first_matches(pattern, names)[:limit]


def markdown_list(paths: list[str]) -> str:
    return "\n".join(f"- `{path}`" for path in paths) if paths else "- Aucun fichier repéré"


project_file = ROOT / "Aevora.xcodeproj/project.pbxproj"
project_text = project_file.read_text(encoding="utf-8")
targets = sorted(set(re.findall(r'PBXNativeTarget "([^"]+)"', project_text)))
if not targets:
    targets = ["Aevora", "AevoraWidgets", "AevoraTests", "AevoraUITests"]

sections = [
    "# Carte du code Aevora",
    "",
    "Générée par `python3 scripts/generate-codebase-map.py`. Cette carte liste des chemins présents dans le checkout; les sources et documents référencés font autorité.",
    "",
    "## Cibles et modules",
    "",
    *[f"- Cible Xcode : `{target}`" for target in targets],
    "- Harness SwiftPM : `Package.swift` (module `AevoraCore`).",
    "",
    "## Entrées et surfaces",
    "",
    markdown_list(files_under("Aevora/*App.swift", "Aevora/ContentView.swift", "AevoraWidgets/*.swift") + capped_matches("Aevora/Features/**/*.swift", ("Focus", "History", "Task", "Settings", "Root"))),
    "",
    "## Services, modèles, migrations et tests",
    "",
    markdown_list(capped_matches("Aevora/Services/**/*.swift", ("Timer", "Focus", "Cloud", "Calendar", "Backup", "Archive", "Notification", "Widget", "Migration")) + capped_matches("Aevora/Models/**/*.swift", ("Timer", "Focus", "Session", "Archive", "Migration", "Backup")) + capped_matches("AevoraTests/**/*.swift", ("Timer", "CloudSync", "SharedFocus", "Migration", "Backup", "Calendar", "Archive")) + capped_matches("AevoraUITests/**/*.swift", ("Focus", "History", "Accessibility", "Smoke"), 8)),
    "",
    "### Repères de continuité et d’intégrité",
    "",
    markdown_list(capped_matches("Aevora/**/*.swift", ("Timer", "Focus", "Archive", "Migration", "CloudSync", "Backup", "Calendar"), 22)),
    "",
    "## Site et outillage",
    "",
    markdown_list(files_under("website/**/*", "scripts/*", "ci_scripts/*")),
    "",
    "## Documents de contrat",
    "",
    markdown_list([name for name in (
        "AGENTS.md", "ACTIVE_SESSION_PROTOCOL.md", "CURRENT_STATE.md", "DESIGN_SYSTEM.md",
        "ICLOUD_PRODUCTION.md", "LOCAL_DEVELOPMENT.md", "PROJECT_CONTEXT.md", "RELEASE_WORKFLOW.md",
        "ROADMAP.md", "VALIDATION.md",
    ) if (ROOT / name).is_file()]),
    "",
]
OUTPUT.write_text("\n".join(sections), encoding="utf-8")
print(f"Generated {OUTPUT.relative_to(ROOT)}")
