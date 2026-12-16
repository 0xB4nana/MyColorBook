#!/usr/bin/env python3
"""Generate complete crisp 16-bit pixel-art UI, Cloud, Wave Medallion & Gamble Cabinet asset kit (v2.15).
All sprites use strict integer-pixel geometry, stepped/beveled borders, #1a0e14 ink outlines, and zero blurry anti-aliasing.
"""

from pathlib import Path
from PIL import Image, ImageDraw
import math

ROOT = Path(__file__).resolve().parent.parent
UI_DIR = ROOT / "godot" / "assets" / "ui"
ENV_DIR = ROOT / "godot" / "assets" / "env"

INK = (26, 14, 20, 255)          # #1a0e14 deep ink outline
TRANSP = (0, 0, 0, 0)


def _new(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w, h), TRANSP)


def _px(img: Image.Image, x: int, y: int, col: tuple[int, int, int, int]) -> None:
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), col)


def _rect(img: Image.Image, x0: int, y0: int, x1: int, y1: int, col: tuple[int, int, int, int]) -> None:
    for y in range(max(0, y0), min(img.height, y1 + 1)):
        for x in range(max(0, x0), min(img.width, x1 + 1)):
            img.putpixel((x, y), col)


def _disc(img: Image.Image, cx: int, cy: int, r: float, col: tuple[int, int, int, int]) -> None:
    r2 = r * r
    for y in range(max(0, int(cy - r - 1)), min(img.height, int(cy + r + 2))):
        for x in range(max(0, int(cx - r - 1)), min(img.width, int(cx + r + 2))):
            if (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r2:
                img.putpixel((x, y), col)


def _draw_bevel_box(
    w: int, h: int,
    fill: tuple[int, int, int, int],
    hi: tuple[int, int, int, int],
    shd: tuple[int, int, int, int],
    outer: tuple[int, int, int, int] = INK,
    inner_line: tuple[int, int, int, int] | None = None,
    stepped: bool = True,
    rivets: tuple[int, int, int, int] | None = None,
    shift_pressed: bool = False,
) -> Image.Image:
    im = _new(w, h)
    # Fill interior
    _rect(im, 1, 1, w - 2, h - 2, fill)
    if stepped:
        # Remove outer 1x1 corners for crisp stepped pixel frame
        for cx, cy in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]:
            _px(im, cx, cy, TRANSP)
        # Outer ink border
        for x in range(1, w - 1):
            _px(im, x, 0, outer)
            _px(im, x, h - 1, outer)
        for y in range(1, h - 1):
            _px(im, 0, y, outer)
            _px(im, w - 1, y, outer)
        # Stepped corner pixels
        for cx, cy in [(1, 1), (w - 2, 1), (1, h - 2), (w - 2, h - 2)]:
            _px(im, cx, cy, outer)
    else:
        _rect(im, 0, 0, w - 1, 0, outer)
        _rect(im, 0, h - 1, w - 1, h - 1, outer)
        _rect(im, 0, 0, 0, h - 1, outer)
        _rect(im, w - 1, 0, w - 1, h - 1, outer)

    # 3D highlight / shadow bevel
    top_c = shd if shift_pressed else hi
    bot_c = hi if shift_pressed else shd
    _rect(im, 2, 1, w - 3, 1, top_c)
    _rect(im, 1, 2, 1, h - 3, top_c)
    _rect(im, 2, h - 2, w - 3, h - 2, bot_c)
    _rect(im, w - 2, 2, w - 2, h - 3, bot_c)

    if inner_line is not None:
        _rect(im, 3, 3, w - 4, 3, inner_line)
        _rect(im, 3, h - 4, w - 4, h - 4, inner_line)
        _rect(im, 3, 3, 3, h - 4, inner_line)
        _rect(im, w - 4, 3, w - 4, h - 4, inner_line)

    if rivets is not None:
        r_hi = (min(255, rivets[0] + 40), min(255, rivets[1] + 40), min(255, rivets[2] + 30), 255)
        r_shd = (max(0, rivets[0] - 55), max(0, rivets[1] - 55), max(0, rivets[2] - 45), 255)
        offs = [(4, 4), (w - 6, 4), (4, h - 6), (w - 6, h - 6)]
        for rx, ry in offs:
            _px(im, rx, ry, r_hi)
            _px(im, rx + 1, ry, rivets)
            _px(im, rx, ry + 1, rivets)
            _px(im, rx + 1, ry + 1, r_shd)
    return im


