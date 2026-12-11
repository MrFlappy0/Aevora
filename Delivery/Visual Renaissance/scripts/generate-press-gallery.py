#!/usr/bin/env python3
"""Generate a local gallery and checksummed manifest for Press & Launch exports."""

from __future__ import annotations

import argparse
import hashlib
import html
import json
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
BASE = ROOT / "Delivery/Visual Renaissance"


def size(path: Path) -> tuple[int, int]:
    output = subprocess.run(
        ["sips", "-g", "pixelWidth", "-g", "pixelHeight", str(path)],
        check=True, capture_output=True, text=True,
    ).stdout
    values = [int(line.split(":", 1)[1].strip()) for line in output.splitlines() if "pixel" in line]
    if len(values) != 2:
        raise ValueError(f"Unable to read image size: {path}")
    return values[0], values[1]


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--product-reinvention", action="store_true", help="Index the current v6 iPhone/iPad kit")
    args = parser.parse_args()
    kit = BASE / ("Product Reinvention Press Kit" if args.product_reinvention else "Archive/Press Kit")
    exports = kit / "Exports"
    assets = []
    cards = []
    for path in sorted(exports.glob("*.jpg")):
        width, height = size(path)
        iphone_source = (
            "Delivery/Visual Renaissance/Original Captures/iPhone 18 Pro/iOS 27.2/en/Product Reinvention Final 2026-12-10 v6/Light/focus-overview.png"
            if args.product_reinvention
            else "Delivery/Visual Renaissance/Original Captures/iPhone 18 Pro/iOS 27.2/en/focus-ready.png"
        )
        sources = [iphone_source]
        if "horizontal" in path.name:
            ipad_source = (
                "Delivery/Visual Renaissance/Original Captures/iPad Air 13-inch (M4)/iOS 27.2/en/Product Reinvention Final 2026-12-10 v6/Light/focus-overview.png"
                if args.product_reinvention
                else "Delivery/Visual Renaissance/Original Captures/iPad Air 13-inch (M4)/iOS 27.2/en/focus-ready.png"
            )
            sources = [ipad_source, iphone_source] if args.product_reinvention else [
                "Delivery/Visual Renaissance/Original Captures/MacBook Pro/macOS 27.2.1/en/focus-ready.png",
                ipad_source,
                iphone_source,
            ]
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        status = (
            "horizontal composition combines current iPad and iPhone v6 captures; owner review remains open; no external distribution"
            if args.product_reinvention and "horizontal" in path.name
            else "iPhone v6 composition; owner review remains open; no external distribution"
            if args.product_reinvention
            else "historical Visual Renaissance draft; preserved locally"
        )
        assets.append({
            "path": path.relative_to(ROOT).as_posix(), "format": "JPEG",
            "width": width, "height": height, "source_capture": iphone_source,
            "source_captures": sources,
            "sha256": digest,
            "status": status,
        })
        title = path.stem.replace("aevora-", "").replace("-", " ").title()
        rel = Path("../Exports") / path.name
        cards.append(f'''<article class="card"><a href="{html.escape(rel.as_posix())}"><img src="{html.escape(rel.as_posix())}" alt="Aevora {html.escape(title)} launch artwork"></a><div><h2>{html.escape(title)}</h2><p>{width} × {height} px · JPEG</p></div></article>''')

    manifest = {"generated_on": "2026-12-10" if args.product_reinvention else "2026-12-09", "generated_by": "Delivery/Visual Renaissance/scripts/generate-press-gallery.py", "assets": assets}
    (kit / "exports.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n")
    intro = (
        "Horizontal artwork combines current iPad and iPhone v6 Focus captures; square and vertical exports use the iPhone v6 capture. This press kit is mobile-only; current Mac runtime screenshots are listed in the product-reinvention gallery."
        if args.product_reinvention
        else "Historical horizontal artwork combines Mac, iPad and iPhone Focus captures; square and vertical drafts use the earlier iPhone Focus screen."
    )
    page = f'''<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="color-scheme" content="dark"><title>Aevora Press &amp; Launch Kit</title><style>
:root{{color-scheme:dark;font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",sans-serif;background:#101216;color:#f4f5f7}}*{{box-sizing:border-box}}body{{margin:0}}main{{width:min(1120px,calc(100% - 36px));margin:auto;padding:52px 0 72px}}.eyebrow{{font-size:.73rem;letter-spacing:.15em;text-transform:uppercase;color:#9bbaff}}h1{{font-size:clamp(2rem,5vw,3.5rem);letter-spacing:-.05em;margin:12px 0}}.intro,footer{{color:#a7acb8;line-height:1.55}}.grid{{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,300px),1fr));gap:18px;margin-top:30px}}.card{{overflow:hidden;background:#1a1d23;border:1px solid #ffffff1a;border-radius:20px}}.card img{{display:block;width:100%;height:auto;background:#eff2f8}}.card div{{padding:14px 16px}}h2{{font-size:1rem;margin:0;font-weight:600}}p{{font-size:.75rem;color:#9ca2af;margin:5px 0 0}}a{{color:#aec5ff;text-decoration:none}}a:focus-visible{{outline:2px solid #aec5ff;outline-offset:3px}}footer{{border-top:1px solid #ffffff20;margin-top:32px;padding-top:18px;font-size:.8rem}}</style></head><body><main><div class="eyebrow">Aevora · Press &amp; Launch</div><h1>Quiet time. Clear mind.</h1><p class="intro">{html.escape(intro)}</p><section class="grid" aria-label="Press and launch assets">{''.join(cards)}</section><footer>Simulator capture with isolated synthetic state. No external distribution has occurred.</footer></main></body></html>'''
    gallery = kit / "Gallery" / "index.html"
    gallery.parent.mkdir(parents=True, exist_ok=True)
    gallery.write_text(page)
    print(f"Indexed {len(assets)} Press & Launch assets.")
    print(f"Gallery: {gallery}")


if __name__ == "__main__":
    main()
