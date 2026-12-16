#!/usr/bin/env python3
"""Generate an 840x440 2.5D 3/4 oblique central-castle 360-degree flood terrain guide."""

from pathlib import Path
from PIL import Image, ImageDraw

MAP_W, MAP_H = 840, 440


def main() -> None:
    # Lush sunlit green meadow base across entire 360 battlefield
    img = Image.new("RGB", (MAP_W, MAP_H), (92, 148, 68))
    draw = ImageDraw.Draw(img)

    # Outer 4 corner forest groves (leaving North, South, West, East flood avenues wide open!)
    corners = [
        (0, 0, 210, 120),
        (MAP_W - 210, 0, MAP_W, 120),
        (0, MAP_H - 120, 210, MAP_H),
        (MAP_W - 210, MAP_H - 120, MAP_W, MAP_H),
    ]
    for x0, y0, x1, y1 in corners:
        draw.rectangle([x0, y0, x1, y1], fill=(42, 92, 46))
        cx = (x0 + x1) // 2
        cy = (y0 + y1) // 2
        for ox, oy, r in [(-45, -18, 34), (0, -8, 38), (42, -20, 32), (-25, 22, 30), (30, 20, 32)]:
            tx, ty = cx + ox, cy + oy
            draw.ellipse([tx - r, ty - r, tx + r, ty + r], fill=(56, 118, 52))
            draw.ellipse([tx - r + 6, ty - r + 4, tx + r - 8, ty + r - 10], fill=(80, 152, 66))

    # 4 converging trampled dirt Horde Flood avenues (West, East, North, South -> Center)
    # West <-> East main siege road
    draw.polygon([(0, 175), (MAP_W, 175), (MAP_W, 265), (0, 265)], fill=(158, 132, 86))
    draw.polygon([(0, 192), (MAP_W, 192), (MAP_W, 248), (0, 248)], fill=(178, 148, 98))
    # North <-> South cross siege road
    draw.polygon([(365, 0), (475, 0), (475, MAP_H), (365, MAP_H)], fill=(158, 132, 86))
    draw.polygon([(384, 0), (456, 0), (456, MAP_H), (384, MAP_H)], fill=(178, 148, 98))

    # Subtle outer grass berm around center terrace
    draw.rounded_rectangle([268, 112, 572, 328], radius=16, fill=(116, 156, 76))

    # Center raised cobblestone fortress plaza (x=295..545, y=128..312) — CLEAN EMPTY STONE FLOOR
    # Shadow rim along East & South stone terrace step (NW sunlight -> SE shadow)
    draw.rectangle([299, 134, 553, 322], fill=(78, 84, 98))
    # Main sunlit cobblestone courtyard slab
    draw.rectangle([295, 128, 545, 312], fill=(166, 170, 180), outline=(112, 118, 132), width=3)
    draw.rectangle([303, 136, 537, 304], fill=(182, 184, 192))

    out = Path("raw_assets/map_guide_central_25d.png")
    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out)
    print(f"2.5D Central Fortress guide -> {out} ({MAP_W}x{MAP_H})")


if __name__ == "__main__":
    main()
