#!/usr/bin/env python3
"""Generate a 1536x1024 2.5D 3/4 oblique open-meadow central fortress guide (zoom-ready)."""

from pathlib import Path
from PIL import Image, ImageDraw
import random

MAP_W, MAP_H = 1536, 1024


def main() -> None:
    rng = random.Random(42)
    # Vast sunlit organic green meadow
    img = Image.new("RGB", (MAP_W, MAP_H), (104, 158, 72))
    draw = ImageDraw.Draw(img)

    # Organic sunlit & shaded meadow patches across the entire 360 expanse (no straight lanes!)
    for _ in range(140):
        px = rng.randint(40, MAP_W - 40)
        py = rng.randint(40, MAP_H - 40)
        rx = rng.randint(55, 160)
        ry = rng.randint(35, 105)
        col = rng.choice([(116, 168, 78), (94, 146, 66), (124, 174, 86), (138, 162, 82)])
        draw.ellipse([px - rx, py - ry, px + rx, py + ry], fill=col)

    # Distant outer-rim scattered forest clusters around far perimeter (open gaps everywhere for 360° flood)
    perimeter_clusters = [
        (95, 78), (220, 60), (480, 52), (1050, 52), (1320, 68), (1445, 92),
        (72, 260), (74, 760), (1462, 280), (1458, 740),
        (105, 945), (260, 962), (520, 968), (1020, 968), (1290, 956), (1435, 938),
    ]
    for cx, cy in perimeter_clusters:
        for _ in range(5):
            tx = cx + rng.randint(-54, 54)
            ty = cy + rng.randint(-34, 34)
            r = rng.randint(34, 54)
            draw.ellipse([tx - r, ty - r + 14, tx + r, ty + r + 14], fill=(42, 88, 42))
            draw.ellipse([tx - r, ty - r, tx + r, ty + r], fill=(56, 114, 52))
            draw.ellipse([tx - r + 10, ty - r + 6, tx + r - 12, ty + r - 14], fill=(82, 148, 64))

    # Faint organic dirt footpath ring softly encircling the center clearing (no rigid + highways!)
    cx, cy = MAP_W // 2, MAP_H // 2
    draw.ellipse([cx - 290, cy - 175, cx + 290, cy + 175], fill=(142, 152, 82))
    draw.ellipse([cx - 245, cy - 148, cx + 245, cy + 148], fill=(154, 146, 92))
    # Subtle soft outer worn dirt hints near approach arcs (never rigid straight crossbars)
    for ang_deg, dist_r in [(155, 420), (25, 430), (-35, 430), (-145, 420), (88, 320), (-92, 320)]:
        import math
        ax = int(cx + math.cos(math.radians(ang_deg)) * dist_r)
        ay = int(cy + math.sin(math.radians(ang_deg)) * dist_r * 0.68)
        draw.ellipse([ax - 95, ay - 52, ax + 95, ay + 52], fill=(148, 148, 84))

    # Central isometric-diamond stone courtyard plateau (~360x220 inside massive 1536x1024 map)
    # Isometric diamond vertices
    hw, hh = 185, 112
    lift_shadow = 14
    shadow_diamond = [(cx, cy - hh + lift_shadow), (cx + hw, cy + lift_shadow), (cx, cy + hh + lift_shadow), (cx - hw, cy + lift_shadow)]
    draw.polygon(shadow_diamond, fill=(84, 88, 100))
    diamond = [(cx, cy - hh), (cx + hw, cy), (cx, cy + hh), (cx - hw, cy)]
    draw.polygon(diamond, fill=(172, 174, 182), outline=(112, 118, 130))

    out = Path("raw_assets/map_guide_central_world.png")
    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out)
    print(f"2.5D Expansive World guide -> {out} ({MAP_W}x{MAP_H})")


if __name__ == "__main__":
    main()
