import os
from PIL import Image

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UI_DIR = os.path.join(BASE_DIR, "godot", "assets", "ui")
SPEC_DIR = os.path.join(BASE_DIR, "godot", "assets", "spec")

os.makedirs(UI_DIR, exist_ok=True)
os.makedirs(SPEC_DIR, exist_ok=True)

OUTLINE = (20, 16, 22, 255)


def make_grid(rows, palette, add_outline=True):
    h = len(rows)
    w = len(rows[0])
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    for y in range(h):
        for x in range(w):
            ch = rows[y][x]
            if ch != "." and ch in palette:
                px[x, y] = palette[ch]
    if add_outline:
        copy = img.copy()
        cpx = copy.load()
        for y in range(h):
            for x in range(w):
                if cpx[x, y][3] == 0:
                    has_nb = False
                    for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < w and 0 <= ny < h and cpx[nx, ny][3] > 0:
                            has_nb = True
                            break
                    if has_nb:
                        px[x, y] = OUTLINE
    return img


# 1. Gold Coin (bold round golden coin with crisp inner gleam)
ICO_GOLD = [
    "................",
    "......YYYY......",
    "....YYGGGGYY....",
    "...YGGSSSSGGY...",
    "..YGGSGGGGSGGY..",
    "..YGSGGYYGGSGY..",
    ".YGGSGY..YGSGGY.",
    ".YGGSGY..YGSGGY.",
    ".YGGSGY..YGSGGY.",
    ".YGGSGY..YGSGGY.",
    "..YGSGGYYGGSGY..",
    "..YGGSGGGGSGGY..",
    "...YGGSSSSGGY...",
    "....YYGGGGYY....",
    "......DDDD......",
    "................",
]
PAL_GOLD = {
    "Y": (254, 240, 138, 255),
    "G": (251, 191, 36, 255),
    "S": (217, 119, 6, 255),
    "D": (146, 64, 14, 255),
}

# 2. Wood Log (simple diagonal timber log with cut light ring end - zero green leaves!)
ICO_WOOD = [
    "................",
    "................",
    "........BBBB....",
    ".......BTTTTB...",
    "......BTMMMMTB..",
    ".....BTMMMMMMB..",
    "....BTMMMMBBBB..",
    "...BTMMMMBCRRC..",
    "..BTMMMMBCRRRC..",
    "..BMMMMBCRYYRC..",
    "..BMMMBBCRRRC...",
    "...BBB..CRRC....",
    ".........CC.....",
    "................",
    "................",
    "................",
]
PAL_WOOD = {
    "B": (120, 53, 15, 255),
    "T": (217, 119, 6, 255),
    "M": (180, 83, 9, 255),
    "C": (146, 64, 14, 255),
    "R": (253, 230, 138, 255),
    "Y": (245, 158, 11, 255),
}

# 3. Stone Block (clean 3-facet carved grey rock block)
ICO_STONE = [
    "................",
    "................",
    ".....HHHHHH.....",
    "....HHHHHHHH....",
    "...HHHHHHHHHH...",
    "..HHHHMMMMMMMH..",
    "..HHMMMMMMMMMD..",
    "..HMMGGGGMMMMD..",
    "..HMMGGGGGGGGD..",
    "..HMMMMMMMMDDD..",
    "...DDDDDDDDDD...",
    "....DDDDDDDD....",
    "................",
    "................",
    "................",
    "................",
]
PAL_STONE = {
    "H": (241, 245, 249, 255),
    "M": (148, 163, 184, 255),
    "G": (203, 213, 225, 255),
    "D": (71, 85, 105, 255),
}

# 4. Mana Crystal (bold single faceted cyan gem)
ICO_MANA = [
    "................",
    ".......HH.......",
    "......HHHH......",
    ".....HHCCCH.....",
    "....HHCCCCCH....",
    "...HHCCCCCCCH...",
    "...HCCCCCCCCB...",
    "...HCCCCCCCCB...",
    "....HCCCCCCB....",
    "....HCCCCCCB....",
    ".....HCCCCB.....",
    ".....HCCCCB.....",
    "......HCCB......",
    ".......BB.......",
    "................",
    "................",
]
PAL_MANA = {
    "H": (224, 242, 254, 255),
    "C": (56, 189, 248, 255),
    "B": (2, 132, 199, 255),
}