def _make_clouds() -> None:
    """3 crisp layered pixel-art clouds for weather_25d.gd."""
    specs = [
        ("env_cloud_1.png", 64, 28, [(16, 17, 9), (28, 12, 12), (41, 14, 10), (51, 18, 7)]),
        ("env_cloud_2.png", 84, 34, [(14, 22, 10), (28, 15, 14), (44, 12, 15), (60, 17, 12), (71, 22, 8)]),
        ("env_cloud_3.png", 52, 24, [(13, 14, 8), (24, 10, 10), (36, 14, 8)]),
    ]
    C_OUT = (82, 96, 126, 220)
    C_SHD = (176, 194, 222, 235)
    C_MID = (224, 234, 248, 245)
    C_HI = (252, 250, 242, 252)

    for fname, w, h, puffs in specs:
        base = _new(w, h)
        # Union silhouette
        for cx, cy, r in puffs:
            _disc(base, cx, cy, r, C_MID)
        # Flat fluffy underside base bar
        min_x = min(p[0] - p[2] + 2 for p in puffs)
        max_x = max(p[0] + p[2] - 2 for p in puffs)
        base_y = max(p[1] + int(p[2] * 0.55) for p in puffs)
        _rect(base, min_x, base_y - 6, max_x, min(h - 2, base_y), C_MID)

        # Shade upper highlight and lower belly
        px = base.load()
        for y in range(h):
            for x in range(w):
                if px[x, y][3] == 0:
                    continue
                is_top = (y == 0 or px[x, y - 1][3] == 0 or (y >= 2 and px[x, y - 2][3] == 0))
                is_bot = (y >= h - 3 or px[x, y + 1][3] == 0 or px[x, min(h - 1, y + 2)][3] == 0 or y >= base_y - 3)
                if is_top:
                    px[x, y] = C_HI
                elif is_bot:
                    # Subtle checkerboard transition above bottom shade
                    if y == base_y - 3 and (x + y) % 2 == 0:
                        px[x, y] = C_MID
                    else:
                        px[x, y] = C_SHD

        # Crisp 1px cool-slate outer rim
        out = base.copy()
        opx = out.load()
        for y in range(h):
            for x in range(w):
                if px[x, y][3] > 0:
                    continue
                for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] > 0:
                        opx[x, y] = C_OUT
                        break
        out.save(ENV_DIR / fname)


