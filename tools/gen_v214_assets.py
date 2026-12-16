#!/usr/bin/env python3
"""Generate crisp 16-bit pixel-art assets for v2.14:
1. godot/assets/heroes/aethel_healer.png (32x32 base) + godot/assets/units_25d/aethel_healer_25d.png (40x40 2.5D)
2. approved_assets/aethel/forts/fort_sky_net.png (32x32) + godot/assets/forts/fort_sky_net.png (32x32)
"""

from pathlib import Path
from PIL import Image, ImageDraw
import sys

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from build_25d_units import _extrude_frame_25d  # noqa: E402

OUTLINE = (36, 16, 14, 255)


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


def make_aethel_healer_32() -> Image.Image:
    """Create a 32x32 right-facing Aethel Medic / Healer with teal-ivory robes and healing staff."""
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    px = img.load()

    def put(x: int, y: int, c: tuple[int, int, int, int]) -> None:
        if 0 <= x < 32 and 0 <= y < 32:
            px[x, y] = c

    def rect(x0: int, y0: int, x1: int, y1: int, c: tuple[int, int, int, int]) -> None:
        for yy in range(y0, y1 + 1):
            for xx in range(x0, x1 + 1):
                put(xx, yy, c)

    IVORY_HI = (244, 238, 224, 255)
    IVORY_MID = (212, 204, 186, 255)
    IVORY_SHD = (158, 150, 136, 255)
    TEAL_HI = (94, 214, 198, 255)
    TEAL_MID = (44, 158, 146, 255)
    TEAL_SHD = (24, 102, 98, 255)
    SKIN_HI = (244, 196, 152, 255)
    SKIN_SHD = (204, 148, 106, 255)
    WOOD_MID = (156, 86, 36, 255)
    WOOD_SHD = (104, 54, 24, 255)
    GOLD_HI = (252, 224, 96, 255)
    ORB_HI = (216, 255, 246, 255)
    ORB_MID = (86, 236, 192, 255)
    ORB_SHD = (36, 178, 134, 255)
    CROSS_RED = (232, 62, 62, 255)
    BOOT = (92, 54, 34, 255)

    # Boots
    rect(11, 25, 14, 28, BOOT)
    rect(17, 25, 20, 28, BOOT)

    # Lower robe / tunic
    rect(10, 19, 20, 25, IVORY_MID)
    rect(10, 19, 12, 25, IVORY_HI)
    rect(18, 19, 20, 25, IVORY_SHD)
    # Teal trim + medic cross on front apron
    rect(10, 24, 20, 24, TEAL_MID)
    put(16, 20, CROSS_RED)
    put(16, 21, CROSS_RED)
    put(16, 22, CROSS_RED)
    put(15, 21, CROSS_RED)
    put(17, 21, CROSS_RED)

    # Torso & teal shoulder cape
    rect(10, 13, 20, 19, IVORY_HI)
    rect(18, 14, 20, 19, IVORY_MID)
    rect(8, 13, 12, 20, TEAL_MID)
    rect(8, 13, 10, 18, TEAL_HI)
    rect(9, 18, 11, 20, TEAL_SHD)
    # Leather medic satchel on back/hip
    rect(8, 18, 10, 21, WOOD_MID)
    put(9, 18, GOLD_HI)

    # Belt
    rect(10, 18, 20, 18, WOOD_SHD)
    put(15, 18, GOLD_HI)

    # Hooded head facing right
    rect(11, 6, 19, 12, TEAL_MID)
    rect(11, 6, 16, 8, TEAL_HI)
    rect(10, 8, 12, 12, TEAL_SHD)
    # Face peeking right
    rect(15, 8, 19, 12, SKIN_HI)
    put(18, 11, SKIN_SHD)
    put(18, 9, OUTLINE)  # right eye
    # Gold clasp on hood brow
    put(15, 6, GOLD_HI)
    put(16, 6, GOLD_HI)

    # Forward arm holding healing staff (facing right)
    rect(17, 15, 22, 16, IVORY_HI)
    rect(21, 15, 22, 16, SKIN_HI)

    # Vertical healing staff at x=23..24 with glowing emerald/cyan lantern orb
    rect(23, 11, 23, 28, WOOD_MID)
    rect(23, 20, 23, 28, WOOD_SHD)
    put(23, 10, GOLD_HI)
    put(22, 9, GOLD_HI)
    put(24, 9, GOLD_HI)
    rect(22, 5, 25, 8, ORB_MID)
    rect(22, 6, 23, 7, ORB_HI)
    put(25, 8, ORB_SHD)
    put(23, 4, GOLD_HI)

    return _add_outline(img)