# 5. SpecMat: Fire Spark (simple crisp flame)
SPEC_FIRE = [
    "................",
    ".......RR.......",
    "......RRR.......",
    ".....RRORR......",
    "....RROOOR......",
    "...RROOOYYR.....",
    "...ROOOYYYR.....",
    "..RROOYYYYRR....",
    "..RROYYYYYOR....",
    "..RROYYYYOOR....",
    "...ROOYYYOOR....",
    "...RROOOOORR....",
    "....RRRRRRR.....",
    ".....RRRRR......",
    "................",
    "................",
]
PAL_FIRE = {
    "R": (239, 68, 68, 255),
    "O": (249, 115, 22, 255),
    "Y": (254, 240, 138, 255),
}

# 6. SpecMat: Frost Core (simple bold 6-point snowflake)
SPEC_FROST = [
    "................",
    ".......CC.......",
    "....C..WW..C....",
    ".....C.CC.C.....",
    "..CC..CCCC..CC..",
    "...CCCCCCCCCC...",
    ".....CCWWCC.....",
    ".CCWWWWWWWWWWCC.",
    ".....CCWWCC.....",
    "...CCCCCCCCCC...",
    "..CC..CCCC..CC..",
    ".....C.CC.C.....",
    "....C..WW..C....",
    ".......CC.......",
    "................",
    "................",
]
PAL_FROST = {
    "W": (240, 249, 255, 255),
    "C": (56, 189, 248, 255),
}

# 7. SpecMat: Storm Crystal (bold bright lightning bolt)
SPEC_STORM = [
    "................",
    "........YYYY....",
    ".......YYYY.....",
    "......YYYY......",
    ".....YYYY.......",
    "....YYYYYY......",
    "...YYYYYYYYYY...",
    "........YYYY....",
    ".......YYYY.....",
    "......YYYY......",
    ".....YYYY.......",
    "....YYY.........",
    "...YY...........",
    "..Y.............",
    "................",
    "................",
]
PAL_STORM = {
    "Y": (253, 224, 71, 255),
}

# 8. SpecMat: Sacred Steel (bold kite shield with golden emblem)
SPEC_AEGIS = [
    "................",
    "...SSSSSSSSSS...",
    "..SSSSSSSSSSSS..",
    "..SSWWWWWWWWSS..",
    "..SSWWGGGGWWSS..",
    "..SSWGGGGGGWSS..",
    "..SSWWGGGGWWSS..",
    "..SSWWWWWWWWSS..",
    "...SSWWMMWWSS...",
    "...SSSMMMMSS....",
    "....SSSMMSS.....",
    ".....SSSSS......",
    "......SSS.......",
    ".......S........",
    "................",
    "................",
]
PAL_AEGIS = {
    "W": (248, 250, 252, 255),
    "S": (148, 163, 184, 255),
    "M": (100, 116, 139, 255),
    "G": (251, 191, 36, 255),
}

# 9. SpecMat: Royal Seal (crisp 3-peak golden crown with red gem)
SPEC_ROYAL = [
    "................",
    "................",
    "..YY...YY...YY..",
    "..YY...YY...YY..",
    "..YG..YGGY..GY..",
    "..YGGYGGGGYGGY..",
    "..YGGGGYYGGGGY..",
    "..YGGGRRRRGGGY..",
    "..YGGGRRRRGGGY..",
    "..GGGGGGGGGGGG..",
    "..DDDDDDDDDDDD..",
    "...DDDDDDDDDD...",
    "................",
    "................",
    "................",
    "................",
]
PAL_ROYAL = {
    "Y": (254, 240, 138, 255),
    "G": (251, 191, 36, 255),
    "D": (217, 119, 6, 255),
    "R": (239, 68, 68, 255),
}

# Weather Icons (16x16)
ICO_W_SUNNY = [
    "................",
    "....YYYY........",
    "..YYGGGGYY......",
    "..YGGGGGGY......",
    "..YGGGGGGY......",
    "...YYGGWWWW.....",
    ".....WWWWWWWW...",
    "...WWWWWWWWWWW..",
    "..WWWWWWWWWWWW..",
    "..WWCCCCCCCCWW..",
    "...CCCCCCCCCC...",
    "................",
    "................",
    "................",
    "................",
    "................",
]
PAL_W_SUNNY = {
    "Y": (254, 240, 138, 255),
    "G": (245, 158, 11, 255),
    "W": (248, 250, 252, 255),
    "C": (186, 230, 253, 255),
}

