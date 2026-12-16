#!/usr/bin/env python3
"""Generate cohesive 16-bit pixel-art diagonal wall strips, corner bastions, plot pads, and rail UI icons
matching aethel_citadel_gate.png, wall_wood.png, wall_stone.png, wall_steel.png, and wall_breach.png."""

from pathlib import Path
from PIL import Image, ImageDraw
import random

OUTLINE = (36, 16, 14, 255)
SHADOW_COL = (24, 16, 12, 115)

# Warm sandstone / ochre palette matching aethel_citadel_gate.png & wall_stone.png
STONE_HI = (228, 192, 134, 255)
STONE_LIT = (186, 144, 106, 255)
STONE_MID = (150, 110, 82, 255)
STONE_SHD = (112, 78, 62, 255)
STONE_DARK = (82, 54, 44, 255)

# Warm timber palisade palette matching wall_wood.png
WOOD_HI = (232, 164, 62, 255)
WOOD_LIT = (188, 106, 36, 255)
WOOD_MID = (146, 74, 24, 255)
WOOD_SHD = (102, 48, 20, 255)
IRON_MID = (98, 82, 92, 255)
IRON_HI = (144, 128, 138, 255)
IRON_SHD = (64, 52, 60, 255)

# Runic T3 accents matching wall_steel.png
RUNE_CORE = (192, 246, 255, 255)
RUNE_MID = (44, 196, 248, 255)
RUNE_GLOW = (22, 134, 212, 255)

# Gold & royal accents
GOLD_HI = (252, 224, 96, 255)
GOLD_MID = (218, 146, 34, 255)
GOLD_SHD = (158, 92, 22, 255)
RED_LIT = (214, 44, 40, 255)
RED_SHD = (140, 22, 26, 255)

# Wall sprite canvas (1 native px = 2 world px): center (58, 60) -> spans x=8..108, y=31..89
WW, WH = 116, 96
WALL_X0, WALL_X1 = 8, 108
WALL_CY = 60


def _add_pixel_outline(img: Image.Image) -> Image.Image:
    """Add crisp 1px dark #24100e outline around opaque pixels (excluding ground shadow alpha < 200)."""
    w, h = img.size
    src = img.load()
    out = img.copy()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] >= 200:
                continue
            has_nbr = False
            for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] >= 200:
                    has_nbr = True
                    break
            if has_nbr:
                dst[x, y] = OUTLINE
    return out


def _y_at(x: int, slash: bool) -> float:
    # slash ('/'): bottom-left (8, 89) -> top-right (108, 31)
    # backslash ('\\'): top-left (8, 31) -> bottom-right (108, 89)
    t = (x - WALL_X0) / float(WALL_X1 - WALL_X0)
    if slash:
        return (WALL_CY + 29.0) * (1.0 - t) + (WALL_CY - 29.0) * t
    return (WALL_CY - 29.0) * (1.0 - t) + (WALL_CY + 29.0) * t


