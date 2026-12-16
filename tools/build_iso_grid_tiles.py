#!/usr/bin/env python3
"""Generate 16-bit Into-the-Breach-style 12x12 isometric terrain block sprites & 6 Bottom Dock pixel icons.
Every tile sprite is 52px wide with 1 native px = 2 world px (diamond hw=25, hh=14.5 -> 100x58 world px).
Top diamond center is strictly at (26, H - 30) so all tiles align seamlessly with 4x4 Citadel walls."""

from pathlib import Path
from PIL import Image, ImageDraw
import random

TW = 52
CX = 26
HW = 25.0
HH = 14.5
CLIFF_H = 15

OUTLINE = (24, 20, 22, 255)
RIM_DARK = (38, 48, 30, 255)

# Earth / Cliff cutaway strata (Into the Breach / 16-bit diorama rock layers)
CLAY_TOP_L = (122, 92, 62, 255)
CLAY_TOP_R = (92, 68, 46, 255)
ROCK_L1 = (106, 98, 86, 255)
ROCK_L2 = (86, 80, 72, 255)
ROCK_R1 = (74, 68, 60, 255)
ROCK_R2 = (56, 52, 46, 255)
ROCK_SEAM = (38, 34, 32, 255)

# Tactical grass meadow palette (warm readable 16-bit greens like Image 2)
GRASS_LIT = (116, 158, 84, 255)
GRASS_MID = (98, 138, 70, 255)
GRASS_SHD = (84, 122, 60, 255)
GRASS_GRID = (62, 86, 46, 255)

# Citadel 4x4 sandstone flagstones
CIT_LIT = (196, 166, 126, 255)
CIT_MID = (170, 140, 104, 255)
CIT_SHD = (142, 114, 84, 255)
CIT_SEAM = (96, 74, 54, 255)

# Water / River palette
WAT_HI = (176, 224, 240, 245)
WAT_MID = (124, 184, 212, 240)
WAT_DEEP = (96, 158, 190, 240)
WAT_SKIRT_L = (108, 168, 198, 230)
WAT_SKIRT_R = (78, 136, 168, 230)
FOAM = (232, 248, 255, 255)

# Mountain stone peaks
MT_HI = (158, 146, 132, 255)
MT_LIT = (124, 112, 100, 255)
MT_MID = (96, 86, 78, 255)
MT_SHD = (68, 60, 56, 255)
SNOW_HI = (236, 238, 240, 255)
SNOW_SHD = (182, 192, 204, 255)

# Timber / Wood
WOOD_HI = (218, 152, 62, 255)
WOOD_MID = (162, 98, 38, 255)
WOOD_SHD = (112, 64, 26, 255)
GOLD_HI = (252, 224, 96, 255)
GOLD_MID = (218, 146, 34, 255)


def _diamond_d(x: float, y: float, cy: float) -> float:
    return abs(x - CX) / HW + abs(y - cy) / HH


def _add_outline_rgba(img: Image.Image) -> Image.Image:
    w, h = img.size
    src = img.load()
    out = img.copy()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] >= 200:
                continue
            for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] >= 200:
                    dst[x, y] = OUTLINE
                    break
    return out


