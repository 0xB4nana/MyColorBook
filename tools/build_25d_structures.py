#!/usr/bin/env python3
"""Generate crisp 16-bit 2.5D Isometric Structures matching our 50:29 diorama projection:
- env/citadel_keep_25d_iso.png (84x92 -> 168x184 world px)
- env/build_scaffold_25d.png (36x44 -> 72x88 world px)
- heroes/builder_worker.png (32x32, facing RIGHT natively)
- towers/tower_25d_<id>.png for all 9 towers (36x48 -> 72x96 world px)"""

from pathlib import Path
from PIL import Image, ImageDraw

OUTLINE = (36, 16, 14, 255)

STONE_HI = (228, 192, 134, 255)
STONE_LIT = (188, 146, 108, 255)
STONE_MID = (152, 112, 84, 255)
STONE_SHD = (114, 80, 64, 255)
STONE_DARK = (82, 54, 44, 255)

IVORY_HI = (242, 236, 220, 255)
IVORY_LIT = (212, 202, 182, 255)
IVORY_SHD = (162, 152, 138, 255)

WOOD_HI = (232, 164, 62, 255)
WOOD_LIT = (188, 108, 38, 255)
WOOD_MID = (146, 76, 26, 255)
WOOD_SHD = (102, 50, 20, 255)

RED_HI = (238, 68, 62, 255)
RED_LIT = (206, 38, 36, 255)
RED_SHD = (138, 22, 26, 255)

BLUE_HI = (106, 178, 248, 255)
BLUE_LIT = (58, 124, 214, 255)
BLUE_SHD = (32, 72, 146, 255)

CYAN_CORE = (216, 248, 255, 255)
CYAN_MID = (56, 204, 248, 255)
CYAN_SHD = (24, 136, 206, 255)

GOLD_HI = (252, 226, 98, 255)
GOLD_MID = (218, 148, 34, 255)
GOLD_SHD = (156, 92, 22, 255)

DARK_OB = (68, 56, 72, 255)
DARK_SHD = (44, 34, 48, 255)
FIRE_HI = (254, 234, 108, 255)
FIRE_MID = (248, 128, 32, 255)
IRON_HI = (162, 150, 162, 255)
IRON_MID = (108, 96, 108, 255)
IRON_SHD = (68, 58, 68, 255)


def _add_outline(img: Image.Image) -> Image.Image:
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


def _draw_iso_prism(px, w: int, h: int, cx: int, base_y: int, hw: int, hh: int, height: int,
                    lit_c, shd_c, hi_c, dark_c, top_c, brick_step: int = 4, roof_mode: str = "crenellated") -> None:
    """Draw a clean 2.5D isometric-diamond prism block onto pixel buffer."""
    for x in range(cx - hw, cx + hw + 1):
        rel = abs(x - cx) / float(max(1, hw))
        yb = base_y + int(round((1.0 - rel) * hh))
        yt = yb - height
        is_left = (x <= cx)
        for y in range(yt, yb + 1):
            if not (0 <= x < w and 0 <= y < h):
                continue
            row = (yb - y) // brick_step
            off = 2 if (row % 2) else 0
            mortar = ((yb - y) % brick_step == 0 and y > yt + 1) or ((x + off) % 5 == 0 and y > yt + 1)
            if y <= yt + 1:
                px[x, y] = hi_c if is_left else top_c
            elif mortar:
                px[x, y] = dark_c
            else:
                px[x, y] = lit_c if is_left else shd_c

    # Top walkable diamond deck
    for dy in range(-hh, hh + 1):
        span = int(round(hw * (1.0 - abs(dy) / float(max(1, hh)))))
        for dx in range(-span, span + 1):
            xx, yy = cx + dx, base_y - height + dy
            if 0 <= xx < w and 0 <= yy < h:
                if abs(dx) == span or abs(dy) == hh:
                    px[xx, yy] = hi_c
                else:
                    px[xx, yy] = top_c if ((xx + yy) % 4) else lit_c

    if roof_mode == "crenellated":
        # 4 corner merlons on diamond rim
        for mx, my in [(cx - hw + 1, base_y - height), (cx + hw - 1, base_y - height),
                       (cx, base_y - height + hh - 1), (cx, base_y - height - hh + 1)]:
            for dy in range(-3, 2):
                for dx in range(-2, 3):
                    xx, yy = mx + dx, my + dy
                    if 0 <= xx < w and 0 <= yy < h:
                        px[xx, yy] = hi_c if dy <= -2 else (lit_c if dx <= 0 else shd_c)


