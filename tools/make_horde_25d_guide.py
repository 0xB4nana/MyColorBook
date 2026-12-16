#!/usr/bin/env python3
"""Generate an 840x440 3/4 oblique 2.5D terrain guide for Aethel Horde Siege."""

from pathlib import Path
from PIL import Image, ImageDraw

MAP_W, MAP_H = 840, 440


def main() -> None:
    img = Image.new("RGB", (MAP_W, MAP_H), (48, 114, 56))
    draw = ImageDraw.Draw(img)

    # Top and bottom 3/4 oblique forest border
    draw.rectangle([0, 0, MAP_W, 30], fill=(30, 74, 38))
    draw.rectangle([0, MAP_H - 30, MAP_W, MAP_H], fill=(30, 74, 38))

    # Left open Horde Siege plain (x=0..465) with natural dirt approach trails
    draw.polygon([(0, 40), (468, 44), (468, 396), (0, 400)], fill=(142, 116, 74))
    draw.polygon([(0, 82), (455, 86), (455, 354), (0, 358)], fill=(164, 134, 88))

    # 3 subtle converging siege paths
    for y_start, y_end in ((96, 97), (220, 217), (344, 339)):
        draw.polygon([(0, y_start - 18), (465, y_end - 16), (465, y_end + 16), (0, y_start + 18)], fill=(182, 150, 102))

    # Central raised terrace ridge (x=465..520) — clean earth/stone step (NO baked wall boxes)
    draw.rectangle([465, 34, 524, MAP_H - 34], fill=(96, 124, 64))
    draw.rectangle([490, 34, 524, MAP_H - 34], fill=(124, 116, 102))

    # Elevated Inner Courtyard stone flagstone terrace (x=524..748) — clean empty stone plaza (NO baked circles)
    draw.rectangle([524, 34, 748, MAP_H - 34], fill=(146, 150, 160))
    draw.rectangle([524, 34, 536, MAP_H - 34], fill=(116, 120, 132))  # inner terrace shadow lip

    # Eastern Royal Moat canal (x=748..808) + wide stone causeway bridge (y=168..264)
    draw.rectangle([748, 34, 808, MAP_H - 34], fill=(24, 78, 154))
    draw.rectangle([748, 34, 756, MAP_H - 34], fill=(82, 88, 102))  # west moat stone retaining wall
    draw.rectangle([742, 168, 840, 264], fill=(176, 178, 186), outline=(104, 108, 120), width=2)

    # Citadel stone foundation apron far right (x=808..840)
    draw.rectangle([808, 34, MAP_W, MAP_H - 34], fill=(120, 126, 138))

    out = Path("raw_assets/map_guide_horde_25d.png")
    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out)
    print(f"2.5D guide -> {out} ({MAP_W}x{MAP_H})")


if __name__ == "__main__":
    main()
