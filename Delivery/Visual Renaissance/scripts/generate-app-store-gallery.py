#!/usr/bin/env python3
"""Generate a local gallery and checksummed manifest for App Store compositions."""

from __future__ import annotations

import hashlib
import html
import json
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
COMPOSITIONS = ROOT / "Delivery/Visual Renaissance/App Store Kit/Compositions"
OUTPUT = ROOT / "Delivery/Visual Renaissance/App Store Kit"
SOURCES = {
    "01-focus": {"iPhone": ("focus-overview", "iOS 27.2/en/Product Reinvention Final 2026-12-10 v6/Light"), "iPad": ("focus-overview", "iOS 27.2/en/Product Reinvention Final 2026-12-10 v6/Light"), "Mac": ("focus-ready", "macOS 27.2.1/en/Product Reinvention Final 2026-12-10 v7/Mac")},
    "02-tasks": {"iPhone": ("tasks-overview", "iOS 27.2/en/Product Reinvention Final 2026-12-10 v6/Light"), "iPad": ("tasks-overview", "iOS 27.2/en/Product Reinvention Final 2026-12-10 v6/Light"), "Mac": ("tasks-overview", "macOS 27.2.1/en/Product Reinvention Final 2026-12-10 v7/Mac")},
    "03-history": {"iPhone": ("history-sessions", "iOS 27.2/en/Runtime Visual Kit 2026-12-10 v7"), "iPad": ("history-overview", "iOS 27.2/en/Runtime Visual Kit 2026-12-10 v7"), "Mac": ("history-overview", "macOS 27.2.1/en/Product Reinvention Final 2026-12-10 v7/Mac")},
}
DEVICE_NAME = {
    "iPhone": "iPhone 18 Pro",
    "iPad": "iPad Air 13-inch (M4)",
    "Mac": "MacBook Pro",
}


def image_size(path: Path) -> tuple[int, int]:
    output = subprocess.run(
        ["sips", "-g", "pixelWidth", "-g", "pixelHeight", str(path)],
        check=True, capture_output=True, text=True,
    ).stdout
    values = [int(line.split(":", 1)[1].strip()) for line in output.splitlines() if "pixel" in line]
    if len(values) != 2:
        raise ValueError(f"Unable to read image size: {path}")
    return values[0], values[1]


def main() -> None:
    entries = []
    cards = []
    for device in ("iPhone", "iPad", "Mac"):
        for path in sorted((COMPOSITIONS / device).glob("*.jpg")):
            width, height = image_size(path)
            capture_name, source_subpath = SOURCES[path.stem][device]
            source_device = DEVICE_NAME[device]
            source = f"Delivery/Visual Renaissance/Original Captures/{source_device}/{source_subpath}/{capture_name}.png"
            digest = hashlib.sha256(path.read_bytes()).hexdigest()
            status = (
                "current v7 Mac XCTest window composition; owner review required"
                if device == "Mac"
                else f"current XCTest simulator composition from {source_subpath.rsplit('/', 1)[-1]}; source is authentic; copy and App Store presentation need owner review"
            )
            entries.append({
                "path": path.relative_to(ROOT).as_posix(),
                "format": "JPEG", "width": width, "height": height,
                "device": source_device, "language": "English (en_US)",
                "source_capture": source, "sha256": digest, "uploaded": False,
                "status": status,
            })
            rel = Path("../Compositions") / device / path.name
            title = path.stem.split("-", 1)[1].replace("-", " ").title()
            cards.append(f'''<article class="card">
  <a href="{html.escape(rel.as_posix())}"><img src="{html.escape(rel.as_posix())}" alt="{html.escape(source_device)} App Store composition — {html.escape(title)}" loading="lazy"></a>
  <div class="caption"><div><h2>{html.escape(title)}</h2><p>{width} × {height} px · JPEG · {html.escape(source_device)}</p></div><a class="open" href="{html.escape(rel.as_posix())}">Open ↗</a></div>
</article>''')

    manifest = {
        "generated_by": "Delivery/Visual Renaissance/scripts/generate-app-store-gallery.py",
        "app_version": "3.4 (18)", "generated_on": "2026-12-10",
        "composition_count": len(entries), "compositions": entries,
    }
    (OUTPUT / "compositions.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n")
    gallery = f'''<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><meta name="color-scheme" content="dark"><title>Aevora App Store compositions</title>
<style>
:root{{color-scheme:dark;font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",sans-serif;background:#101216;color:#f4f5f7}}*{{box-sizing:border-box}}body{{margin:0}}main{{width:min(1120px,calc(100% - 36px));margin:auto;padding:52px 0 72px}}.eyebrow{{font-size:.73rem;letter-spacing:.15em;text-transform:uppercase;color:#9bbaff}}h1{{font-size:clamp(2rem,5vw,3.5rem);letter-spacing:-.05em;margin:12px 0}}.intro{{max-width:740px;color:#b1b5bf;line-height:1.55}}.grid{{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,300px),1fr));gap:18px;margin-top:30px}}.card{{overflow:hidden;background:#1a1d23;border:1px solid #ffffff1a;border-radius:20px}}.card img{{display:block;width:100%;height:auto;background:#eff2f8}}.caption{{display:flex;justify-content:space-between;align-items:center;padding:15px 16px;gap:12px}}h2{{font-size:1rem;margin:0;font-weight:600}}p{{font-size:.75rem;color:#9ca2af;margin:5px 0 0}}a{{color:#aec5ff;text-decoration:none}}a:focus-visible{{outline:2px solid #aec5ff;outline-offset:3px}}footer{{border-top:1px solid #ffffff20;margin-top:32px;padding-top:18px;color:#9298a4;font-size:.8rem;line-height:1.6}}
</style></head>
<body><main><div class="eyebrow">Aevora · App Store Kit</div><h1>Focus, with room to breathe.</h1><p class="intro">These nine iPhone, iPad and Mac compositions use authentic captures from the current checkout: v6 for mobile Focus and Tasks; v7 for mobile History and all Mac screens. iPhone and iPad sizes match Apple’s listed device sizes; Mac is composed at 1280 × 800 px from a validated native window capture. Copy and final product-page presentation need owner review. Older Mac compositions remain archived. Nothing has been uploaded.</p><section class="grid" aria-label="App Store screenshots">{''.join(cards)}</section><footer>Source captures, composition code and checksummed manifest are in this kit. iPhone/iPad captures use synthetic isolated state and simulator status bars. These are local drafts, not physical-device captures or App Store Connect approval.</footer></main></body></html>'''
    gallery_path = OUTPUT / "Gallery" / "index.html"
    gallery_path.parent.mkdir(parents=True, exist_ok=True)
    gallery_path.write_text(gallery)
    print(f"Indexed {len(entries)} compositions.")
    print(f"Gallery: {gallery_path}")


if __name__ == "__main__":
    main()
