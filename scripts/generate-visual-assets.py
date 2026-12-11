#!/usr/bin/env python3
"""Build the local gallery and inventory for authentic Visual Renaissance captures."""

from __future__ import annotations

import argparse
import hashlib
import html
import json
import re
import struct
import subprocess
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CAPTURES = Path("Delivery/Visual Renaissance/Original Captures")
OUTPUT = Path("Delivery/Visual Renaissance")
CAPTURE_TEST = Path("AevoraUITests/AevoraUITests.swift")
WEBSITE_IMAGES = (
    (
        "focus-hero-iphone",
        Path("website/assets/visual-renaissance-focus-iphone.jpg"),
        Path("Delivery/Visual Renaissance/Original Captures/iPhone 18 Pro/iOS 27.2/en/Product Reinvention Final 2026-12-10 v6/Light/focus-overview.png"),
        "Website / iPhone 18 Pro source capture",
        "Light",
    ),
    (
        "focus-hero-ipad",
        Path("website/assets/visual-renaissance-focus-ipad.jpg"),
        Path("Delivery/Visual Renaissance/Original Captures/iPad Air 13-inch (M4)/iOS 27.2/en/Product Reinvention Final 2026-12-10 v6/Light/focus-overview.png"),
        "Website / iPad Air 13-inch (M4) source capture",
        "Light",
    ),
    (
        "tasks-journey-ipad",
        Path("website/assets/tasks-ipad.jpg"),
        Path("Delivery/Visual Renaissance/Original Captures/iPad Air 13-inch (M4)/iOS 27.2/en/Product Reinvention Final 2026-12-10 v6/Light/tasks-overview.png"),
        "Website / iPad Tasks journey capture",
        "Light",
    ),
    (
        "history-journey-ipad",
        Path("website/assets/history-ipad.jpg"),
        Path("Delivery/Visual Renaissance/Original Captures/iPad Air 13-inch (M4)/iOS 27.2/en/Runtime Visual Kit 2026-12-10 v7/history-overview.png"),
        "Website / iPad History journey capture",
        "Light",
    ),
)
APP_SOURCE_PATHS = ("Aevora", "AevoraWidgets", "Configuration")
SCREEN_DESCRIPTIONS = {
    "focus-ready": "Focus ready state with the 300° dial, duration presets and preparation summary.",
    "focus-active": "Active focus state with the running timer and remaining-time controls.",
    "focus-paused": "Paused focus state with the paused indicator and explicit resume action.",
    "tasks-overview": "Tasks first-run empty state with native navigation and add-task action.",
    "history-overview": "History first-run empty state with period filters and focus summary.",
    "settings-overview": "Settings first-run overview with timer and personalization controls.",
}
REINVENTION_DESCRIPTIONS = {
    "focus-overview": "Product reinvention capture of the ready Focus screen with duration scale and preparation controls.",
    "tasks-overview": "Product reinvention capture of the Tasks workspace with synthetic open tasks.",
    "history-overview": "Product reinvention capture of History with a synthetic recorded session.",
    "weekly-review": "Product reinvention capture of the weekly review with synthetic session data.",
    "history-annual-ax5": "Historical AX5 annual History capture from the first responsive pass; the quarter shortcut row was clipped and is retained as pre-fix evidence.",
    "history-annual-ax5-legend": "Historical AX5 annual History and intensity legend capture from the first responsive pass; the quarter shortcut row was clipped.",
    "history-annual-ax5-grid": "Annual History at AX5 after the quarter shortcuts changed to a two-column grid; all four controls are checked for reachability.",
    "history-annual-ax5-q4": "Annual History at AX5 after selecting Q4; an October date remains visible and reachable.",
}
APP_STORE_RESOLUTIONS = {
    (1206, 2622): "iPhone 18 Pro / Dynamic Island, medium display",
    (2622, 1206): "iPhone 18 Pro / Dynamic Island, medium display",
    (2064, 2752): "iPad 13-inch display",
    (2752, 2064): "iPad 13-inch display",
    (2048, 2732): "iPad 13-inch display",
    (2732, 2048): "iPad 13-inch display",
}


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as source:
        for block in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def png_dimensions(path: Path) -> tuple[int, int]:
    with path.open("rb") as source:
        header = source.read(24)
    if len(header) != 24 or header[:8] != b"\x89PNG\r\n\x1a\n" or header[12:16] != b"IHDR":
        raise ValueError(f"Not a valid PNG image: {path}")
    return struct.unpack(">II", header[16:24])


