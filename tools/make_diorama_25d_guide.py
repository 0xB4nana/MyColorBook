#!/usr/bin/env python3
"""Generate an 840x440 2.5D side-view diorama terrain guide (sky + trees + meadow + stone terrace)."""

from pathlib import Path
from PIL import Image, ImageDraw

MAP_W, MAP_H = 840, 440


def main() -> None:
    img = Image.new("RGB", (MAP_W, MAP_H), (146, 206, 242))
    draw = ImageDraw.Draw(img)

    # Top open atmospheric sky gradient (y=0..195)
    for y in range(0, 198):
        t = y / 198.0
        r = int(124 + 88 * t)
        g = int(192 + 48 * t)
        b = int(242 + 12 * t)
        draw.line([(0, y), (MAP_W, y)], fill=(r, g, b))

    # Distant rolling green horizon hills (y=152..210)
    draw.polygon([(0, 178), (140, 148), (310, 170), (500, 144), (690, 166), (840, 152), (840, 215), (0, 215)], fill=(86, 138, 82))

    # Soft framing pixel trees on far-left & mid-right horizon
    for cx, cy, rad in [(75, 132, 46), (125, 146, 36), (620, 136, 44), (675, 148, 38)]:
        draw.rectangle([cx - 8, cy + 10, cx + 8, 204], fill=(102, 70, 44))
        draw.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], fill=(56, 118, 52))
        draw.ellipse([cx - rad + 8, cy - rad + 4, cx + rad - 10, cy + rad - 12], fill=(82, 158, 68))

    # Ground battle meadow (y=200..440, West side x=0..495)
    draw.rectangle([0, 200, MAP_W, MAP_H], fill=(94, 150, 72))
    # Subtle worn dirt siege trails on meadow
    draw.polygon([(0, 250), (500, 260), (500, 388), (0, 396)], fill=(128, 154, 78))
    # Darker grass foreground trim at bottom (y=414..440)
    draw.rectangle([0, 414, MAP_W, MAP_H], fill=(52, 92, 48))

    # Elevated eastern stone fortress courtyard terrace (x=495..840, diagonal perspective edge)
    draw.polygon([(528, 200), (840, 200), (840, 416), (482, 416)], fill=(156, 160, 172))
    # Raised stone edge step along west edge of terrace
    draw.polygon([(518, 200), (532, 200), (486, 416), (470, 416)], fill=(108, 114, 128))

    out = Path("raw_assets/map_guide_diorama_25d.png")
    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out)
    print(f"2.5D Diorama guide -> {out} ({MAP_W}x{MAP_H})")


if __name__ == "__main__":
    main()