def _draw_wall_sprite(tier: int, slash: bool, breached: bool = False) -> Image.Image:
    # Render opaque structure onto solid layer, add crisp 1px pixel outline, then place soft shadow under
    body = Image.new("RGBA", (WW, WH), (0, 0, 0, 0))
    px = body.load()

    wall_h = 16 if tier == 1 else (18 if tier == 2 else 20)
    rng = random.Random(tier * 101 + (7 if slash else 19))

    for x in range(WALL_X0 + 4, WALL_X1 - 3):
        t = (x - WALL_X0) / float(WALL_X1 - WALL_X0)
        yb = int(round(_y_at(x, slash)))

        if breached:
            # Only broken jagged masonry stubs at both ends + gap across middle
            if 0.25 < t < 0.75:
                continue
            stub_frac = (0.25 - t) / 0.25 if t <= 0.25 else (t - 0.75) / 0.25
            h_cur = max(4, int(round(13.0 * stub_frac + (x % 3) * 1.5)))
        else:
            h_cur = wall_h

        if tier == 1 and not breached:
            # Tier 1: Sharpened timber stakes + dual iron bands
            log_idx = (x - WALL_X0) // 4
            in_log = (x - WALL_X0) % 4
            point_tip = 2 if in_log in (1, 2) else 0
            top_y = yb - h_cur - point_tip
            for y in range(top_y, yb + 1):
                if not (0 <= y < WH):
                    continue
                if y == yb - 4 or y == yb - 11:
                    # Horizontal iron strap with brass rivets
                    if x % 8 in (2, 3):
                        px[x, y] = GOLD_HI if (y == yb - 11) else GOLD_MID
                    elif in_log == 0:
                        px[x, y] = IRON_SHD
                    else:
                        px[x, y] = IRON_HI if not slash else IRON_MID
                elif y <= top_y + 1:
                    px[x, y] = WOOD_HI
                elif in_log == 0:
                    px[x, y] = WOOD_SHD
                elif in_log == 1:
                    px[x, y] = WOOD_LIT if not slash else WOOD_MID
                elif in_log == 2:
                    px[x, y] = WOOD_MID if not slash else WOOD_SHD
                else:
                    px[x, y] = WOOD_SHD
            # Wooden rear walkway beam behind parapet top
            if x % 4 != 0:
                for wy in range(top_y + 2, top_y + 5):
                    if 0 <= wy < WH and wy > yb - h_cur:
                        pass
        else:
            # Tier 2 / Tier 3 / Breached Stone Brick Wall
            # Battlement merlons every 12 px on intact stone walls
            is_merlon = (not breached) and ((x - WALL_X0) % 12 < 6)
            m_boost = 4 if is_merlon else 0
            top_y = yb - h_cur - m_boost

            for y in range(top_y, yb + 1):
                if not (0 <= y < WH):
                    continue
                row = (yb - y) // 4
                brick_off = 3 if (row % 2 == 1) else 0
                is_mortar_h = ((yb - y) % 4 == 0) and (y > top_y + 3)
                is_mortar_v = ((x + brick_off) % 6 == 0) and (y > top_y + 3)

                # Top beveled parapet edge (2px thick sunlit ledge)
                if y <= top_y + 2:
                    px[x, y] = STONE_HI if not slash else STONE_LIT
                elif tier == 3 and not breached and ((x - WALL_X0) % 24 in (10, 11, 12)) and (yb - 13 <= y <= yb - 4):
                    # Glowing Cyan Rune Inset Pillar every 24px
                    if y in (yb - 12, yb - 5) or (x - WALL_X0) % 24 != 11:
                        px[x, y] = RUNE_GLOW
                    elif (yb - y) % 2 == 0:
                        px[x, y] = RUNE_CORE
                    else:
                        px[x, y] = RUNE_MID
                elif is_mortar_h or is_mortar_v:
                    px[x, y] = STONE_DARK
                else:
                    # Directional warm stone face shading
                    if slash:
                        col = STONE_SHD if rng.random() < 0.72 else STONE_MID
                    else:
                        col = STONE_LIT if rng.random() < 0.72 else STONE_MID
                    # Darken near wall base
                    if y >= yb - 2:
                        col = STONE_SHD
                    px[x, y] = col

    # Add Arched Fortress Gatehouse at wall midpoint (x in 52..64) on intact walls
    if not breached:
        gate_cx = WW // 2  # 58
        for x in range(gate_cx - 7, gate_cx + 8):
            yb = int(round(_y_at(x, slash)))
            dist_c = abs(x - gate_cx)
            # Raised fortified gatehouse lintel crest
            top_g = yb - (wall_h + (5 if dist_c <= 5 else 3))
            for y in range(top_g, yb + 1):
                if not (0 <= y < WH):
                    continue
                is_pillar = (dist_c in (5, 6))
                if y <= top_g + 1:
                    px[x, y] = GOLD_HI if dist_c <= 1 else (WOOD_HI if tier == 1 else STONE_HI)
                elif is_pillar:
                    px[x, y] = (WOOD_LIT if tier == 1 else STONE_LIT) if (x < gate_cx) else (WOOD_SHD if tier == 1 else STONE_SHD)
                else:
                    # Arch cutout: semicircular arch top around y = yb - 10 + (dist_c^2 // 6)
                    arch_h = 11 - (dist_c * dist_c) // 5
                    if dist_c <= 4 and y >= yb - arch_h:
                        # Iron portcullis bars + warm interior lantern glow
                        if (x - gate_cx) % 2 == 0 and y < yb - 2:
                            px[x, y] = IRON_SHD
                        elif dist_c <= 2 and y >= yb - 6:
                            px[x, y] = (232, 154, 54, 255) if (y >= yb - 4) else (168, 92, 34, 255)
                        else:
                            px[x, y] = (42, 24, 22, 255)
                    elif y == yb - arch_h - 1 and dist_c <= 4:
                        px[x, y] = GOLD_MID if tier == 3 else (STONE_HI if tier >= 2 else IRON_HI)
                    else:
                        px[x, y] = (WOOD_MID if tier == 1 else STONE_MID)

    # Add broken stone rubble chunks in gap for breached walls
    if breached:
        for rk in range(-3, 4):
            cx = WW // 2 + rk * 7 + (rk % 2) * 2
            cy = int(round(_y_at(cx, slash))) + (rk % 3) - 1
            for dy in range(-2, 3):
                for dx in range(-3, 4):
                    if abs(dx) + abs(dy) <= 3:
                        xx, yy = cx + dx, cy + dy
                        if 0 <= xx < WW and 0 <= yy < WH:
                            px[xx, yy] = STONE_HI if dy < 0 else (STONE_SHD if dy > 0 else STONE_MID)

    outlined = _add_pixel_outline(body)

    # Layer soft ground contact shadow underneath
    final_img = Image.new("RGBA", (WW, WH), (0, 0, 0, 0))
    sh_px = final_img.load()
    for x in range(WALL_X0 + 4, WALL_X1 - 3):
        yb = int(round(_y_at(x, slash)))
        t = (x - WALL_X0) / float(WALL_X1 - WALL_X0)
        if breached and 0.25 < t < 0.75:
            continue
        for dy in range(1, 5):
            yy = yb + dy
            if 0 <= yy < WH:
                sh_px[x + 1 if slash else x - 1, yy] = (20, 14, 10, 95 if dy <= 2 else 55)

    final_img.alpha_composite(outlined)
    return final_img