def git_output(*arguments: str) -> str:
    result = subprocess.run(
        ["git", *arguments], cwd=ROOT, check=True, capture_output=True, text=True
    )
    return result.stdout.strip()


def app_source_diff_sha256() -> str:
    result = subprocess.run(
        ["git", "diff", "--binary", "HEAD", "--", *APP_SOURCE_PATHS],
        cwd=ROOT,
        check=True,
        capture_output=True,
    )
    return hashlib.sha256(result.stdout).hexdigest()


def build_inventory(args: argparse.Namespace) -> dict[str, object]:
    capture_root = ROOT / CAPTURES
    files = sorted(capture_root.rglob("*.png"))
    if not files:
        raise SystemExit(f"No PNG captures found under {capture_root}")

    entries = []
    for path in files:
        relative = path.relative_to(ROOT).as_posix()
        capture_parts = path.relative_to(capture_root).parts
        if len(capture_parts) < 4:
            raise ValueError(f"Capture path must encode device, OS and language: {path}")
        device_name, operating_system, language_code = capture_parts[:3]
        platform = (
            f"{device_name} simulator"
            if "iPhone" in device_name or "iPad" in device_name
            else f"{device_name} Mac app"
        )
        width, height = png_dimensions(path)
        name = path.stem
        collection_name = capture_parts[3] if len(capture_parts) > 4 else "Visual Kit originals"
        is_reinvention_capture = collection_name.startswith("Product Reinvention")
        is_mac_capture = "Mac" in device_name
        capture_date = re.search(r"20\d{2}-\d{2}-\d{2}", collection_name)
        if is_mac_capture:
            test_name = (
                "testCaptureVisualKitFocusStates"
                if name == "focus-ready"
                else "testCaptureVisualKitWorkspaceScreens"
            )
        elif collection_name.startswith("Product Reinvention AX5"):
            test_name = "testCaptureHistoryAnnualAccessibilitySize"
        elif is_reinvention_capture:
            test_name = "testCaptureProductReinventionScreens"
        elif name in {"tasks-overview", "history-overview", "settings-overview"}:
            test_name = "testCaptureVisualKitWorkspaceScreens"
        else:
            test_name = "testCaptureVisualKitFocusStates"
        appearance = "Dark" if is_mac_capture or "Dark" in capture_parts[3:] else "Light"
        entries.append(
            {
                "name": name,
                "path": relative,
                "capture_set": collection_name,
                "format": "PNG",
                "width": width,
                "height": height,
                "orientation": "portrait" if height > width else "landscape",
                "platform": platform,
                "operating_system": operating_system,
                "appearance": appearance,
                "language": "English (en_US)" if language_code == "en" else language_code,
                "app_version": args.app_version,
                "captured_on": capture_date.group(0) if capture_date else None,
                "provenance": (
                    f"AevoraUITests.{test_name}; XCTest window attachment extracted from .xcresult"
                    if is_mac_capture
                    else f"AevoraUITests.{test_name}; XCUIApplication.screenshot()"
                ),
                "sha256": sha256_file(path),
                "usage": (
                    "Original XCTest app-window capture; composition and App Store compliance not yet approved."
                    if "Mac" in device_name
                    else "Original simulator screenshot; composition and App Store compliance not yet approved."
                ),
                "app_store_size_match": APP_STORE_RESOLUTIONS.get((width, height)),
                "description": (
                    REINVENTION_DESCRIPTIONS.get(name, "Authentic Aevora screenshot.")
                    if is_reinvention_capture
                    else SCREEN_DESCRIPTIONS.get(name, "Authentic Aevora screenshot.")
                ),
            }
        )

    derived_assets = []
    for asset_name, website_image_path, source_capture, platform, appearance in WEBSITE_IMAGES:
        website_image = ROOT / website_image_path
        if not website_image.exists():
            continue
        width, height = png_dimensions(website_image) if website_image.suffix.lower() == ".png" else (0, 0)
        if not width:
            try:
                dimensions = subprocess.run(
                    ["sips", "-g", "pixelWidth", "-g", "pixelHeight", str(website_image)],
                    check=True, capture_output=True, text=True,
                ).stdout
                values = [int(line.split(":", 1)[1].strip()) for line in dimensions.splitlines() if "pixel" in line]
                width, height = values
            except (OSError, ValueError, IndexError) as error:
                raise ValueError(f"Unable to read website asset dimensions: {website_image}") from error
        derived_assets.append({
            "name": asset_name,
            "path": website_image_path.as_posix(),
            "format": "JPEG",
            "width": width,
            "height": height,
            "platform": platform,
            "appearance": appearance,
            "language": "English (en_US)",
            "source_capture": source_capture.as_posix(),
            "sha256": sha256_file(website_image),
            "usage": "Integrated in the public-facing static site source; deployment not performed.",
        })

    return {
        "generated_by": "scripts/generate-visual-assets.py",
        "inventory_generated_on": args.inventory_date,
        "inventory_checkout_head": git_output("rev-parse", "HEAD"),
        "inventory_app_source_diff_sha256": app_source_diff_sha256(),
        "inventory_capture_test_sha256": sha256_file(ROOT / CAPTURE_TEST),
        "capture_method": "XCUITest with isolated validation storage",
        "app_version": args.app_version,
        "captures": entries,
        "derived_assets": derived_assets,
    }