def _draw_iso_pyramid_roof(px, w: int, h: int, cx: int, base_y: int, hw: int, hh: int, roof_h: int,
                           lit_c, shd_c, hi_c) -> None:
    """Draw a classic 2.5D pitched/conical isometric roof seated at base_y."""
    for s in range(roof_h + 1):
        frac = s / float(max(1, roof_h))
        ch = max(0, int(round(hw * (1.0 - frac))))
        chh = max(0, int(round(hh * (1.0 - frac))))
        cy = base_y - s
        if ch == 0:
            if 0 <= cx < w and 0 <= cy < h:
                px[cx, cy] = hi_c
            continue
        for dx in range(-ch, ch + 1):
            rel = abs(dx) / float(max(1, ch))
            yf = cy + int(round((1.0 - rel) * chh))
            xx = cx + dx
            if 0 <= xx < w and 0 <= yf < h:
                if dx < -ch * 0.4:
                    px[xx, yf] = hi_c
                elif dx <= 0:
                    px[xx, yf] = lit_c
                else:
                    px[xx, yf] = shd_c
        # Back slope outline fill so spire looks solid
        for dx in range(-ch + 1, ch):
            rel = abs(dx) / float(max(1, ch))
            yb = cy - int(round((1.0 - rel) * chh))
            yf = cy + int(round((1.0 - rel) * chh))
            for yy in range(yb, yf):
                if 0 <= cx + dx < w and 0 <= yy < h:
                    px[cx + dx, yy] = hi_c if dx < -ch * 0.35 else (lit_c if dx <= 0 else shd_c)