def _make_wave_medallion(is_night: bool) -> Image.Image:
    """96x110 ornate celestial Wave Medallion (matching Image 3) with Day or Night sky dome."""
    W, H = 96, 110
    im = _new(W, H)
    cx, cy = 48, 63
    r_outer = 39.0
    r_mid = 34.5
    r_inner = 29.5

    STEEL_DARK = (32, 24, 52, 255)
    STEEL_MID = (58, 46, 90, 255)
    STEEL_HI = (104, 90, 142, 255)
    RIM_SILVER = (176, 188, 212, 255)
    GOLD_HI = (254, 232, 108, 255)
    GOLD_MID = (232, 166, 36, 255)
    GOLD_SHD = (156, 92, 22, 255)
    CYAN_HI = (186, 244, 255, 255)
    CYAN_MID = (56, 198, 248, 255)

    # 1. Outer circular bezel & segmented armor tabs + bottom wing finials
    for y in range(H):
        for x in range(W):
            dx = x - cx
            dy = y - cy
            d = math.hypot(dx, dy)
            if d <= r_outer + 1.2:
                ang = math.atan2(dy, dx)
                is_side_wing = abs(dy) <= 13 and r_mid <= d <= r_outer + 1.2
                if d >= r_outer:
                    _px(im, x, y, INK)
                elif is_side_wing and d >= r_mid + 1.5:
                    _px(im, x, y, CYAN_HI if abs(dy) <= 6 else CYAN_MID)
                elif d >= r_mid:
                    # Stepped bevel ring with segment notches every 30 deg
                    notch = abs(((math.degrees(ang) + 360.0) % 30.0) - 15.0) > 13.0
                    if notch:
                        _px(im, x, y, STEEL_DARK)
                    else:
                        _px(im, x, y, STEEL_HI if dy < 0 else STEEL_MID)
                elif d >= r_inner:
                    _px(im, x, y, INK if d < r_inner + 1.1 else RIM_SILVER)

    # Bottom decorative wing base & golden triangle finial (Image 3)
    for x in range(21, 76):
        if abs(x - cx) <= 27:
            _px(im, x, 95, INK)
            _px(im, x, 96, STEEL_HI if x < cx else STEEL_MID)
            _px(im, x, 97, STEEL_MID)
            _px(im, x, 98, STEEL_DARK)
            _px(im, x, 99, INK)
    for y in range(100, 108):
        hw = max(0, 8 - (y - 100))
        for x in range(cx - hw, cx + hw + 1):
            _px(im, x, y, INK if abs(x - cx) == hw or y == 100 else (GOLD_HI if x <= cx else GOLD_MID))
    for side in [-1, 1]:
        for x in range(28, 39):
            px_x = cx + side * (x - 16)
            if 0 <= px_x < W:
                _rect(im, px_x, 99, px_x, 101, CYAN_MID)
                _px(im, px_x, 98, INK)
                _px(im, px_x, 102, INK)

    # 2. Inner Sky Dome (y < 72 inside r_inner)
    for y in range(int(cy - r_inner + 1), 75):
        for x in range(int(cx - r_inner + 1), int(cx + r_inner)):
            dx = x - cx
            dy = y - cy
            if dx * dx + dy * dy <= (r_inner - 1.2) ** 2:
                if not is_night:
                    # Daylight sky gradient
                    if dy < -12:
                        _px(im, x, y, (34, 166, 240, 255))
                    elif dy < -2:
                        _px(im, x, y, (68, 198, 250, 255))
                    else:
                        _px(im, x, y, (132, 222, 255, 255))
                else:
                    # Night sky gradient
                    if dy < -12:
                        _px(im, x, y, (16, 18, 44, 255))
                    elif dy < 0:
                        _px(im, x, y, (26, 28, 66, 255))
                    else:
                        _px(im, x, y, (40, 38, 86, 255))

    if not is_night:
        # Sun orb + rays on upper-left/right inside dome, crisp white clouds & layered green hills
        sun_cx, sun_cy = cx + 11, cy - 14
        _disc(im, sun_cx, sun_cy, 7.2, (250, 152, 24, 255))
        _disc(im, sun_cx, sun_cy, 5.5, GOLD_HI)
        _disc(im, sun_cx - 1, sun_cy - 1, 3.0, (255, 252, 200, 255))
        # Fluffy clouds left side of dome
        for clx, cly, cr in [(30, 58, 5), (36, 55, 6), (42, 58, 5)]:
            _disc(im, clx, cly, cr, (248, 250, 255, 255))
        # Distant teal-green hills & foreground emerald hill
        for x in range(20, 77):
            dx = x - cx
            hill_back = int(67 - 5 * math.sin((x - 18) * 0.14))
            hill_front = int(71 - 4 * math.cos((x - 30) * 0.16))
            for y in range(hill_back, 75):
                if dx * dx + (y - cy) * (y - cy) <= (r_inner - 1.2) ** 2:
                    _px(im, x, y, (34, 138, 88, 255) if y < hill_front else (54, 184, 78, 255))
                    if y == hill_front:
                        _px(im, x, y, (110, 224, 102, 255))
    else:
        # Crescent moon + pixel stars + violet night peaks
        moon_cx, moon_cy = cx - 8, cy - 13
        for y in range(moon_cy - 8, moon_cy + 9):
            for x in range(moon_cx - 8, moon_cx + 9):
                if (x - moon_cx) ** 2 + (y - moon_cy) ** 2 <= 49:
                    if (x - (moon_cx + 4)) ** 2 + (y - (moon_cy - 2)) ** 2 > 34:
                        _px(im, x, y, (254, 242, 168, 255))
        for sx, sy in [(56, 44), (66, 51), (42, 41), (62, 59), (30, 49), (51, 51)]:
            _px(im, sx, sy, (240, 244, 255, 255))
        _px(im, 56, 43, (165, 180, 252, 255))
        _px(im, 56, 45, (165, 180, 252, 255))
        for x in range(20, 77):
            dx = x - cx
            peak = int(66 - abs(((x - 24) % 18) - 9) * 0.8)
            for y in range(peak, 75):
                if dx * dx + (y - cy) * (y - cy) <= (r_inner - 1.2) ** 2:
                    _px(im, x, y, (72, 44, 118, 255) if y <= peak + 2 else (44, 28, 82, 255))

    # 3. Lower Curved Weather Tray & Center Gold Socket (around y=73..92)
    for y in range(73, 93):
        for x in range(19, 78):
            dx = x - cx
            dy = y - cy
            if dx * dx + dy * dy <= (r_inner - 1.0) ** 2:
                # Gently arched upper golden trim curve
                curve_top = int(75 + (dx * dx) * 0.0055)
                if y == curve_top - 1:
                    _px(im, x, y, INK)
                elif y == curve_top or y == curve_top + 1:
                    _px(im, x, y, GOLD_HI if y == curve_top else GOLD_MID)
                elif y == curve_top + 2:
                    _px(im, x, y, INK)
                elif y > curve_top + 2:
                    _px(im, x, y, (14, 18, 34, 255))

    # Single active weather slot socket centered at (48, 83)
    sock = RectSpec(37, 74, 22, 20)
    _rect(im, sock.x, sock.y, sock.x + sock.w - 1, sock.y + sock.h - 1, INK)
    _rect(im, sock.x + 1, sock.y + 1, sock.x + sock.w - 2, sock.y + sock.h - 2, GOLD_MID)
    _rect(im, sock.x + 1, sock.y + 1, sock.x + sock.w - 2, sock.y + 1, GOLD_HI)
    _rect(im, sock.x + 2, sock.y + 2, sock.x + sock.w - 3, sock.y + sock.h - 3, (22, 30, 54, 255))

    # 4. Ornate Golden Diamond Studs on Cardinal Points
    for sx, sy in [(cx, 95), (14, cy), (82, cy)]:
        for dy in range(-4, 5):
            hw = 4 - abs(dy)
            for dx in range(-hw, hw + 1):
                c = INK if abs(dx) == hw else (GOLD_HI if dy <= 0 and dx <= 0 else GOLD_MID)
                _px(im, sx + dx, sy + dy, c)

    # 5. Top Wave Crest Plaque ("WAVE" crest + "%d / 25" number bay)
    # Upper crown crest
    _rect(im, 21, 2, 74, 15, INK)
    _rect(im, 22, 3, 73, 14, STEEL_MID)
    _rect(im, 22, 3, 73, 3, GOLD_HI)
    _rect(im, 24, 5, 71, 13, (28, 22, 46, 255))
    # Lower number banner overlapping top rim cleanly
    _rect(im, 10, 14, 85, 34, INK)
    _rect(im, 11, 15, 84, 33, GOLD_MID)
    _rect(im, 11, 15, 84, 15, GOLD_HI)
    _rect(im, 11, 33, 84, 33, GOLD_SHD)
    _rect(im, 13, 17, 82, 31, (18, 14, 28, 255))
    # Remove outer chamfered pixels on top plaque
    for cx0, cy0 in [(21, 2), (74, 2), (10, 14), (85, 14), (10, 34), (85, 34)]:
        _px(im, cx0, cy0, TRANSP)

    # North diamond stud bridging plaque & medallion ring
    for dy in range(-4, 5):
        hw = 4 - abs(dy)
        for dx in range(-hw, hw + 1):
            c = INK if abs(dx) == hw else (GOLD_HI if dy <= 0 else GOLD_MID)
            _px(im, cx + dx, 34 + dy, c)

    # Top tiny finial gem
    for dy in range(-2, 3):
        hw = 2 - abs(dy)
        for dx in range(-hw, hw + 1):
            _px(im, cx + dx, 2 + dy, GOLD_HI if dy <= 0 else GOLD_MID)

    return im


