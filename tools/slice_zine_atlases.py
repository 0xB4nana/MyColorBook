"""
Slice the Indie-Zine Crayon sprite atlases into clean transparent PNGs under godot/assets_zine/.
Uses border-connected flood-fill chroma-keying + edge despill so interior white/cream fills are 100% preserved.
Also generates 4x-supersampled hand-inked crayon PNGs for atlas_symbols_1 (s01..s20) if that atlas is absent.
"""
import math
import os
import random
from collections import deque
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW_DIR = os.path.join(ROOT, "raw_assets", "zine_atlases")
OUT_BASE = os.path.join(ROOT, "godot", "assets_zine")

ATLAS_SPECS = [
    {
        "file": "atlas_towers_12.jpg",
        "cols": 4,
        "rows": 3,
        "out_dir": "towers",
        "size": (128, 160),
        "anchor": "bottom",
        "names": [
            "t01_red", "t02_yellow", "t03_sky_blue", "t04_black",
            "t05_white", "t06_orange", "t07_green", "t08_purple",
            "t09_brown", "t10_turquoise", "t11_magenta", "t12_prism",
        ],
    },
    {
        "file": "atlas_barracks_citadel.jpg",
        "cols": 4,
        "rows": 2,
        "out_dir": "barracks",
        "size": (128, 128),
        "anchor": "bottom",
        "names": [
            "b01_infantry", "b02_archery", "b03_stable", "b04_sanctuary",
            "b05_arcane", "b06_siege", "citadel_keep", "collector_house",
        ],
    },
    {
        "file": "atlas_units_and_monsters.jpg",
        "cols": 4,
        "rows": 4,
        "out_dir": "units",
        "size": (128, 128),
        "anchor": "bottom",
        "names": [
            "ari", "nami", "unit_b01", "unit_b02",
            "unit_b03", "unit_b04", "unit_b05", "unit_b06",
            "unit_collector", "e01_bug", "e02_frog", "e03_bird",
            "e04_cat_mage", "e05_hippo", "e06_thief", "boss_ink_tyrant",
        ],
    },
    {
        "file": "atlas_env_bw_props.jpg",
        "cols": 4,
        "rows": 2,
        "out_dir": "env",
        "size": (128, 128),
        "anchor": "bottom",
        "names": [
            "prop_pine_1", "prop_pine_2", "prop_rock", "prop_bridge",
            "wall_seg", "wall_breach", "prop_pillar", "prop_bush",
        ],
    },
    {
        "file": "atlas_symbols_1.jpg",
        "cols": 5,
        "rows": 4,
        "out_dir": "symbols",
        "size": (96, 96),
        "anchor": "center",
        "names": [
            "s01_red", "s02_yellow", "s03_sky_blue", "s04_black", "s05_white",
            "s06_orange", "s07_green", "s08_purple", "s09_brown", "s10_turquoise",
            "s11_magenta", "s12_prism", "s13_painter", "s14_palette", "s15_key",
            "s16_lockbox", "s17_dog", "s18_trowel", "s19_sketchbook", "s20_seed",
        ],
    },
    {
        "file": "atlas_symbols_2.jpg",
        "cols": 5,
        "rows": 4,
        "out_dir": "symbols",
        "size": (96, 96),
        "anchor": "center",
        "names": [
            "s21_crayon_box", "s22_lamp", "s23_satchel", "s24_bucket", "s25_pouch",
            "s26_soap", "s27_eraser", "s28_roller", "s29_magpie", "s30_goldfish",
            "s31_milk", "s32_bee", "s33_oyster", "s34_flute", "s35_wand",
            "s36_crystal_prism", "s37_builder", "s38_researcher", "s39_blueprint", "s40_color_die",
        ],
    },
    {
        "file": "atlas_symbols_3.jpg",
        "cols": 4,
        "rows": 3,
        "out_dir": "symbols",
        "size": (96, 96),
        "anchor": "center",
        "names": [
            "s41_blank_paper", "s42_cat", "s43_paint_chest", "tok_flower",
            "sym_tower_c", "sym_tower_u", "sym_tower_r", "sym_tower_rainbow",
            "sym_barracks_u", "sym_barracks_r", "tok_bubble", "ui_heart_crayon",
        ],
    },
    {
        "file": "atlas_ui_storybook.jpg",
        "cols": 4,
        "rows": 2,
        "out_dir": "ui",
        "size": (96, 96),
        "anchor": "center",
        "names": [
            "ink_red", "ink_yellow", "ink_blue", "ink_black",
            "ink_white", "ui_heart", "ui_tax_scroll", "ui_wave_ribbon",
        ],
        "size_overrides": {
            "ui_wave_ribbon": (256, 96),
        },
    },
    {
        "file": "atlas_fortress_walls.jpg",
        "cols": 2,
        "rows": 2,
        "out_dir": "env",
        "size": (224, 196),
        "anchor": "center",
        "tight_crop": True,
        "no_interior_clean": True,
        "names": ["wall_nw", "wall_ne", "wall_sw_gate", "wall_se"],
    },
    {
        "file": "atlas_extra_inks_and_ui.jpg",
        "cols": 4,
        "rows": 2,
        "out_dir": "ui",
        "size": (96, 96),
        "anchor": "center",
        "no_interior_clean": True,
        "names": [
            "ink_orange", "ink_green", "ink_purple", "ink_brown",
            "ink_turquoise", "ink_magenta", "ink_prism", "ui_spin_btn",
        ],
        "size_overrides": {
            "ui_spin_btn": (220, 68),
        },
    },
]