def _draw_base_block(img: Image.Image, cy: int, top_fn, cliff_style: str = "earth") -> None:
    """Fill isometric diamond top using top_fn(x, y, d) + front vertical cliff cutaway skirt."""
    px = img.load()
    w, h = img.size

    # 1. Cutaway vertical rock/earth cliff below front two diamond edges
    if cliff_style != "none":
        for x in range(CX - int(HW), CX + int(HW) + 1):
            rel = abs(x - CX) / HW
            y_front = int(round(cy + (1.0 - rel) * HH))
            is_left = (x < CX)
            for dy in range(0, CLIFF_H + 1):
                yy = y_front + dy
                if not (0 <= yy < h):
                    continue
                if dy == CLIFF_H or x == CX - int(HW) or x == CX + int(HW):
                    px[x, yy] = OUTLINE
                elif x == CX and cliff_style != "water":
                    px[x, yy] = ROCK_SEAM
                elif cliff_style == "water":
                    px[x, yy] = WAT_SKIRT_L if is_left else WAT_SKIRT_R
                    if dy > 2 and dy < CLIFF_H - 1 and ((x * 5 + dy * 7) % 13 == 0):
                        px[x, yy] = WAT_HI
                else:
                    if dy <= 2:
                        px[x, yy] = CLAY_TOP_L if is_left else CLAY_TOP_R
                    elif dy == 3:
                        px[x, yy] = ROCK_SEAM
                    elif dy <= 9:
                        px[x, yy] = ROCK_L1 if is_left else ROCK_R1
                    else:
                        if ((x + (dy // 4) * 3) % 7 == 0) and dy % 3 == 0:
                            px[x, yy] = ROCK_SEAM
                        else:
                            px[x, yy] = ROCK_L2 if is_left else ROCK_R2

    # 2. Top Isometric Diamond face (inclusive boundary overlap prevents seams)
    for y in range(max(0, cy - 16), min(h, cy + 16)):
        for x in range(0, w):
            d = _diamond_d(x, y, float(cy))
            if d <= 1.03:
                col = top_fn(x, y, d)
                if col is not None:
                    px[x, y] = col


def _make_grass_tile(variant: int = 0) -> Image.Image:
    h = 48
    cy = h - 30  # 18
    img = Image.new("RGBA", (TW, h), (0, 0, 0, 0))
    rng = random.Random(100 + variant * 37)

    def top_fn(x: int, y: int, d: float):
        if d > 0.93:
            return GRASS_GRID
        n = (x * 11 + y * 17 + variant * 5) % 19
        if variant == 1 and n in (2, 7, 13):
            return GRASS_LIT
        if n in (3, 14):
            return GRASS_SHD
        return GRASS_LIT if (variant == 1 and n < 7) else GRASS_MID

    _draw_base_block(img, cy, top_fn, "earth")
    px = img.load()
    # Add 2-3 tiny tactical pixel grass blades on top
    for _ in range(3 if variant == 0 else 5):
        gx = CX + rng.randint(-12, 12)
        gy = cy + rng.randint(-6, 6)
        if _diamond_d(gx, gy, cy) < 0.72:
            px[gx, gy] = GRASS_SHD
            px[gx, gy - 1] = GRASS_LIT
    return img


def _make_citadel_tile() -> Image.Image:
    h = 48
    cy = h - 30
    img = Image.new("RGBA", (TW, h), (0, 0, 0, 0))

    def top_fn(x: int, y: int, d: float):
        if d > 0.94:
            return (116, 86, 52, 255)
        # Diagonal sandstone paver grid lines
        u = ((x - CX) / HW + (y - cy) / HH)
        v = ((y - cy) / HH - (x - CX) / HW)
        su = abs((u * 2.0) % 1.0)
        sv = abs((v * 2.0) % 1.0)
        if su < 0.14 or sv < 0.14:
            return CIT_SHD
        tile_id = int(round(u * 4.0)) + int(round(v * 4.0))
        return CIT_LIT if (tile_id & 1) == 0 else CIT_MID

    _draw_base_block(img, cy, top_fn, "earth")
    return img


def _make_plot_tile(is_l3: bool) -> Image.Image:
    base = _make_citadel_tile() if is_l3 else _make_grass_tile(0)
    cy = 18
    px = base.load()
    for y in range(cy - 8, cy + 9):
        for x in range(CX - 13, CX + 14):
            d = ((x - CX) / 11.5) ** 2 + ((y - cy) / 6.8) ** 2
            if d <= 1.0:
                if d > 0.78:
                    px[x, y] = (142, 114, 84, 255) if is_l3 else WOOD_SHD
                elif is_l3:
                    px[x, y] = (212, 218, 228, 255) if (x + y < CX + cy) else (168, 176, 190, 255)
                else:
                    px[x, y] = (138, 110, 74, 255) if ((x ^ y) & 1) else (122, 96, 62, 255)
    if not is_l3:
        for sx, sy in [(CX - 8, cy - 3), (CX + 8, cy - 3), (CX - 8, cy + 3), (CX + 8, cy + 3)]:
            px[sx, sy] = WOOD_HI
            px[sx, sy + 1] = OUTLINE
    return base


def _make_forest_tile() -> Image.Image:
    h = 56
    cy = h - 30  # 26
    img = Image.new("RGBA", (TW, h), (0, 0, 0, 0))

    def top_fn(x: int, y: int, d: float):
        if d > 0.93:
            return GRASS_GRID
        return (80, 118, 56, 255) if ((x + y) & 1) else GRASS_SHD

    _draw_base_block(img, cy, top_fn, "earth")

    # Pixel-art fluffy multi-crown forest grove anchored at top center
    canopy = Image.new("RGBA", (TW, h), (0, 0, 0, 0))
    cpx = canopy.load()
    rng = random.Random(303)
    # 3 trunks
    for tx, ty in [(CX - 6, cy), (CX + 6, cy + 1), (CX, cy + 3)]:
        for dy in range(-5, 2):
            for dx in (-1, 0, 1):
                cpx[tx + dx, ty + dy] = (104, 62, 34, 255) if dx <= 0 else (76, 44, 24, 255)
    # Lush tree clusters
    for ox, oy, rx, ry in [(CX - 7, cy - 8, 7, 6), (CX + 7, cy - 7, 7, 6), (CX, cy - 12, 9, 7), (CX - 1, cy - 4, 8, 5)]:
        for dy in range(-ry, ry + 1):
            for dx in range(-rx, rx + 1):
                if (dx / float(rx)) ** 2 + (dy / float(ry)) ** 2 <= 1.0:
                    xx, yy = ox + dx, oy + dy
                    if 0 <= xx < TW and 0 <= yy < h:
                        if dx + dy * 0.8 < -ry * 0.3:
                            cpx[xx, yy] = (118, 180, 74, 255)
                        elif dx + dy > rx * 0.35:
                            cpx[xx, yy] = (46, 88, 36, 255)
                        else:
                            cpx[xx, yy] = (72, 128, 52, 255) if rng.random() > 0.25 else (90, 152, 62, 255)
    canopy = _add_outline_rgba(canopy)
    img.alpha_composite(canopy)
    return img


def _make_water_tile() -> Image.Image:
    h = 48
    cy = h - 30  # 18
    img = Image.new("RGBA", (TW, h), (0, 0, 0, 0))

    def top_fn(x: int, y: int, d: float):
        # Upper-back inner earth bank sunken 3px above water level
        in_top_bank = (y < cy) and (d > 0.78)
        if d > 0.94:
            return (46, 74, 92, 255)
        if in_top_bank:
            return (104, 78, 52, 255) if x < CX else (82, 60, 40, 255)
        wave = ((x + y * 2) % 11 == 0) and (abs(x - CX) < 16)
        if wave:
            return WAT_HI
        return WAT_MID if ((x // 2 + y) % 5) else WAT_DEEP

    _draw_base_block(img, cy, top_fn, "water")
    return img


def _make_waterfall_overlay() -> Image.Image:
    h = 48
    cy = h - 30  # 18
    img = Image.new("RGBA", (TW, h), (0, 0, 0, 0))
    px = img.load()
    for x in range(CX - 22, CX + 23):
        rel = abs(x - CX) / HW
        y_front = int(round(cy + (1.0 - rel) * HH))
        for dy in range(0, CLIFF_H + 1):
            yy = y_front + dy
            if not (0 <= yy < h):
                continue
            if dy <= 2:
                px[x, yy] = FOAM if (x % 2 == 0) else WAT_HI
            elif dy >= CLIFF_H - 2:
                px[x, yy] = FOAM if ((x + dy) % 3 != 0) else WAT_HI
            elif x % 4 in (0, 1):
                px[x, yy] = FOAM if (dy % 3 == 0) else WAT_HI
            else:
                px[x, yy] = WAT_MID
    return img


def _make_bridge_tile() -> Image.Image:
    img = _make_water_tile()
    cy = 18
    px = img.load()
    # Timber bridge deck spanning cleanly horizontally/diagonally across water tile
    bridge_body = Image.new("RGBA", (TW, 48), (0, 0, 0, 0))
    bpx = bridge_body.load()
    for y in range(cy - 8, cy + 9):
        for x in range(CX - 18, CX + 19):
            if _diamond_d(x, y, cy) <= 0.88:
                plank = ((x + y) % 4 == 0)
                if plank:
                    bpx[x, y] = WOOD_SHD
                elif y <= cy - 6 or y >= cy + 6:
                    bpx[x, y] = WOOD_HI
                else:
                    bpx[x, y] = WOOD_MID
    for post_x, post_y in [(CX - 12, cy - 6), (CX + 12, cy - 6), (CX - 12, cy + 6), (CX + 12, cy + 6)]:
        for dy in range(-3, 2):
            for dx in (-1, 0, 1):
                bpx[post_x + dx, post_y + dy] = GOLD_MID if dy == -3 else WOOD_HI
    bridge_body = _add_outline_rgba(bridge_body)
    img.alpha_composite(bridge_body)
    return img


def _make_mountain_tile() -> Image.Image:
    h = 64
    cy = h - 30  # 34
    img = Image.new("RGBA", (TW, h), (0, 0, 0, 0))

    def top_fn(x: int, y: int, d: float):
        return (72, 68, 56, 255) if d > 0.92 else (94, 114, 62, 255)

    _draw_base_block(img, cy, top_fn, "earth")

    mt = Image.new("RGBA", (TW, h), (0, 0, 0, 0))
    mpx = mt.load()
    # Dramatic main twin peak rising cleanly above diamond
    peaks = [(CX - 1, cy - 26, 17, 29), (CX + 9, cy - 16, 10, 18)]
    for px_c, peak_y, half_b, ph in peaks:
        for yy in range(peak_y, peak_y + ph + 1):
            frac = (yy - peak_y) / float(max(1, ph))
            span = int(round(half_b * frac))
            for xx in range(px_c - span, px_c + span + 1):
                if 1 <= xx < TW - 1 and 0 <= yy < h and _diamond_d(xx, min(yy, cy + 8), cy) <= 0.96:
                    ridge_off = int(round(frac * 3.0 * (-1 if (yy % 5 < 2) else 1)))
                    is_lit = (xx <= px_c + ridge_off * 0.4)
                    if frac < 0.28:
                        mpx[xx, yy] = SNOW_HI if is_lit else SNOW_SHD
                    elif is_lit:
                        mpx[xx, yy] = MT_HI if ((xx + yy) % 5 == 0) else MT_LIT
                    else:
                        mpx[xx, yy] = MT_SHD if xx > px_c + span * 0.45 else MT_MID
    mt = _add_outline_rgba(mt)
    img.alpha_composite(mt)
    return img


def _make_cracked_tile() -> Image.Image:
    h = 48
    cy = h - 30  # 18
    img = Image.new("RGBA", (TW, h), (0, 0, 0, 0))

    def top_fn(x: int, y: int, d: float):
        if d > 0.93:
            return GRASS_GRID
        return (126, 128, 78, 255) if ((x * 3 + y * 5) % 9 < 3) else GRASS_SHD

    _draw_base_block(img, cy, top_fn, "earth")
    px = img.load()
    # Jagged dark fracture fissures
    cracks = [
        (CX - 10, cy - 2), (CX - 6, cy - 1), (CX - 3, cy + 1), (CX + 2, cy + 1), (CX + 7, cy - 2), (CX + 11, cy - 3),
        (CX - 2, cy - 5), (CX - 2, cy - 1), (CX + 1, cy + 4), (CX + 3, cy + 7),
    ]
    for k in range(len(cracks) - 1):
        x0, y0 = cracks[k]
        x1, y1 = cracks[k + 1]
        if k == 5:
            continue
        steps = max(abs(x1 - x0), abs(y1 - y0), 1)
        for s in range(steps + 1):
            xx = int(round(x0 + (x1 - x0) * s / steps))
            yy = int(round(y0 + (y1 - y0) * s / steps))
            if _diamond_d(xx, yy, cy) < 0.85:
                px[xx, yy] = OUTLINE
                px[xx, yy + 1] = (72, 62, 48, 255)
    return img


def _make_chasm_tile() -> Image.Image:
    h = 48
    cy = h - 30  # 18
    img = Image.new("RGBA", (TW, h), (0, 0, 0, 0))

    def top_fn(x: int, y: int, d: float):
        # Missing floor pit! Upper edges reveal inner abyssal cliff wall descending into dark void
        if d > 0.90:
            return (64, 58, 52, 255)
        if y < cy + 2:
            wall_d = cy + 6 - y
            if wall_d > 10:
                return ROCK_L1 if x < CX else ROCK_R1
            elif wall_d > 5:
                return ROCK_L2 if x < CX else ROCK_R2
        return (14, 14, 20, 235)

    _draw_base_block(img, cy, top_fn, "none")
    return img


def _make_dock_icons() -> dict[str, Image.Image]:
    icons = {}

    # 1. dock_bench.png: Wooden Merge Crate + Sparkling Star
    b = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(b)
    d.rectangle([5, 10, 26, 25], fill=(166, 102, 44, 255))
    d.rectangle([7, 12, 24, 23], fill=(208, 138, 66, 255))
    d.line([6, 17, 25, 17], fill=(92, 52, 24, 255), width=2)
    # Bright merge star badge on top-right
    d.polygon([(16, 4), (19, 10), (25, 10), (20, 14), (22, 20), (16, 16), (10, 20), (12, 14), (7, 10), (13, 10)], fill=(252, 224, 72, 255))
    icons["dock_bench"] = _add_outline_rgba(b)

    # 2. dock_towers.png: 16-bit Stone Watchtower
    t = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(t)
    d.rectangle([9, 10, 22, 27], fill=(156, 120, 88, 255))
    d.rectangle([11, 12, 17, 25], fill=(188, 152, 114, 255))
    d.rectangle([7, 6, 11, 10], fill=(214, 178, 132, 255))
    d.rectangle([14, 6, 17, 10], fill=(214, 178, 132, 255))
    d.rectangle([20, 6, 24, 10], fill=(214, 178, 132, 255))
    d.rectangle([14, 15, 17, 20], fill=(56, 32, 24, 255))
    icons["dock_towers"] = _add_outline_rgba(t)

    # 3. dock_forts.png: Spiked Barricade Stakes
    f = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(f)
    d.polygon([(7, 26), (11, 7), (15, 26)], fill=(196, 124, 52, 255))
    d.polygon([(15, 26), (20, 6), (24, 26)], fill=(218, 148, 68, 255))
    d.rectangle([5, 15, 26, 20], fill=(104, 88, 98, 255))
    d.rectangle([7, 16, 24, 18], fill=(154, 138, 148, 255))
    icons["dock_forts"] = _add_outline_rgba(f)

    # 4. dock_walls.png: Castle Battlement + Golden Repair Hammer
    w = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(w)
    d.rectangle([4, 15, 27, 26], fill=(166, 128, 96, 255))
    d.rectangle([4, 11, 9, 15], fill=(208, 168, 126, 255))
    d.rectangle([13, 11, 18, 15], fill=(208, 168, 126, 255))
    d.rectangle([22, 11, 27, 15], fill=(208, 168, 126, 255))
    # Repair hammer overlapping top-right
    d.line([14, 19, 23, 8], fill=(142, 82, 38, 255), width=3)
    d.rectangle([18, 5, 27, 11], fill=(224, 182, 68, 255))
    icons["dock_walls"] = _add_outline_rgba(w)

    # 5. dock_gems.png: Radiant Faceted Ruby / Crystal Gem
    g = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(g)
    d.polygon([(16, 4), (26, 12), (22, 27), (10, 27), (6, 12)], fill=(220, 38, 68, 255))
    d.polygon([(16, 6), (22, 12), (16, 24), (10, 12)], fill=(248, 113, 133, 255))
    d.polygon([(16, 7), (19, 11), (13, 11)], fill=(254, 226, 232, 255))
    icons["dock_gems"] = _add_outline_rgba(g)

    # 6. dock_heroes.png: Plumed Knight Helm + Sword
    h = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(h)
    # Red plume
    d.polygon([(12, 4), (21, 5), (18, 10), (11, 10)], fill=(214, 44, 44, 255))
    # Steel helmet
    d.rectangle([9, 10, 22, 24], fill=(148, 163, 184, 255))
    d.rectangle([11, 12, 17, 22], fill=(203, 213, 225, 255))
    # Visor T-slit + gold trim
    d.rectangle([10, 15, 21, 18], fill=(30, 41, 59, 255))
    d.rectangle([15, 15, 17, 23], fill=(30, 41, 59, 255))
    d.rectangle([9, 22, 22, 25], fill=(234, 179, 8, 255))
    icons["dock_heroes"] = _add_outline_rgba(h)

    return icons


def main() -> None:
    env_dir = Path("approved_assets/aethel/env")
    ui_dir = Path("approved_assets/aethel/ui")
    env_dir.mkdir(parents=True, exist_ok=True)
    ui_dir.mkdir(parents=True, exist_ok=True)

    _make_grass_tile(0).save(env_dir / "tile_grass.png")
    _make_grass_tile(1).save(env_dir / "tile_grass_var2.png")
    _make_citadel_tile().save(env_dir / "tile_citadel.png")
    _make_plot_tile(False).save(env_dir / "tile_l1_plot.png")
    _make_plot_tile(True).save(env_dir / "tile_l3_plot.png")
    _make_forest_tile().save(env_dir / "tile_forest.png")
    _make_water_tile().save(env_dir / "tile_water.png")
    _make_waterfall_overlay().save(env_dir / "tile_waterfall_edge.png")
    _make_bridge_tile().save(env_dir / "tile_bridge.png")
    _make_mountain_tile().save(env_dir / "tile_mountain.png")
    _make_cracked_tile().save(env_dir / "tile_cracked.png")
    _make_chasm_tile().save(env_dir / "tile_chasm.png")

    for name, ico in _make_dock_icons().items():
        ico.save(ui_dir / f"{name}.png")

    print("Generated 12 isometric terrain tiles + 6 bottom dock icons.")


if __name__ == "__main__":
    main()