ICO_W_RAIN = [
    "................",
    ".....BBBB.......",
    "...BBBBBBBB.....",
    "..BBBBBBBBBBB...",
    ".BBBBBBBBBBBBB..",
    ".BBBDDDDDDDDBB..",
    "..DDDDDDDDDDDD..",
    "................",
    "...CC...CC..CC..",
    "..CC...CC..CC...",
    "................",
    "....CC...CC.....",
    "...CC...CC......",
    "................",
    "................",
    "................",
]
PAL_W_RAIN = {
    "B": (148, 163, 184, 255),
    "D": (100, 116, 139, 255),
    "C": (56, 189, 248, 255),
}

ICO_W_STORM = [
    "................",
    ".....DDDD.......",
    "...DDDDDDDD.....",
    "..DDDDDDDDDDD...",
    ".DDDDDDDDDDDDD..",
    ".DDSSSSSSSSSSD..",
    "..SSSSSYYYSSSS..",
    "......YYY.......",
    ".....YYYYY......",
    ".......YYY......",
    "......YY........",
    ".....Y..........",
    "................",
    "................",
    "................",
    "................",
]
PAL_W_STORM = {
    "D": (100, 116, 139, 255),
    "S": (51, 65, 85, 255),
    "Y": (253, 224, 71, 255),
}

ICO_W_DUSK = [
    "................",
    "......OOOO......",
    "....OOYYYYOO....",
    "...OYYYYYYYYO...",
    "...OYYYYYYYYO...",
    "..PPPPPPPPPPPP..",
    ".PPPPPPPPPPPPPP.",
    "..PPPPDDDDPPPP..",
    "...DDDDDDDDDD...",
    "......O..O......",
    "........O.......",
    "................",
    "................",
    "................",
    "................",
    "................",
]
PAL_W_DUSK = {
    "O": (249, 115, 22, 255),
    "Y": (253, 224, 71, 255),
    "P": (168, 85, 247, 255),
    "D": (88, 28, 135, 255),
}


def main():
    outputs = [
        (os.path.join(UI_DIR, "ico_gold.png"), ICO_GOLD, PAL_GOLD),
        (os.path.join(UI_DIR, "ico_wood.png"), ICO_WOOD, PAL_WOOD),
        (os.path.join(UI_DIR, "ico_stone.png"), ICO_STONE, PAL_STONE),
        (os.path.join(UI_DIR, "ico_mana.png"), ICO_MANA, PAL_MANA),
        (os.path.join(SPEC_DIR, "spec_fire.png"), SPEC_FIRE, PAL_FIRE),
        (os.path.join(SPEC_DIR, "spec_frost.png"), SPEC_FROST, PAL_FROST),
        (os.path.join(SPEC_DIR, "spec_storm.png"), SPEC_STORM, PAL_STORM),
        (os.path.join(SPEC_DIR, "spec_aegis.png"), SPEC_AEGIS, PAL_AEGIS),
        (os.path.join(SPEC_DIR, "spec_royal.png"), SPEC_ROYAL, PAL_ROYAL),
        (os.path.join(UI_DIR, "ico_w_sunny.png"), ICO_W_SUNNY, PAL_W_SUNNY),
        (os.path.join(UI_DIR, "ico_w_rain.png"), ICO_W_RAIN, PAL_W_RAIN),
        (os.path.join(UI_DIR, "ico_w_storm.png"), ICO_W_STORM, PAL_W_STORM),
        (os.path.join(UI_DIR, "ico_w_dusk.png"), ICO_W_DUSK, PAL_W_DUSK),
        (os.path.join(UI_DIR, "ico_w_snow.png"), SPEC_FROST, PAL_FROST),
    ]
    for path, grid, pal in outputs:
        im = make_grid(grid, pal, True)
        im.save(path)
        print(f"Wrote {os.path.relpath(path, BASE_DIR)} ({im.size})")


if __name__ == "__main__":
    main()