def _draw_corner_bastion() -> Image.Image:
    # 36x48 native px -> grounded around (18, 40)
    W_B, H_B = 36, 48
    body = Image.new("RGBA", (W_B, H_B), (0, 0, 0, 0))
    px = body.load()

    cx, base_y = 18, 41
    hw, hh = 9, 5
    h_tower = 21

    # Extrude diamond prism matching SW bright sun / SE shaded stone
    for x in range(cx - hw, cx + hw + 1):
        rel = abs(x - cx) / float(hw)
        yb = base_y + int(round((1.0 - rel) * hh))
        yt_front = yb - h_tower
        for y in range(yt_front, yb + 1):
            is_west = (x <= cx)
            row = (yb - y) // 4
            brick_v = ((x + (2 if row % 2 else 0)) % 5 == 0)
            brick_h = ((yb - y) % 4 == 0)
            if y <= yt_front + 1:
                px[x, y] = STONE_HI
            elif brick_v or brick_h:
                px[x, y] = STONE_DARK
            else:
                px[x, y] = STONE_LIT if is_west else STONE_SHD

    # Top walkable diamond platform + raised corner battlements
    for dy in range(-hh, hh + 1):
        span_x = int(round(hw * (1.0 - abs(dy) / float(hh))))
        for dx in range(-span_x, span_x + 1):
            xx = cx + dx
            yy = base_y - h_tower + dy
            if 0 <= yy < H_B:
                if abs(dx) == span_x or abs(dy) == hh:
                    px[xx, yy] = STONE_HI
                else:
                    px[xx, yy] = STONE_MID if ((xx + yy) % 3) else STONE_LIT

    # Crenelated corner turrets / merlons on top rim
    for mx, my in [(cx - 8, base_y - h_tower), (cx + 8, base_y - h_tower), (cx, base_y - h_tower + 4), (cx, base_y - h_tower - 5)]:
        for dy in range(-3, 2):
            for dx in range(-2, 3):
                px[mx + dx, my + dy] = STONE_HI if dy < -1 else (STONE_LIT if dx <= 0 else STONE_MID)

    # Dark arrow slits on left & right walls
    for sx in [cx - 4, cx + 4]:
        for sy in range(base_y - 12, base_y - 6):
            px[sx, sy] = (46, 26, 22, 255)
            px[sx, base_y - 11] = GOLD_MID  # faint lantern glint

    # Gold trim ring near parapet
    for x in range(cx - hw, cx + hw + 1):
        rel = abs(x - cx) / float(hw)
        yb = base_y + int(round((1.0 - rel) * hh)) - h_tower + 3
        px[x, yb] = GOLD_HI if x <= cx else GOLD_MID

    # Stone brazier cup at turret center
    b_y = base_y - h_tower
    for dx in range(-2, 3):
        px[cx + dx, b_y] = IRON_MID
    px[cx, b_y - 1] = GOLD_SHD

    outlined = _add_pixel_outline(body)
    final_img = Image.new("RGBA", (W_B, H_B), (0, 0, 0, 0))
    draw = ImageDraw.Draw(final_img)
    draw.ellipse([cx - 10, base_y - 1, cx + 11, base_y + 5], fill=(20, 14, 10, 95))
    final_img.alpha_composite(outlined)
    return final_img


