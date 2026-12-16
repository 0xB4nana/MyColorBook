#!/usr/bin/env python3
"""Generate an 840x440 layout guide for Aethel Horde Siege Map 1 (3-Layer Defense)."""

from pathlib import Path
from PIL import Image, ImageDraw

MAP_W, MAP_H = 840, 440


def main() -> None:
    img = Image.new("RGB", (MAP_W, MAP_H), (53, 122, 62))
    draw = ImageDraw.Draw(img)

    # Top/bottom forest tree-line border hints
    draw.rectangle([0, 0, MAP_W, 24], fill=(34, 82, 42))
    draw.rectangle([0, MAP_H - 24, MAP_W, MAP_H], fill=(34, 82, 42))

    # Left open Flood Horde battlefield (broad trampled earthen meadow)
    draw.polygon(
        [(0, 46), (380, 56), (390, 384), (0, 394)],
        fill=(146, 122, 82),
    )
    draw.polygon(
        [(0, 90), (370, 96), (370, 344), (0, 350)],
        fill=(166, 138, 94),
    )

    # Layer 1 Fortification strip outside the wall (x=385..458)
    draw.rectangle([385, 38, 458, MAP_H - 38], fill=(92, 118, 60), outline=(120, 148, 82), width=2)
    for y_center in (96, 220, 344):
        draw.rounded_rectangle([395, y_center - 32, 448, y_center + 32], radius=8, fill=(134, 108, 72))

    # Layer 2 Wall foundation strip with 3 clear modular wall segment pads (x=472..534)
    draw.rectangle([472, 34, 534, MAP_H - 34], fill=(90, 96, 108))
    for y0, y1 in ((42, 152), (164, 276), (288, 398)):
        draw.rectangle([476, y0, 530, y1], fill=(148, 163, 184), outline=(71, 85, 105), width=3)

    # Layer 3 Inner stone courtyard behind the wall (x=540..840)
    draw.rectangle([540, 34, MAP_W, MAP_H - 34], fill=(122, 128, 140), outline=(88, 94, 108), width=2)

    # 6 clear inner tower pads inside courtyard
    for px, py in ((602, 98), (602, 220), (602, 342), (696, 126), (696, 314), (732, 220)):
        draw.ellipse([px - 26, py - 18, px + 26, py + 18], fill=(164, 174, 190), outline=(100, 112, 130), width=3)

    # Royal Citadel foundation far right
    draw.rectangle([768, 118, MAP_W, 322], fill=(100, 110, 126), outline=(212, 164, 72), width=3)

    out = Path("raw_assets/map_guide_horde1.png")
    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out)
    print(f"guide -> {out} ({MAP_W}x{MAP_H})")


if __name__ == "__main__":
    main()
