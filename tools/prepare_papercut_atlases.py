"""Prepare fixed-grid reference atlases for paper-cut image generation.

The generated atlas is processed separately. This script does not create art.
"""
from __future__ import annotations

import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "godot" / "assets"
WORK = ROOT / "raw_assets" / "papercut_batches"


def category(path: Path) -> str:
    name = path.name
    if "_plate" in name or name == "aethel_central_world_plate.png":
        return "plate"
    if "_sheet" in name:
        return "sheet"
    if name == "aethel_citadel_25d.png":
        return "large_prop"
    return path.parent.name


def groups():
    files = sorted(SOURCE.rglob("*.png"))
    by_cat: dict[str, list[Path]] = {}
    for file in files:
        by_cat.setdefault(category(file), []).append(file)
    out = []
    for cat, items in by_cat.items():
        if cat == "plate":
            # The wide central-world plate receives its own image route.
            big = [p for p in items if Image.open(p).width > 500]
            small = [p for p in items if p not in big]
            for n in range(0, len(small), 2):
                out.append((f"plate_{n // 2 + 1:02}", small[n:n + 2], 2, 1))
            for n, p in enumerate(big, 1):
                out.append((f"plate_big_{n:02}", [p], 1, 1))
        elif cat == "sheet":
            for n in range(0, len(items), 4):
                out.append((f"sheet_{n // 4 + 1:02}", items[n:n + 4], 2, 2))
        elif cat == "large_prop":
            out.append(("large_prop_01", items, 1, 1))
        else:
            for n in range(0, len(items), 16):
                out.append((f"{cat}_{n // 16 + 1:02}", items[n:n + 16], 4, 4))
    return out


def prepare():
    WORK.mkdir(parents=True, exist_ok=True)
    plan_path = WORK / "plan.json"
    plan = json.loads(plan_path.read_text(encoding="utf-8")) if plan_path.exists() else []
    existing = {item["path"] for batch in plan for item in batch["items"]}
    if plan:
        new_files = [p for p in sorted(SOURCE.rglob("*.png")) if p.relative_to(SOURCE).as_posix() not in existing]
        by_cat: dict[str, list[Path]] = {}
        for path in new_files:
            by_cat.setdefault(path.parent.name, []).append(path)
        batches = []
        next_id = len(plan) + 1
        for cat, items in by_cat.items():
            for n in range(0, len(items), 16):
                batches.append((f"incremental_{next_id:03}_{cat}", items[n:n + 16], 4, 4))
                next_id += 1
    else:
        batches = groups()
    for batch_id, files, cols, rows in batches:
        width, height = 1536, 1024
        cell_w, cell_h = width // cols, height // rows
        atlas = Image.new("RGB", (width, height), "#ff00ff")
        draw = ImageDraw.Draw(atlas)
        entries = []
        for i, path in enumerate(files):
            x0, y0 = (i % cols) * cell_w, (i // cols) * cell_h
            x1, y1 = x0 + cell_w, y0 + cell_h
            draw.rectangle((x0 + 3, y0 + 3, x1 - 4, y1 - 4), outline="#35162f", width=3)
            src = Image.open(path).convert("RGBA")
            box = src.getbbox()
            if box:
                src = src.crop(box)
            max_w, max_h = cell_w - 52, cell_h - 64
            scale = min(max_w / src.width, max_h / src.height)
            preview = src.resize((max(1, round(src.width * scale)), max(1, round(src.height * scale))), Image.Resampling.NEAREST)
            px = x0 + (cell_w - preview.width) // 2
            py = y0 + 32 + (cell_h - 48 - preview.height) // 2
            atlas.paste(preview, (px, py), preview)
            label = f"{i + 1:02} {path.stem[:29]}"
            draw.rectangle((x0 + 7, y0 + 7, x1 - 7, y0 + 30), fill="#fff0d4")
            draw.text((x0 + 12, y0 + 10), label, fill="#402716")
            entries.append({"index": i, "path": str(path.relative_to(SOURCE)).replace("\\", "/"), "size": list(Image.open(path).size)})
        out = WORK / f"{batch_id}_source.png"
        atlas.save(out)
        plan.append({"id": batch_id, "source": str(out.relative_to(ROOT)).replace("\\", "/"), "cols": cols, "rows": rows, "items": entries})
    (WORK / "plan.json").write_text(json.dumps(plan, indent=2), encoding="utf-8")
    print(json.dumps({"batches": len(plan), "assets": sum(len(b["items"]) for b in plan), "ids": [b["id"] for b in plan]}))


if __name__ == "__main__":
    prepare()