def _draw_pad_sprites():
    # L3 Stone Flagstone Mat (32x22)
    l3 = Image.new("RGBA", (32, 22), (0, 0, 0, 0))
    px3 = l3.load()
    cx, cy = 16, 11
    for y in range(2, 20):
        for x in range(3, 29):
            d = ((x - cx) / 11.5) ** 2 + ((y - cy) / 7.5) ** 2
            if d <= 1.0:
                if d > 0.78:
                    px3[x, y] = STONE_MID if y < cy + 2 else STONE_SHD
                elif (x % 6 == 0 or y % 5 == 0):
                    px3[x, y] = STONE_DARK
                else:
                    px3[x, y] = STONE_HI if (x + y) < 25 else STONE_LIT
    l3 = _add_pixel_outline(l3)

    # L1 Timber-Pegged Earth Dugout (32x22)
    l1 = Image.new("RGBA", (32, 22), (0, 0, 0, 0))
    px1 = l1.load()
    for y in range(3, 19):
        for x in range(4, 28):
            d = ((x - cx) / 11.0) ** 2 + ((y - cy) / 6.8) ** 2
            if d <= 1.0:
                if d > 0.76:
                    px1[x, y] = (146, 104, 62, 220) if (x + y) % 3 else (106, 72, 42, 220)
                else:
                    px1[x, y] = (128, 102, 66, 175) if ((x ^ y) & 1) else (112, 88, 56, 165)
    # 4 tiny wooden corner stakes
    for sx, sy in [(7, 7), (24, 7), (7, 15), (24, 15)]:
        px1[sx, sy] = WOOD_HI
        px1[sx, sy + 1] = WOOD_SHD
        px1[sx - 1, sy] = OUTLINE
        px1[sx + 1, sy] = OUTLINE
    return l3, l1


