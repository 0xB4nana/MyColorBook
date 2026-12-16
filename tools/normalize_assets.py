#!/usr/bin/env python3
"""Asset normalization and preview pipeline for Spin of the City Lord (Pure 2D Pixel Art).

Subcommands:
  icons          Remove #FF00FF magenta background, split 2x2/1x1 grids, normalize via crisp core-mode.
  extract-front  Extract the FRONT (3rd) view from a 1x4 sheet as a clean #FF00FF reference + 48x48 sprite.
  stack          (Legacy) Pre-downsample 4-view sheet and carve slice strip via views_to_slices.py.
  catalog        Build a self-contained HTML inspection catalog for Batch 1 approved assets.
"""

from __future__ import annotations

import argparse
import base64
import json
import subprocess
import sys
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT_DIR = Path(__file__).resolve().parent.parent
VIEWS_TO_SLICES_SCRIPT = (
    ROOT_DIR / "tools" / "sprite-stacking" / "skills" / "sprite-stacking" / "scripts" / "views_to_slices.py"
)

# 32-color Fantasy Kingdom Aethel palette (Concept_B_Balance_And_Assets_Spec.md §1.2)
AETHEL_PALETTE_HEX = [
    "#231410", "#261C20", "#3D2D2B",
    "#1C4226", "#2B6333", "#358F4D", "#67B85C", "#A8DF7A",
    "#334155", "#475569", "#64748B", "#94A3B8", "#CBD5E1", "#F1F5F9",
    "#4A3520", "#6E5638", "#9A7446", "#B47B2B", "#E5B553", "#FDE047", "#FEF3C7",
    "#C7B28E", "#E5D9BC",
    "#1D4ED8", "#0284C7", "#38BDF8", "#BAE6FD",
    "#7F1D1D", "#DC2626", "#F97316", "#FB923C",
    "#7C3AED",
]


def hex_to_rgb(hex_color: str) -> tuple[int, int, int]:
    """Convert '#RRGGBB' hex string to (R, G, B) tuple."""
    h = hex_color.lstrip("#")
    if len(h) != 6:
        raise ValueError(f"Invalid hex color: {hex_color}")
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


AETHEL_PALETTE_RGB = np.array([hex_to_rgb(c) for c in AETHEL_PALETTE_HEX], dtype=np.int32)


