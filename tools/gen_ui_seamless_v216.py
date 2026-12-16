#!/usr/bin/env python3
"""Generate cohesive, interlocking, symbol-first 16-bit pixel-art UI & Machine assets (v2.16).
Zero monotonous uniform panels: distinct shapes, materials, silhouettes, and crisp pixel icons.
"""

from pathlib import Path
from PIL import Image
import math

ROOT = Path(__file__).resolve().parent.parent
UI_DIR = ROOT / "godot" / "assets" / "ui"

INK = (24, 13, 20, 255)      # #180d14 crisp dark ink outline
TRANSP = (0, 0, 0, 0)


def _new(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w, h), TRANSP)


def _px(im: Image.Image, x: int, y: int, c: tuple[int, int, int, int]) -> None:
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), c)


def _rect(im: Image.Image, x0: int, y0: int, x1: int, y1: int, c: tuple[int, int, int, int]) -> None:
    for y in range(max(0, y0), min(im.height, y1 + 1)):
        for x in range(max(0, x0), min(im.width, x1 + 1)):
            im.putpixel((x, y), c)


def _disc(im: Image.Image, cx: int, cy: int, r: float, c: tuple[int, int, int, int]) -> None:
    r2 = r * r
    for y in range(max(0, int(cy - r - 1)), min(im.height, int(cy + r + 2))):
        for x in range(max(0, int(cx - r - 1)), min(im.width, int(cx + r + 2))):
            if (x - cx) ** 2 + (y - cy) ** 2 <= r2:
                im.putpixel((x, y), c)


def _draw_grid(im: Image.Image, rows: list[str], pal: dict[str, tuple[int, int, int, int]], ox: int = 0, oy: int = 0) -> None:
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in pal:
                _px(im, ox + x, oy + y, pal[ch])


def _outline_sprite(im: Image.Image, edge_col: tuple[int, int, int, int] = INK) -> Image.Image:
    out = im.copy()
    src = im.load()
    dst = out.load()
    for y in range(im.height):
        for x in range(im.width):
            if src[x, y][3] > 0:
                continue
            for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
                nx, ny = x + dx, y + dy
                if 0 <= nx < im.width and 0 <= ny < im.height and src[nx, ny][3] >= 200:
                    dst[x, y] = edge_col
                    break
    return out


def _make_tabletop_and_top_ribbon() -> None:
    # 1. Seamless 32x32 Royal-Plum Leather/Stone Tabletop Tile
    bg = _new(32, 32)
    B0 = (31, 23, 38, 255)
    B1 = (27, 20, 34, 255)
    B2 = (37, 28, 46, 255)
    for y in range(32):
        for x in range(32):
            c = B0
            if (x + y) % 16 == 0 or (x - y) % 16 == 8:
                c = B1
            elif (x * 7 + y * 11) % 29 == 0:
                c = B2
            _px(bg, x, y, c)
    # Subtle stitched stone mortar cross every 16px
    for y in range(32):
        if y % 16 == 0:
            for x in range(0, 32, 2):
                _px(bg, x, y, (24, 17, 30, 255))
    bg.save(UI_DIR / "ui_backdrop_tile.png")

    # 2. Unified Top Ribbon 9-patch (64x32, margin 12px) — stitched plum & wrought-iron
    rib = _new(64, 32)
    _rect(rib, 1, 1, 62, 30, (36, 27, 45, 255))
    for x in range(1, 63):
        _px(rib, x, 0, INK)
        _px(rib, x, 31, INK)
    for y in range(1, 31):
        _px(rib, 0, y, INK)
        _px(rib, 63, y, INK)
    for cx, cy in [(0, 0), (63, 0), (0, 31), (63, 31)]:
        _px(rib, cx, cy, TRANSP)
        _px(rib, 1 if cx == 0 else 62, 1 if cy == 0 else 30, INK)
    # Top iron bevel + gold stitch trim + bottom shadow
    _rect(rib, 2, 1, 61, 2, (112, 92, 128, 255))
    _rect(rib, 2, 3, 61, 3, (194, 150, 62, 255))
    _rect(rib, 2, 28, 61, 28, (22, 16, 28, 255))
    _rect(rib, 2, 29, 61, 30, (66, 52, 78, 255))
    # Subtle dashed stitch along inner seam
    for x in range(6, 58, 3):
        _px(rib, x, 26, (58, 44, 68, 255))
    # Corner brass pins
    for rx, ry in [(5, 5), (57, 5), (5, 24), (57, 24)]:
        _rect(rib, rx, ry, rx + 1, ry + 1, (244, 206, 94, 255))
    rib.save(UI_DIR / "ui_top_ribbon_9patch.png")

    # 3. Vertical 4x16 HUD Divider Tick
    sep = _new(4, 16)
    _rect(sep, 1, 1, 1, 14, (20, 14, 24, 255))
    _rect(sep, 2, 2, 2, 13, (96, 78, 108, 255))
    _px(sep, 2, 2, (164, 132, 74, 255))
    _px(sep, 2, 13, (164, 132, 74, 255))
    sep.save(UI_DIR / "ui_hud_sep.png")