def _draw_rail_icons() -> dict[str, Image.Image]:
    icons = {}

    # 1. tab_gamble.png: Classic Wooden Mini Slot Cabinet / Lucky Red Lever (32x32)
    g = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(g)
    # Wood frame
    d.rectangle([3, 4, 23, 27], fill=(92, 50, 28, 255))
    d.rectangle([5, 6, 21, 9], fill=(218, 146, 34, 255)) # Gold top banner
    d.rectangle([5, 11, 21, 24], fill=(235, 220, 185, 255)) # Cream reels
    d.line([10, 11, 10, 24], fill=(92, 61, 40, 255))
    d.line([16, 11, 16, 24], fill=(92, 61, 40, 255))
    # Lucky gold/emerald pips inside reels
    d.rectangle([6, 15, 9, 19], fill=(248, 204, 48, 255))
    d.rectangle([12, 14, 15, 18], fill=(34, 197, 94, 255))
    d.rectangle([17, 16, 20, 20], fill=(248, 204, 48, 255))
    # Mechanical arm + red ball
    d.rectangle([23, 18, 27, 21], fill=(100, 116, 139, 255))
    d.line([26, 9, 26, 19], fill=(226, 232, 240, 255), width=2)
    d.ellipse([23, 5, 29, 11], fill=(220, 38, 38, 255))
    icons["tab_gamble"] = _add_pixel_outline(g)

    # 2. tab_tax.png: Royal Tax Parchment Scroll with Wax Seal (32x32)
    t = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(t)
    d.rectangle([7, 5, 24, 26], fill=(236, 214, 166, 255))
    d.rectangle([5, 4, 26, 8], fill=(212, 180, 122, 255)) # Top curl
    d.rectangle([5, 24, 26, 28], fill=(192, 156, 98, 255)) # Bottom curl
    # Gold crown emblem + text lines
    d.rectangle([11, 10, 20, 13], fill=(234, 179, 8, 255))
    d.line([10, 16, 21, 16], fill=(120, 82, 48, 255), width=2)
    d.line([10, 19, 18, 19], fill=(120, 82, 48, 255), width=2)
    # Red royal wax seal
    d.ellipse([17, 19, 25, 27], fill=(196, 28, 28, 255))
    d.ellipse([19, 21, 23, 25], fill=(239, 68, 68, 255))
    icons["tab_tax"] = _add_pixel_outline(t)

    # 3. tab_shop.png: Merchant Coin Satchel & Gold Coin (32x32)
    s = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(s)
    # Merchant bag body
    d.ellipse([6, 10, 24, 27], fill=(154, 96, 46, 255))
    d.ellipse([8, 12, 18, 23], fill=(186, 122, 62, 255))
    d.rectangle([11, 6, 19, 11], fill=(138, 82, 38, 255))
    d.rectangle([10, 10, 20, 12], fill=(234, 179, 8, 255)) # Gold cinch cord
    # Big shiny gold coin badge overlapping front-right
    d.ellipse([15, 16, 27, 28], fill=(234, 165, 24, 255))
    d.ellipse([17, 18, 25, 26], fill=(252, 224, 84, 255))
    d.line([21, 19, 21, 25], fill=(180, 104, 16, 255))
    icons["tab_shop"] = _add_pixel_outline(s)

    # 4. tab_deck.png: Fanned Card Deck / Magic Symbol Cards (32x32)
    dk = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(dk)
    # Back card (blue tint)
    d.rectangle([5, 6, 19, 25], fill=(59, 130, 246, 255))
    d.rectangle([7, 8, 17, 23], fill=(30, 64, 175, 255))
    # Front card (cream parchment + gold diamond emblem)
    d.rectangle([11, 8, 26, 27], fill=(242, 226, 188, 255))
    d.rectangle([13, 10, 24, 25], fill=(218, 194, 146, 255))
    d.polygon([(18, 13), (22, 17), (18, 22), (14, 17)], fill=(234, 179, 8, 255))
    icons["tab_deck"] = _add_pixel_outline(dk)

    return icons


def main() -> None:
    env_dir = Path("approved_assets/aethel/env")
    ui_dir = Path("approved_assets/aethel/ui")
    env_dir.mkdir(parents=True, exist_ok=True)
    ui_dir.mkdir(parents=True, exist_ok=True)

    for tier in [1, 2, 3]:
        _draw_wall_sprite(tier, slash=True, breached=False).save(env_dir / f"wall_iso_t{tier}_slash.png")
        _draw_wall_sprite(tier, slash=False, breached=False).save(env_dir / f"wall_iso_t{tier}_backslash.png")

    _draw_wall_sprite(2, slash=True, breached=True).save(env_dir / "wall_iso_breach_slash.png")
    _draw_wall_sprite(2, slash=False, breached=True).save(env_dir / "wall_iso_breach_backslash.png")

    _draw_corner_bastion().save(env_dir / "bastion_corner_pixel.png")
    l3, l1 = _draw_pad_sprites()
    l3.save(env_dir / "pad_l3_stone.png")
    l1.save(env_dir / "pad_l1_earth.png")

    for name, ico in _draw_rail_icons().items():
        ico.save(ui_dir / f"{name}.png")

    print("Generated 8 iso walls + bastion + 2 pads + 4 rail icons.")


if __name__ == "__main__":
    main()