class RectSpec:
    def __init__(self, x: int, y: int, w: int, h: int) -> None:
        self.x, self.y, self.w, self.h = x, y, w, h


def _make_center_buttons() -> None:
    """32x32 icon-only Center View buttons (normal + hover), no text."""
    for hover, fname in [(False, "btn_center_icon.png"), (True, "btn_center_icon_hover.png")]:
        fill = (42, 34, 28, 245) if hover else (28, 24, 30, 238)
        hi = (176, 138, 66, 255) if hover else (118, 92, 54, 255)
        shd = (20, 14, 16, 255)
        border_in = (242, 204, 88, 255) if hover else (168, 126, 56, 255)
        im = _draw_bevel_box(32, 32, fill, hi, shd, outer=INK, inner_line=border_in, stepped=True, rivets=(214, 162, 58, 255))

        # Crisp pixel-art reticle + central keep emblem
        g_hi = (254, 238, 136, 255) if hover else (246, 214, 112, 255)
        g_mid = (224, 158, 42, 255)
        cx, cy = 16, 16
        # Crosshair arms
        for d in range(6, 11):
            _px(im, cx - d, cy, g_hi)
            _px(im, cx + d, cy, g_hi)
            _px(im, cx, cy - d, g_hi)
            _px(im, cx, cy + d, g_hi)
            _px(im, cx - d, cy + 1, g_mid)
            _px(im, cx + d, cy + 1, g_mid)
        # Pixel octagon ring
        for a in range(32):
            ang = a / 32.0 * math.tau
            rx = int(round(cx + math.cos(ang) * 7.5))
            ry = int(round(cy + math.sin(ang) * 7.5))
            _px(im, rx, ry, g_mid)
        # Tiny castle turret core inside crosshair
        _rect(im, 13, 14, 18, 19, (226, 214, 190, 255))
        _rect(im, 13, 13, 18, 13, (218, 56, 52, 255))
        _rect(im, 14, 11, 17, 12, (242, 86, 72, 255))
        _px(im, 15, 17, INK)
        _px(im, 16, 17, INK)
        im.save(UI_DIR / fname)


