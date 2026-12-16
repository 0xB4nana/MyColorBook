#!/usr/bin/env python3
"""Generate an exact 840x440 layout guide for Aethel Kingdom matching web/src/engine/tdEngine.ts."""

from pathlib import Path
from PIL import Image, ImageDraw

MAP_W, MAP_H = 840, 440

PATH_WAYPOINTS = [
    (52, 102),
    (205, 102),
    (265, 180),
    (215, 318),
    (420, 332),
    (485, 222),
    (655, 222),
    (752, 222),
]

BUILD_PLOTS = [
    (145, 58),
    (145, 162),
    (318, 132),
    (158, 258),
    (342, 242),
    (312, 386),
    (446, 152),
    (468, 292),
    (652, 142),
    (652, 300),
]


def main() -> None:
    img = Image.new("RGB", (MAP_W, MAP_H), (53, 120, 63))
    draw = ImageDraw.Draw(img)

    # Subtle outer grass margin
    draw.rectangle([0, 0, MAP_W, 28], fill=(100, 116, 139))

    # River
    draw.rectangle([532, 26, 596, MAP_H], fill=(14, 165, 233))

    # Winding dirt road (outer border + inner path)
    for w, col in ((48, (140, 109, 70)), (36, (202, 169, 120))):
        draw.line(PATH_WAYPOINTS, fill=col, width=w, joint="curve")
        for x, y in PATH_WAYPOINTS:
            r = w // 2
            draw.ellipse([x - r, y - r, x + r, y + r], fill=col)

    # Stone bridge over river
    draw.rectangle([520, 192, 608, 252], fill=(148, 163, 184), outline=(100, 116, 139), width=4)

    # Clear circular earthen pads for the 10 build plots
    for px, py in BUILD_PLOTS:
        draw.ellipse([px - 22, py - 14, px + 22, py + 14], fill=(116, 138, 72), outline=(180, 150, 90), width=2)

    out = Path("raw_assets/map_guide_aethel.png")
    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out)
    print(f"guide -> {out} ({MAP_W}x{MAP_H})")


if __name__ == "__main__":
    main()
