#!/usr/bin/env python3
"""Extract named Mac window screenshots from the isolated workspace UI test."""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

EXPECTED_BY_TEST = {
    "AevoraUITests/testCaptureVisualKitFocusStates()": {"focus-ready"},
    "AevoraUITests/testCaptureVisualKitWorkspaceScreens()": {
        "tasks-overview", "history-overview", "history-sessions", "settings-overview"
    },
}


def digest(path: Path) -> str:
    value = hashlib.sha256()
    with path.open("rb") as source:
        for block in iter(lambda: source.read(1024 * 1024), b""):
            value.update(block)
    return value.hexdigest()


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("result_bundle", type=Path)
    parser.add_argument("output_directory", type=Path)
    args = parser.parse_args()

    args.output_directory.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="aevora-xctest-export-", dir="/private/tmp") as temporary:
        subprocess.run(
            [
                "xcrun", "xcresulttool", "export", "attachments",
                "--path", str(args.result_bundle),
                "--output-path", temporary,
                "--filter", "*.png",
            ],
            check=True,
        )
        root = Path(temporary)
        manifest = json.loads((root / "manifest.json").read_text())
        extracted: dict[str, Path] = {}
        for test in manifest:
            test_id = test.get("testIdentifier")
            expected = EXPECTED_BY_TEST.get(test_id)
            if expected is None:
                continue
            names = "|".join(re.escape(name) for name in sorted(expected))
            pattern = re.compile(rf"(?:product-mac-)?({names})(?:_\d+_[0-9A-Fa-f-]+)?\.png")
            for row in test.get("attachments", []):
                suggested = row.get("suggestedHumanReadableName", "")
                match = pattern.fullmatch(suggested)
                if match:
                    extracted[match.group(1)] = root / row["exportedFileName"]
        expected_names = set().union(*EXPECTED_BY_TEST.values())
        missing = expected_names - extracted.keys()
        if missing:
            raise SystemExit(f"Missing expected named XCTest attachments: {sorted(missing)}")

        for name in sorted(expected_names):
            source = extracted[name]
            destination = args.output_directory / f"{name}.png"
            if destination.exists():
                if digest(destination) == digest(source):
                    print(f"Already present: {destination}")
                    continue
                raise SystemExit(f"Refusing to overwrite different capture: {destination}")
            shutil.copyfile(source, destination)
            print(f"Extracted {name}: {destination}")


if __name__ == "__main__":
    main()