def _build_citadel_25d() -> Image.Image:
    W, H = 84, 92
    body = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = body.load()
    cx, by = 42, 72

    # 1. Lower Grand Courtyard Hall Base (wide 2.5D iso block)
    _draw_iso_prism(px, W, H, cx, by, hw=28, hh=16, height=26,
                    lit_c=STONE_LIT, shd_c=STONE_SHD, hi_c=STONE_HI, dark_c=STONE_DARK,
                    top_c=STONE_MID, brick_step=4, roof_mode="flat")

    # 2. 4 Corner Turret Bastions with Crimson Conical Roofs
    turrets = [
        (cx - 24, by - 26, 7, 4, 14),  # West corner turret
        (cx + 24, by - 26, 7, 4, 14),  # East corner turret
        (cx, by - 11, 7, 4, 14),       # South front turret? Leave south center clear for gate! Put small flanking gate towers:
    ]
    # North rear spire turret + West + East corner turrets + 2 Gatehouse flanking turrets
    for tx, tby, thw, thh, th in [
        (cx, by - 40, 8, 5, 16),      # North rear turret
        (cx - 24, by - 26, 7, 4, 15), # West corner
        (cx + 24, by - 26, 7, 4, 15), # East corner
    ]:
        _draw_iso_prism(px, W, H, tx, tby, thw, thh, th, STONE_LIT, STONE_SHD, STONE_HI, STONE_DARK, STONE_MID, 4, "flat")
        _draw_iso_pyramid_roof(px, W, H, tx, tby - th, thw + 1, thh + 1, 11, RED_LIT, RED_SHD, RED_HI)
        px[tx, tby - th - 12] = GOLD_HI

    # 3. Grand Central Royal Keep rising above center
    _draw_iso_prism(px, W, H, cx, by - 26, hw=15, hh=9, height=28,
                    lit_c=STONE_LIT, shd_c=STONE_SHD, hi_c=STONE_HI, dark_c=STONE_DARK,
                    top_c=GOLD_MID, brick_step=4, roof_mode="crenellated")
    _draw_iso_pyramid_roof(px, W, H, cx, by - 54, hw=14, hh=8, roof_h=17, lit_c=RED_LIT, shd_c=RED_SHD, hi_c=RED_HI)

    # Golden Crown Spire + fluttering royal pennant atop Keep
    top_p = by - 71
    for yy in range(top_p - 10, top_p + 1):
        px[cx, yy] = GOLD_HI
    for fx in range(cx + 1, cx + 10):
        fy = top_p - 8 + (1 if fx > cx + 5 else 0)
        px[fx, fy] = RED_HI
        px[fx, fy + 1] = RED_LIT
        if fx in (cx + 3, cx + 6):
            px[fx, fy + 1] = GOLD_HI

    # 4. Grand Sunlit SW Main Gatehouse on Left-Front Isometric Face
    # Centered around x in 24..34 along SW slope (left-front wall)
    gx_c = cx - 12
    for x in range(gx_c - 6, gx_c + 7):
        rel = abs(x - cx) / 28.0
        yb = by + int(round((1.0 - rel) * 16.0))
        dist = abs(x - gx_c)
        # Crimson & Gold Royal Banner overhanging archway
        for y in range(yb - 20, yb - 13):
            if dist <= 3:
                px[x, y] = GOLD_HI if (y == yb - 14 or dist == 0 and y == yb - 17) else RED_LIT
        # Arched Portcullis
        arch_h = 12 - (dist * dist) // 3
        if dist <= 4:
            for y in range(yb - arch_h, yb + 1):
                if (x - gx_c) % 2 == 0 and y < yb - 2:
                    px[x, y] = IRON_MID
                elif dist <= 2 and y >= yb - 7:
                    px[x, y] = FIRE_HI if y >= yb - 4 else FIRE_MID
                else:
                    px[x, y] = (38, 20, 18, 255)
        # Twin golden arch pillars
        if dist == 5:
            for y in range(yb - 13, yb + 1):
                px[x, y] = GOLD_HI if y % 3 else STONE_HI

    # Glowing tall windows on SE shaded face & Central Keep
    for wx, wy in [(cx + 12, by - 6), (cx + 19, by - 10), (cx - 5, by - 36), (cx + 5, by - 36)]:
        for dy in range(-4, 2):
            for dx in (-1, 0, 1):
                px[wx + dx, wy + dy] = FIRE_HI if dy >= -2 else FIRE_MID

    outlined = _add_outline(body)
    final_img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(final_img)
    d.polygon([(cx - 30, by + 2), (cx, by - 14), (cx + 30, by + 2), (cx, by + 19)], fill=(20, 14, 12, 95))
    final_img.alpha_composite(outlined)
    return final_img


def _build_scaffold_25d() -> Image.Image:
    W, H = 36, 44
    body = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = body.load()
    cx, by = 18, 35
    # Stacked timber corner poles & crossbeams forming iso scaffolding frame
    for px_x, px_y in [(cx - 10, by - 5), (cx + 10, by - 5), (cx, by), (cx, by - 10)]:
        for dy in range(-22, 1):
            for dx in (0, 1):
                px[px_x + dx, px_y + dy] = WOOD_HI if dx == 0 else WOOD_SHD
    # Diagonal & horizontal planks
    for k in range(0, 11):
        lx = cx - 10 + k
        rx = cx + 10 - k
        ly = by - 12 + int(k * 0.5)
        for off_y in (0, -10):
            px[lx, ly + off_y] = WOOD_LIT
            px[lx, ly + off_y + 1] = WOOD_SHD
            px[rx, ly + off_y] = WOOD_MID
            px[rx, ly + off_y + 1] = WOOD_SHD
    # Stacked cut stone blocks on platform base
    _draw_iso_prism(px, W, H, cx, by - 1, 7, 4, 6, STONE_LIT, STONE_SHD, STONE_HI, STONE_DARK, STONE_MID, 3, "flat")
    return _add_outline(body)


