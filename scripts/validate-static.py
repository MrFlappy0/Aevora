#!/usr/bin/env python3
"""Local, read-only integrity gates shared by Aevora validation levels."""

from __future__ import annotations

import json
import plistlib
import re
import subprocess
from pathlib import Path
from urllib.parse import unquote

ROOT = Path(__file__).resolve().parents[1]


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit(f"FAIL: {message}")


def check_catalogs() -> int:
    langs = {"en", "de", "es", "nl", "vi", "zh-Hans", "ja", "ko", "pt-BR"}
    files = [
        "Aevora/Localizable.xcstrings",
        "Aevora/Aevora-InfoPlist.xcstrings",
        "Aevora/AppShortcuts.xcstrings",
        "AevoraWidgets/Localizable.xcstrings",
        "AevoraWidgets/InfoPlist.xcstrings",
    ]
    keys = 0

    def validate_units(node: object, location: str, require_translated: bool) -> None:
        if isinstance(node, dict):
            unit = node.get("stringUnit")
            if isinstance(unit, dict):
                if "NSHumanReadableCopyright" not in location:
                    require(bool(unit.get("value")), f"{location}: empty localization")
                if require_translated:
                    require(unit.get("state") != "new", f"{location}: untranslated localization")
            for child in node.values():
                validate_units(child, location, require_translated)
        elif isinstance(node, list):
            for child in node:
                validate_units(child, location, require_translated)

    for relative in files:
        catalog = json.loads((ROOT / relative).read_text(encoding="utf-8"))
        strings = catalog.get("strings", {})
        keys += len(strings)
        for key, entry in strings.items():
            if entry.get("shouldTranslate") is False:
                continue
            localizations = entry.get("localizations", {})
            for language in langs:
                localization = localizations.get(language)
                require(localization is not None, f"{relative}: {key} missing {language}")
                validate_units(localization, f"{relative}: {key}:{language}", True)
    return keys


def check_assets() -> int:
    catalogs = [ROOT / "Aevora", ROOT / "AevoraWidgets", ROOT / "AevoraTests"]
    count = 0
    for base in catalogs:
        for metadata in base.rglob("Contents.json"):
            data = json.loads(metadata.read_text(encoding="utf-8"))
            for image in data.get("images", []):
                filename = image.get("filename")
                if filename:
                    require((metadata.parent / filename).is_file(), f"missing asset {metadata.parent / filename}")
            count += 1
    for left, right in (
        ("Aevora/Services/TimerSurfaceSnapshot.swift", "AevoraWidgets/TimerSurfaceSnapshot.swift"),
    ):
        require((ROOT / left).read_bytes() == (ROOT / right).read_bytes(), f"app/widget parity differs: {left} / {right}")
    return count


def check_plists() -> int:
    candidates = list((ROOT / "Configuration").glob("*.plist")) + list((ROOT / "Configuration").glob("*.entitlements"))
    candidates += list((ROOT / "Aevora").glob("*.plist"))
    candidates += list(ROOT.rglob("*.xcprivacy"))
    for path in candidates:
        plistlib.loads(path.read_bytes())
    # pbxproj is an OpenStep plist; plutil normalizes it before plistlib parses it.
    project = subprocess.check_output(
        ["plutil", "-convert", "xml1", "-o", "-", str(ROOT / "Aevora.xcodeproj/project.pbxproj")]
    )
    plistlib.loads(project)
    return len(candidates) + 1


def check_documentation() -> int:
    required = (
        "CURRENT_STATE.md", "TRANSFORMATION_PROGRESS.md", "ROADMAP.md",
        "VALIDATION.md", "PROJECT_CONTEXT.md", "DESIGN_SYSTEM.md",
        "LOCAL_DEVELOPMENT.md", "RELEASE_WORKFLOW.md", "ACTIVE_SESSION_PROTOCOL.md",
        "ICLOUD_PRODUCTION.md",
    )
    for relative in required:
        path = ROOT / relative
        require(path.is_file() and path.stat().st_size > 0, f"required project document missing or empty: {relative}")

    links = 0
    pattern = re.compile(r"!?\[[^\]]*\]\(([^)]+)\)")
    markdown_files = subprocess.check_output(
        ["git", "ls-files", "*.md"], cwd=ROOT, text=True
    ).splitlines()
    for relative in markdown_files:
        source = ROOT / relative
        if not source.is_file():  # Respect locally deleted, pre-existing files.
            continue
        content = source.read_text(encoding="utf-8")
        for match in pattern.finditer(content):
            target = match.group(1).strip().split()[0].strip("<>")
            if not target or target.startswith("#") or re.match(r"^[A-Za-z][A-Za-z0-9+.-]*:", target):
                continue
            path_part = unquote(target.split("#", 1)[0].split("?", 1)[0])
            if not path_part:
                continue
            resolved = (source.parent / path_part).resolve()
            repository_root_target = (ROOT / path_part).resolve()
            require(
                resolved.exists() or repository_root_target.exists(),
                f"broken local Markdown link: {relative} -> {target}",
            )
            links += 1
    return links


def check_swift_settings() -> int:
    output = subprocess.check_output(
        ["xcodebuild", "-project", "Aevora.xcodeproj", "-alltargets", "-showBuildSettings"],
        cwd=ROOT,
        stderr=subprocess.STDOUT,
        text=True,
    )
    blocks = re.split(r"(?=Build settings for action \w+ and target )", output)
    required = {"Aevora", "AevoraWidgets", "AevoraTests", "AevoraUITests"}
    seen: set[str] = set()
    for block in blocks:
        match = re.search(r"Build settings for action \w+ and target ([^:]+):", block)
        if not match or match.group(1) not in required:
            continue
        settings = dict(re.findall(r"^\s*([A-Z0-9_]+) = (.*?)\s*$", block, re.M))
        require(settings.get("SWIFT_VERSION") == "6.0", f"{match.group(1)} Swift version is not 6.0")
        require(settings.get("SWIFT_STRICT_CONCURRENCY") == "complete", f"{match.group(1)} strict concurrency is not complete")
        seen.add(match.group(1))
    require(seen == required, f"Swift settings not observed for targets: {sorted(required - seen)}")
    return len(seen)


catalog_keys = check_catalogs()
asset_catalogs = check_assets()
plists = check_plists()
markdown_links = check_documentation()
targets = check_swift_settings()
print(f"PASS: {catalog_keys} localized keys; {asset_catalogs} asset catalogs; {plists} plist/entitlement/privacy/project files; {markdown_links} local Markdown links and required docs; Swift 6 + strict concurrency on {targets} targets")
