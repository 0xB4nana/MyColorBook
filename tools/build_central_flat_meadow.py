#!/usr/bin/env python3
"""Generate a flat 16-bit pixel-art open-meadow plate (768x512 native -> 1536x1024 world).
ZERO raised stone slab, ZERO cliff shadow, ZERO rigid roads.
Organic dithered sunlit 16-bit meadow + flat warm dirt & broken flagstone courtyard inside center diamond."""

from pathlib import Path
from PIL import Image
import math
import random

W, H = 768, 512
CX, CY = 384, 252  # 768/2, 504/2 -> matches BattleEngine.CITADEL_POS (768, 504) * 0.5

# Warm 16-bit Kingdom Rush Meadow Palette (smooth stepped ramps)
GRASS_0 = (70, 118, 44)    # deep tuft shadow
GRASS_1 = (86, 142, 52)    # shaded meadow
GRASS_2 = (104, 164, 62)   # mid sunlit grass
GRASS_3 = (122, 184, 74)   # warm clearing grass
GRASS_4 = (138, 198, 84)   # golden sun-kissed blade highlight

DIRT_BASE = (146, 122, 86)
DIRT_WARM = (162, 138, 98)
DIRT_DARK = (118, 98, 68)
STONE_FLAT_MID = (152, 140, 124)
STONE_FLAT_LIT = (172, 160, 142)
STONE_FLAT_DARK = (120, 108, 94)

FLOWER_COLS = [(248, 224, 96), (252, 246, 196), (242, 132, 146), (176, 214, 248)]

BAYER4 = (
    (0, 8, 2, 10),
    (12, 4, 14, 6),
    (3, 11, 1, 9),
    (15, 7, 13, 5),
)


def _in_diamond(x: float, y: float, scale: float = 1.0) -> float:
    return abs(x - CX) / (100.0 * scale) + abs(y - CY) / (58.0 * scale)


def _fbm_val(x: int, y: int) -> float:
    v = (
        math.sin(x * 0.014 + y * 0.011) * 0.45
        + math.cos(x * 0.023 - y * 0.019) * 0.30
        + math.sin(x * 0.047 + y * 0.038) * 0.16
        + math.cos(x * 0.089 - y * 0.071) * 0.09
    )
    # Warm clearing bias near center
    d_center = math.sqrt(((x - CX) / 210.0) ** 2 + ((y - CY) / 135.0) ** 2)
    center_boost = max(0.0, 0.36 * (1.0 - min(1.0, d_center)))
    return v + center_boost


def _draw_pixel_bush(px, cx: int, cy: int, r: int, rng: random.Random) -> None:
    for dy in range(-r, r + 1):
        for dx in range(-r - 1, r + 2):
            d = (dx / (r + 1.2)) ** 2 + (dy / float(r)) ** 2
            x, y = cx + dx, cy + dy
            if not (0 <= x < W and 0 <= y < H):
                continue
            if d <= 1.05:
                if dy > r * 0.45:
                    px[x, y] = (34, 62, 28)
                elif d > 0.85:
                    px[x, y] = (44, 82, 34)
                elif dx + dy < -r * 0.35:
                    px[x, y] = (92, 154, 62)
                else:
                    px[x, y] = (64, 118, 46) if rng.random() > 0.25 else (52, 98, 38)


def _draw_pixel_tree(px, cx: int, cy: int, scale: float, rng: random.Random) -> None:
    r_trunk_h = int(6 * scale)
    for dy in range(-2, 4):
        for dx in range(-int(8 * scale), int(11 * scale)):
            x, y = cx + dx + 3, cy + dy + 3
            if 0 <= x < W and 0 <= y < H and (dx / (9.5 * scale)) ** 2 + (dy / 3.8) ** 2 <= 1.0:
                px[x, y] = (54, 96, 38)
    for dy in range(-r_trunk_h, 2):
        for dx in range(-2, 3):
            x, y = cx + dx, cy + dy
            if 0 <= x < W and 0 <= y < H:
                if abs(dx) == 2:
                    px[x, y] = (42, 24, 16)
                elif dx < 0:
                    px[x, y] = (138, 86, 48)
                else:
                    px[x, y] = (102, 62, 34)
    tiers = [
        (0, -int(9 * scale), int(11 * scale), int(7 * scale)),
        (-1, -int(15 * scale), int(9 * scale), int(6 * scale)),
        (-1, -int(20 * scale), int(6 * scale), int(5 * scale)),
    ]
    for ox, oy, rx, ry in tiers:
        for dy in range(-ry - 1, ry + 2):
            for dx in range(-rx - 1, rx + 2):
                d = (dx / max(1.0, float(rx))) ** 2 + (dy / max(1.0, float(ry))) ** 2
                x, y = cx + ox + dx, cy + oy + dy
                if not (0 <= x < W and 0 <= y < H):
                    continue
                if 0.92 < d <= 1.18:
                    px[x, y] = (30, 52, 24)
                elif d <= 0.92:
                    if dx * 0.6 + dy < -ry * 0.25:
                        px[x, y] = (108, 174, 68)
                    elif dx + dy * 0.7 > rx * 0.35:
                        px[x, y] = (46, 92, 36)
                    else:
                        px[x, y] = (68, 130, 50) if rng.random() > 0.2 else (86, 152, 60)