def _build_builder_sprite() -> Image.Image:
    # 32x32 Royal Builder facing RIGHT with gold hard-hat, leather apron & iron hammer
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Boots & legs
    d.rectangle([10, 24, 14, 28], fill=(82, 46, 28, 255))
    d.rectangle([17, 24, 21, 28], fill=(64, 34, 22, 255))
    # Tunic + brown leather apron
    d.rectangle([9, 15, 22, 24], fill=(59, 110, 178, 255))
    d.rectangle([11, 16, 20, 24], fill=(154, 92, 46, 255))  # apron
    d.rectangle([11, 19, 20, 21], fill=(218, 148, 34, 255)) # tool belt buckle
    # Head facing RIGHT
    d.rectangle([11, 9, 20, 16], fill=(246, 204, 168, 255))
    d.rectangle([17, 11, 18, 13], fill=(36, 20, 18, 255))   # eye
    d.rectangle([13, 14, 19, 16], fill=(168, 86, 42, 255))  # beard
    # Yellow-gold builder's helmet + brim facing right
    d.ellipse([9, 4, 21, 11], fill=(250, 204, 21, 255))
    d.rectangle([10, 9, 23, 11], fill=(218, 148, 22, 255))
    # Right arm raised holding Iron Hammer forward-right
    d.rectangle([18, 15, 23, 19], fill=(246, 204, 168, 255))
    d.line([22, 18, 24, 9], fill=(142, 82, 38, 255), width=2) # handle
    d.rectangle([20, 6, 28, 11], fill=(176, 184, 196, 255)) # iron hammerhead
    d.rectangle([25, 6, 28, 11], fill=(226, 232, 240, 255))
    return _add_outline(img)