def _make_parchment_frame() -> None:
    """64x64 9-patch parchment scroll frame matching Image 2 (transparent center, margin 18px)."""
    im = _new(64, 64)
    P_HI = (232, 214, 174, 255)
    P_MID = (203, 181, 140, 255)
    P_SHD = (158, 132, 92, 255)
    P_DARK = (92, 68, 45, 255)

    # Thick 11px parchment frame border with transparent center (12..51)
    for y in range(64):
        for x in range(64):
            in_border = (x < 11 or x >= 53 or y < 11 or y >= 53)
            if not in_border:
                if (x == 11 or x == 52 or y == 11 or y == 52) and (11 <= x <= 52 and 11 <= y <= 52):
                    _px(im, x, y, INK)
                continue
            # Stepped corner scroll tabs
            if (x < 3 and y < 3) or (x > 60 and y < 3) or (x < 3 and y > 60) or (x > 60 and y > 60):
                continue
            if x in (0, 63) or y in (0, 63):
                _px(im, x, y, INK)
            elif x in (1, 2) or y in (1, 2):
                _px(im, x, y, P_HI)
            elif x in (61, 62) or y in (61, 62):
                _px(im, x, y, P_SHD)
            elif x in (9, 54) or y in (9, 54):
                _px(im, x, y, P_DARK)
            elif x in (10, 53) or y in (10, 53):
                _px(im, x, y, P_SHD)
            else:
                # Subtle parchment pixel fiber variation
                _px(im, x, y, P_HI if ((x * 7 + y * 13) % 19 == 0) else P_MID)

    # Outer parchment edge nicks matching medieval scroll edge in Image 2
    for nx in [20, 41]:
        _px(im, nx, 0, TRANSP)
        _px(im, nx, 1, INK)
        _px(im, nx, 63, TRANSP)
        _px(im, nx, 62, INK)
    for ny in [24, 44]:
        _px(im, 0, ny, TRANSP)
        _px(im, 1, ny, INK)
        _px(im, 63, ny, TRANSP)
        _px(im, 62, ny, INK)

    # Rolled scroll corner caps (extra bevel accents)
    for cx, cy in [(4, 4), (56, 4), (4, 56), (56, 56)]:
        _rect(im, cx, cy, cx + 3, cy + 3, P_DARK)
        _rect(im, cx + 1, cy + 1, cx + 2, cy + 2, P_HI)

    im.save(UI_DIR / "ui_parchment_frame_9patch.png")