def main() -> None:
    rng = random.Random(202612)
    img = Image.new("RGB", (W, H), GRASS_2)
    px = img.load()

    # 1. Seamless ordered-dithered multi-octave 16-bit meadow (ZERO sharp oval edges!)
    ramp = [GRASS_1, GRASS_2, GRASS_3, GRASS_4]
    for y in range(H):
        by = y & 3
        for x in range(W):
            v = (_fbm_val(x, y) + 0.95) / 1.90
            v = max(0.0, min(0.999, v))
            scaled = v * (len(ramp) - 1)
            idx = int(scaled)
            frac = scaled - idx
            thresh = (BAYER4[by][x & 3] + 0.5) / 16.0
            c_idx = idx + (1 if frac > thresh and idx + 1 < len(ramp) else 0)
            px[x, y] = ramp[c_idx]

    # 2. Ground-level flat packed dirt courtyard inside central diamond (NO raised slab, NO grid!)
    for y in range(CY - 68, CY + 68):
        for x in range(CX - 114, CX + 114):
            if not (0 <= x < W and 0 <= y < H):
                continue
            dd = _in_diamond(x, y, 1.0)
            n = (math.sin(x * 0.22 + y * 0.13) + math.cos(x * 0.17 - y * 0.29)) * 0.045
            if dd + n < 0.96:
                dither_roll = ((x * 13 + y * 29) & 7)
                px[x, y] = DIRT_WARM if dither_roll in (1, 4) else (DIRT_DARK if dither_roll == 6 else DIRT_BASE)
            elif dd + n < 1.07:
                # Feather edge naturally into flat grass
                if ((x ^ y) & 1) == 0 and rng.random() < 0.60:
                    px[x, y] = DIRT_DARK

    # Organic scattered sunken stepping stones (irregular ovals, no checkerboard!)
    for _ in range(38):
        sx = CX + rng.randint(-64, 64)
        sy = CY + rng.randint(-36, 36)
        if _in_diamond(sx, sy, 0.80) >= 0.88:
            continue
        sw = rng.randint(3, 5)
        sh = rng.randint(2, 3)
        tone = rng.choice([STONE_FLAT_MID, STONE_FLAT_LIT, STONE_FLAT_MID, STONE_FLAT_DARK])
        for dy in range(-sh, sh + 1):
            for dx in range(-sw, sw + 1):
                if (dx / float(sw + 0.5)) ** 2 + (dy / float(sh + 0.5)) ** 2 <= 1.0:
                    xx, yy = sx + dx, sy + dy
                    if 0 <= xx < W and 0 <= yy < H:
                        px[xx, yy] = STONE_FLAT_DARK if dy == sh else tone

    # 3. Crisp 16-bit grass blade clusters, tiny pebbles, and wildflowers
    for _ in range(1350):
        gx = rng.randint(8, W - 12)
        gy = rng.randint(8, H - 12)
        if _in_diamond(gx, gy, 1.05) < 1.0:
            continue
        px[gx, gy] = GRASS_0
        px[gx + 1, gy] = GRASS_0
        px[gx, gy - 1] = GRASS_4
        px[gx + 2, gy - 1] = GRASS_3

    for _ in range(230):
        fx = rng.randint(24, W - 24)
        fy = rng.randint(24, H - 24)
        if _in_diamond(fx, fy, 1.25) < 1.0:
            continue
        fc = rng.choice(FLOWER_COLS)
        px[fx, fy] = fc
        px[fx + 1, fy] = fc
        px[fx, fy + 1] = GRASS_0

    # 4. Crisp 16-bit perimeter trees & bushes around far border ONLY (open 360° meadow!)
    trees = []
    for tx in range(18, W - 16, 34):
        if abs(tx - CX) > 125 or rng.random() < 0.35:
            trees.append((tx + rng.randint(-7, 7), rng.randint(14, 30), rng.uniform(0.95, 1.22), "tree"))
        if abs(tx - CX) > 115 or rng.random() < 0.35:
            trees.append((tx + rng.randint(-7, 7), rng.randint(H - 28, H - 10), rng.uniform(0.95, 1.22), "tree"))
    for ty in range(44, H - 44, 38):
        trees.append((rng.randint(12, 28), ty + rng.randint(-6, 6), rng.uniform(0.90, 1.18), "tree"))
        trees.append((rng.randint(W - 28, W - 12), ty + rng.randint(-6, 6), rng.uniform(0.90, 1.18), "tree"))

    for _ in range(22):
        ang = rng.uniform(0.0, math.tau)
        rx = rng.uniform(285.0, 350.0)
        ry = rng.uniform(185.0, 232.0)
        bx = int(CX + math.cos(ang) * rx)
        by = int(CY + math.sin(ang) * ry)
        if 18 < bx < W - 18 and 18 < by < H - 18:
            trees.append((bx, by, rng.randint(3, 4), "bush"))

    trees.sort(key=lambda t: t[1])
    for tx, ty, sc, kind in trees:
        if kind == "tree":
            _draw_pixel_tree(px, tx, ty, sc, rng)
        else:
            _draw_pixel_bush(px, tx, ty, int(sc), rng)

    out = Path("approved_assets/aethel/env/aethel_central_world_plate.png")
    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out)
    print(f"Flat Dithered 16-bit Meadow Plate -> {out} ({W}x{H})")


if __name__ == "__main__":
    main()