def _build_25d_tower(tid: str) -> Image.Image:
    W, H = 36, 48
    body = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = body.load()
    cx, by = 18, 41

    if tid == "archer":
        _draw_iso_prism(px, W, H, cx, by, 10, 6, 20, STONE_LIT, STONE_SHD, STONE_HI, STONE_DARK, WOOD_LIT, 4, "flat")
        _draw_iso_prism(px, W, H, cx, by - 20, 11, 6, 6, WOOD_LIT, WOOD_SHD, WOOD_HI, WOOD_SHD, WOOD_MID, 3, "flat")
        _draw_iso_pyramid_roof(px, W, H, cx, by - 26, 12, 7, 11, WOOD_LIT, WOOD_SHD, WOOD_HI)
        px[cx - 4, by - 12] = (38, 20, 18, 255)
        px[cx + 4, by - 12] = (38, 20, 18, 255)

    elif tid == "catapult":
        _draw_iso_prism(px, W, H, cx, by, 12, 7, 15, STONE_LIT, STONE_SHD, STONE_HI, STONE_DARK, STONE_MID, 4, "crenellated")
        # Angled timber catapult frame & stone boulder atop deck
        d = ImageDraw.Draw(body)
        d.line([cx - 5, by - 18, cx + 5, by - 26], fill=WOOD_HI, width=2)
        d.line([cx + 4, by - 17, cx - 6, by - 27], fill=WOOD_LIT, width=2)
        d.ellipse([cx - 8, by - 31, cx - 2, by - 25], fill=IRON_HI)

    elif tid == "mage":
        _draw_iso_prism(px, W, H, cx, by, 9, 5, 22, STONE_LIT, STONE_SHD, STONE_HI, STONE_DARK, STONE_MID, 4, "flat")
        _draw_iso_pyramid_roof(px, W, H, cx, by - 22, 11, 6, 12, BLUE_LIT, BLUE_SHD, BLUE_HI)
        # Floating glowing arcane orb
        d = ImageDraw.Draw(body)
        d.ellipse([cx - 3, by - 40, cx + 3, by - 34], fill=CYAN_MID)
        d.rectangle([cx - 1, by - 39, cx + 1, by - 37], fill=CYAN_CORE)
        px[cx - 4, by - 12] = BLUE_HI
        px[cx + 4, by - 12] = BLUE_LIT

    elif tid == "barracks":
        _draw_iso_prism(px, W, H, cx, by, 12, 7, 16, WOOD_LIT, WOOD_SHD, WOOD_HI, STONE_DARK, WOOD_MID, 4, "flat")
        _draw_iso_pyramid_roof(px, W, H, cx, by - 16, 13, 7, 10, RED_LIT, RED_SHD, RED_HI)
        # Arched barracks door & crimson banner
        for y in range(by - 9, by):
            for x in range(cx - 7, cx - 3):
                px[x, y] = (46, 24, 20, 255)
        for y in range(by - 25, by - 16):
            px[cx + 5, y] = GOLD_HI if y == by - 25 else RED_HI

    elif tid == "dragon_spire":
        _draw_iso_prism(px, W, H, cx, by, 10, 6, 22, DARK_OB, DARK_SHD, GOLD_MID, OUTLINE, GOLD_SHD, 4, "crenellated")
        # Blazing dragon fire brazier atop spire
        d = ImageDraw.Draw(body)
        d.ellipse([cx - 5, by - 31, cx + 5, by - 23], fill=RED_LIT)
        d.polygon([(cx - 4, by - 27), (cx, by - 39), (cx + 4, by - 27)], fill=FIRE_MID)
        d.polygon([(cx - 2, by - 27), (cx, by - 35), (cx + 2, by - 27)], fill=FIRE_HI)

    elif tid == "frost_obelisk":
        _draw_iso_prism(px, W, H, cx, by, 10, 6, 13, STONE_LIT, STONE_SHD, STONE_HI, STONE_DARK, CYAN_SHD, 4, "flat")
        # Faceted glacial crystal obelisk
        for yy in range(by - 39, by - 13):
            frac = (yy - (by - 39)) / 26.0
            hw = max(1, int(round(6.0 * (1.0 - abs(frac - 0.55)))))
            for dx in range(-hw, hw + 1):
                px[cx + dx, yy] = CYAN_CORE if dx < -hw * 0.3 else (CYAN_MID if dx <= 0 else CYAN_SHD)

    elif tid == "storm_pylon":
        _draw_iso_prism(px, W, H, cx, by, 10, 6, 17, IRON_MID, IRON_SHD, IRON_HI, OUTLINE, STONE_MID, 4, "flat")
        # Dual copper/gold tesla rings + sparking crown
        for y_ring in (by - 22, by - 28):
            for dx in range(-6, 7):
                px[cx + dx, y_ring] = GOLD_HI if dx <= 0 else GOLD_MID
                px[cx + dx, y_ring + 1] = GOLD_SHD
        for dy in range(-35, -17):
            px[cx - 1, by + dy] = IRON_HI
            px[cx, by + dy] = IRON_MID
        px[cx, by - 37] = GOLD_HI
        px[cx - 3, by - 35] = CYAN_CORE
        px[cx + 3, by - 34] = GOLD_HI

    elif tid == "tax_bastion":
        _draw_iso_prism(px, W, H, cx, by, 11, 6, 20, STONE_LIT, STONE_SHD, STONE_HI, STONE_DARK, GOLD_MID, 4, "flat")
        _draw_iso_pyramid_roof(px, W, H, cx, by - 20, 10, 6, 12, GOLD_MID, GOLD_SHD, GOLD_HI)
        for y in range(by - 12, by - 6):
            px[cx - 4, y] = GOLD_HI
            px[cx + 4, y] = GOLD_MID

    elif tid == "paladin_keep":
        _draw_iso_prism(px, W, H, cx, by, 11, 6, 21, IVORY_LIT, IVORY_SHD, IVORY_HI, STONE_MID, GOLD_HI, 4, "crenellated")
        _draw_iso_pyramid_roof(px, W, H, cx, by - 21, 9, 5, 11, BLUE_LIT, BLUE_SHD, GOLD_HI)
        for dy in range(-14, -7):
            px[cx - 4, by + dy] = GOLD_HI
            px[cx + 4, by + dy] = GOLD_MID

    elif tid == "infirmary":
        TEAL_HI = (94, 226, 178, 255)
        TEAL_LIT = (38, 166, 124, 255)
        TEAL_SHD = (22, 108, 84, 255)
        _draw_iso_prism(px, W, H, cx, by, 12, 7, 15, IVORY_LIT, IVORY_SHD, IVORY_HI, STONE_MID, IVORY_HI, 4, "flat")
        _draw_iso_pyramid_roof(px, W, H, cx, by - 15, 13, 7, 11, TEAL_LIT, TEAL_SHD, TEAL_HI)
        # Golden lantern finial at peak
        px[cx, by - 28] = GOLD_HI
        px[cx, by - 27] = GOLD_MID
        # Arched timber doorway on front-right facade
        for y in range(by - 8, by + 1):
            for x in range(cx + 3, cx + 7):
                px[x, y] = WOOD_SHD if y > by - 7 else WOOD_LIT
        # Bold white emblem + crimson medical cross on front-left facade
        for dy in range(-11, -4):
            for dx in range(-8, -1):
                px[cx + dx, by + dy] = IVORY_HI
        for dx in range(-6, -1):
            px[cx + dx, by - 8] = RED_HI
        for dy in range(-10, -5):
            px[cx - 4, by + dy] = RED_LIT
        # Crisp crimson cross badge atop gable
        for dx in range(-2, 3):
            px[cx + dx, by - 20] = RED_HI
        for dy in range(-22, -17):
            px[cx, by + dy] = RED_HI

    outlined = _add_outline(body)
    final_img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(final_img)
    d.polygon([(cx - 12, by + 1), (cx, by - 6), (cx + 12, by + 1), (cx, by + 7)], fill=(20, 14, 12, 90))
    final_img.alpha_composite(outlined)
    return final_img