def _make_theme_and_hud_assets() -> None:
    """All 9-patch panels, buttons, tabs, slots, chips, and Heart icon."""
    # Top HUD Heart Icon 16x16
    heart = _new(16, 16)
    h_map = [
        "................",
        "..ooo....ooo....",
        ".oHHHo..oMMMo...",
        "oHHMMMo.oMMMMo..",
        "oHMMMMMoMMMMMo..",
        "oMMMMMMMMMMMMo..",
        "oMMMMMMMSMMMMo..",
        ".oMMMMMSSSMMo...",
        "..oMMMSSSMMo....",
        "...oMSSSMMo.....",
        "....oSSSMo......",
        ".....oSSo.......",
        "......oo........",
        "................",
        "................",
        "................",
    ]
    cols = {"o": INK, "H": (254, 150, 158, 255), "M": (232, 42, 58, 255), "S": (148, 20, 36, 255)}
    for y, row in enumerate(h_map):
        for x, ch in enumerate(row):
            if ch in cols:
                _px(heart, x, y, cols[ch])
    heart.save(UI_DIR / "ico_heart.png")

    # Small HUD chips (Rotate/Zoom/SlowMo/Air)
    _draw_bevel_box(24, 24, (36, 28, 32, 238), (196, 152, 72, 255), (24, 18, 22, 255), inner_line=(92, 70, 44, 255)).save(UI_DIR / "ui_hud_chip_9patch.png")
    _draw_bevel_box(24, 24, (20, 30, 52, 240), (88, 198, 248, 255), (14, 20, 36, 255), inner_line=(46, 108, 156, 255)).save(UI_DIR / "ui_hud_chip_blue_9patch.png")

    # AIR warning badge 36x20
    _draw_bevel_box(36, 20, (18, 28, 52, 250), (96, 212, 254, 255), (14, 22, 42, 255), inner_line=(52, 138, 196, 255)).save(UI_DIR / "hud_air_badge.png")

    # Structural Panels (Image 2 dark slate-iron & mahogany medieval style)
    _draw_bevel_box(48, 48, (30, 24, 26, 255), (126, 102, 72, 255), (18, 14, 16, 255), inner_line=(66, 52, 40, 255), rivets=(182, 144, 72, 255)).save(UI_DIR / "ui_panel_dark_9patch.png")
    _draw_bevel_box(48, 32, (34, 26, 40, 255), (144, 114, 78, 255), (20, 16, 26, 255), inner_line=(78, 60, 74, 255), rivets=(214, 170, 74, 255)).save(UI_DIR / "ui_panel_top_bar_9patch.png")
    _draw_bevel_box(32, 32, (20, 17, 24, 255), (48, 40, 52, 255), (72, 60, 74, 255), inner_line=(12, 10, 16, 255)).save(UI_DIR / "ui_panel_inset_9patch.png")
    _draw_bevel_box(48, 48, (32, 24, 26, 255), (246, 208, 92, 255), (154, 104, 34, 255), inner_line=(98, 72, 32, 255), rivets=(252, 224, 108, 255)).save(UI_DIR / "ui_panel_gold_9patch.png")

    # Neutral Tintable Panel & Item Socket (white/silver-gray so StyleBoxTexture.modulate_color works crisply!)
    _draw_bevel_box(32, 32, (208, 206, 212, 255), (255, 255, 255, 255), (128, 124, 134, 255), inner_line=(164, 162, 170, 255)).save(UI_DIR / "ui_panel_tintable_9patch.png")
    _draw_bevel_box(32, 32, (24, 19, 22, 255), (42, 34, 38, 255), (74, 62, 54, 255), inner_line=(14, 11, 14, 255)).save(UI_DIR / "ui_slot_cell_9patch.png")

    # Neutral Tintable Button Set (normal / hover / pressed / disabled)
    _draw_bevel_box(32, 32, (206, 204, 210, 255), (255, 255, 255, 255), (118, 114, 126, 255), inner_line=(158, 154, 166, 255)).save(UI_DIR / "ui_btn_tintable_normal.png")
    _draw_bevel_box(32, 32, (228, 226, 232, 255), (255, 255, 255, 255), (140, 136, 148, 255), inner_line=(244, 242, 248, 255)).save(UI_DIR / "ui_btn_tintable_hover.png")
    _draw_bevel_box(32, 32, (168, 166, 176, 255), (222, 220, 228, 255), (102, 98, 110, 255), inner_line=(134, 132, 142, 255), shift_pressed=True).save(UI_DIR / "ui_btn_tintable_pressed.png")
    _draw_bevel_box(32, 32, (98, 94, 100, 255), (124, 120, 128, 255), (68, 64, 70, 255), inner_line=(78, 74, 80, 255)).save(UI_DIR / "ui_btn_tintable_disabled.png")

    # Tabs (active parchment-ivory vs inactive dark slate)
    _draw_bevel_box(32, 32, (232, 214, 174, 255), (252, 242, 214, 255), (176, 146, 98, 255), inner_line=(202, 164, 90, 255)).save(UI_DIR / "ui_tab_active_9patch.png")
    _draw_bevel_box(32, 32, (40, 32, 30, 255), (84, 68, 52, 255), (24, 18, 18, 255), inner_line=(58, 46, 38, 255)).save(UI_DIR / "ui_tab_inactive_9patch.png")

    # Semantic CTA Emerald, Amber & Crimson Buttons
    _draw_bevel_box(32, 32, (24, 128, 62, 255), (126, 242, 162, 255), (14, 78, 38, 255), inner_line=(52, 178, 92, 255), rivets=(248, 216, 98, 255)).save(UI_DIR / "ui_btn_cta_normal.png")
    _draw_bevel_box(32, 32, (32, 156, 76, 255), (174, 254, 198, 255), (18, 98, 48, 255), inner_line=(96, 216, 134, 255), rivets=(254, 232, 134, 255)).save(UI_DIR / "ui_btn_cta_hover.png")
    _draw_bevel_box(32, 32, (18, 96, 46, 255), (96, 208, 134, 255), (12, 60, 28, 255), inner_line=(34, 124, 66, 255), shift_pressed=True).save(UI_DIR / "ui_btn_cta_pressed.png")

    _draw_bevel_box(32, 32, (172, 88, 18, 255), (250, 216, 126, 255), (108, 48, 12, 255), inner_line=(212, 136, 42, 255)).save(UI_DIR / "ui_btn_amber_normal.png")
    _draw_bevel_box(32, 32, (204, 112, 24, 255), (255, 236, 168, 255), (126, 58, 14, 255), inner_line=(238, 164, 58, 255)).save(UI_DIR / "ui_btn_amber_hover.png")
    _draw_bevel_box(32, 32, (136, 66, 14, 255), (222, 176, 94, 255), (86, 38, 10, 255), inner_line=(164, 96, 26, 255), shift_pressed=True).save(UI_DIR / "ui_btn_amber_pressed.png")

    _draw_bevel_box(32, 32, (124, 26, 42, 255), (242, 164, 118, 255), (72, 14, 24, 255), inner_line=(184, 56, 68, 255)).save(UI_DIR / "ui_btn_crimson_normal.png")
    _draw_bevel_box(32, 32, (158, 34, 52, 255), (252, 204, 146, 255), (92, 18, 30, 255), inner_line=(224, 78, 88, 255)).save(UI_DIR / "ui_btn_crimson_hover.png")
    _draw_bevel_box(32, 32, (92, 18, 30, 255), (214, 128, 92, 255), (56, 10, 18, 255), inner_line=(134, 38, 46, 255), shift_pressed=True).save(UI_DIR / "ui_btn_crimson_pressed.png")