def _make_gamble_machine_bespoke() -> None:
    # 1. Bespoke Full-Cabinet Header (184x44): Royal Aethel Crowned Shield Crest + Tattered Crimson Wings + Brass Torches
    hdr = _new(184, 44)
    GOLD_H = (254, 232, 112, 255)
    GOLD_M = (224, 156, 36, 255)
    GOLD_S = (146, 84, 20, 255)
    IRON_H = (156, 164, 184, 255)
    IRON_M = (90, 96, 114, 255)
    IRON_S = (46, 50, 62, 255)
    CRIM_H = (196, 48, 56, 255)
    CRIM_M = (138, 26, 38, 255)
    CRIM_S = (84, 14, 24, 255)
    WOOD_M = (66, 30, 28, 255)

    # Twin horizontal riveted iron header beam (y=26..42)
    _rect(hdr, 6, 27, 177, 42, IRON_S)
    _rect(hdr, 7, 28, 176, 41, WOOD_M)
    _rect(hdr, 7, 27, 176, 29, IRON_M)
    _rect(hdr, 8, 27, 175, 27, IRON_H)
    _rect(hdr, 7, 40, 176, 41, IRON_M)
    for rx in [14, 42, 140, 169]:
        _rect(hdr, rx, 34, rx + 2, 36, GOLD_M)
        _px(hdr, rx, 34, GOLD_H)

    # Tattered Crimson Wing Banners flanking crest (left x=18..72, right x=111..165)
    for side in [-1, 1]:
        for step in range(4):
            w_span = 46 - step * 8
            y0 = 16 + step * 3
            x_start = 92 + side * 18
            x_end = x_start + side * w_span
            xa, xb = min(x_start, x_end), max(x_start, x_end)
            _rect(hdr, xa, y0, xb, y0 + 3, CRIM_M if step < 2 else CRIM_S)
            _rect(hdr, xa, y0, xb, y0, CRIM_H)
            # Wing rib spikes
            tip_x = x_end + side * 4
            _rect(hdr, min(x_end, tip_x), y0, max(x_end, tip_x), y0 + 1, GOLD_M)

    # Twin Glowing Wall Torches on left/right (x=24, x=159)
    for tx in [26, 157]:
        _rect(hdr, tx - 2, 18, tx + 2, 27, IRON_M)
        _rect(hdr, tx - 3, 16, tx + 3, 18, GOLD_M)
        # Pixel torch flame
        _disc(hdr, tx, 12, 4.0, (248, 112, 28, 255))
        _disc(hdr, tx, 11, 2.6, GOLD_H)
        _px(hdr, tx, 8, (255, 252, 220, 255))

    # Central Royal Aethel Crowned Lion-Shield Medallion (x=70..113, y=2..41)
    # Dark shield backing
    for y in range(14, 39):
        hw = 20 if y < 27 else max(2, 20 - (y - 27) * 2)
        for x in range(92 - hw, 92 + hw + 1):
            c = GOLD_M if abs(x - 92) >= hw - 2 or y >= 37 else (IRON_M if y < 18 else (44, 22, 34, 255))
            _px(hdr, x, y, c)
    # Embossed Gold Crown atop shield (y=2..15)
    for sx, top_y in [(79, 5), (92, 1), (105, 5)]:
        for y in range(top_y, 16):
            hw = max(1, (y - top_y) // 2 + 1)
            for x in range(sx - hw, sx + hw + 1):
                _px(hdr, x, y, GOLD_H if x <= sx else GOLD_M)
    _rect(hdr, 74, 12, 109, 16, GOLD_M)
    _rect(hdr, 74, 12, 109, 13, GOLD_H)
    # Glowing Ruby Lion-Eye Emblem inside Shield
    _disc(hdr, 92, 24, 5.2, GOLD_M)
    _disc(hdr, 92, 24, 3.2, CRIM_H)
    _px(hdr, 91, 22, (254, 198, 198, 255))
    # Mini counter plate embedded below shield (x=74..109, y=31..40)
    _rect(hdr, 75, 31, 108, 40, (20, 14, 22, 255))
    _rect(hdr, 75, 31, 108, 31, GOLD_S)

    hdr = _outline_sprite(hdr, INK)
    hdr.save(UI_DIR / "gamble_header_full.png")

    # 2. Bolted Bottom Coin Dispenser Chute Plate (120x22)
    chute = _new(120, 22)
    _rect(chute, 3, 2, 116, 19, IRON_M)
    _rect(chute, 3, 2, 116, 3, IRON_H)
    _rect(chute, 3, 18, 116, 19, IRON_S)
    _rect(chute, 14, 6, 105, 16, (20, 14, 18, 255))
    _rect(chute, 15, 7, 104, 8, IRON_S)
    # Brass rivets + center embossed coin emblem
    for rx in [7, 110]:
        _rect(chute, rx, 9, rx + 2, 11, GOLD_H)
    _disc(chute, 60, 11, 5.5, GOLD_M)
    _disc(chute, 59, 10, 3.5, GOLD_H)
    _px(chute, 60, 11, GOLD_S)
    chute = _outline_sprite(chute, INK)
    chute.save(UI_DIR / "gamble_chute_plate.png")

    # 3. Curled Aged-Parchment Cost Scroll (44x22)
    scr = _new(44, 22)
    P_H = (242, 228, 194, 255)
    P_M = (212, 188, 146, 255)
    P_S = (158, 130, 92, 255)
    _rect(scr, 4, 3, 39, 18, P_M)
    _rect(scr, 4, 3, 39, 4, P_H)
    _rect(scr, 4, 17, 39, 18, P_S)
    # Rolled scroll cylinders left and right
    _rect(scr, 1, 2, 4, 19, P_S)
    _rect(scr, 2, 3, 3, 17, P_H)
    _rect(scr, 39, 2, 42, 19, P_S)
    _rect(scr, 40, 3, 41, 17, P_H)
    scr = _outline_sprite(scr, INK)
    scr.save(UI_DIR / "gamble_cost_scroll.png")

    # 4. Carved Mahogany & Brass Relic Shelf (48x48, margin 10px) + Subtle Carved Indent Socket (24x24, margin 5px)
    shelf = _new(48, 48)
    _rect(shelf, 1, 1, 46, 46, (38, 22, 24, 255))
    _rect(shelf, 2, 2, 45, 4, (132, 94, 54, 255))
    _rect(shelf, 2, 43, 45, 45, (24, 14, 16, 255))
    _rect(shelf, 1, 1, 46, 1, INK)
    _rect(shelf, 1, 46, 46, 46, INK)
    _rect(shelf, 1, 1, 1, 46, INK)
    _rect(shelf, 46, 1, 46, 46, INK)
    for rx, ry in [(4, 4), (42, 4), (4, 42), (42, 42)]:
        _rect(shelf, rx, ry, rx + 1, ry + 1, GOLD_H)
    shelf.save(UI_DIR / "ui_relic_shelf_9patch.png")

    ind = _new(24, 24)
    _rect(ind, 1, 1, 22, 22, (26, 16, 18, 255))
    _rect(ind, 1, 1, 22, 1, (16, 10, 12, 255))
    _rect(ind, 1, 1, 1, 22, (16, 10, 12, 255))
    _rect(ind, 2, 22, 22, 22, (62, 42, 34, 255))
    _rect(ind, 22, 2, 22, 22, (62, 42, 34, 255))
    ind.save(UI_DIR / "ui_relic_indent_9patch.png")


def _make_parchment_corner_and_frame() -> None:
    # Weathered parchment scroll frame (64x64, margin 12px)
    im = _new(64, 64)
    P_H = (224, 206, 168, 255)
    P_M = (192, 168, 126, 255)
    P_S = (146, 120, 82, 255)
    P_D = (84, 60, 40, 255)
    for y in range(64):
        for x in range(64):
            if not (x < 10 or x >= 54 or y < 10 or y >= 54):
                if (x == 10 or x == 53 or y == 10 or y == 53) and (10 <= x <= 53 and 10 <= y <= 53):
                    _px(im, x, y, INK)
                continue
            if (x < 2 and y < 2) or (x > 61 and y < 2) or (x < 2 and y > 61) or (x > 61 and y > 61):
                continue
            if x in (0, 63) or y in (0, 63):
                _px(im, x, y, INK)
            elif x in (1, 2) or y in (1, 2):
                _px(im, x, y, P_H)
            elif x in (61, 62) or y in (61, 62):
                _px(im, x, y, P_S)
            elif x in (9, 54) or y in (9, 54):
                _px(im, x, y, P_D)
            else:
                _px(im, x, y, P_H if (x * 5 + y * 9) % 17 == 0 else P_M)
    # Torn scroll edge notches
    for nx in [18, 38, 48]:
        _px(im, nx, 0, TRANSP)
        _px(im, nx, 1, INK)
        _px(im, nx, 63, TRANSP)
        _px(im, nx, 62, INK)
    for ny in [20, 42]:
        _px(im, 0, ny, TRANSP)
        _px(im, 1, ny, INK)
        _px(im, 63, ny, TRANSP)
        _px(im, 62, ny, INK)
    im.save(UI_DIR / "ui_parchment_frame_9patch.png")

    # Dog-ear Folded Top-Left Corner (24x24) matching Reference Image 2 & 3!
    cn = _new(24, 24)
    for y in range(22):
        for x in range(22 - y):
            if x + y >= 18:
                _px(cn, x, y, INK)
            elif x + y >= 15:
                _px(cn, x, y, (236, 222, 186, 255))
            else:
                _px(cn, x, y, (34, 25, 42, 255))  # tabletop corner showing behind fold
    # Folded paper flap
    for y in range(4, 19):
        for x in range(4, 21 - y):
            _px(cn, x, y, (216, 194, 150, 255) if x + y < 17 else (154, 126, 86, 255))
    cn.save(UI_DIR / "ui_parchment_corner_tl.png")


def _make_symbol_icons_and_hud_buttons() -> None:
    GOLD_H = (254, 232, 112, 255)
    GOLD_M = (224, 156, 36, 255)
    GOLD_S = (146, 84, 20, 255)
    CYAN_H = (168, 242, 255, 255)
    CYAN_M = (56, 188, 248, 255)
    RED_H = (252, 134, 134, 255)
    RED_M = (220, 46, 56, 255)
    GREEN_H = (134, 239, 172, 255)
    GREEN_M = (34, 197, 94, 255)
    SILV_H = (232, 238, 248, 255)
    SILV_M = (156, 168, 188, 255)
    PARCH = (242, 224, 180, 255)
    PARCH_S = (176, 146, 98, 255)

    # 16x16 Symbol-First Top HUD Icons
    # ico_dice (Gamble)
    dice = _new(16, 16)
    _draw_grid(dice, [
        "................",
        "..oooooooooooo..",
        ".oHHHHHHHHHHHHo.",
        ".oHMMMMoMMMMMMo.",
        ".oHMMMMoMMMMMMo.",
        ".oHMMoMMMMoMMMo.",
        ".oMMMMMMMMMMMMo.",
        ".oMMMMMoMMMMMMo.",
        ".oMMMMMMMMMMMMo.",
        ".oHMMoMMMMoMMMo.",
        ".oMMMMMMMMMMMMo.",
        ".oSSSSSSSSSSSSo.",
        "..oooooooooooo..",
        "................",
        "................",
        "................",
    ], {"o": INK, "H": (248, 246, 240, 255), "M": (214, 212, 224, 255), "S": (146, 144, 162, 255)})
    dice.save(UI_DIR / "ico_dice.png")

    # ico_tax_scroll (Tax)
    tx = _new(16, 16)
    _draw_grid(tx, [
        "................",
        "...ooooooooo....",
        "..oHHHHHHHHHo...",
        "..oSSSSSSSSSo...",
        "...oMMMMMMMo....",
        "...oMooMMoMo....",
        "...oMMMMMMMo....",
        "...oMooMMoMo....",
        "...oMMMMRRRo....",
        "..oHHHHHRRRRo...",
        "..oSSSSSSRRo....",
        "...oooooooo.....",
        "................",
        "................",
        "................",
        "................",
    ], {"o": INK, "H": GOLD_H, "M": PARCH, "S": PARCH_S, "R": RED_M})
    tx.save(UI_DIR / "ico_tax_scroll.png")

    # ico_debt_skull (Debt Strikes)
    sk = _new(16, 16)
    _draw_grid(sk, [
        "................",
        "....oooooooo....",
        "...oHHHHHHHHo...",
        "..oMMMMMMMMMMo..",
        "..oMMooMMooMMo..",
        "..oMMooMMooMMo..",
        "..oMMMMMMMMMMo..",
        "...oMMMoMoMMo...",
        "....oMMMMMMo....",
        "....oMoMMoMo....",
        "....oooooooo....",
        "................",
        "................",
        "................",
        "................",
        "................",
    ], {"o": INK, "H": (242, 232, 232, 255), "M": (196, 184, 192, 255)})
    sk.save(UI_DIR / "ico_debt_skull.png")

    # ico_reroll
    rr = _new(16, 16)
    _draw_grid(rr, [
        "................",
        "....oooooo......",
        "...oHHHHHHoo....",
        "..oHHoooHHHHo...",
        "..oHo....oHHHo..",
        "..........oHHo..",
        "..ooo......oo...",
        "..oHHo..........",
        "..oHHHo....ooo..",
        "...oHHHHoooHHo..",
        "....ooHHHHHHo...",
        "......oooooo....",
        "................",
        "................",
        "................",
        "................",
    ], {"o": INK, "H": CYAN_M})
    rr.save(UI_DIR / "ico_reroll.png")

    # ico_remove (Scissors/X)
    rm = _new(16, 16)
    _draw_grid(rm, [
        "................",
        "..ooo......ooo..",
        ".oHHHo....oHHHo.",
        ".oHoHo....oHoHo.",
        "..ooo.oooo.ooo..",
        ".....oMMMMo.....",
        "....oMMHHMMo....",
        ".....oMMMMo.....",
        "....oMMooMMo....",
        "...oMMo..oMMo...",
        "..oMMo....oMMo..",
        "..ooo......ooo..",
        "................",
        "................",
        "................",
        "................",
    ], {"o": INK, "H": RED_M, "M": SILV_H})
    rm.save(UI_DIR / "ico_remove.png")

    # ico_hourglass (Slow-Mo)
    hg = _new(16, 16)
    _draw_grid(hg, [
        "................",
        "..oooooooooooo..",
        "..oGGGGGGGGGGoo.",
        "...oCCCCCCCCo...",
        "....oCCCCCCo....",
        ".....oCCCCo.....",
        "......oCCo......",
        ".....oCCGGoo....",
        "....oCGGGGCCo...",
        "...oGGGGGGGGCo..",
        "..oGGGGGGGGGGoo.",
        "..oooooooooooo..",
        "................",
        "................",
        "................",
        "................",
    ], {"o": INK, "G": GOLD_H, "C": CYAN_H})
    hg.save(UI_DIR / "ico_hourglass.png")

    # ico_swords (Battle Banner CTA)
    sw = _new(16, 16)
    _draw_grid(sw, [
        "................",
        ".oo..........oo.",
        ".oHo........oHo.",
        "..oHo......oHo..",
        "...oHo....oHo...",
        "....oHo..oHo....",
        ".....oHooHo.....",
        "....ooHooHoo....",
        "...oGGooooGGo...",
        "..oGGo....oGGo..",
        ".oGGoo....ooGGo.",
        "..oo........oo..",
        "................",
        "................",
        "................",
        "................",
    ], {"o": INK, "H": SILV_H, "G": GOLD_H})
    sw.save(UI_DIR / "ico_swords.png")

    # ico_book (Deck count)
    bk = _new(16, 16)
    _draw_grid(bk, [
        "................",
        "..ooooooooooo...",
        ".oGGGGGGGGGGGo..",
        ".oGMMMMMMMMMGo..",
        ".oGMHHHHHHHMGo..",
        ".oGMHHHHHHHMGo..",
        ".oGMMMMMMMMMGo..",
        ".oGHHHHHHHHHGo..",
        ".oSSSSSSSSSSSo..",
        ".oPPPPPPPPPPPo..",
        "..ooooooooooo...",
        "................",
        "................",
        "................",
        "................",
        "................",
    ], {"o": INK, "G": GOLD_M, "M": (88, 66, 148, 255), "H": (124, 96, 198, 255), "S": PARCH_S, "P": PARCH})
    bk.save(UI_DIR / "ico_book.png")

    # 12x12 Stat Icons & Pixel Stars
    st_on = _new(12, 12)
    _draw_grid(st_on, [
        ".....oo.....",
        "....oHHo....",
        "....oHHo....",
        ".ooooMMoooo.",
        "oHHHHHHHHMMo",
        ".oHHMMMMMMo.",
        "..oMMMMMMo..",
        "..oMMooMMo..",
        ".oMMo..oMMo.",
        ".ooo....ooo.",
        "............",
        "............",
    ], {"o": INK, "H": GOLD_H, "M": GOLD_M})
    st_on.save(UI_DIR / "ico_star_on.png")

    st_off = _new(12, 12)
    _draw_grid(st_off, [
        ".....oo.....",
        "....oMMo....",
        "....oMMo....",
        ".ooooMMoooo.",
        "oMMMMMMMMMMo",
        ".oMMMMMMMMo.",
        "..oMMMMMMo..",
        "..oMMooMMo..",
        ".oMMo..oMMo.",
        ".ooo....ooo.",
        "............",
        "............",
    ], {"o": INK, "M": (68, 62, 78, 255)})
    st_off.save(UI_DIR / "ico_star_off.png")

    stat_specs = {
        "ico_stat_hp.png": (["..oo..oo..", ".oHHooHHo.", "oHHMMMMMMo", "oHMMMMMMMo", ".oMMMMMMo.", "..oMMMMo..", "...oMMo...", "....oo...."], {"o": INK, "H": RED_H, "M": RED_M}),
        "ico_stat_atk.png": (["......ooo.", ".....oHHHo", "....oHHHo.", "...oHHHo..", ".ooHHHo...", "oGGoHo....", "oGGo......", ".oo......."], {"o": INK, "H": SILV_H, "G": GOLD_M}),
        "ico_stat_armor.png": ([".oooooooo.", "oHHHHHHHHo", "oHHMMMMMMo", "oHMMMMMMMo", "oMMMMMMMMo", ".oMMMMMMo.", "..oMMMMo..", "...oooo..."], {"o": INK, "H": SILV_H, "M": SILV_M}),
        "ico_stat_spd.png": ([".ooo..ooo.", "..oHHo.oHo", "...oHHo.oH", "....oHHooH", "...oHHo.oH", "..oHHo.oHo", ".ooo..ooo.", ".........."], {"o": INK, "H": CYAN_M}),
        "ico_stat_rng.png": (["..oooooo..", ".oCCCCCCo.", "oCCooooCCo", "oCoGHHGoCo", "oCoGGGGCo.", "oCCooooCCo", ".oCCCCCCo.", "..oooooo.."], {"o": INK, "C": GREEN_M, "G": GOLD_M, "H": GOLD_H}),
        "ico_stat_mana.png": (["....oo....", "...oHHo...", "..oHCCCo..", ".oHCCCCCo.", ".oCCCCSSo.", "..oCCSSo..", "...oSSo...", "....oo...."], {"o": INK, "H": CYAN_H, "C": CYAN_M, "S": (28, 108, 198, 255)}),
    }
    for fn, (rows, pal) in stat_specs.items():
        s_im = _new(12, 12)
        _draw_grid(s_im, rows, pal, 1, 2)
        s_im.save(UI_DIR / fn)

    # 26x26 Icon-Only HUD Action Buttons
    def _hud_btn(bg: tuple[int, int, int, int], hi: tuple[int, int, int, int], shd: tuple[int, int, int, int], glyph: list[str], gpal: dict[str, tuple[int, int, int, int]], fname: str) -> None:
        im = _new(26, 26)
        _rect(im, 1, 1, 24, 24, bg)
        _rect(im, 2, 1, 23, 2, hi)
        _rect(im, 1, 2, 1, 23, hi)
        _rect(im, 2, 23, 23, 24, shd)
        _rect(im, 24, 2, 24, 23, shd)
        for x in range(1, 25):
            _px(im, x, 0, INK)
            _px(im, x, 25, INK)
        for y in range(1, 25):
            _px(im, 0, y, INK)
            _px(im, 25, y, INK)
        _draw_grid(im, glyph, gpal, 5, 5)
        im.save(UI_DIR / fname)

    _hud_btn((46, 38, 60, 255), (108, 92, 134, 255), (26, 20, 36, 255), [
        "................",
        "...oooo..oooo...",
        "...oHHo..oHHo...",
        "...oHHo..oHHo...",
        "...oHHo..oHHo...",
        "...oHHo..oHHo...",
        "...oHHo..oHHo...",
        "...oHHo..oHHo...",
        "...oHHo..oHHo...",
        "...oHHo..oHHo...",
        "...oHHo..oHHo...",
        "...oooo..oooo...",
    ], {"o": INK, "H": GOLD_H}, "btn_hud_pause.png")

    _hud_btn((24, 96, 54, 255), (96, 214, 146, 255), (14, 58, 32, 255), [
        "................",
        "...ooo..........",
        "...oHHoo........",
        "...oHHHHoo......",
        "...oHHHHHHoo....",
        "...oHHHHHHHHoo..",
        "...oHHHHHHHHoo..",
        "...oHHHHHHoo....",
        "...oHHHHoo......",
        "...oHHoo........",
        "...ooo..........",
    ], {"o": INK, "H": GREEN_H}, "btn_hud_play.png")

    _hud_btn((46, 38, 60, 255), (108, 92, 134, 255), (26, 20, 36, 255), [
        "................",
        "..ooo...........",
        "..oHHoo.........",
        "..oHHHHoo.......",
        "..oHHHHHHoo.....",
        "..oHHHHHHHHoo...",
        "..oHHHHHHoo.....",
        "..oHHHHoo.......",
        "..oHHoo.........",
        "..ooo...........",
    ], {"o": INK, "H": SILV_H}, "btn_hud_spd1.png")

    _hud_btn((32, 82, 118, 255), (116, 212, 248, 255), (18, 48, 72, 255), [
        "................",
        ".ooo....ooo.....",
        ".oHHoo..oHHoo...",
        ".oHHHHoooHHHHoo.",
        ".oHHHHHHHHHHHHo.",
        ".oHHHHoooHHHHoo.",
        ".oHHoo..oHHoo...",
        ".ooo....ooo.....",
    ], {"o": INK, "H": CYAN_H}, "btn_hud_spd2.png")

    _hud_btn((116, 28, 42, 255), (218, 86, 94, 255), (68, 14, 22, 255), [
        "................",
        "....ooooooo.....",
        "..ooHHHHHHHoo...",
        ".oHHoooooooHHo..",
        ".oHo.......oHHo.",
        ".ooo.....ooHHHo.",
        "........oHHHHHo.",
        ".ooo.....ooHHo..",
        ".oHHo......oo...",
        "..oHHooooooHo...",
        "...ooHHHHHHo....",
        ".....oooooo.....",
    ], {"o": INK, "H": (254, 198, 198, 255)}, "btn_hud_restart.png")

    _hud_btn((146, 80, 24, 255), (242, 196, 96, 255), (84, 42, 12, 255), [
        "................",
        "......ooo..ooo..",
        ".....oHHo.oHHo..",
        "....oHHo.oHHo...",
        "...oHHo.oHHo....",
        "..oHHo.oHHo.....",
        "...oHHo.oHHo....",
        "....oHHo.oHHo...",
        ".....oHHo.oHHo..",
        "......ooo..ooo..",
    ], {"o": INK, "H": GOLD_H}, "btn_collapse_left.png")

    _hud_btn((146, 80, 24, 255), (242, 196, 96, 255), (84, 42, 12, 255), [
        "................",
        "..ooo..ooo......",
        "..oHHo.oHHo.....",
        "...oHHo.oHHo....",
        "....oHHo.oHHo...",
        ".....oHHo.oHHo..",
        "....oHHo.oHHo...",
        "...oHHo.oHHo....",
        "..oHHo.oHHo.....",
        "..ooo..ooo......",
    ], {"o": INK, "H": GOLD_H}, "btn_expand_right.png")


def _make_9_distinct_tabs_and_cta() -> None:
    """Create 9 distinctly shaped & material-themed bookmark/pocket tab sprites (48x38)."""
    def _build_shaped_tab(style: str, active: bool) -> Image.Image:
        W, H = 48, 38
        im = _new(W, H)
        if style == "gamble":
            # Crimson & Gold Royal Iron Gear Bookmark (notched banner with brass studs)
            bg = (158, 36, 48, 255) if active else (58, 26, 34, 255)
            hi = (248, 212, 92, 255) if active else (138, 72, 68, 255)
            shd = (86, 16, 26, 255) if active else (34, 14, 20, 255)
            _rect(im, 2, 1, W - 3, H - 3, bg)
            _rect(im, 2, 1, W - 3, 2, hi)
            _rect(im, 2, 1, 3, H - 3, hi)
            _rect(im, 2, H - 3, W - 3, H - 2, shd)
            # Decorative notched bottom fangs
            for nx in [10, 24, 38]:
                _rect(im, nx - 2, H - 4, nx + 1, H - 1, hi if active else shd)
        elif style == "tax":
            # Cream Wax-Sealed Parchment Scroll Bookmark (rolled ribbon ends)
            bg = (224, 202, 154, 255) if active else (92, 78, 60, 255)
            hi = (248, 236, 202, 255) if active else (142, 122, 94, 255)
            shd = (162, 134, 88, 255) if active else (52, 42, 34, 255)
            _rect(im, 3, 2, W - 4, H - 3, bg)
            _rect(im, 1, 1, 4, H - 2, shd)
            _rect(im, W - 5, 1, W - 2, H - 2, shd)
            _rect(im, 2, 2, 3, H - 4, hi)
            _rect(im, W - 4, 2, W - 3, H - 4, hi)
            _rect(im, 5, 2, W - 6, 3, hi)
            _rect(im, 5, H - 3, W - 6, H - 2, shd)
        elif style == "shop":
            # Emerald & Brass Merchant Pouch Banner (rounded leather pouch shoulder)
            bg = (36, 114, 78, 255) if active else (24, 54, 46, 255)
            hi = (242, 198, 86, 255) if active else (86, 136, 108, 255)
            shd = (18, 64, 44, 255) if active else (14, 32, 28, 255)
            _rect(im, 2, 3, W - 3, H - 3, bg)
            _rect(im, 5, 1, W - 6, 3, hi)
            _rect(im, 2, 3, 3, H - 3, hi)
            _rect(im, 2, H - 3, W - 3, H - 2, shd)
            for rx in [6, W - 8]:
                _rect(im, rx, 5, rx + 1, 6, (254, 232, 112, 255))
        elif style == "deck":
            # Indigo-Leather Tome Bookmark (book spine ribs on left)
            bg = (64, 58, 132, 255) if active else (34, 32, 62, 255)
            hi = (164, 154, 238, 255) if active else (86, 82, 132, 255)
            shd = (34, 30, 82, 255) if active else (20, 18, 38, 255)
            _rect(im, 1, 1, W - 3, H - 2, bg)
            _rect(im, 1, 1, 6, H - 2, shd)
            for ry in [6, 14, 22, 30]:
                _rect(im, 1, ry, 6, ry + 1, hi)
            _rect(im, 7, 1, W - 3, 2, hi)
        elif style == "bench":
            # Armory Golden Brass Pocket (chamfered gold pocket)
            bg = (196, 136, 42, 255) if active else (68, 48, 28, 255)
            hi = (254, 232, 124, 255) if active else (142, 104, 52, 255)
            shd = (118, 72, 20, 255) if active else (38, 26, 16, 255)
            _rect(im, 2, 3, W - 3, H - 2, bg)
            _rect(im, 4, 1, W - 5, 3, hi)
            _rect(im, 2, 3, 3, H - 3, hi)
            _rect(im, 2, H - 3, W - 3, H - 2, shd)
        elif style == "towers":
            # Carved Stone Battlement Merlons along TOP edge!
            bg = (118, 114, 130, 255) if active else (52, 50, 62, 255)
            hi = (212, 206, 224, 255) if active else (108, 104, 124, 255)
            shd = (64, 60, 74, 255) if active else (30, 28, 38, 255)
            _rect(im, 1, 5, W - 2, H - 2, bg)
            for mx in [2, 15, 28, 39]:
                _rect(im, mx, 1, mx + 6, 5, bg)
                _rect(im, mx, 1, mx + 6, 2, hi)
            _rect(im, 1, H - 3, W - 2, H - 2, shd)
        elif style == "forts":
            # Iron-Strapped Oak Timber Stake Pocket
            bg = (146, 86, 38, 255) if active else (58, 36, 22, 255)
            hi = (224, 156, 72, 255) if active else (112, 68, 36, 255)
            shd = (86, 46, 20, 255) if active else (34, 20, 12, 255)
            _rect(im, 2, 2, W - 3, H - 2, bg)
            _rect(im, 2, 2, W - 3, 3, hi)
            _rect(im, 8, 2, 11, H - 2, (90, 96, 114, 255))
            _rect(im, W - 12, 2, W - 9, H - 2, (90, 96, 114, 255))
            _rect(im, 2, H - 3, W - 3, H - 2, shd)
        elif style == "gems":
            # Beveled Violet Crystal-Cut Octagon Pocket
            bg = (114, 46, 148, 255) if active else (46, 24, 68, 255)
            hi = (228, 146, 254, 255) if active else (118, 68, 162, 255)
            shd = (66, 22, 92, 255) if active else (26, 14, 40, 255)
            for y in range(1, H - 1):
                cut = 4 if y < 5 or y > H - 6 else 1
                _rect(im, cut, y, W - 1 - cut, y, bg)
                _px(im, cut, y, hi)
                _px(im, W - 1 - cut, y, shd)
            _rect(im, 5, 1, W - 6, 2, hi)
            _rect(im, 5, H - 3, W - 6, H - 2, shd)
        elif style == "walls":
            # Steel Fortress Shield Pocket (pointing down at bottom corners)
            bg = (62, 108, 146, 255) if active else (32, 48, 68, 255)
            hi = (166, 214, 248, 255) if active else (86, 124, 158, 255)
            shd = (32, 62, 94, 255) if active else (18, 28, 42, 255)
            _rect(im, 2, 2, W - 3, H - 2, bg)
            _rect(im, 2, 2, W - 3, 3, hi)
            _rect(im, 2, 2, 4, H - 3, hi)
            _rect(im, W - 5, 2, W - 3, H - 3, shd)
            _rect(im, 2, H - 3, W - 3, H - 2, shd)
        return _outline_sprite(im, INK)

    for st in ["gamble", "tax", "shop", "deck"]:
        _build_shaped_tab(st, True).save(UI_DIR / f"tab_left_{st}_on.png")
        _build_shaped_tab(st, False).save(UI_DIR / f"tab_left_{st}_off.png")
    for dt in ["bench", "towers", "forts", "gems", "walls"]:
        _build_shaped_tab(dt, True).save(UI_DIR / f"tab_dock_{dt}_on.png")
        _build_shaped_tab(dt, False).save(UI_DIR / f"tab_dock_{dt}_off.png")

    # Sculpted Battle Banner CTA (48x36, margin 10px)
    for st_name, fill, hi, shd, press in [
        ("ui_btn_battle_cta_normal.png", (28, 126, 62, 255), (242, 206, 92, 255), (16, 72, 36, 255), False),
        ("ui_btn_battle_cta_hover.png", (38, 156, 78, 255), (254, 232, 134, 255), (22, 94, 46, 255), False),
        ("ui_btn_battle_cta_pressed.png", (20, 92, 44, 255), (204, 162, 58, 255), (12, 54, 26, 255), True),
    ]:
        cta = _new(48, 36)
        _rect(cta, 2, 2, 45, 33, fill)
        _rect(cta, 2, 2, 45, 3, shd if press else hi)
        _rect(cta, 2, 32, 45, 33, hi if press else shd)
        _rect(cta, 2, 2, 3, 33, hi)
        _rect(cta, 44, 2, 45, 33, shd)
        for rx, ry in [(5, 5), (41, 5), (5, 29), (41, 29)]:
            _rect(cta, rx, ry, rx + 1, ry + 1, (254, 232, 112, 255))
        cta = _outline_sprite(cta, INK)
        cta.save(UI_DIR / st_name)

    # Compact Dark-Ink Hover Card (32x32, margin 8px) matching Reference Image 3 Unit Card
    ink_card = _new(32, 32)
    _rect(ink_card, 1, 1, 30, 30, (16, 13, 22, 248))
    _rect(ink_card, 2, 2, 29, 2, (98, 86, 122, 255))
    _rect(ink_card, 2, 29, 29, 29, (48, 42, 64, 255))
    _rect(ink_card, 2, 2, 2, 29, (98, 86, 122, 255))
    _rect(ink_card, 29, 2, 29, 29, (48, 42, 64, 255))
    ink_card = _outline_sprite(ink_card, INK)
    ink_card.save(UI_DIR / "ui_tooltip_ink_9patch.png")


def main() -> None:
    UI_DIR.mkdir(parents=True, exist_ok=True)
    _make_tabletop_and_top_ribbon()
    _make_gamble_machine_bespoke()
    _make_parchment_corner_and_frame()
    _make_symbol_icons_and_hud_buttons()
    _make_9_distinct_tabs_and_cta()
    print("Generated all v2.16 seamless symbol-first UI & Gamble Machine assets.")


if __name__ == "__main__":
    main()
