#!/usr/bin/env python3
"""Synthesize crisp 2.5D volumetric pixel sprites for all Heroes, Soldiers, Builders & Enemies.
Reads 32x32 / 64x64 single sprites & 4-frame sheets, extrudes 2.5D isometric depth layers,
adds directional 16-bit rim highlights + bounce shading + 1px dark outline (#24100e),
and outputs to godot/assets/units_25d/<stem>_25d.png and <stem>_sheet_25d.png.
"""

from pathlib import Path
from PIL import Image

OUTLINE = (36, 16, 14, 255)

HERO_SRCS = [
    "aethel_hero_vanguard.png",
    "aethel_hero_vanguard_sheet.png",
    "aethel_hero_lyra.png",
    "aethel_hero_lyra_sheet.png",
    "aethel_hero_rogue.png",
    "aethel_hero_sol.png",
    "aethel_hero_bram.png",
    "aethel_hero_seraphina.png",
    "aethel_soldier.png",
    "builder_worker.png",
]

ENEMY_SRCS = [
    "enemy_goblin.png",
    "enemy_goblin_sheet.png",
    "enemy_rebel.png",
    "enemy_iron_knight.png",
    "enemy_dark_mage.png",
    "enemy_bat_rider.png",
    "enemy_bat_rider_sheet.png",
    "enemy_battering_ram.png",
    "enemy_boss_orc.png",
    "enemy_boss_dragon.png",
]


def _clamp_u8(v: float) -> int:
    return max(0, min(255, int(round(v))))


def _shade_depth(rgba: tuple[int, int, int, int], mul: float) -> tuple[int, int, int, int]:
    r, g, b, a = rgba
    # Slightly cool-slate shift so extruded side faces read cleanly as 3D depth
    nr = _clamp_u8(r * mul * 0.94 + 8.0)
    ng = _clamp_u8(g * mul * 0.92 + 6.0)
    nb = _clamp_u8(b * mul * 1.04 + 12.0)
    return (nr, ng, nb, a)


def _extrude_frame_25d(frame: Image.Image, heavy: bool = False) -> Image.Image:
    fw, fh = frame.size
    pw, ph = fw + 8, fh + 8
    ox, oy = 3, 5  # extra headroom on top-right for (+x, -y) extrusion

    src_img = Image.new("RGBA", (pw, ph), (0, 0, 0, 0))
    src_img.paste(frame.convert("RGBA"), (ox, oy))
    src = src_img.load()

    out = Image.new("RGBA", (pw, ph), (0, 0, 0, 0))
    dst = out.load()

    # 1. Back-to-front isometric depth layers along (+1, -1), (+2, -1), (+3, -2) [+ (+4, -2) for heavy units]
    layers = [
        ((4, -2), 0.28),
        ((3, -2), 0.36),
        ((2, -1), 0.46),
        ((1, -1), 0.58),
    ] if heavy else [
        ((3, -2), 0.34),
        ((2, -1), 0.45),
        ((1, -1), 0.58),
    ]

    for (dx, dy), lum in layers:
        for y in range(ph):
            for x in range(pw):
                sx, sy = x - dx, y - dy
                if 0 <= sx < pw and 0 <= sy < ph:
                    c = src[sx, sy]
                    if c[3] >= 180 and (c[0] > 48 or c[1] > 28 or c[2] > 28):
                        dst[x, y] = _shade_depth(c, lum)

    # 2. Composite crisp front pixel face with directional 16-bit highlight & bottom-right bounce shade
    for y in range(ph):
        for x in range(pw):
            c = src[x, y]
            if c[3] < 160:
                continue
            r, g, b, a = c
            is_outline_dark = (r <= 48 and g <= 28 and b <= 28)
            if not is_outline_dark:
                top_left_open = (x == 0 or y == 0 or src[x - 1, y][3] < 160 or src[x, y - 1][3] < 160)
                bot_right_edge = (x + 1 < pw and y + 1 < ph and src[x + 1, y][3] < 160 and src[x, y + 1][3] < 160)
                if top_left_open:
                    r = _clamp_u8(r * 1.20 + 10)
                    g = _clamp_u8(g * 1.18 + 8)
                    b = _clamp_u8(b * 1.12 + 4)
                elif bot_right_edge:
                    r = _clamp_u8(r * 0.84)
                    g = _clamp_u8(g * 0.84)
                    b = _clamp_u8(b * 0.90)
            dst[x, y] = (r, g, b, a)

    # 3. Clean 1px #24100e pixel outline around full 2.5D volume
    outlined = out.copy()
    o_dst = outlined.load()
    for y in range(ph):
        for x in range(pw):
            if dst[x, y][3] >= 180:
                continue
            for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
                nx, ny = x + dx, y + dy
                if 0 <= nx < pw and 0 <= ny < ph and dst[nx, ny][3] >= 180:
                    o_dst[x, y] = OUTLINE
                    break
    return outlined


def _process_file(src_path: Path, dst_dir: Path, heavy: bool = False) -> tuple[Path, tuple[int, int]]:
    im = Image.open(src_path).convert("RGBA")
    w, h = im.size
    is_sheet = ("_sheet" in src_path.stem) or (w >= h * 3 and w % 4 == 0)
    if is_sheet:
        n_frames = 4
        fw = w // n_frames
        frames = [_extrude_frame_25d(im.crop((i * fw, 0, (i + 1) * fw, h)), heavy) for i in range(n_frames)]
        ofw, ofh = frames[0].size
        sheet = Image.new("RGBA", (ofw * n_frames, ofh), (0, 0, 0, 0))
        for i, fr in enumerate(frames):
            sheet.paste(fr, (i * ofw, 0))
        stem = src_path.stem
        out_name = f"{stem}_25d.png"
        out_path = dst_dir / out_name
        sheet.save(out_path)
        return out_path, sheet.size
    else:
        out = _extrude_frame_25d(im, heavy)
        out_path = dst_dir / f"{src_path.stem}_25d.png"
        out.save(out_path)
        return out_path, out.size


def main() -> None:
    root = Path(__file__).resolve().parent.parent
    h_dir = root / "godot" / "assets" / "heroes"
    e_dir = root / "godot" / "assets" / "enemies"
    out_dir = root / "godot" / "assets" / "units_25d"
    out_dir.mkdir(parents=True, exist_ok=True)

    count = 0
    for name in HERO_SRCS:
        p = h_dir / name
        if p.exists():
            op, sz = _process_file(p, out_dir, heavy=False)
            print(f"HERO  {op.name}: {sz}")
            count += 1
    for name in ENEMY_SRCS:
        p = e_dir / name
        if p.exists():
            is_heavy = ("boss_" in name or "battering_ram" in name or "iron_knight" in name)
            op, sz = _process_file(p, out_dir, heavy=is_heavy)
            print(f"ENEMY {op.name}: {sz}")
            count += 1
    print(f"Generated {count} 2.5D unit assets in {out_dir}")


if __name__ == "__main__":
    main()