def _make_gamble_cabinet_assets() -> None:
    """Ornate dark-crimson/iron Gamble Machine Cabinet + Crown Crest + Parchment Reels (Image 2)."""
    # 1. Cabinet 64x64 9-patch (margin 18px)
    cab = _draw_bevel_box(64, 64, (48, 22, 24, 255), (126, 66, 52, 255), (28, 12, 16, 255), inner_line=(88, 46, 38, 255))
    # Subtle vertical wood grain slats + iron corner corner plates with brass rivets
    px = cab.load()
    for y in range(6, 58):
        for x in range(6, 58):
            if x % 8 == 0:
                px[x, y] = (36, 16, 18, 255)
    IRON_HI = (144, 152, 168, 255)
    IRON_MID = (86, 92, 108, 255)
    IRON_SHD = (48, 52, 64, 255)
    BRASS = (232, 182, 68, 255)
    for ox, oy in [(2, 2), (48, 2), (2, 48), (48, 48)]:
        _rect(cab, ox, oy, ox + 13, oy + 13, INK)
        _rect(cab, ox + 1, oy + 1, ox + 12, oy + 12, IRON_MID)
        _rect(cab, ox + 1, oy + 1, ox + 12, oy + 1, IRON_HI)
        _rect(cab, ox + 1, oy + 1, ox + 1, oy + 12, IRON_HI)
        _rect(cab, ox + 2, oy + 12, ox + 12, oy + 12, IRON_SHD)
        _rect(cab, ox + 6, oy + 6, ox + 7, oy + 7, BRASS)
    cab.save(UI_DIR / "gamble_cabinet_9patch.png")

    # 2. Ornate Aethel Crown Crest atop Cabinet (96x24)
    crest = _new(96, 24)
    # Iron base scroll wings
    _rect(crest, 10, 12, 85, 21, INK)
    _rect(crest, 11, 13, 84, 20, IRON_MID)
    _rect(crest, 11, 13, 84, 13, IRON_HI)
    _rect(crest, 13, 15, 82, 19, (64, 22, 26, 255))
    # Gold central royal crown & ruby gem
    GOLD_HI = (254, 232, 108, 255)
    GOLD_MID = (224, 154, 34, 255)
    GOLD_SHD = (146, 82, 18, 255)
    _rect(crest, 30, 8, 65, 20, INK)
    _rect(crest, 31, 11, 64, 19, GOLD_MID)
    _rect(crest, 31, 11, 64, 12, GOLD_HI)
    _rect(crest, 31, 19, 64, 19, GOLD_SHD)
    # 3 Crown spires
    for sx, top_y in [(34, 4), (48, 1), (62, 4)]:
        for y in range(top_y, 12):
            hw = max(1, (y - top_y) // 2 + 1)
            for x in range(sx - hw, sx + hw + 1):
                c = INK if abs(x - sx) == hw or y == top_y else (GOLD_HI if x <= sx else GOLD_MID)
                _px(crest, x, y, c)
    # Center glowing ruby gem + side cyan studs
    _rect(crest, 45, 13, 50, 17, INK)
    _rect(crest, 46, 14, 49, 16, (232, 42, 58, 255))
    _px(crest, 46, 14, (254, 178, 178, 255))
    for rx in [20, 75]:
        _rect(crest, rx - 1, 16, rx + 1, 18, GOLD_HI)
    crest.save(UI_DIR / "gamble_crest_crown.png")

    # 3. Aged Parchment Reel Strip (48x64, drum top/bottom shading)
    reel = _new(48, 64)
    _rect(reel, 0, 0, 47, 63, (235, 220, 185, 255))
    _rect(reel, 0, 0, 1, 63, (92, 61, 40, 255))
    _rect(reel, 46, 0, 47, 63, (92, 61, 40, 255))
    _rect(reel, 0, 0, 47, 1, (92, 61, 40, 255))
    _rect(reel, 0, 62, 47, 63, (92, 61, 40, 255))
    # Subtle cylindrical drum shading & dither bands at top and bottom
    for y in range(2, 12):
        shd_c = (182, 158, 120, 255) if y < 6 else (212, 192, 154, 255)
        for x in range(2, 46):
            if y < 6 or (x + y) % 2 == 0:
                _px(reel, x, y, shd_c)
    for y in range(52, 62):
        shd_c = (176, 152, 114, 255) if y >= 58 else (208, 188, 150, 255)
        for x in range(2, 46):
            if y >= 58 or (x + y) % 2 == 0:
                _px(reel, x, y, shd_c)
    reel.save(UI_DIR / "gamble_reel_strip.png")

    # 4. Lever Mount (20x40), Lever Knobs (24x24), Cost Plaque (44x18)
    _draw_bevel_box(20, 40, IRON_MID, IRON_HI, IRON_SHD, inner_line=INK, rivets=BRASS).save(UI_DIR / "gamble_lever_mount.png")

    for dis, fname in [(False, "gamble_lever_knob.png"), (True, "gamble_lever_knob_disabled.png")]:
        kb = _new(24, 24)
        _disc(kb, 12, 12, 10.5, INK)
        _disc(kb, 12, 12, 8.8, (108, 114, 126, 255) if dis else (174, 28, 36, 255))
        _disc(kb, 11, 11, 7.2, (142, 148, 160, 255) if dis else (228, 46, 52, 255))
        _disc(kb, 9, 9, 3.0, (206, 212, 224, 255) if dis else (254, 176, 176, 255))
        kb.save(UI_DIR / fname)

    _draw_bevel_box(44, 18, (34, 24, 22, 255), BRASS, (98, 62, 24, 255), inner_line=(124, 88, 42, 255)).save(UI_DIR / "gamble_cost_plaque.png")


def main() -> None:
    UI_DIR.mkdir(parents=True, exist_ok=True)
    ENV_DIR.mkdir(parents=True, exist_ok=True)

    _make_clouds()
    _make_wave_medallion(False).save(UI_DIR / "hud_wave_medallion_day.png")
    _make_wave_medallion(True).save(UI_DIR / "hud_wave_medallion_night.png")
    _make_center_buttons()
    _make_parchment_frame()
    _make_theme_and_hud_assets()
    _make_gamble_cabinet_assets()
    print("Generated all v2.15 pixel-art UI & Cloud assets cleanly.")


if __name__ == "__main__":
    main()