def remove_magenta_bg(rgba: np.ndarray, tol: int = 55) -> np.ndarray:
    """Remove #FF00FF or flat border backgrounds and despill magenta edge halos."""
    h, w = rgba.shape[:2]
    out = rgba.copy()

    has_alpha = (out[..., 3] < 128).mean() > 0.05
    rgb = out[..., :3].astype(np.int16)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]

    if not has_alpha:
        corners = np.array([rgb[0, 0], rgb[0, w - 1], rgb[h - 1, 0], rgb[h - 1, w - 1]])
        bg = np.median(corners, axis=0)
        close_to_corner = np.abs(rgb - bg).max(axis=-1) <= tol
        magenta_like = (r >= 150) & (b >= 150) & (g <= 125) & (((r + b) * 0.5 - g) >= 65)
        is_bg_candidate = close_to_corner | magenta_like

        bg_mask = np.zeros((h, w), dtype=bool)
        q: deque[tuple[int, int]] = deque()

        for x in range(w):
            for y in (0, h - 1):
                if is_bg_candidate[y, x] and not bg_mask[y, x]:
                    bg_mask[y, x] = True
                    q.append((y, x))
        for y in range(1, h - 1):
            for x in (0, w - 1):
                if is_bg_candidate[y, x] and not bg_mask[y, x]:
                    bg_mask[y, x] = True
                    q.append((y, x))

        while q:
            y, x = q.popleft()
            if y > 0 and is_bg_candidate[y - 1, x] and not bg_mask[y - 1, x]:
                bg_mask[y - 1, x] = True
                q.append((y - 1, x))
            if y + 1 < h and is_bg_candidate[y + 1, x] and not bg_mask[y + 1, x]:
                bg_mask[y + 1, x] = True
                q.append((y + 1, x))
            if x > 0 and is_bg_candidate[y, x - 1] and not bg_mask[y, x - 1]:
                bg_mask[y, x - 1] = True
                q.append((y, x - 1))
            if x + 1 < w and is_bg_candidate[y, x + 1] and not bg_mask[y, x + 1]:
                bg_mask[y, x + 1] = True
                q.append((y, x + 1))

        pure_magenta = (r >= 210) & (b >= 210) & (g <= 70)
        bg_mask |= pure_magenta

        out[bg_mask, 3] = 0
        out[~bg_mask, 3] = 255
    else:
        out[..., 3] = np.where(out[..., 3] >= 128, 255, 0)

    for _ in range(2):
        alpha = out[..., 3] > 0
        padded = np.pad(alpha, 1, mode="constant", constant_values=False)
        interior = padded[:-2, 1:-1] & padded[2:, 1:-1] & padded[1:-1, :-2] & padded[1:-1, 2:]
        boundary = alpha & ~interior
        rgb = out[..., :3].astype(np.int16)
        r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
        mag_diff = (r + b) * 0.5 - g
        strong_fringe = boundary & (mag_diff >= 55) & (r > 120) & (b > 120)
        if not strong_fringe.any():
            break
        out[strong_fringe, 3] = 0

    alpha = out[..., 3] > 0
    padded = np.pad(alpha, 1, mode="constant", constant_values=False)
    interior = padded[:-2, 1:-1] & padded[2:, 1:-1] & padded[1:-1, :-2] & padded[1:-1, 2:]
    boundary = alpha & ~interior
    rgb = out[..., :3].astype(np.int16)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mag_diff = (r + b) * 0.5 - g
    mild_fringe = boundary & (mag_diff > 35) & (r > g) & (b > g)
    if mild_fringe.any():
        cap = np.clip(g + 20, 0, 255)
        out[mild_fringe, 0] = np.minimum(r[mild_fringe], cap[mild_fringe]).astype(np.uint8)
        out[mild_fringe, 2] = np.minimum(b[mild_fringe], cap[mild_fringe]).astype(np.uint8)

    out[out[..., 3] == 0, :3] = 0
    return out


def drop_tiny_specks(rgba: np.ndarray, min_ratio: float = 0.004) -> np.ndarray:
    """Remove tiny isolated foreground specks below min_ratio of total opaque pixels."""
    solid = rgba[..., 3] > 0
    total = int(solid.sum())
    if total == 0:
        return rgba
    h, w = solid.shape
    min_pixels = max(6, int(total * min_ratio))
    seen = np.zeros_like(solid)
    out = rgba.copy()

    for y0, x0 in zip(*np.nonzero(solid)):
        if seen[y0, x0]:
            continue
        stack = [(int(y0), int(x0))]
        seen[y0, x0] = True
        comp: list[tuple[int, int]] = []
        while stack:
            y, x = stack.pop()
            comp.append((y, x))
            if y > 0 and solid[y - 1, x] and not seen[y - 1, x]:
                seen[y - 1, x] = True
                stack.append((y - 1, x))
            if y + 1 < h and solid[y + 1, x] and not seen[y + 1, x]:
                seen[y + 1, x] = True
                stack.append((y + 1, x))
            if x > 0 and solid[y, x - 1] and not seen[y, x - 1]:
                seen[y, x - 1] = True
                stack.append((y, x - 1))
            if x + 1 < w and solid[y, x + 1] and not seen[y, x + 1]:
                seen[y, x + 1] = True
                stack.append((y, x + 1))
        if len(comp) < min_pixels:
            for cy, cx in comp:
                out[cy, cx] = (0, 0, 0, 0)
    return out