def main() -> None:
    env_dir = Path("approved_assets/aethel/env")
    hero_dir = Path("approved_assets/aethel/heroes")
    tw_dir = Path("approved_assets/aethel/towers")
    env_dir.mkdir(parents=True, exist_ok=True)
    hero_dir.mkdir(parents=True, exist_ok=True)
    tw_dir.mkdir(parents=True, exist_ok=True)

    _build_citadel_25d().save(env_dir / "citadel_keep_25d_iso.png")
    _build_scaffold_25d().save(env_dir / "build_scaffold_25d.png")
    _build_builder_sprite().save(hero_dir / "builder_worker.png")

    for tid in ["archer", "catapult", "mage", "barracks", "infirmary",
                "dragon_spire", "frost_obelisk", "storm_pylon", "tax_bastion", "paladin_keep"]:
        im_t = _build_25d_tower(tid)
        im_t.save(tw_dir / f"tower_25d_{tid}.png")
        gd_tw = Path("godot/assets/towers")
        if gd_tw.exists():
            im_t.save(gd_tw / f"tower_25d_{tid}.png")

    # Export crisp 32x32 icon for Citadel Infirmary
    inf_full = Image.open(tw_dir / "tower_25d_infirmary.png").convert("RGBA")
    inf_crop = inf_full.crop((2, 12, 34, 44))
    inf_crop.save(tw_dir / "aethel_infirmary_star1.png")
    gd_tw = Path("godot/assets/towers")
    if gd_tw.exists():
        inf_crop.save(gd_tw / "aethel_infirmary_star1.png")

    print("Generated 2.5D Citadel, Scaffolding, Builder sprite, and 10x 2.5D Isometric Towers (incl. Infirmary).")


if __name__ == "__main__":
    main()
