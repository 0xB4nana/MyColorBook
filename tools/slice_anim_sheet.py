#!/usr/bin/env python3
"""Slice a 2x2 raw character sheet into a bottom-anchored 4-frame 128x32 strip + GIF preview."""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

from normalize_assets import (  # noqa: E402
    apply_palette,
    crop_tight,
    downsample_pixel_crisp,
    drop_tiny_specks,
    hex_to_rgb,
    remove_magenta_bg,
)


def split_grid_quadrants(rgba: np.ndarray, rows: int = 2, cols: int = 2) -> list[np.ndarray]:
    """Split RGBA sheet into row-major tiles with small inner trim to exclude edge artifacts."""
    h, w = rgba.shape[:2]
    tiles: list[np.ndarray] = []
    for r in range(rows):
        y0 = (r * h) // rows
        y1 = ((r + 1) * h) // rows
        for c in range(cols):
            x0 = (c * w) // cols
            x1 = ((c + 1) * w) // cols
            tiles.append(rgba[y0:y1, x0:x1].copy())
    return tiles


def build_animated_strip(
    input_path: Path,
    out_sheet: Path,
    out_gif: Path,
    out_json: Path,
    size: int = 32,
    rows: int = 2,
    cols: int = 2,
    outline: int = 1,
    outline_color: str = "#231410",
    colors: int = 24,
    bg_tol: int = 55,
    fps: int = 6,
) -> None:
    """Process a 2x2 sheet with a shared scale & bottom-center anchor across all frames."""
    raw = np.array(Image.open(input_path).convert("RGBA"))
    tiles = split_grid_quadrants(raw, rows=rows, cols=cols)

    crops: list[np.ndarray] = []
    for tile in tiles:
        keyed = remove_magenta_bg(tile, tol=bg_tol)
        cleaned = drop_tiny_specks(keyed)
        ys, _ = np.nonzero(cleaned[..., 3] > 0)
        crops.append(crop_tight(cleaned) if len(ys) > 0 else np.zeros((1, 1, 4), dtype=np.uint8))

    max_w = max(c.shape[1] for c in crops)
    max_h = max(c.shape[0] for c in crops)
    inner = max(4, size - 2 * outline)
    shared_scale = min(inner / max(1, max_w), inner / max(1, max_h))
    out_rgb = hex_to_rgb(outline_color)

    n_frames = len(crops)
    strip = np.zeros((size, size * n_frames, 4), dtype=np.uint8)
    gif_frames: list[Image.Image] = []

    for idx, crop in enumerate(crops):
        ch, cw = crop.shape[:2]
        frame = np.zeros((size, size, 4), dtype=np.uint8)
        if crop[..., 3].any():
            nw = max(1, int(round(cw * shared_scale)))
            nh = max(1, int(round(ch * shared_scale)))
            part = downsample_pixel_crisp(crop, nw, nh, colors=colors)
            ox = (size - nw) // 2
            oy = max(outline, size - outline - nh)
            frame[oy : oy + nh, ox : ox + nw] = part

            if outline > 0:
                for _ in range(outline):
                    solid_mask = frame[..., 3] > 0
                    p = np.pad(solid_mask, 1, mode="constant", constant_values=False)
                    neigh = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
                    edge = (~solid_mask) & neigh
                    frame[edge, :3] = out_rgb
                    frame[edge, 3] = 255

        strip[:, idx * size : (idx + 1) * size] = frame

        # Build 4x nearest-neighbor GIF frame on dark slate backdrop for clean preview
        bg = Image.new("RGBA", (size, size), (28, 34, 46, 255))
        fg = Image.fromarray(frame, mode="RGBA")
        composed = Image.alpha_composite(bg, fg).resize((size * 4, size * 4), Image.Resampling.NEAREST)
        gif_frames.append(composed.convert("P", palette=Image.Palette.ADAPTIVE, colors=64))

    out_sheet.parent.mkdir(parents=True, exist_ok=True)
    out_gif.parent.mkdir(parents=True, exist_ok=True)
    out_json.parent.mkdir(parents=True, exist_ok=True)

    Image.fromarray(strip, mode="RGBA").save(out_sheet)
    duration_ms = max(40, int(round(1000 / max(1, fps))))
    gif_frames[0].save(
        out_gif,
        save_all=True,
        append_images=gif_frames[1:],
        duration=duration_ms,
        loop=0,
        disposal=2,
    )
    meta = {
        "frameWidth": size,
        "frameHeight": size,
        "frames": n_frames,
        "fps": fps,
        "layout": "horizontal",
        "actions": ["idle", "walk", "attack", "skill_hit"],
    }
    out_json.write_text(json.dumps(meta, indent=2), encoding="utf-8")
    print(f"sheet -> {out_sheet} ({strip.shape[1]}x{strip.shape[0]}), gif -> {out_gif}")


def main() -> None:
    p = argparse.ArgumentParser(description="Slice 2x2 sprite sheet into 128x32 PNG strip + GIF preview.")
    p.add_argument("input", type=Path)
    p.add_argument("--out-sheet", type=Path, required=True)
    p.add_argument("--out-gif", type=Path, required=True)
    p.add_argument("--out-json", type=Path, required=True)
    p.add_argument("--size", type=int, default=32)
    p.add_argument("--rows", type=int, default=2)
    p.add_argument("--cols", type=int, default=2)
    p.add_argument("--fps", type=int, default=6)
    p.add_argument("--colors", type=int, default=24)
    p.add_argument("--bg-tol", type=int, default=55)
    args = p.parse_args()
    build_animated_strip(
        input_path=args.input,
        out_sheet=args.out_sheet,
        out_gif=args.out_gif,
        out_json=args.out_json,
        size=args.size,
        rows=args.rows,
        cols=args.cols,
        fps=args.fps,
        colors=args.colors,
        bg_tol=args.bg_tol,
    )


if __name__ == "__main__":
    main()