def apply_palette(rgba: np.ndarray, mode: str = "none", colors: int = 24) -> np.ndarray:
    """Quantize opaque pixels using 'none', 'adaptive', or 'aethel' 32-color palette."""
    if mode == "none":
        return rgba
    out = rgba.copy()
    mask = out[..., 3] > 0
    if not mask.any():
        return out

    if mode == "aethel":
        pts = out[mask, :3].astype(np.int32)
        diff = pts[:, None, :] - AETHEL_PALETTE_RGB[None, :, :]
        weights = np.array([2, 4, 3], dtype=np.int32)
        dist = (diff * diff * weights[None, None, :]).sum(axis=-1)
        nearest_idx = np.argmin(dist, axis=1)
        out[mask, :3] = AETHEL_PALETTE_RGB[nearest_idx].astype(np.uint8)
        return out

    if mode == "adaptive":
        ys, xs = np.nonzero(mask)
        sample_rgb = out[ys, xs, :3]
        strip = Image.fromarray(sample_rgb[None, :, :])
        quant = strip.quantize(colors=max(2, colors), method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
        mapped = np.array(quant.convert("RGB"), dtype=np.uint8)[0]
        out[ys, xs, :3] = mapped
        return out

    raise ValueError(f"Unknown palette mode: {mode}")


def crop_tight(rgba: np.ndarray) -> np.ndarray:
    """Crop RGBA array to tight opaque bounding box."""
    ys, xs = np.nonzero(rgba[..., 3] > 0)
    if len(ys) == 0:
        return rgba
    return rgba[int(ys.min()) : int(ys.max()) + 1, int(xs.min()) : int(xs.max()) + 1].copy()


def downsample_pixel_crisp(rgba: np.ndarray, target_w: int, target_h: int, colors: int = 24) -> np.ndarray:
    """Quantize high-res crop first, then sample inner 60% cell core mode RGB for razor-sharp pixel art."""
    src_h, src_w = rgba.shape[:2]
    tw = max(1, int(target_w))
    th = max(1, int(target_h))

    # Quantize high-res opaque pixels BEFORE downsampling so blurry anti-aliased edge colors collapse
    quant_src = apply_palette(rgba, mode="adaptive", colors=max(8, colors))
    alpha = quant_src[..., 3] > 0
    rgb = quant_src[..., :3].astype(np.uint32)
    packed = (rgb[..., 0] << 16) | (rgb[..., 1] << 8) | rgb[..., 2]

    out = np.zeros((th, tw, 4), dtype=np.uint8)
    for ty in range(th):
        sy0 = int(np.floor(ty * src_h / th))
        sy1 = max(sy0 + 1, int(np.ceil((ty + 1) * src_h / th)))
        sh = sy1 - sy0
        cy0 = sy0 + int(sh * 0.20)
        cy1 = max(cy0 + 1, sy1 - int(sh * 0.20))

        for tx in range(tw):
            sx0 = int(np.floor(tx * src_w / tw))
            sx1 = max(sx0 + 1, int(np.ceil((tx + 1) * src_w / tw)))
            cell_a = alpha[sy0:sy1, sx0:sx1]
            if float(cell_a.mean()) < 0.42:
                continue

            sw = sx1 - sx0
            cx0 = sx0 + int(sw * 0.20)
            cx1 = max(cx0 + 1, sx1 - int(sw * 0.20))
            core_a = alpha[cy0:cy1, cx0:cx1]

            if core_a.any():
                vals = packed[cy0:cy1, cx0:cx1][core_a]
            else:
                vals = packed[sy0:sy1, sx0:sx1][cell_a]

            uniq, counts = np.unique(vals, return_counts=True)
            best = int(uniq[int(np.argmax(counts))])
            out[ty, tx, 0] = (best >> 16) & 0xFF
            out[ty, tx, 1] = (best >> 8) & 0xFF
            out[ty, tx, 2] = best & 0xFF
            out[ty, tx, 3] = 255

    return out


def normalize_sprite(
    rgba: np.ndarray,
    size: int = 32,
    outline: int = 1,
    outline_color: tuple[int, int, int] = (35, 20, 16),
    palette: str = "adaptive",
    colors: int = 24,
) -> np.ndarray:
    """Crop, proportionally downsample via crisp core-mode sampling, apply palette, and add 1px outline."""
    cleaned = drop_tiny_specks(rgba)
    ys, xs = np.nonzero(cleaned[..., 3] > 0)
    canvas = np.zeros((size, size, 4), dtype=np.uint8)
    if len(ys) == 0:
        return canvas

    crop = crop_tight(cleaned)
    inner = max(4, size - 2 * outline)
    ch, cw = crop.shape[:2]
    scale = min(inner / cw, inner / ch)
    nw = max(1, int(round(cw * scale)))
    nh = max(1, int(round(ch * scale)))

    sprite_part = downsample_pixel_crisp(crop, nw, nh, colors=colors)
    ox = (size - nw) // 2
    oy = (size - nh) // 2
    canvas[oy : oy + nh, ox : ox + nw] = sprite_part

    if palette == "aethel":
        canvas = apply_palette(canvas, mode="aethel", colors=colors)

    if outline > 0:
        for _ in range(outline):
            solid_mask = canvas[..., 3] > 0
            p = np.pad(solid_mask, 1, mode="constant", constant_values=False)
            neighbor_solid = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
            edge = (~solid_mask) & neighbor_solid
            canvas[edge, :3] = outline_color
            canvas[edge, 3] = 255

    return canvas


def split_4views(rgba: np.ndarray) -> list[np.ndarray]:
    """Locate 4 horizontal views [top, side, front, back] from left to right and crop tightly."""
    cleaned = drop_tiny_specks(rgba)
    solid = cleaned[..., 3] > 0
    col_counts = solid.sum(axis=0)
    w = cleaned.shape[1]

    spans: list[tuple[int, int]] = []
    in_span = False
    start = 0
    for x in range(w):
        if col_counts[x] > 0 and not in_span:
            in_span = True
            start = x
        elif col_counts[x] == 0 and in_span:
            in_span = False
            spans.append((start, x))
    if in_span:
        spans.append((start, w))

    merged: list[tuple[int, int]] = []
    for s, e in spans:
        if merged and s - merged[-1][1] < 6:
            merged[-1] = (merged[-1][0], e)
        else:
            merged.append((s, e))

    if len(merged) >= 4:
        largest4 = sorted(merged, key=lambda sp: sp[1] - sp[0], reverse=True)[:4]
        largest4.sort(key=lambda sp: sp[0])
        return [crop_tight(cleaned[:, s:e]) for s, e in largest4]

    q = w // 4
    return [crop_tight(cleaned[:, i * q : (i + 1) * q]) for i in range(4)]


def find_grid_seams(alpha: np.ndarray) -> tuple[int, int]:
    """Find cleanest horizontal & vertical valley seams near the center of a 2x2 sheet."""
    h, w = alpha.shape
    solid = alpha > 0

    row_counts = solid.sum(axis=1)
    y_lo, y_hi = int(h * 0.35), int(h * 0.65)
    y_candidates = np.where(row_counts[y_lo:y_hi] == row_counts[y_lo:y_hi].min())[0] + y_lo
    mid_y = int(y_candidates[len(y_candidates) // 2])

    col_counts = solid.sum(axis=0)
    x_lo, x_hi = int(w * 0.35), int(w * 0.65)
    x_candidates = np.where(col_counts[x_lo:x_hi] == col_counts[x_lo:x_hi].min())[0] + x_lo
    mid_x = int(x_candidates[len(x_candidates) // 2])

    return mid_x, mid_y


def build_icon_sheet_preview(icons: list[tuple[str, np.ndarray]], scale: int = 3) -> Image.Image:
    """Create a horizontal inspection strip of cut sprites at integer scale."""
    if not icons:
        return Image.new("RGBA", (64, 64), (20, 18, 24, 255))
    max_s = max(arr.shape[0] for _, arr in icons)
    tile = max_s * scale
    pad = 12
    label_h = 20
    w = pad + len(icons) * (tile + pad)
    h = pad + tile + label_h + pad
    img = Image.new("RGBA", (w, h), (26, 22, 28, 255))
    draw = ImageDraw.Draw(img)
    for idx, (name, arr) in enumerate(icons):
        x = pad + idx * (tile + pad)
        y = pad
        s = arr.shape[0] * scale
        draw.rectangle([x - 2, y - 2, x + tile + 1, y + tile + 1], fill=(43, 99, 51, 255), outline=(140, 112, 70, 255))
        scaled = Image.fromarray(arr).resize((s, s), Image.Resampling.NEAREST)
        img.alpha_composite(scaled, (x + (tile - s) // 2, y + (tile - s) // 2))
        draw.text((x, y + tile + 4), name[:18], fill=(244, 237, 226, 255))
    return img


def cmd_icons(args: argparse.Namespace) -> None:
    src = np.array(Image.open(args.input).convert("RGBA"))
    cleaned = remove_magenta_bg(src, tol=args.bg_tol)

    if args.grid == "2x2":
        mx, my = find_grid_seams(cleaned[..., 3])
        cells = [
            cleaned[0:my, 0:mx],
            cleaned[0:my, mx:],
            cleaned[my:, 0:mx],
            cleaned[my:, mx:],
        ]
    elif args.grid == "1x1":
        cells = [cleaned]
    else:
        raise ValueError(f"Unsupported grid: {args.grid}")

    names = args.names or [f"icon_{i + 1}" for i in range(len(cells))]
    if len(names) < len(cells):
        names = list(names) + [f"icon_{i + 1}" for i in range(len(names), len(cells))]

    sizes = args.sizes or [args.size] * len(cells)
    if len(sizes) < len(cells):
        sizes = list(sizes) + [sizes[-1]] * (len(cells) - len(sizes))

    out_dirs = args.out_dirs or [args.out_dir] * len(cells)
    if len(out_dirs) < len(cells):
        out_dirs = list(out_dirs) + [out_dirs[-1]] * (len(cells) - len(out_dirs))

    outline_rgb = hex_to_rgb(args.outline_color)
    saved: list[tuple[str, np.ndarray]] = []
    for name, cell, target_size, dest_dir in zip(names, cells, sizes, out_dirs):
        dest_path = Path(dest_dir)
        dest_path.mkdir(parents=True, exist_ok=True)
        norm = normalize_sprite(
            cell,
            size=target_size,
            outline=args.outline,
            outline_color=outline_rgb,
            palette=args.palette,
            colors=args.colors,
        )
        out_path = dest_path / f"{name}.png"
        Image.fromarray(norm).save(out_path)
        saved.append((name, norm))
        print(f"sprite -> {out_path} ({target_size}x{target_size})")

    preview_dir = Path(args.preview_dir or args.out_dir)
    preview_dir.mkdir(parents=True, exist_ok=True)
    preview = build_icon_sheet_preview(saved, scale=3)
    preview_path = preview_dir / f"{args.preview_name}.png"
    preview.save(preview_path)
    print(f"preview -> {preview_path}")


def cmd_extract_front(args: argparse.Namespace) -> None:
    """Extract FRONT (3rd) view from a 1x4 sheet into a #FF00FF reference image + normalized sprite."""
    src = np.array(Image.open(args.input).convert("RGBA"))
    cleaned = remove_magenta_bg(src, tol=args.bg_tol)
    views = split_4views(cleaned)
    front = views[args.view_index]

    if args.ref_out:
        fh, fw = front.shape[:2]
        pad = 24
        ref_canvas = np.zeros((fh + pad * 2, fw + pad * 2, 4), dtype=np.uint8)
        ref_canvas[..., :3] = (255, 0, 255)
        ref_canvas[..., 3] = 255
        mask = front[..., 3] > 0
        sub = ref_canvas[pad : pad + fh, pad : pad + fw]
        sub[mask] = front[mask]
        args.ref_out.parent.mkdir(parents=True, exist_ok=True)
        Image.fromarray(ref_canvas).save(args.ref_out)
        print(f"ref -> {args.ref_out} ({fw + pad * 2}x{fh + pad * 2})")

    if args.sprite_out:
        outline_rgb = hex_to_rgb(args.outline_color)
        norm = normalize_sprite(
            front,
            size=args.size,
            outline=args.outline,
            outline_color=outline_rgb,
            palette=args.palette,
            colors=args.colors,
        )
        args.sprite_out.parent.mkdir(parents=True, exist_ok=True)
        Image.fromarray(norm).save(args.sprite_out)
        print(f"sprite -> {args.sprite_out} ({args.size}x{args.size})")


def file_to_data_uri(path: Path) -> str:
    if not path.exists():
        return ""
    data = base64.b64encode(path.read_bytes()).decode("ascii")
    return f"data:image/png;base64,{data}"


def cmd_catalog(args: argparse.Namespace) -> None:
    """Build an interactive inspection catalog of all Batch 1 assets in approved_assets/aethel."""
    asset_root = Path(args.assets_dir)
    out_path = Path(args.out)
    out_path.parent.mkdir(parents=True, exist_ok=True)

    categories = [
        ("towers", "Trụ Thủ Thành (48×48 px)", "#f59e0b", 2),
        ("env", "Thành Trì & Cổng Xâm Lược (64×64 / 48×48)", "#a855f7", 2),
        ("heroes", "Hero & Lính Doanh Trại (32×32 px)", "#38bdf8", 2),
        ("enemies", "Quái Vật Đợt 1 (32×32 px)", "#ef4444", 2),
        ("symbols", "Symbol Máy Quay 5×5 (32×32 px)", "#22c55e", 2),
        ("gems", "Ngọc Thuộc Tính (32×32 px)", "#ec4899", 2),
    ]

    sections_html = []
    total_count = 0
    for folder, title, color, scale in categories:
        fdir = asset_root / folder
        if not fdir.exists():
            continue
        files = sorted(p for p in fdir.glob("*.png") if "preview" not in p.name)
        total_count += len(files)
        cards = []
        for f in files:
            with Image.open(f) as im:
                w, h = im.size
            uri = file_to_data_uri(f)
            bg_cls = "slot-bg" if folder in ("symbols", "gems") else "grass-bg"
            cards.append(f"""
              <div class="item">
                <div class="stage {bg_cls}">
                  <img class="px" src="{uri}" width="{w * scale}" height="{h * scale}" alt="{f.stem}" />
                  <img class="px" src="{uri}" width="{w}" height="{h}" title="1× gốc ({w}×{h})" alt="{f.stem} 1x" />
                </div>
                <div class="name">{f.name}</div>
                <div class="dim">{w}×{h} px</div>
              </div>
            """)
        sections_html.append(f"""
          <section class="group">
            <h2><span class="dot" style="background:{color}"></span>{title} ({len(files)})</h2>
            <div class="grid">{''.join(cards)}</div>
          </section>
        """)

    html_text = f"""<!DOCTYPE html>
<html lang="vi">
<head>
  <meta charset="UTF-8" />
  <title>Batch 1 Assets — Vương Quốc Aethel (Style 1 Crisp Pixel Art)</title>
  <style>
    body {{ margin:0; padding:20px; background:#0f1117; color:#f1f5f9; font-family:system-ui,sans-serif; }}
    .wrap {{ max-width:1320px; margin:0 auto; }}
    header {{ display:flex; justify-content:space-between; align-items:center; padding:14px 18px; background:#181c26; border:1px solid #3a4258; border-radius:12px; margin-bottom:16px; }}
    h1 {{ margin:0; font-size:18px; }}
    .sub {{ color:#94a3b8; font-size:13px; margin-top:3px; }}
    .group {{ background:#181c26; border:1px solid #3a4258; border-radius:12px; padding:14px 16px; margin-bottom:14px; }}
    h2 {{ margin:0 0 12px; font-size:15px; display:flex; align-items:center; gap:8px; }}
    .dot {{ width:10px; height:10px; border-radius:999px; display:inline-block; }}
    .grid {{ display:grid; grid-template-columns:repeat(auto-fill, minmax(185px, 1fr)); gap:10px; }}
    .item {{ background:#12151d; border:1px solid #2e3446; border-radius:8px; padding:10px; display:flex; flex-direction:column; align-items:center; gap:6px; }}
    .stage {{ width:100%; min-height:112px; border-radius:6px; display:flex; align-items:flex-end; justify-content:center; gap:8px; padding:10px; }}
    .grass-bg {{ background:radial-gradient(circle at 50% 60%, #358f4d 0%, #2b6333 70%, #1c4226 100%); border:1px solid #4e7d4b; }}
    .slot-bg {{ background:#2c231c; border:2px solid #6e5638; }}
    img.px {{ image-rendering:pixelated; image-rendering:crisp-edges; }}
    .name {{ font:11px ui-monospace,monospace; color:#fde68a; text-align:center; word-break:break-all; }}
    .dim {{ font:10px ui-monospace,monospace; color:#94a3b8; }}
  </style>
</head>
<body>
<div class="wrap">
  <header>
    <div>
      <h1>Batch 1 Approved Assets — Vương Quốc Aethel (Style 1 · Core-Mode Crisp 2D Pixel Art)</h1>
      <div class="sub">Tổng cộng <strong>{total_count}</strong> sprites cắt chuẩn nền trong suốt, viền 1px <code>#231410</code>, hiển thị cạnh nhau ở 2× và 1× gốc.</div>
    </div>
    <button onclick="document.querySelectorAll('.stage').forEach(s=>s.classList.toggle('checker'))" style="cursor:pointer;padding:6px 12px;border-radius:6px;border:1px solid #475569;background:#262c3b;color:#f1f5f9;font-weight:600;">Toggle Nền</button>
  </header>
  {''.join(sections_html)}
</div>
</body>
</html>
"""
    out_path.write_text(html_text, encoding="utf-8")
    print(f"catalog -> {out_path} ({total_count} assets)")


def main() -> None:
    p = argparse.ArgumentParser(description="Asset normalization pipeline for Spin of the City Lord.")
    sub = p.add_subparsers(dest="cmd", required=True)

    pi = sub.add_parser("icons", help="Cut and normalize 2x2 or 1x1 sprites via crisp core-mode downsampling.")
    pi.add_argument("input", type=Path)
    pi.add_argument("--out-dir", type=Path, required=True)
    pi.add_argument("--out-dirs", nargs="+", default=None)
    pi.add_argument("--names", nargs="+", default=None)
    pi.add_argument("--grid", choices=["2x2", "1x1"], default="2x2")
    pi.add_argument("--size", type=int, default=32)
    pi.add_argument("--sizes", nargs="+", type=int, default=None)
    pi.add_argument("--outline", type=int, default=1)
    pi.add_argument("--outline-color", default="#231410")
    pi.add_argument("--palette", choices=["none", "adaptive", "aethel"], default="adaptive")
    pi.add_argument("--colors", type=int, default=24)
    pi.add_argument("--bg-tol", type=int, default=55)
    pi.add_argument("--preview-dir", type=Path, default=None)
    pi.add_argument("--preview-name", default="sheet_preview")

    pe = sub.add_parser("extract-front", help="Extract FRONT view from 1x4 sheet as #FF00FF ref + normalized sprite.")
    pe.add_argument("input", type=Path)
    pe.add_argument("--view-index", type=int, default=2)
    pe.add_argument("--ref-out", type=Path, default=None)
    pe.add_argument("--sprite-out", type=Path, default=None)
    pe.add_argument("--size", type=int, default=48)
    pe.add_argument("--outline", type=int, default=1)
    pe.add_argument("--outline-color", default="#231410")
    pe.add_argument("--palette", choices=["none", "adaptive", "aethel"], default="adaptive")
    pe.add_argument("--colors", type=int, default=24)
    pe.add_argument("--bg-tol", type=int, default=55)

    pc = sub.add_parser("catalog", help="Build Batch 1 inspection HTML catalog.")
    pc.add_argument("--assets-dir", type=Path, default=Path("approved_assets/aethel"))
    pc.add_argument("--out", type=Path, default=Path("approved_assets/batch1_preview.html"))

    args = p.parse_args()
    if args.cmd == "icons":
        cmd_icons(args)
    elif args.cmd == "extract-front":
        cmd_extract_front(args)
    elif args.cmd == "catalog":
        cmd_catalog(args)


if __name__ == "__main__":
    main()