INK = (26, 22, 20, 255)
CREAM = (252, 249, 242, 255)


def _is_chroma_bg(r: int, g: int, b: int, bg_ref: tuple[int, int, int]) -> bool:
    dr = r - bg_ref[0]
    dg = g - bg_ref[1]
    db = b - bg_ref[2]
    dist_sq = dr * dr + dg * dg + db * db
    is_pure_magenta = (r > 180 and b > 180 and g < 92)
    return dist_sq < 58 * 58 or (is_pure_magenta and dist_sq < 110 * 110)


def _sample_corner_bg(px, w: int, h: int) -> tuple[int, int, int]:
    samples = []
    for x, y in [(1, 1), (w - 2, 1), (1, h - 2), (w - 2, h - 2), (w // 2, 1), (1, h // 2)]:
        r, g, b, _ = px[x, y]
        samples.append((r, g, b))
    samples.sort(key=lambda c: c[0] + c[2] - c[1] * 2, reverse=True)
    return samples[0]


def chroma_clean_cell(cell_img: Image.Image, clean_interior: bool = False) -> Image.Image:
    img = cell_img.convert("RGBA")
    w, h = img.size
    px = img.load()
    bg_ref = _sample_corner_bg(px, w, h)

    visited = [[False] * w for _ in range(h)]
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            r, g, b, _ = px[x, y]
            if _is_chroma_bg(r, g, b, bg_ref):
                visited[y][x] = True
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if not visited[y][x]:
                r, g, b, _ = px[x, y]
                if _is_chroma_bg(r, g, b, bg_ref):
                    visited[y][x] = True
                    q.append((x, y))

    while q:
        cx, cy = q.popleft()
        px[cx, cy] = (0, 0, 0, 0)
        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
            if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx]:
                r, g, b, _ = px[nx, ny]
                if _is_chroma_bg(r, g, b, bg_ref):
                    visited[ny][nx] = True
                    q.append((nx, ny))

    # Clean interior pure-chroma pockets (e.g. open shed archways on b02_archery)
    if clean_interior:
        for y in range(h):
            for x in range(w):
                r, g, b, a = px[x, y]
                if a > 0 and r > 195 and b > 195 and g < 85:
                    px[x, y] = (0, 0, 0, 0)

    # Edge despill
    for _pass in range(2):
        to_despill = []
        for y in range(1, h - 1):
            for x in range(1, w - 1):
                r, g, b, a = px[x, y]
                if a == 0:
                    continue
                has_bg = (px[x - 1, y][3] == 0 or px[x + 1, y][3] == 0 or px[x, y - 1][3] == 0 or px[x, y + 1][3] == 0)
                if has_bg and r > 135 and b > 135 and g < min(r, b) - 35:
                    to_despill.append((x, y, r, g, b))
        for x, y, r, g, b in to_despill:
            if g < 95 and (r + b) > 310:
                px[x, y] = (0, 0, 0, 0)
            else:
                v = min(r, g, b)
                px[x, y] = (v, v, v, 215)

    bbox = img.getbbox()
    if bbox is None:
        return img
    return img.crop(bbox)


def fit_to_canvas(sprite: Image.Image, target_size: tuple[int, int], anchor: str) -> Image.Image:
    tw, th = target_size
    pad = 6
    sw, sh = sprite.size
    if sw <= 0 or sh <= 0:
        return Image.new("RGBA", target_size, (0, 0, 0, 0))
    scale = min((tw - pad * 2) / float(sw), (th - pad * 2) / float(sh))
    nw = max(1, int(round(sw * scale)))
    nh = max(1, int(round(sh * scale)))
    resized = sprite.resize((nw, nh), Image.Resampling.LANCZOS)

    out = Image.new("RGBA", target_size, (0, 0, 0, 0))
    ox = (tw - nw) // 2
    oy = (th - nh - pad) if anchor == "bottom" else ((th - nh) // 2)
    out.paste(resized, (ox, oy), resized)
    return out


# --- High-Res 4x Supersampled Procedural Zine Crayon Icons for s01..s20 fallback ---
def _crayon_fill_poly(img: Image.Image, pts: list[tuple[float, float]], fill: tuple[int, int, int], seed: int, outline_w: int = 12) -> None:
    w, h = img.size
    mask = Image.new("L", (w, h), 0)
    mdraw = ImageDraw.Draw(mask)
    mdraw.polygon(pts, fill=255)

    tex = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    tdraw = ImageDraw.Draw(tex)
    base_col = (min(255, fill[0] + 24), min(255, fill[1] + 24), min(255, fill[2] + 24), 255)
    tdraw.polygon(pts, fill=base_col)

    rng = random.Random(seed)
    for k in range(-w, w * 2, 11):
        jitter = rng.randint(-3, 3)
        shade = (max(0, fill[0] - 28), max(0, fill[1] - 28), max(0, fill[2] - 28), 140)
        tdraw.line([(k + jitter, 0), (k - 140 + jitter, h)], fill=shade, width=5)
    # Highlight stroke
    tdraw.line([(w * 0.34, h * 0.32), (w * 0.42, h * 0.46)], fill=(255, 255, 255, 130), width=12)

    img.paste(tex, (0, 0), mask)
    draw = ImageDraw.Draw(img)
    ring = pts + [pts[0]]
    draw.line(ring, fill=INK, width=outline_w, joint="curve")


def _draw_droplet(img: Image.Image, col: tuple[int, int, int], seed: int) -> None:
    pts = []
    cx, cy = 192.0, 218.0
    for i in range(36):
        ang = (i / 36.0) * math.tau
        if math.sin(ang) < 0.0:
            t = -math.sin(ang)
            rx = 108.0 * math.cos(ang) * pow(max(0.0, 1.0 - t), 0.55)
            ry = -168.0 * pow(t, 0.85)
        else:
            rx = 108.0 * math.cos(ang)
            ry = 112.0 * math.sin(ang)
        pts.append((cx + rx, cy + ry))
    _crayon_fill_poly(img, pts, col, seed, 14)


def _draw_splat(img: Image.Image, col: tuple[int, int, int], lobes: int, seed: int) -> None:
    pts = []
    cx, cy = 192.0, 192.0
    rng = random.Random(seed)
    steps = 40
    for i in range(steps):
        ang = (i / float(steps)) * math.tau
        r = 105.0 + 36.0 * math.sin(ang * lobes + seed) + rng.uniform(-8.0, 8.0)
        pts.append((cx + math.cos(ang) * r, cy + math.sin(ang) * r))
    _crayon_fill_poly(img, pts, col, seed, 13)


def generate_fallback_symbol_s01_to_s20(out_dir: str) -> list[tuple[str, Image.Image]]:
    os.makedirs(out_dir, exist_ok=True)
    generated = []
    swatch_defs = [
        ("s01_red", (225, 39, 72)),
        ("s02_yellow", (245, 196, 34)),
        ("s03_sky_blue", (34, 152, 224)),
        ("s04_black", (44, 44, 52)),
        ("s05_white", (242, 240, 234)),
    ]
    for idx, (name, col) in enumerate(swatch_defs):
        im = Image.new("RGBA", (384, 384), (0, 0, 0, 0))
        _draw_droplet(im, col, 100 + idx)
        out = im.resize((96, 96), Image.Resampling.LANCZOS)
        out.save(os.path.join(out_dir, f"{name}.png"), "PNG")
        generated.append((name, out))

    splat_defs = [
        ("s06_orange", (249, 115, 22), 5),
        ("s07_green", (34, 168, 72), 6),
        ("s08_purple", (147, 51, 234), 7),
        ("s09_brown", (152, 74, 24), 5),
        ("s10_turquoise", (20, 164, 152), 6),
        ("s11_magenta", (217, 38, 114), 8),
    ]
    for idx, (name, col, lobes) in enumerate(splat_defs):
        im = Image.new("RGBA", (384, 384), (0, 0, 0, 0))
        _draw_splat(im, col, lobes, 200 + idx)
        out = im.resize((96, 96), Image.Resampling.LANCZOS)
        out.save(os.path.join(out_dir, f"{name}.png"), "PNG")
        generated.append((name, out))

    # s12_prism
    im = Image.new("RGBA", (384, 384), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    gem = [(192, 34), (318, 128), (274, 336), (110, 336), (66, 128)]
    _crayon_fill_poly(im, gem, (240, 110, 185), 312, 13)
    d.polygon([(192, 34), (240, 140), (144, 140)], fill=(250, 204, 21, 230), outline=INK)
    d.polygon([(144, 140), (240, 140), (192, 336)], fill=(56, 189, 248, 220), outline=INK)
    d.line(gem + [gem[0]], fill=INK, width=13)
    out = im.resize((96, 96), Image.Resampling.LANCZOS)
    out.save(os.path.join(out_dir, "s12_prism.png"), "PNG")
    generated.append(("s12_prism", out))

    # s13_painter (beret + brush)
    im = Image.new("RGBA", (384, 384), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    _crayon_fill_poly(im, [(120, 225), (264, 225), (284, 352), (100, 352)], (236, 72, 72), 401, 13)
    d.ellipse([118, 86, 266, 234], fill=CREAM, outline=INK, width=13)
    _crayon_fill_poly(im, [(92, 110), (210, 44), (286, 86), (260, 124), (110, 130)], (37, 99, 235), 402, 12)
    d.ellipse([156, 146, 174, 166], fill=INK)
    d.ellipse([212, 146, 230, 166], fill=INK)
    d.line([(295, 326), (336, 142)], fill=(146, 64, 14), width=16)
    d.polygon([(322, 148), (350, 102), (354, 160)], fill=(250, 204, 21), outline=INK)
    out = im.resize((96, 96), Image.Resampling.LANCZOS)
    out.save(os.path.join(out_dir, "s13_painter.png"), "PNG")
    generated.append(("s13_painter", out))

    # s14_palette
    im = Image.new("RGBA", (384, 384), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    pal_pts = [(192 + 135 * math.cos(a), 192 + 108 * math.sin(a)) for a in [i * math.tau / 24 for i in range(24)]]
    _crayon_fill_poly(im, pal_pts, (217, 159, 98), 414, 13)
    d.ellipse([226, 204, 266, 240], fill=(0, 0, 0, 0), outline=INK, width=11)
    for px, py, pc in [(120, 164, (225, 29, 72)), (168, 122, (234, 179, 8)), (238, 126, (2, 132, 199)), (128, 234, (22, 163, 74))]:
        d.ellipse([px - 22, py - 22, px + 22, py + 22], fill=pc, outline=INK, width=9)
    out = im.resize((96, 96), Image.Resampling.LANCZOS)
    out.save(os.path.join(out_dir, "s14_palette.png"), "PNG")
    generated.append(("s14_palette", out))

    # s15_key
    im = Image.new("RGBA", (384, 384), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([64, 134, 184, 254], fill=(250, 204, 21), outline=INK, width=13)
    d.ellipse([102, 172, 146, 216], fill=(0, 0, 0, 0), outline=INK, width=10)
    d.rectangle([176, 178, 330, 212], fill=(250, 204, 21), outline=INK, width=12)
    d.rectangle([266, 210, 292, 262], fill=(250, 204, 21), outline=INK, width=11)
    d.rectangle([302, 210, 328, 248], fill=(250, 204, 21), outline=INK, width=11)
    out = im.resize((96, 96), Image.Resampling.LANCZOS)
    out.save(os.path.join(out_dir, "s15_key.png"), "PNG")
    generated.append(("s15_key", out))

    # s16_lockbox
    im = Image.new("RGBA", (384, 384), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    _crayon_fill_poly(im, [(68, 126), (316, 126), (316, 316), (68, 316)], (180, 114, 62), 416, 13)
    d.line([(68, 186), (316, 186)], fill=INK, width=13)
    d.rectangle([162, 158, 222, 232], fill=(250, 204, 21), outline=INK, width=11)
    d.ellipse([182, 182, 202, 202], fill=INK)
    out = im.resize((96, 96), Image.Resampling.LANCZOS)
    out.save(os.path.join(out_dir, "s16_lockbox.png"), "PNG")
    generated.append(("s16_lockbox", out))

    # s17_dog
    im = Image.new("RGBA", (384, 384), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    _crayon_fill_poly(im, [(106, 114), (278, 114), (294, 272), (90, 272)], (218, 168, 110), 417, 13)
    _crayon_fill_poly(im, [(76, 118), (126, 92), (114, 210), (66, 186)], (120, 72, 42), 418, 12)
    _crayon_fill_poly(im, [(258, 92), (308, 118), (318, 186), (270, 210)], (120, 72, 42), 419, 12)
    d.ellipse([142, 158, 168, 184], fill=INK)
    d.ellipse([216, 158, 242, 184], fill=INK)
    d.ellipse([172, 204, 212, 232], fill=INK)
    _crayon_fill_poly(im, [(126, 266), (258, 266), (266, 304), (118, 304)], (2, 132, 199), 420, 11)
    out = im.resize((96, 96), Image.Resampling.LANCZOS)
    out.save(os.path.join(out_dir, "s17_dog.png"), "PNG")
    generated.append(("s17_dog", out))

    # s18_trowel
    im = Image.new("RGBA", (384, 384), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    _crayon_fill_poly(im, [(84, 216), (218, 94), (296, 182), (156, 262)], (188, 196, 206), 421, 13)
    d.line([(240, 194), (318, 294)], fill=(146, 64, 14), width=22)
    d.line([(240, 194), (318, 294)], fill=INK, width=5)
    out = im.resize((96, 96), Image.Resampling.LANCZOS)
    out.save(os.path.join(out_dir, "s18_trowel.png"), "PNG")
    generated.append(("s18_trowel", out))

    # s19_sketchbook
    im = Image.new("RGBA", (384, 384), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    _crayon_fill_poly(im, [(58, 96), (192, 116), (192, 304), (58, 282)], (250, 247, 238), 422, 13)
    _crayon_fill_poly(im, [(192, 116), (326, 96), (326, 282), (192, 304)], (250, 247, 238), 423, 13)
    d.line([(92, 162), (160, 174)], fill=(225, 29, 72), width=10)
    d.line([(92, 206), (158, 216)], fill=(2, 132, 199), width=10)
    d.ellipse([230, 156, 292, 218], fill=(250, 204, 21), outline=INK, width=9)
    out = im.resize((96, 96), Image.Resampling.LANCZOS)
    out.save(os.path.join(out_dir, "s19_sketchbook.png"), "PNG")
    generated.append(("s19_sketchbook", out))

    # s20_seed
    im = Image.new("RGBA", (384, 384), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    _crayon_fill_poly(im, [(192, 164), (274, 250), (240, 332), (144, 332), (110, 250)], (168, 108, 62), 424, 13)
    _crayon_fill_poly(im, [(192, 164), (118, 92), (162, 68), (192, 132)], (34, 197, 94), 425, 11)
    _crayon_fill_poly(im, [(192, 164), (266, 92), (222, 68), (192, 132)], (34, 197, 94), 426, 11)
    out = im.resize((96, 96), Image.Resampling.LANCZOS)
    out.save(os.path.join(out_dir, "s20_seed.png"), "PNG")
    generated.append(("s20_seed", out))

    return generated


def generate_paper_grain(out_dir: str) -> None:
    os.makedirs(out_dir, exist_ok=True)
    w, h = 256, 256
    img = Image.new("RGBA", (w, h), (255, 254, 249, 255))
    px = img.load()
    rng = random.Random(7742)
    for y in range(h):
        for x in range(w):
            # Subtle warm paper fiber tooth
            n = rng.randint(-6, 4)
            fiber = -3 if ((x + y * 2) % 19 == 0 and rng.random() < 0.35) else 0
            delta = n + fiber
            px[x, y] = (
                max(235, min(255, 254 + delta)),
                max(232, min(255, 252 + delta)),
                max(224, min(255, 245 + delta)),
                255,
            )
    img.save(os.path.join(out_dir, "paper_grain.png"), "PNG")


def _draw_ink_pot(fill: tuple[int, int, int], seed: int) -> Image.Image:
    im = Image.new("RGBA", (384, 384), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Cork & glass neck
    _crayon_fill_poly(im, [(150, 56), (234, 56), (226, 108), (158, 108)], (196, 148, 96), seed, 12)
    d.rectangle([136, 104, 248, 134], fill=(238, 244, 248, 255), outline=INK, width=12)
    # Glass bottle body
    body = [(96, 148), (144, 130), (240, 130), (288, 148), (294, 326), (90, 326)]
    _crayon_fill_poly(im, body, (242, 248, 252), seed + 1, 14)
    # Ink liquid inside
    liq = [(104, 198), (280, 198), (284, 316), (100, 316)]
    _crayon_fill_poly(im, liq, fill, seed + 2, 10)
    d.line(body + [body[0]], fill=INK, width=14, joint="curve")
    d.line([(122, 174), (122, 294)], fill=(255, 255, 255, 190), width=14)
    return im.resize((96, 96), Image.Resampling.LANCZOS)


def generate_fallback_ui_storybook(out_dir: str) -> list[tuple[str, Image.Image]]:
    os.makedirs(out_dir, exist_ok=True)
    generated = []
    pots = [
        ("ink_red", (225, 39, 72)),
        ("ink_yellow", (245, 196, 34)),
        ("ink_blue", (34, 152, 224)),
        ("ink_black", (44, 42, 46)),
        ("ink_white", (242, 240, 234)),
    ]
    for i, (name, col) in enumerate(pots):
        out = _draw_ink_pot(col, 600 + i * 7)
        out.save(os.path.join(out_dir, f"{name}.png"), "PNG")
        generated.append((name, out))

    # ui_heart
    im = Image.new("RGBA", (384, 384), (0, 0, 0, 0))
    pts = []
    for i in range(48):
        t = (i / 48.0) * math.tau
        x = 16.0 * (math.sin(t) ** 3)
        y = -(13.0 * math.cos(t) - 5.0 * math.cos(2 * t) - 2.0 * math.cos(3 * t) - math.cos(4 * t))
        pts.append((192.0 + x * 9.5, 198.0 + y * 9.5))
    _crayon_fill_poly(im, pts, (225, 39, 72), 701, 14)
    out = im.resize((96, 96), Image.Resampling.LANCZOS)
    out.save(os.path.join(out_dir, "ui_heart.png"), "PNG")
    generated.append(("ui_heart", out))

    # ui_tax_scroll
    im = Image.new("RGBA", (384, 384), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    _crayon_fill_poly(im, [(74, 86), (310, 74), (298, 298), (64, 310)], (250, 244, 228), 702, 13)
    d.ellipse([60, 62, 114, 114], fill=(238, 226, 200), outline=INK, width=11)
    d.ellipse([268, 276, 322, 328], fill=(238, 226, 200), outline=INK, width=11)
    d.line([(106, 156), (254, 148)], fill=INK, width=10)
    d.line([(104, 198), (242, 190)], fill=INK, width=10)
    d.line([(100, 240), (212, 232)], fill=INK, width=10)
    out = im.resize((96, 96), Image.Resampling.LANCZOS)
    out.save(os.path.join(out_dir, "ui_tax_scroll.png"), "PNG")
    generated.append(("ui_tax_scroll", out))

    # ui_wave_ribbon
    im = Image.new("RGBA", (384, 384), (0, 0, 0, 0))
    _crayon_fill_poly(im, [(22, 130), (96, 130), (96, 236), (22, 236), (54, 182)], (242, 236, 222), 703, 11)
    _crayon_fill_poly(im, [(362, 130), (288, 130), (288, 236), (362, 236), (330, 182)], (242, 236, 222), 704, 11)
    _crayon_fill_poly(im, [(74, 108), (310, 108), (310, 224), (74, 224)], (255, 253, 248), 705, 13)
    out = im.resize((96, 96), Image.Resampling.LANCZOS)
    out.save(os.path.join(out_dir, "ui_wave_ribbon.png"), "PNG")
    generated.append(("ui_wave_ribbon", out))
    return generated


def process_battlefield_plate(out_env_dir: str) -> None:
    src = os.path.join(RAW_DIR, "battlefield_page1_bw.jpg")
    if not os.path.exists(src):
        return
    im = Image.open(src).convert("RGBA").resize((1400, 920), Image.Resampling.LANCZOS)
    w, h = im.size
    px = im.load()

    # Outer flood-fill pure white paper margins -> transparent so it blends seamlessly on the book page
    visited = [[False] * w for _ in range(h)]
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            r, g, b, _ = px[x, y]
            if r > 238 and g > 238 and b > 238:
                visited[y][x] = True
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if not visited[y][x]:
                r, g, b, _ = px[x, y]
                if r > 238 and g > 238 and b > 238:
                    visited[y][x] = True
                    q.append((x, y))
    while q:
        cx, cy = q.popleft()
        px[cx, cy] = (255, 255, 255, 0)
        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
            if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx]:
                r, g, b, _ = px[nx, ny]
                if r > 236 and g > 236 and b > 236:
                    visited[ny][nx] = True
                    q.append((nx, ny))

    # Soft elliptical edge vignette as safety against stray speckles near borders
    for y in range(h):
        dy = (y - h * 0.5) / (h * 0.5)
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            dx = (x - w * 0.5) / (w * 0.5)
            d2 = dx * dx + dy * dy
            if d2 > 0.88:
                fade = max(0.0, min(1.0, (1.0 - d2) / 0.12))
                px[x, y] = (r, g, b, int(a * fade))

    out_p = os.path.join(out_env_dir, "battlefield_page1_bw.png")
    im.save(out_p, "PNG")
    print(f"Processed B&W battlefield plate -> {out_p}")


def process_slot_cabinet_bg(out_ui_dir: str) -> None:
    src = os.path.join(RAW_DIR, "slot_cabinet_bg.jpg")
    if not os.path.exists(src):
        return
    im = Image.open(src).convert("RGBA")
    cleaned = chroma_clean_cell(im, clean_interior=False)
    out = cleaned.resize((512, 640), Image.Resampling.LANCZOS)
    out_p = os.path.join(out_ui_dir, "slot_cabinet_bg.png")
    out.save(out_p, "PNG")
    print(f"Processed slot cabinet background -> {out_p}")


def main() -> None:
    generate_paper_grain(os.path.join(OUT_BASE, "ui"))
    process_battlefield_plate(os.path.join(OUT_BASE, "env"))
    process_slot_cabinet_bg(os.path.join(OUT_BASE, "ui"))
    saved_items: list[tuple[str, Image.Image]] = []
    for spec in ATLAS_SPECS:
        src_path = os.path.join(RAW_DIR, spec["file"])
        out_dir = os.path.join(OUT_BASE, spec["out_dir"])
        os.makedirs(out_dir, exist_ok=True)
        if not os.path.exists(src_path):
            if spec["file"] == "atlas_symbols_1.jpg":
                print("atlas_symbols_1.jpg missing -> generating 4x-supersampled zine crayon icons for s01..s20")
                saved_items.extend(generate_fallback_symbol_s01_to_s20(out_dir))
            elif spec["file"] == "atlas_ui_storybook.jpg":
                print("atlas_ui_storybook.jpg missing -> generating 4x-supersampled UI storybook icons")
                saved_items.extend(generate_fallback_ui_storybook(out_dir))
            else:
                print(f"MISSING ATLAS: {src_path}")
            continue

        atlas = Image.open(src_path).convert("RGBA")
        aw, ah = atlas.size
        cols = spec["cols"]
        rows = spec["rows"]
        cw = aw / float(cols)
        ch = ah / float(rows)

        is_sym1 = (spec["file"] == "atlas_symbols_1.jpg")
        skip_interior = bool(spec.get("no_interior_clean", False))
        for idx, name in enumerate(spec["names"]):
            col = idx % cols
            row = idx // cols
            x0 = int(round(col * cw + cw * 0.015))
            y0 = int(round(row * ch + ch * 0.015))
            x1 = int(round((col + 1) * cw - cw * 0.015))
            y1 = int(round((row + 1) * ch - ch * 0.015))
            cell = atlas.crop((x0, y0, x1, y1))
            use_clean_interior = (name == "b02_archery") or (not skip_interior and not is_sym1 and name != "t11_magenta" and name != "s36_crystal_prism")
            cleaned = chroma_clean_cell(cell, clean_interior=use_clean_interior)
            target_sz = spec.get("size_overrides", {}).get(name, spec["size"])
            if bool(spec.get("tight_crop", False)):
                final_img = cleaned.resize(target_sz, Image.Resampling.LANCZOS)
            else:
                final_img = fit_to_canvas(cleaned, target_sz, spec["anchor"])
            out_path = os.path.join(out_dir, f"{name}.png")
            final_img.save(out_path, "PNG")
            saved_items.append((name, final_img))
        print(f"Sliced {len(spec['names'])} sprites from {spec['file']} -> {spec['out_dir']}/")

    if saved_items:
        cols_v = 10
        rows_v = (len(saved_items) + cols_v - 1) // cols_v
        cell_v = 112
        sheet = Image.new("RGBA", (cols_v * cell_v, rows_v * cell_v), (130, 136, 142, 255))
        draw = ImageDraw.Draw(sheet)
        for i, (name, im) in enumerate(saved_items):
            vx = (i % cols_v) * cell_v
            vy = (i // cols_v) * cell_v
            draw.rectangle([vx + 2, vy + 2, vx + cell_v - 3, vy + cell_v - 3], outline=(70, 74, 78, 255))
            thumb = im.copy()
            thumb.thumbnail((cell_v - 12, cell_v - 24), Image.Resampling.LANCZOS)
            tx = vx + (cell_v - thumb.width) // 2
            ty = vy + (cell_v - 16 - thumb.height) // 2
            sheet.paste(thumb, (tx, ty), thumb)
            draw.text((vx + 5, vy + cell_v - 15), name[:15], fill=(255, 255, 255, 255))
        sheet_path = os.path.join(RAW_DIR, "sliced_verification_sheet.png")
        sheet.save(sheet_path, "PNG")
        print(f"Saved verification sheet ({len(saved_items)} total sprites): {sheet_path}")


if __name__ == "__main__":
    main()
