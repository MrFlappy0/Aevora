#!/usr/bin/env python3
"""Perform lightweight structural checks on project-local Codex skills."""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SKILLS = ROOT / ".agents/skills"
errors: list[str] = []
skill_files = sorted(SKILLS.glob("*/SKILL.md"))

for path in skill_files:
    text = path.read_text(encoding="utf-8")
    if not text.startswith("---\n") or "\n---\n" not in text[4:]:
        errors.append(f"{path.relative_to(ROOT)}: missing YAML frontmatter")
        continue
    frontmatter = text[4 : text.index("\n---\n", 4)]
    name = re.search(r'^name:\s*"?([a-z0-9][a-z0-9-]*)"?\s*$', frontmatter, re.M)
    description = re.search(r"^description:\s*(.+)$", frontmatter, re.M)
    if not name:
        errors.append(f"{path.relative_to(ROOT)}: invalid or missing name")
    elif name.group(1) != path.parent.name:
        errors.append(f"{path.relative_to(ROOT)}: name does not match directory")
    if not description or not description.group(1).strip().strip('"'):
        errors.append(f"{path.relative_to(ROOT)}: missing description")

    for link in re.findall(r"\[[^]]+\]\(([^)]+)\)", text):
        if link.startswith(("http://", "https://", "#", "mailto:")):
            continue
        target = (path.parent / link.split("#", 1)[0]).resolve()
        if not target.exists():
            errors.append(f"{path.relative_to(ROOT)}: broken local reference {link}")

expected = {
    "aevora-architecture", "aevora-continuity", "aevora-data-integrity", "aevora-design",
    "aevora-web-design", "aevora-performance", "aevora-quality", "aevora-deep-clean",
    "aevora-release", "aevora-codebase-map",
}
present = {path.parent.name for path in skill_files}
for missing in sorted(expected - present):
    errors.append(f"missing project skill: {missing}")

if errors:
    print("\n".join(errors), file=sys.stderr)
    raise SystemExit(1)

print(f"Validated {len(skill_files)} project skills ({len(expected)} Aevora-specific).")