def make_fort_sky_net_32() -> Image.Image:
    """Create a 32x32 isometric Sky Net Trap: timber launcher + coiled brass/rope net."""
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    px = img.load()

    def put(x: int, y: int, c: tuple[int, int, int, int]) -> None:
        if 0 <= x < 32 and 0 <= y < 32:
            px[x, y] = c

    WOOD_HI = (218, 154, 64, 255)
    WOOD_MID = (158, 92, 36, 255)
    WOOD_SHD = (104, 54, 22, 255)
    IRON_HI = (182, 192, 206, 255)
    IRON_SHD = (94, 104, 118, 255)
    NET_HI = (242, 222, 134, 255)
    NET_MID = (206, 174, 82, 255)
    NET_SHD = (146, 114, 46, 255)
    CYAN_GLOW = (118, 228, 252, 255)

    # Isometric wooden base pad around y=19..27
    cx, base_y = 16, 23
    for dy in range(-5, 6):
        hw = int(round((1.0 - abs(dy) / 5.5) * 11))
        for dx in range(-hw, hw + 1):
            x, y = cx + dx, base_y + dy
            c = WOOD_HI if dy <= -2 else (WOOD_MID if dx <= 0 else WOOD_SHD)
            put(x, y, c)

    # Four iron anchor stakes at diamond corners
    for sx, sy in [(6, 22), (26, 22), (16, 17), (16, 27)]:
        put(sx, sy, IRON_HI)
        put(sx, sy + 1, IRON_SHD)

    # Raised tension arms left and right for anti-air launch
    for i in range(7):
        put(8 + i // 2, 20 - i, WOOD_HI)
        put(9 + i // 2, 20 - i, WOOD_SHD)
        put(24 - i // 2, 20 - i, WOOD_MID)
        put(23 - i // 2, 20 - i, WOOD_SHD)

    # Crossbar & windlass drum
    for x in range(11, 22):
        put(x, 14, IRON_HI)
        put(x, 15, IRON_SHD)

    # Spread woven golden-steel capture net arched above frame (y=7..21)
    for y in range(7, 22):
        half_w = 10 - abs(y - 14) // 2
        for x in range(16 - half_w, 17 + half_w):
            in_grid = ((x + y) % 3 == 0) or ((x - y) % 3 == 0)
            on_rim = abs(x - 16) >= half_w - 1 or y in (7, 21)
            if on_rim:
                put(x, y, NET_HI if y < 14 else NET_SHD)
            elif in_grid:
                put(x, y, NET_HI if (x < 16 and y < 15) else NET_MID)

    # Weighted iron bolas on corners + faint cyan wind-rune center
    for bx, by in [(10, 9), (22, 9), (9, 18), (23, 18)]:
        put(bx, by, IRON_HI)
        put(bx + 1, by, IRON_SHD)
    put(16, 14, CYAN_GLOW)
    put(15, 14, NET_HI)
    put(17, 14, NET_HI)

    return _add_outline(img)


def main() -> None:
    healer_32 = make_aethel_healer_32()
    healer_32_path = ROOT / "godot" / "assets" / "heroes" / "aethel_healer.png"
    healer_32_path.parent.mkdir(parents=True, exist_ok=True)
    healer_32.save(healer_32_path)

    healer_25d = _extrude_frame_25d(healer_32, heavy=False)
    healer_25d_path = ROOT / "godot" / "assets" / "units_25d" / "aethel_healer_25d.png"
    healer_25d_path.parent.mkdir(parents=True, exist_ok=True)
    healer_25d.save(healer_25d_path)

    sky_net = make_fort_sky_net_32()
    for dest in [
        ROOT / "approved_assets" / "aethel" / "forts" / "fort_sky_net.png",
        ROOT / "godot" / "assets" / "forts" / "fort_sky_net.png",
    ]:
        dest.parent.mkdir(parents=True, exist_ok=True)
        sky_net.save(dest)

    print(f"Saved {healer_32_path} {healer_32.size}")
    print(f"Saved {healer_25d_path} {healer_25d.size}")
    print(f"Saved fort_sky_net.png {sky_net.size}")


if __name__ == "__main__":
    main()
