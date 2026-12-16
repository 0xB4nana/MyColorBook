"""Rebuild reference atlases from the saved batch plan and source PNGs."""
from __future__ import annotations

import argparse
import json
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "godot" / "assets"
WORK = ROOT / "raw_assets" / "papercut_batches"


def render(batch):
    cols, rows = batch["cols"], batch["rows"]
    width, height = 1536, 1024
    cell_w, cell_h = width // cols, height // rows
    atlas = Image.new("RGB", (width, height), "#ff00ff")
    draw = ImageDraw.Draw(atlas)
    for item in batch["items"]:
        i = item["index"]
        path = SOURCE / item["path"]
        x0, y0 = (i % cols) * cell_w, (i // cols) * cell_h
        x1, y1 = x0 + cell_w, y0 + cell_h
        draw.rectangle((x0 + 3, y0 + 3, x1 - 4, y1 - 4), outline="#35162f", width=3)
        src = Image.open(path).convert("RGBA")
        bbox = src.getbbox()
        if bbox:
            src = src.crop(bbox)
        scale = min((cell_w - 52) / src.width, (cell_h - 64) / src.height)
        preview = src.resize((max(1, round(src.width * scale)), max(1, round(src.height * scale))), Image.Resampling.NEAREST)
        px = x0 + (cell_w - preview.width) // 2
        py = y0 + 32 + (cell_h - 48 - preview.height) // 2
        atlas.paste(preview, (px, py), preview)
        draw.rectangle((x0 + 7, y0 + 7, x1 - 7, y0 + 30), fill="#fff0d4")
        draw.text((x0 + 12, y0 + 10), f"{i + 1:02} {path.stem[:29]}", fill="#402716")
    atlas.save(WORK / f"{batch['id']}_source.png")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("ids", nargs="*", help="Batch IDs; omitted means all")
    args = parser.parse_args()
    plan = json.loads((WORK / "plan.json").read_text(encoding="utf-8"))
    chosen = [b for b in plan if not args.ids or b["id"] in args.ids]
    for batch in chosen:
        render(batch)
    print(json.dumps({"restored": [b["id"] for b in chosen]}))


if __name__ == "__main__":
    main()
