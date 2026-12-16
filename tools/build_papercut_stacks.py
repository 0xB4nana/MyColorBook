"""Carve the paper-cut four-view tower sheets with sprite-stacking."""
from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
WORK = ROOT / "raw_assets" / "papercut_stacks"
SLICER = ROOT / "tools" / "sprite-stacking" / "skills" / "sprite-stacking" / "scripts" / "views_to_slices.py"
PAIRS = {
    "archer_catapult": ("archer", "catapult"),
    "barracks_mage": ("barracks", "mage"),
    "paladin_storm": ("paladin_keep", "storm_pylon"),
    "tax_infirmary": ("tax_bastion", "infirmary"),
}


def build():
    WORK.mkdir(parents=True, exist_ok=True)
    sources = {}
    for pair, names in PAIRS.items():
        sheet = Image.open(WORK / f"{pair}_4view_pair.png").convert("RGB")
        half = sheet.height // 2
        for row, name in enumerate(names):
            out = WORK / f"{name}_4view.png"
            sheet.crop((0, row * half, sheet.width, (row + 1) * half)).save(out)
            sources[name] = out
    sources["dragon_spire"] = ROOT / "previews" / "paper_cut_trial" / "fire_tower_4view.png"
    sources["frost_obelisk"] = ROOT / "previews" / "paper_cut_trial" / "frost_obelisk_4view.png"
    results = []
    for name, source in sources.items():
        args = [sys.executable, str(SLICER), str(source), str(WORK / f"{name}_slices.png"),
                "--slices", "72", "--order", "reading", "--side-nose", "right",
                "--colours", "0", "--preview", str(WORK / f"{name}_check.png"),
                "--html", str(WORK / f"{name}_viewer.html")]
        if name in {"dragon_spire", "frost_obelisk"}:
            args.append("--round")
        proc = subprocess.run(args, cwd=ROOT, text=True, capture_output=True, encoding="utf-8")
        results.append({"name": name, "ok": proc.returncode == 0, "message": proc.stdout.strip() or proc.stderr.strip()})
    (WORK / "stack_report.json").write_text(json.dumps(results, indent=2), encoding="utf-8")
    cards = "".join(
        f'<article><h2>{r["name"]}</h2><img src="{r["name"]}_check.png" alt="Kiểm tra xoay {r["name"]}">'
        f'<p><a href="{r["name"]}_viewer.html">Mở viewer xoay</a> · '
        f'<a href="{r["name"]}_slices.png">Dải lát cắt</a></p></article>'
        for r in results if r["ok"]
    )
    page = ('<!doctype html><html lang="vi"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
            '<title>Aethel · 10 công trình xoay</title><style>body{font:16px system-ui;background:#eee1c8;color:#382a24;margin:0;padding:24px}'
            'main{max-width:1400px;margin:auto}p{line-height:1.5}section{display:grid;grid-template-columns:repeat(auto-fit,minmax(430px,1fr));gap:18px}'
            'article{background:#fff8e8;border:1px solid #d1b795;border-radius:14px;padding:15px;min-width:0}h1{margin-bottom:5px}h2{margin:0 0 10px;font-size:19px}'
            'img{width:100%;border-radius:8px}a{color:#8e4625;font-weight:700}</style></head><body><main><h1>10 công trình giấy cắt · bản xoay thử</h1>'
            '<p>Mỗi công trình có ảnh 4 hướng, 72 lát cắt và viewer riêng. Đây là dữ liệu thử nghiệm; renderer hiện tại của sprite-stacking vẫn cho viền pixel.</p>'
            f'<section>{cards}</section></main></body></html>')
    (WORK / "index.html").write_text(page, encoding="utf-8")
    print(json.dumps(results))


if __name__ == "__main__":
    build()