def write_inventory(inventory: dict[str, object]) -> None:
    output_root = ROOT / OUTPUT
    output_root.mkdir(parents=True, exist_ok=True)
    gallery_root = output_root / "Gallery"
    gallery_root.mkdir(parents=True, exist_ok=True)

    json_path = output_root / "assets.json"
    json_path.write_text(json.dumps(inventory, ensure_ascii=False, indent=2) + "\n")

    captures = inventory["captures"]
    rows = [
        "# Aevora Visual Renaissance — asset inventory",
        "",
        f"Inventory generated: {inventory['inventory_generated_on']}",
        f"Application version: {inventory['app_version']}",
        "",
        "These are unframed, authentic screenshots of the running app with isolated synthetic UI-test data. The selected mobile product-reinvention set is v6 (10 December 2026), captured on iPhone 18 Pro and iPad Air 13-inch (M4) in Light and Dark. The selected Mac window set is v7 (10 December 2026), captured in the activated My Mac runtime. Runtime Visual Kit v8 was generated during the final full-platform test runs as additional regression evidence; it is catalogued and preserved, but does not silently replace the selected product-reinvention or active App Store sources. Earlier v4/v5 sets remain preserved as prior evidence. The AX5 Quarter Grid v3 captures show the two-column quarter shortcuts and the Q4 navigation check on iPhone and iPad simulators.",
        "",
        f"Inventory checkout: HEAD `{inventory['inventory_checkout_head']}` · current app-source diff SHA-256 `{inventory['inventory_app_source_diff_sha256']}` · current capture-test source SHA-256 `{inventory['inventory_capture_test_sha256']}`. These hashes describe inventory generation, not a guaranteed build identity for every retained screenshot; exact capture-time build IDs are not recorded for older originals.",
        "",
        "| Asset | Capture set / date | Dimensions / orientation | Format | Platform / OS | Appearance / language | Capture provenance | SHA-256 | App Store size match | Intended use |",
        "| --- | ---: | --- | --- | --- | --- | --- | --- | --- |",
    ]
    for capture in captures:
        capture_set = capture["capture_set"]
        if capture["captured_on"] and capture["captured_on"] not in capture_set:
            capture_set += f" · {capture['captured_on']}"
        rows.append(
            "| `{path}` | {capture_set} | {width} × {height}, {orientation} | {format} | {platform}, {operating_system} | {appearance}, {language} | {provenance} | `{sha256}` | {app_store_size_match} | {usage} |".format(
                **{**capture, "capture_set": capture_set}
            )
        )
    if inventory["derived_assets"]:
        rows.extend(["", "## Derived assets", "", "| Asset | Dimensions | Format | Platform / language | Source capture | SHA-256 | Usage |", "| --- | ---: | --- | --- | --- | --- | --- |"])
        for asset in inventory["derived_assets"]:
            rows.append(
                "| `{path}` | {width} × {height} | {format} | {platform} · {language} | `{source_capture}` | `{sha256}` | {usage} |".format(**asset)
            )
    rows.extend(
        [
            "",
            "The five Mac window captures in `Product Reinvention Final 2026-12-10 v7/Mac` came from the activated My Mac XCTest runtime at 918 × 766 pt and were extracted from result attachments. They are current-window evidence with synthetic Tasks/History content, not 16:10 App Store assets. The root-level and v5/v6 Mac captures are retained as historical originals. The active App Store kit uses v6 Focus/Tasks and v7 History mobile captures plus v7 Mac compositions. The website uses v6 Focus/Tasks and v7 iPad History; the Product Reinvention Press exports use v6 Focus captures.",
            "",
            "The screenshots include the status bar and device clock when present. Simulator evidence is not a physical-device capture. App Store and Website source paths are recorded in their respective manifests; Product Reinvention Press exports use v6 Focus captures. Historical Mac compositions are archived and excluded from active support. No external publication or distribution occurred.",
            "The three Design Lab direction previews in Comparisons/Design Directions are source-code prototypes, not captures of the running app. They are intentionally excluded from the authentic-capture manifest and public-facing asset bundles.",
            "",
        ]
    )
    (output_root / "ASSET_INVENTORY.md").write_text("\n".join(rows))

    cards = []
    for capture in captures:
        image_path = Path(capture["path"])
        relative_image = Path("../") / image_path.relative_to(OUTPUT)
        title = capture["name"].replace("-", " ").title()
        device_name = capture["platform"].removesuffix(" simulator").removesuffix(" Mac app")
        capture_meta = capture["capture_set"]
        if capture["captured_on"] and capture["captured_on"] not in capture_meta:
            capture_meta += f" · {capture['captured_on']}"
        cards.append(
            f'''<article class="capture">
  <a class="image" href="{html.escape(relative_image.as_posix())}">
    <img src="{html.escape(relative_image.as_posix())}" alt="{html.escape(capture['description'])}" loading="lazy">
  </a>
  <div class="caption"><div><h2>{html.escape(title)} · {html.escape(device_name)}</h2><p>{capture['width']} × {capture['height']} px · {html.escape(capture['operating_system'])} · {html.escape(capture['appearance'])} · {html.escape(capture['language'])}<br>{html.escape(capture_meta)}</p></div><a class="open" href="{html.escape(relative_image.as_posix())}">Open original ↗</a></div>
</article>'''
        )

    page = f'''<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="color-scheme" content="dark">
  <title>Aevora — Product Reinvention Gallery</title>
  <style>
    :root {{ color-scheme: dark; font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; background: #101216; color: #f4f5f7; }}
    * {{ box-sizing: border-box; }}
    body {{ margin: 0; }}
    main {{ width: min(1120px, calc(100% - 40px)); margin: 0 auto; padding: 64px 0 80px; }}
    header {{ display: flex; justify-content: space-between; align-items: flex-end; gap: 24px; padding-bottom: 32px; border-bottom: 1px solid #ffffff1a; }}
    .eyebrow {{ color: #8caef4; font-size: .72rem; font-weight: 650; letter-spacing: .16em; text-transform: uppercase; }}
    h1 {{ margin: 12px 0 0; font-size: clamp(2rem, 5vw, 3.5rem); letter-spacing: -.055em; font-weight: 600; }}
    .intro {{ max-width: 390px; margin: 0; color: #a7acb8; line-height: 1.55; font-size: .94rem; }}
    .meta {{ display: flex; flex-wrap: wrap; gap: 8px; margin: 22px 0 28px; }}
    .meta span {{ padding: 8px 11px; border: 1px solid #ffffff16; border-radius: 999px; color: #c6cad2; font-size: .76rem; }}
    .grid {{ display: grid; grid-template-columns: repeat(auto-fit, minmax(min(100%, 300px), 1fr)); gap: 16px; }}
    .capture {{ overflow: hidden; border: 1px solid #ffffff16; border-radius: 22px; background: #191c22; }}
    .image {{ display: flex; justify-content: center; padding: 20px; background: #f1f2f6; }}
    .image img {{ display: block; width: auto; height: min(64vh, 570px); max-width: 100%; object-fit: contain; }}
    .caption {{ display: flex; justify-content: space-between; align-items: center; gap: 12px; padding: 15px 17px 17px; }}
    .caption h2 {{ margin: 0; font-size: .98rem; font-weight: 570; }}
    .caption p {{ margin: 5px 0 0; color: #999fac; font-size: .74rem; }}
    .open {{ flex: 0 0 auto; color: #a9c2ff; font-size: .76rem; text-decoration: none; }}
    a:focus-visible {{ outline: 2px solid #a9c2ff; outline-offset: 3px; border-radius: 5px; }}
    footer {{ margin-top: 26px; padding-top: 18px; border-top: 1px solid #ffffff16; color: #858b98; font-size: .78rem; line-height: 1.6; }}
    @media (max-width: 650px) {{ main {{ width: min(100% - 28px, 480px); padding-top: 38px; }} header {{ display: block; }} .intro {{ margin-top: 14px; }} .caption {{ align-items: flex-start; }} }}
    @media (prefers-reduced-motion: reduce) {{ *, *::before, *::after {{ scroll-behavior: auto !important; }} }}
  </style>
</head>
<body>
<main>
  <header><div><div class="eyebrow">Aevora · Product Reinvention</div><h1>Original app captures</h1></div><p class="intro">Authentic running app UI from isolated XCUITest flows. Each image links to its full-resolution original; synthetic fixture data only.</p></header>
  <div class="meta"><span>Version {html.escape(inventory['app_version'])}</span><span>{len(captures)} retained originals</span><span>Mobile set v6 · Mac set v7</span><span>Light + Dark mobile captures</span><span>Inventory · {html.escape(inventory['inventory_generated_on'])}</span></div>
  <section class="grid" aria-label="Original screenshots">{''.join(cards)}</section>
  <footer>Unframed captures with synthetic, isolated app state. The status bar shows the device clock when present. The current v6 set is simulator evidence, not a physical-device capture. Older Visual Kit captures remain available as historical iteration evidence.</footer>
</main>
</body>
</html>
'''
    (gallery_root / "index.html").write_text(page)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--app-version", default="3.4 (18)")
    parser.add_argument("--inventory-date", default="2026-12-10")
    args = parser.parse_args()
    inventory = build_inventory(args)
    write_inventory(inventory)
    print(f"Indexed {len(inventory['captures'])} authentic captures.")
    print(f"Gallery: {ROOT / OUTPUT / 'Gallery/index.html'}")
    print(f"Inventory: {ROOT / OUTPUT / 'ASSET_INVENTORY.md'}")


if __name__ == "__main__":
    main()
