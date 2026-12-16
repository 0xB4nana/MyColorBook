"""Extract AI-styled fixed-grid atlases into a mirrored Godot asset folder."""
from __future__ import annotations

import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parent.parent
WORK = ROOT / "raw_assets" / "papercut_batches"
SOURCE = ROOT / "godot" / "assets"
DEST = ROOT / "godot" / "assets_papercut"


def extract():
    plan = json.loads((WORK / "plan.json").read_text(encoding="utf-8"))
    records = []
    for batch in plan:
        generated = WORK / f"{batch['id']}_generated.png"
        if not generated.exists():
            continue
        atlas = Image.open(generated).convert("RGB")
        cols, rows = batch["cols"], batch["rows"]
        cw, ch = atlas.width // cols, atlas.height // rows
        for item in batch["items"]:
            i, rel = item["index"], Path(item["path"])
            x0, y0 = (i % cols) * cw, (i // cols) * ch
            x1, y1 = x0 + cw, y0 + ch
            # The top strip contains atlas labels and is outside every sprite.
            cell = atlas.crop((x0 + 9, y0 + 34, x1 - 9, y1 - 9))
            target = DEST / rel
            target.parent.mkdir(parents=True, exist_ok=True)
            original = Image.open(SOURCE / rel).convert("RGBA")
            target_size = original.size
            opaque = original.getextrema()[3] == (255, 255)
            if opaque and ("_plate" in rel.name or rel.name == "aethel_central_world_plate.png"):
                px = np.array(cell)
                magenta = (px[:, :, 0] > 135) & (px[:, :, 2] > 135) & (px[:, :, 1] < 145)
                ys, xs = np.where(~magenta)
                if len(xs):
                    box = [int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1]
                    cell = cell.crop(tuple(box))
                else:
                    box = [0, 0, cell.width, cell.height]
                out = ImageOps.fit(cell, target_size, method=Image.Resampling.LANCZOS, centering=(0.5, 0.5)).convert("RGBA")
            else:
                pixels = np.array(cell.convert("RGBA"))
                r, g, b = pixels[:, :, 0], pixels[:, :, 1], pixels[:, :, 2]
                magenta = (r > 135) & (b > 135) & (g < 145) & ((r.astype(int) + b.astype(int)) / 2 - g > 60)
                # Remove the atlas's magenta ground. The model's dark paper
                # shadows remain part of the sprite rather than being keyed.
                pixels[:, :, 3] = np.where(magenta, 0, 255).astype("uint8")
                pixels[magenta, :3] = 0
                cutout = Image.fromarray(pixels)
                bbox = cutout.getbbox()
                if bbox:
                    cutout = cutout.crop(bbox)
                    box = list(bbox)
                else:
                    box = [0, 0, 0, 0]
                margin = max(1, round(min(target_size) * 0.04))
                fit_w, fit_h = target_size[0] - margin * 2, target_size[1] - margin * 2
                scale = min(fit_w / max(cutout.width, 1), fit_h / max(cutout.height, 1))
                resized = cutout.resize((max(1, round(cutout.width * scale)), max(1, round(cutout.height * scale))), Image.Resampling.LANCZOS)
                out = Image.new("RGBA", target_size)
                out.alpha_composite(resized, ((target_size[0] - resized.width) // 2, (target_size[1] - resized.height) // 2))
            out.save(target)
            records.append({"path": item["path"], "batch": batch["id"], "size": list(target_size), "opaque_source": opaque, "source_box": box, "art_source": "host_image"})
    DEST.mkdir(parents=True, exist_ok=True)
    (DEST / "manifest.json").write_text(json.dumps({"schema": "papercut-assets.v1", "route": "host_image_gen", "assets": records}, indent=2), encoding="utf-8")
    print(json.dumps({"extracted": len(records), "expected": sum(len(b["items"]) for b in plan), "missing_batches": [b["id"] for b in plan if not (WORK / f"{b['id']}_generated.png").exists()]}))


if __name__ == "__main__":
    extract()
