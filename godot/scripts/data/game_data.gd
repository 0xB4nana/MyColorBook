class_name GameData
extends RefCounted

const RARITY_ORDER := ["C", "U", "R", "RAINBOW"]
const TIER_LABELS := {"C": "Common", "U": "UnCommon", "R": "Rare", "RAINBOW": "Rainbow"}
const TIER_RANK := {"C": 1, "U": 2, "R": 3, "RAINBOW": 4}

const COLOR_ORDER := [
	"red", "yellow", "sky_blue", "black", "white",
	"orange", "green", "purple",
	"brown", "turquoise", "magenta",
	"prism"
]
const COMMON_COLORS := ["red", "yellow", "sky_blue", "black", "white"]
const CHROMATIC_COMMON := ["red", "yellow", "sky_blue"]
const UNCOMMON_COLORS := ["orange", "green", "purple"]
const RARE_COLORS := ["brown", "turquoise", "magenta"]
const ALL_CU_COLORS := ["red", "yellow", "sky_blue", "black", "white", "orange", "green", "purple"]

const COLORS := {
	"red": {"name": "Red", "short": "Red", "tier": "C", "hex": "#e11d48", "parents": [], "desc": "Chance to deal true damage ignoring armor."},
	"yellow": {"name": "Yellow", "short": "Yel", "tier": "C", "hex": "#eab308", "parents": [], "desc": "Chance to haste adjacent allied towers."},
	"sky_blue": {"name": "Sky Blue", "short": "Blue", "tier": "C", "hex": "#0284c7", "parents": [], "desc": "Chance to slow enemy move and attack speed."},
	"black": {"name": "Black", "short": "Blk", "tier": "C", "hex": "#1e293b", "parents": [], "desc": "Chance to temporarily shred target armor."},
	"white": {"name": "White", "short": "Wht", "tier": "C", "hex": "#f1f5f9", "parents": [], "desc": "Piercing bolts hit up to 3 targets (100% -> 70% -> 49%)."},
	"orange": {"name": "Orange", "short": "Org", "tier": "U", "hex": "#f97316", "parents": ["red", "yellow"], "desc": "Chance to trigger AoE blast at impact."},
	"green": {"name": "Green", "short": "Grn", "tier": "U", "hex": "#16a34a", "parents": ["yellow", "sky_blue"], "desc": "Creates a briar zone that slows and deals DoT."},
	"purple": {"name": "Purple", "short": "Prp", "tier": "U", "hex": "#9333ea", "parents": ["sky_blue", "red"], "desc": "Chain lightning; shocked foes burst 7 orbs on death (30%)."},
	"brown": {"name": "Brown", "short": "Brn", "tier": "R", "hex": "#92400e", "parents": ["orange", "black"], "desc": "AoE cluster blast + shred armor on hit."},
	"turquoise": {"name": "Turquoise", "short": "Trq", "tier": "R", "hex": "#0d9488", "parents": ["green", "sky_blue"], "desc": "Double-slow forest + DoT; freezes survivors on expiry."},
	"magenta": {"name": "Magenta", "short": "Mag", "tier": "R", "hex": "#db2777", "parents": ["orange", "purple"], "desc": "Chain lightning + 7 exploding arcane orbs on hit."},
	"prism": {"name": "Prism", "short": "Prism", "tier": "RAINBOW", "hex": "#ec4899", "parents": ["brown", "turquoise", "magenta"], "desc": "Every shot triggers 1 random Rare effect."},
}

const RECIPES := {
	"orange": {"out_color": "orange", "inputs": {"red": 3, "yellow": 3}, "out_qty": 2, "rate": 0.90, "tier": "U", "random_4th": false},
	"green": {"out_color": "green", "inputs": {"yellow": 3, "sky_blue": 3}, "out_qty": 2, "rate": 0.90, "tier": "U", "random_4th": false},
	"purple": {"out_color": "purple", "inputs": {"sky_blue": 3, "red": 3}, "out_qty": 2, "rate": 0.90, "tier": "U", "random_4th": false},
	"brown": {"out_color": "brown", "inputs": {"orange": 2, "black": 2}, "out_qty": 2, "rate": 0.80, "tier": "R", "random_4th": false},
	"turquoise": {"out_color": "turquoise", "inputs": {"green": 2, "sky_blue": 3}, "out_qty": 2, "rate": 0.80, "tier": "R", "random_4th": false},
	"magenta": {"out_color": "magenta", "inputs": {"orange": 2, "purple": 2}, "out_qty": 2, "rate": 0.75, "tier": "R", "random_4th": false},
	"prism": {"out_color": "prism", "inputs": {"brown": 1, "turquoise": 1, "magenta": 1}, "out_qty": 1, "rate": 0.85, "tier": "RAINBOW", "random_4th": true},
}

const STARTER_DECK := [
	"s13_painter", "s37_builder",
	"s01_red", "s02_yellow", "s03_sky_blue", "s04_black", "s05_white",
	"sym_tower_c", "sym_tower_c"
]

const STARTING_PIGMENTS := {
	"red": 2, "yellow": 2, "sky_blue": 2, "black": 4, "white": 4,
	"orange": 0, "green": 0, "purple": 0,
	"brown": 0, "turquoise": 0, "magenta": 0,
	"prism": 0,
}

const TAX_SCHEDULE := {5: 3, 10: 7, 15: 12, 20: 17, 25: 22, 30: 28}

const DRAFT_WEIGHTS_BY_CYCLE := {
	0: {"C": 82.0, "U": 18.0, "R": 0.0, "RAINBOW": 0.0},
	1: {"C": 70.0, "U": 25.0, "R": 5.0, "RAINBOW": 0.0},
	2: {"C": 58.0, "U": 32.0, "R": 9.0, "RAINBOW": 1.0},
	3: {"C": 48.0, "U": 36.0, "R": 14.0, "RAINBOW": 2.0},
}

const SYMBOLS := {
	# 12 Color Swatches
	"s01_red": {"code": "S01", "name": "Red Ink", "lbal": "coin", "rarity": "C", "group": "swatch", "color": "red", "desc": "+1 Red. Used for Orange / Purple recipes."},
	"s02_yellow": {"code": "S02", "name": "Yellow Ink", "lbal": "coin", "rarity": "C", "group": "swatch", "color": "yellow", "desc": "+1 Yellow. Used for Orange / Green recipes."},
	"s03_sky_blue": {"code": "S03", "name": "Blue Ink", "lbal": "coin", "rarity": "C", "group": "swatch", "color": "sky_blue", "desc": "+1 Blue. Used for Green / Purple / Turquoise."},
	"s04_black": {"code": "S04", "name": "Black Ink", "lbal": "coin", "rarity": "C", "group": "swatch", "color": "black", "desc": "+1 Black. Adj. to color: Black/Brown towers shred +5% armor."},
	"s05_white": {"code": "S05", "name": "White Ink", "lbal": "coin", "rarity": "C", "group": "swatch", "color": "white", "desc": "+1 White. Adj. to color: walls gain 5% max HP shield next wave."},
	"s06_orange": {"code": "S06", "name": "Orange Ink", "lbal": "farmer", "rarity": "U", "group": "swatch", "color": "orange", "desc": "+1 Orange. x2 adj. Red & Yellow. Orange towers +10% AoE next wave."},
	"s07_green": {"code": "S07", "name": "Green Ink", "lbal": "farmer", "rarity": "U", "group": "swatch", "color": "green", "desc": "+1 Green. x2 adj. Yellow & Blue. Green zones last +1.5s."},
	"s08_purple": {"code": "S08", "name": "Purple Ink", "lbal": "farmer", "rarity": "U", "group": "swatch", "color": "purple", "desc": "+1 Purple. x2 adj. Blue & Red. Purple towers +1 chain target."},
	"s09_brown": {"code": "S09", "name": "Brown Ink", "lbal": "sun", "rarity": "R", "group": "swatch", "color": "brown", "desc": "+1 Brown. x2 adj. Red/Yel/Org. Brown shred lasts +20%."},
	"s10_turquoise": {"code": "S10", "name": "Teal Ink", "lbal": "sun", "rarity": "R", "group": "swatch", "color": "turquoise", "desc": "+1 Teal. x2 adj. Yel/Blue/Grn. Teal freeze lasts +0.6s."},
	"s11_magenta": {"code": "S11", "name": "Magenta Ink", "lbal": "sun", "rarity": "R", "group": "swatch", "color": "magenta", "desc": "+1 Magenta. x2 adj. Red/Blue/Prp. Magenta orbs +15% radius."},
	"s12_prism": {"code": "S12", "name": "Prism Ink", "lbal": "void_creature", "rarity": "RAINBOW", "group": "swatch", "color": "prism", "desc": "+1 lowest ink per adj. Rare swatch. Buffs Prism Tower."},
	# 31 Familiar Real-World Objects, Art Tools, Bags & Animals
	"s13_painter": {"code": "S13", "name": "Painter", "lbal": "chef", "rarity": "C", "group": "human", "desc": "Reads 8 adjacent swatches to drop a mixing recipe."},
	"s14_palette": {"code": "S14", "name": "Palette", "lbal": "farmer", "rarity": "C", "group": "tool", "desc": "Adj. >=2 basic colors: +1 lowest ink/pair (max +2) & +8% recipe drop."},
	"s15_key": {"code": "S15", "name": "Paint Key", "lbal": "key", "rarity": "C", "group": "tool", "desc": "Opens adj. Lockbox, Satchel or Paint Chest, then leaves."},
	"s16_lockbox": {"code": "S16", "name": "Lockbox", "lbal": "lockbox", "rarity": "C", "group": "container", "desc": "+1 ink every 2 spins. When unlocked: +4 ink then leaves deck."},
	"s17_dog": {"code": "S17", "name": "Scout Pup", "lbal": "dog", "rarity": "C", "group": "animal", "desc": "Adj. human +1 basic ink. Adj. Blue: marks Thieves (+15% dmg taken)."},
	"s18_trowel": {"code": "S18", "name": "Trowel", "lbal": "miner", "rarity": "C", "group": "tool", "desc": "Adj. White/Black: heals weakest wall 10% & -12% wall dmg taken 15s."},
	"s19_sketchbook": {"code": "S19", "name": "Sketchbook", "lbal": "present", "rarity": "C", "group": "tool", "desc": "Adj. Crayon/Painter/Researcher logs 1 page (0/3). At 3/3: +1 Reroll & +2 ink."},
	"s20_seed": {"code": "S20", "name": "Ink Seed", "lbal": "seed", "rarity": "C", "group": "nature", "desc": "Adj. Bucket blooms into Color Flower (+2 ink/spin), or 2 turns adj. color."},
	"s21_crayon_box": {"code": "S21", "name": "Crayon Box", "lbal": "wildcard", "rarity": "U", "group": "tool", "desc": "Wild Common swatch for Painter, +1 ink & logs Sketchbook page."},
	"s22_lamp": {"code": "S22", "name": "Desk Lamp", "lbal": "light_bulb", "rarity": "U", "group": "tool", "uses": 5, "desc": "x2 adj. Swatch output & +12% recipe drop (burns out after 5 uses)."},
	"s23_satchel": {"code": "S23", "name": "Satchel", "lbal": "reroll_capsule", "rarity": "U", "group": "container", "timer": 3, "desc": "After 3 turns or Key: +1 Reroll (guarantees UnCommon+), +1 Black/White, leaves."},
	"s24_bucket": {"code": "S24", "name": "Paint Bucket", "lbal": "rain", "rarity": "U", "group": "tool", "desc": "Blooms Seeds instantly, x2 adj. Flowers, +10% Painter recipe rate."},
	"s25_pouch": {"code": "S25", "name": "Ink Pouch", "lbal": "pinata", "rarity": "U", "group": "container", "desc": "Adj. Swatch: Collector +25% speed. Erased/Unlocked drops +3 ink."},
	"s26_soap": {"code": "S26", "name": "Color Soap", "lbal": "bar_of_soap", "rarity": "U", "group": "tool", "timer": 3, "desc": "Spawns 1 Ink Bubble/spin, +20% Orange AoE next wave (lasts 3 spins)."},
	"s27_eraser": {"code": "S27", "name": "Eraser", "lbal": "removal_capsule", "rarity": "U", "group": "tool", "desc": "Erases adj. Pouch/Oyster/spare symbol for +2 lowest ink."},
	"s28_roller": {"code": "S28", "name": "Paint Roller", "lbal": "chef", "rarity": "U", "group": "tool", "desc": "Adj. White & Red: slows gate enemies 20%; adj. UnCommon +1 parent ink."},
	"s29_magpie": {"code": "S29", "name": "Magpie", "lbal": "magpie", "rarity": "U", "group": "animal", "desc": "Eats -1 ink/spin; every 4 spins brings 1 UnCommon/Rare Recipe + 4 lowest ink."},
	"s30_goldfish": {"code": "S30", "name": "Goldfish", "lbal": "goldfish", "rarity": "C", "group": "animal", "desc": "+1 Blue adj. Bucket. Pops adj. Bubble: +3 ink & slows Thieves 25%."},
	"s31_milk": {"code": "S31", "name": "Milk Bottle", "lbal": "milk", "rarity": "C", "group": "tool", "desc": "+1 lowest ink (+1 White adj. Palette). Ink Cat drinks for +1 perm."},
	"s32_bee": {"code": "S32", "name": "Ink Bee", "lbal": "bee", "rarity": "U", "group": "animal", "desc": "x2 adj. Flowers & Yellow/Green swatches. Archery & Green/Teal prioritize Thieves."},
	"s33_oyster": {"code": "S33", "name": "Teal Oyster", "lbal": "oyster", "rarity": "R", "group": "animal", "desc": "25% gives +1 White/Blue; if erased drops +1 Teal. Buffs freeze +25%."},
	"s34_flute": {"code": "S34", "name": "Story Flute", "lbal": "beastmaster", "rarity": "R", "group": "tool", "desc": "x2 all adj. Animals & +20% Cavalry attack speed next wave."},
	"s35_wand": {"code": "S35", "name": "Color Wand", "lbal": "witch", "rarity": "R", "group": "magic", "desc": "x2 Painter/Palette/Eraser/Cat, +15% Rare/Rainbow drop, unlocks chests & +25% Zap."},
	"s36_crystal_prism": {"code": "S36", "name": "Crystal Prism", "lbal": "sun", "rarity": "RAINBOW", "group": "magic", "desc": "x2 all 8 surrounding cells & +25% range, +15% speed for Prism & Tri-Color Spire."},
	"s37_builder": {"code": "S37", "name": "Builder", "lbal": "miner", "rarity": "C", "group": "human", "desc": "Adj. >=2 Build Plans: 50/50 Tower or Barracks draft to Bench. Opens chests."},
	"s38_researcher": {"code": "S38", "name": "Researcher", "lbal": "rarity_capsule", "rarity": "U", "group": "human", "desc": "Adj. Blueprint +1/3 unlock; adj. Build Plan rolls high-tier Tower/Barracks by discovered colors."},
	"s39_blueprint": {"code": "S39", "name": "Blueprint", "lbal": "time_capsule", "rarity": "C", "group": "tool", "desc": "Stores research 0/3 -> 3/3 adj. Researcher, reusable across unlocks."},
	"s40_color_die": {"code": "S40", "name": "Color Die", "lbal": "five_sided_die", "rarity": "C", "group": "tool", "desc": "Rolls 1-3 random Red/Yellow/Blue ink. Rolling 3 adds +1 Black or White."},
	"s41_blank_paper": {"code": "S41", "name": "Blank Page", "lbal": "void_stone", "rarity": "U", "group": "tool", "desc": "+1 lowest basic ink per adj. empty slot (max +3/spin)."},
	"s42_cat": {"code": "S42", "name": "Ink Cat", "lbal": "cat", "rarity": "R", "group": "animal", "desc": "Drinks adj. Milk Bottle to gain perm +1 ink/spin & +10% Nami damage."},
	"s43_paint_chest": {"code": "S43", "name": "Paint Chest", "lbal": "safe", "rarity": "R", "group": "container", "desc": "Opened by Key/Builder/Wand: drops +2 UnCommon ink or 1 Rare recipe."},
	# 4 Unified Split Build Plan Symbols (Half-Tower / Half-Barracks) + Legacy non-draftable IDs
	"sym_tower_c": {"code": "BC", "name": "Build Plan", "lbal": "tower_c", "rarity": "C", "group": "tower_sym", "tier": "C", "desc": "50/50 Tower or Barracks adj. Builder; adj. Researcher boosts high-tier odds by unlocked colors."},
	"sym_tower_u": {"code": "BU", "name": "Build Plan", "lbal": "tower_u", "rarity": "U", "group": "tower_sym", "tier": "U", "desc": "50/50 Tower or Barracks adj. Builder; adj. Researcher raises UnCommon/Rare odds by unlocked colors."},
	"sym_tower_r": {"code": "BR", "name": "Build Plan", "lbal": "tower_r", "rarity": "R", "group": "tower_sym", "tier": "R", "desc": "50/50 Tower or Barracks adj. Builder; adj. Researcher unlocks strong Rare odds by unlocked colors."},
	"sym_tower_rainbow": {"code": "BP", "name": "Build Plan", "lbal": "tower_p", "rarity": "RAINBOW", "group": "tower_sym", "tier": "RAINBOW", "desc": "50/50 Tower or Barracks adj. Builder; adj. Researcher grants Prism & Rare building odds."},
	"sym_barracks_u": {"code": "BU", "name": "Barracks", "lbal": "barracks_u", "rarity": "U", "group": "barracks_sym", "tier": "U", "draftable": false, "desc": "Legacy Barracks symbol (merged into Build Plan)."},
	"sym_barracks_r": {"code": "BR", "name": "Barracks", "lbal": "barracks_r", "rarity": "R", "group": "barracks_sym", "tier": "R", "draftable": false, "desc": "Legacy Barracks symbol (merged into Build Plan)."},
	# Runtime Tokens (Non-draftable)
	"tok_flower": {"code": "FL", "name": "Color Flower", "lbal": "flower", "rarity": "U", "group": "token", "draftable": false, "desc": "Bloomed from Seed: +2 matching ink, x2 by Bucket & Bee."},
	"tok_bubble": {"code": "BB", "name": "Ink Bubble", "lbal": "bubble", "rarity": "C", "group": "token", "timer": 3, "draftable": false, "desc": "From Soap (3 spins): +1 ink/spin, big bonus when eaten by Goldfish."},
}

const RELICS := {
	"r01": {"code": "R01", "name": "Tax Paperclip", "lbal": "cardboard_box", "rarity": "C", "desc": "On full tax payment, gain +1 Symbol Removal token."},
	"r02": {"code": "R02", "name": "Painter's Rag", "lbal": "rusty_gear", "rarity": "C", "desc": "3 identical adj. Swatches x2 output; Red+Yel+Blue grants +2 lowest ink."},
	"r03": {"code": "R03", "name": "Print Loupe", "lbal": "magnifying_glass", "rarity": "C", "desc": "All Painter recipe drop attempts +8% success rate (max 95%)."},
	"r04": {"code": "R04", "name": "Ink Curtain", "lbal": "shield", "rarity": "C", "desc": "First 15s of each wave, all 4 fortress walls take 15% less damage."},
	"r05": {"code": "R05", "name": "Satchel Strap", "lbal": "bag", "rarity": "C", "desc": "Collector House gains +1 parallel runner and +15% move speed."},
	"r06": {"code": "R06", "name": "Sketch Drawer", "lbal": "drawer", "rarity": "C", "desc": "After 3 skipped Symbol drafts, next draft offers 4 choices (UnCommon+ guaranteed)."},
	"r07": {"code": "R07", "name": "Trail Map", "lbal": "map", "rarity": "C", "desc": "Spawned Thieves are marked and take +10% damage for 10s."},
	"r08": {"code": "R08", "name": "Brush Case", "lbal": "case", "rarity": "C", "desc": "First draft of each cycle reserves 1 slot for Painter or Researcher."},
	"r09": {"code": "R09", "name": "Paper Pin", "lbal": "pin", "rarity": "U", "desc": "Each PREP, pin 1 cell in place on the 4x5 grid for next spin."},
	"r10": {"code": "R10", "name": "Swap Ruler", "lbal": "swapping_device", "rarity": "U", "desc": "Swap any 2 cells on the 4x5 grid once per PREP phase."},
	"r11": {"code": "R11", "name": "Rough Palette", "lbal": "book", "rarity": "U", "desc": "On failed mix, refund 50% inputs and gain +15% pity chance next mix."},
	"r12": {"code": "R12", "name": "Blotter Pad", "lbal": "black_pepper", "rarity": "U", "desc": "Whenever a symbol leaves the deck or transforms, gain +2 lowest basic ink."},
	"r13": {"code": "R13", "name": "Zinc Plate", "lbal": "plate", "rarity": "U", "desc": "Once per PREP: if Painter has no recipe adj., gain 1 free Symbol Reroll."},
	"r14": {"code": "R14", "name": "Ari's Spare Brush", "lbal": "brush", "rarity": "U", "desc": "Ari loads the 2 highest-tier Swatch colors on the grid each PREP."},
	"r15": {"code": "R15", "name": "Mason Harness", "lbal": "harness", "rarity": "U", "desc": "Refunded structures drop +1 extra invested ink for recovery."},
	"r16": {"code": "R16", "name": "Nami's Boots", "lbal": "boots", "rarity": "U", "desc": "Nami +25% move speed, +15% attack speed; slain Thieves drop +1 Blk/Wht."},
	"r17": {"code": "R17", "name": "Swatch Sorter", "lbal": "sorter", "rarity": "R", "desc": "Once/wave PREP: swap 1 Swatch on board with another Swatch in deck."},
	"r18": {"code": "R18", "name": "Pattern Cabinet", "lbal": "x_ray_machine", "rarity": "R", "desc": "Shop adds 1 extra slot offering an exact eligible Color Recipe."},
	"r19": {"code": "R19", "name": "Giant Bench Tray", "lbal": "tray", "rarity": "R", "desc": "Expands Bench from 6 to 8 slots; cards waiting >=1 wave cost -1 basic ink."},
	"r20": {"code": "R20", "name": "Armor Bridge", "lbal": "bridge", "rarity": "R", "desc": "Armor-shredded enemies take +18% damage from all sources."},
	"r21": {"code": "R21", "name": "Spark Spindle", "lbal": "spindle", "rarity": "R", "desc": "Purple/Magenta orbs fly +25% faster, spawn 9 orbs (up from 7), +15% dmg."},
	"r22": {"code": "R22", "name": "Recovery Roster", "lbal": "roster", "rarity": "R", "desc": "Collectors prioritize highest-tier ink and resist 50% carry slow."},
	"r23": {"code": "R23", "name": "Wall Seal", "lbal": "seal", "rarity": "R", "desc": "Each ink recovery shields lowest HP wall for 12% max HP (6s CD)."},
	"r24": {"code": "R24", "name": "Color Telescope", "lbal": "telescope", "rarity": "RAINBOW", "desc": "Once/cycle: treat ALL 20 grid cells as adjacent for 1 spin."},
	"r25": {"code": "R25", "name": "Research Loupe", "lbal": "loupe", "rarity": "U", "desc": "Researcher + Blueprint gains +2/3 progress/adj.; unlocks grant 1 free card to Bench."},
	"r26": {"code": "R26", "name": "Golden Mallet", "lbal": "mallet", "rarity": "R", "desc": "Builder drafts 1/3 with 1 adj. Build Plan; >=2 gives 1/4 high-tier odds."},
	"r27": {"code": "R27", "name": "Dual-Color Palette", "lbal": "palette_relic", "rarity": "R", "desc": "Merging towers refunds 1 invested ink and boosts Resonance +15% -> +25%."},
	"r28": {"code": "R28", "name": "Sanctuary Crest", "lbal": "crest", "rarity": "U", "desc": "Barracks star-up +20% Skill roll chance & +1 free Skill Reroll/cycle."},
}

const TOWERS := {
	"t01_red": {"code": "T01", "name": "Red Arrow Tower", "color": "red", "tier": "C", "cost": {"red": 3}, "dmg": 18.0, "range": 240.0, "cd": 0.95, "proj_speed": 430.0, "draftable": true, "desc": "Chance to deal true damage ignoring armor."},
	"t02_yellow": {"code": "T02", "name": "Yellow Bell Tower", "color": "yellow", "tier": "C", "cost": {"yellow": 3}, "dmg": 15.0, "range": 225.0, "cd": 0.90, "proj_speed": 400.0, "draftable": true, "desc": "Chance to haste adjacent allied towers."},
	"t03_sky_blue": {"code": "T03", "name": "Blue Rain Tower", "color": "sky_blue", "tier": "C", "cost": {"sky_blue": 3}, "dmg": 15.0, "range": 230.0, "cd": 0.95, "proj_speed": 390.0, "draftable": true, "desc": "Chance to slow enemy move & attack speed."},
	"t04_black": {"code": "T04", "name": "Black Ink Tower", "color": "black", "tier": "C", "cost": {"black": 2}, "dmg": 17.0, "range": 225.0, "cd": 1.00, "proj_speed": 380.0, "draftable": true, "desc": "Ink bolts temporarily shred target armor."},
	"t05_white": {"code": "T05", "name": "White Quill Tower", "color": "white", "tier": "C", "cost": {"white": 2}, "dmg": 16.0, "range": 260.0, "cd": 1.05, "proj_speed": 490.0, "draftable": true, "desc": "Piercing bolts hit up to 3 foes (100% -> 70% -> 49%)."},
	"t06_orange": {"code": "T06", "name": "Orange Cannon", "color": "orange", "tier": "U", "cost": {"orange": 2, "red": 3}, "dmg": 29.0, "range": 245.0, "cd": 1.45, "proj_speed": 330.0, "draftable": true, "desc": "Mid-range mortar with AoE splash chance."},
	"t07_green": {"code": "T07", "name": "Green Briar Tower", "color": "green", "tier": "U", "cost": {"green": 2, "sky_blue": 3}, "dmg": 20.0, "range": 235.0, "cd": 1.15, "proj_speed": 360.0, "draftable": true, "desc": "Spawns slowing DoT briar zones."},
	"t08_purple": {"code": "T08", "name": "Purple Coil Tower", "color": "purple", "tier": "U", "cost": {"purple": 2, "red": 3}, "dmg": 24.0, "range": 240.0, "cd": 1.15, "proj_speed": 460.0, "draftable": true, "desc": "Chain lightning; shocked foes drop 7 orbs on death (30%)."},
	"t09_brown": {"code": "T09", "name": "Brown Siege Mortar", "color": "brown", "tier": "R", "cost": {"brown": 2, "black": 1}, "dmg": 34.0, "range": 285.0, "cd": 1.65, "proj_speed": 310.0, "draftable": true, "desc": "Long-range AoE cluster blast + armor shred."},
	"t10_turquoise": {"code": "T10", "name": "Teal Frost Tower", "color": "turquoise", "tier": "R", "cost": {"turquoise": 2, "green": 1}, "dmg": 22.0, "range": 250.0, "cd": 1.25, "proj_speed": 370.0, "draftable": true, "desc": "Double-slow forest + DoT; freezes foes when zone fades."},
	"t11_magenta": {"code": "T11", "name": "Magenta Arc Tower", "color": "magenta", "tier": "R", "cost": {"magenta": 2, "black": 1}, "dmg": 27.0, "range": 255.0, "cd": 1.15, "proj_speed": 470.0, "draftable": true, "desc": "Chain lightning + 7 exploding orbs on hit."},
	"t12_prism": {"code": "T12", "name": "Prism Spire", "color": "prism", "tier": "RAINBOW", "cost": {"prism": 1, "black": 1, "white": 1}, "dmg": 38.0, "range": 290.0, "cd": 1.05, "proj_speed": 480.0, "draftable": true, "desc": "Every shot fires 1 random Rare effect."},
	"t12b_mini_prism": {"code": "T12b", "name": "Tri-Color Spire", "color": "mini_prism", "tier": "U", "cost": {}, "dmg": 25.0, "range": 255.0, "cd": 1.15, "proj_speed": 430.0, "draftable": false, "desc": "Tri-UnCommon ritual: each shot casts Org / Grn / Prp."},
}

const BARRACKS := {
	"b01_infantry": {
		"code": "B01", "name": "Infantry Barracks", "tier": "U", "unlock_colors": ["red", "orange"],
		"cost": {"red": 3, "orange": 1}, "recruit_cost": {"red": 1}, "pop_cap_base": 4, "unit_counts": [2, 2, 3, 3], "unit_hp": 115.0, "unit_dmg": 11.0, "unit_speed": 72.0, "role": "melee_guard",
		"skills": [
			{"id": "b01_s1", "name": "Ink Iron Shield", "desc": "Reduces incoming physical damage by 25%."},
			{"id": "b01_s2", "name": "Phalanx Hold", "desc": "Each guard blocks up to 2 enemies at once."},
			{"id": "b01_s3", "name": "Taunt Riposte", "desc": "25% chance to knock back and pull aggro from walls."},
		]
	},
	"b02_archery": {
		"code": "B02", "name": "Archery Range", "tier": "U", "unlock_colors": ["sky_blue", "green"],
		"cost": {"sky_blue": 3, "green": 1}, "recruit_cost": {"sky_blue": 1}, "pop_cap_base": 4, "unit_counts": [2, 2, 3, 3], "unit_hp": 68.0, "unit_dmg": 14.0, "unit_speed": 68.0, "role": "ranged_hunter",
		"skills": [
			{"id": "b02_s1", "name": "Hunter's Mark", "desc": "Marked Thieves take +15% damage from all towers."},
			{"id": "b02_s2", "name": "Double Volley", "desc": "Every 4th shot fires 2 arrows simultaneously."},
			{"id": "b02_s3", "name": "Pinning Arrow", "desc": "Slows Pigment Thieves carrying ink by 25% for 2.5s."},
		]
	},
	"b03_stable": {
		"code": "B03", "name": "Cavalry Stable", "tier": "U", "unlock_colors": ["yellow", "purple"],
		"cost": {"yellow": 3, "purple": 1}, "recruit_cost": {"yellow": 1}, "pop_cap_base": 4, "unit_counts": [1, 1, 2, 2], "unit_hp": 130.0, "unit_dmg": 17.0, "unit_speed": 135.0, "role": "cavalry",
		"skills": [
			{"id": "b03_s1", "name": "Intercept Charge", "desc": "Opening strike vs Thieves deals 2x dmg & stuns 1.2s."},
			{"id": "b03_s2", "name": "Courier Steed", "desc": "Slaying a Thief auto-delivers stolen ink to Collector House."},
			{"id": "b03_s3", "name": "Trample Sweep", "desc": "Cleave AoE strike every 4s."},
		]
	},
	"b04_sanctuary": {
		"code": "B04", "name": "Sanctuary Chapel", "tier": "R", "unlock_colors": ["turquoise", "white"],
		"cost": {"turquoise": 1, "white": 1}, "recruit_cost": {"turquoise": 1}, "pop_cap_base": 4, "unit_counts": [1, 1, 2, 2], "unit_hp": 85.0, "unit_dmg": 12.0, "unit_speed": 64.0, "role": "healer",
		"skills": [
			{"id": "b04_s1", "name": "Sacred Bounce", "desc": "Healing beam bounces to 1 extra ally (60% heal)."},
			{"id": "b04_s2", "name": "Aegis Ring", "desc": "Every 8s shields Nami & gate guards for 15% HP."},
			{"id": "b04_s3", "name": "Ink Cleanse", "desc": "Cleanses slows and mends nearest damaged wall."},
		]
	},
	"b05_arcane": {
		"code": "B05", "name": "Arcane Coven", "tier": "R", "unlock_colors": ["magenta", "purple"],
		"cost": {"magenta": 1, "purple": 1}, "recruit_cost": {"purple": 1}, "pop_cap_base": 4, "unit_counts": [1, 2, 2, 3], "unit_hp": 72.0, "unit_dmg": 19.0, "unit_speed": 62.0, "role": "mage",
		"skills": [
			{"id": "b05_s1", "name": "Paint Trail", "desc": "Arcane bolts leave a 2.5s burning DoT zone."},
			{"id": "b05_s2", "name": "Chroma Curse", "desc": "Hit enemies take +12% damage from color effects."},
			{"id": "b05_s3", "name": "Split Bolt", "desc": "Every 3rd cast splits into 2 arcane bolts."},
		]
	},
	"b06_siege": {
		"code": "B06", "name": "Siege Workshop", "tier": "R", "unlock_colors": ["brown", "black"],
		"cost": {"brown": 1, "black": 1}, "recruit_cost": {"brown": 1}, "pop_cap_base": 4, "unit_counts": [1, 1, 1, 2], "unit_hp": 195.0, "unit_dmg": 24.0, "unit_speed": 66.0, "role": "siege_cart",
		"skills": [
			{"id": "b06_s1", "name": "Armor Drill", "desc": "Ramming strikes shred 30% armor for 4s."},
			{"id": "b06_s2", "name": "Breach Net", "desc": "Knocks small monsters back out of wall breaches."},
			{"id": "b06_s3", "name": "Backup Shrapnel", "desc": "While >50% HP fires close-range shrapnel every 3.5s."},
		]
	},
}

const OUTER_TOOLS := {
	"trap_net": {
		"name": "Bẫy Lưới",
		"short": "Lưới",
		"cost_qty": 2,
		"desc": "Trói cứng thú triều (2.6s) và kéo quái bay rơi xuống đất (3.5s). Không sửa được — chỉ thay thế.",
	},
	"trap_spike": {
		"name": "Bẫy Chông",
		"short": "Chông",
		"cost_qty": 2,
		"desc": "Gây sát thương diện rộng + phá giáp đàn thú nhỏ. Không sửa được — chỉ thay thế.",
	},
	"trap_oil": {
		"name": "Bẫy Dầu Lửa",
		"short": "Dầu Lửa",
		"cost_qty": 2,
		"desc": "Làm chậm -45%, bùng cháy khi >=3 quái dẫm hoặc trúng lửa; cháy lan sang rừng/cỏ!",
	},
	"barricade": {
		"name": "Rào Chắn",
		"short": "Rào Chắn",
		"cost_qty": 2,
		"desc": "Chặn và gom thú triều vào nút cổ chai. Không sửa được — chỉ thay thế.",
	},
}

static func is_colored_pigment(col_id: String) -> bool:
	return col_id != "black" and col_id != "white" and COLORS.has(col_id)

const ENEMIES := {
	"e01_bug": {"code": "E01", "name": "Ink Bug", "hp": 34.0, "armor": 0.0, "speed": 66.0, "dmg": 4.0, "flying": false, "aquatic": false, "ranged": false, "is_thief": false, "bw_chance": 0.12, "bw_qty": 1, "radius": 8.0},
	"e02_frog": {"code": "E02", "name": "Spear Frog", "hp": 72.0, "armor": 0.10, "speed": 46.0, "dmg": 8.0, "flying": false, "aquatic": true, "ranged": false, "is_thief": false, "bw_chance": 0.16, "bw_qty": 1, "radius": 11.0},
	"e03_bird": {"code": "E03", "name": "Ink Crow", "hp": 40.0, "armor": 0.0, "speed": 66.0, "dmg": 7.0, "flying": true, "aquatic": false, "ranged": false, "is_thief": false, "bw_chance": 0.15, "bw_qty": 1, "radius": 10.0},
	"e04_cat_mage": {"code": "E04", "name": "Shadow Cat Mage", "hp": 68.0, "armor": 0.05, "speed": 40.0, "dmg": 9.0, "flying": false, "aquatic": false, "ranged": true, "is_thief": false, "bw_chance": 0.18, "bw_qty": 1, "radius": 11.0},
	"e05_hippo": {"code": "E05", "name": "Armored Hippo", "hp": 195.0, "armor": 0.35, "speed": 28.0, "dmg": 16.0, "flying": false, "aquatic": false, "ranged": false, "is_thief": false, "bw_chance": 0.28, "bw_qty": 2, "radius": 15.0},
	"e06_thief": {"code": "E06", "name": "Pigment Thief", "hp": 56.0, "armor": 0.05, "speed": 78.0, "dmg": 4.0, "flying": false, "aquatic": false, "ranged": false, "is_thief": true, "bw_chance": 0.28, "bw_qty": 2, "radius": 10.0},
	"mini_boss": {"code": "MB", "name": "Cycle Ink Knight", "hp": 420.0, "armor": 0.25, "speed": 30.0, "dmg": 22.0, "flying": false, "aquatic": false, "ranged": false, "is_thief": false, "bw_chance": 1.0, "bw_qty": 3, "radius": 18.0},
	"boss_ink_tyrant": {"code": "BOSS", "name": "Ink Tyrant", "hp": 1650.0, "armor": 0.30, "speed": 24.0, "dmg": 36.0, "flying": false, "aquatic": false, "ranged": true, "is_thief": false, "bw_chance": 1.0, "bw_qty": 8, "radius": 24.0},
	"corrupted_soldier": {"code": "CS", "name": "Corrupted Soldier", "hp": 85.0, "armor": 0.12, "speed": 62.0, "dmg": 10.0, "flying": false, "aquatic": false, "ranged": false, "is_thief": false, "bw_chance": 0.22, "bw_qty": 1, "radius": 11.0},
}

const ENEMY_THREAT_RANK := {
	"boss_ink_tyrant": 8,
	"mini_boss": 7,
	"e05_hippo": 6,
	"e06_thief": 5,
	"corrupted_soldier": 5,
	"e04_cat_mage": 4,
	"e03_bird": 3,
	"e02_frog": 2,
	"e01_bug": 1,
}

const VETERAN_KILL_THRESHOLDS := [0, 3, 8, 16, 28, 45]

const VETERAN_BONUSES := {
	0: {"hp_mult": 1.00, "dmg_mult": 1.00, "aspd_mult": 1.00, "regen_pct": 0.00, "color_resist": 0.00, "range_mult": 1.00, "speed_mult": 1.00, "recolor_hit": false},
	1: {"hp_mult": 1.15, "dmg_mult": 1.15, "aspd_mult": 1.08, "regen_pct": 0.03, "color_resist": 0.00, "range_mult": 1.00, "speed_mult": 1.00, "recolor_hit": false},
	2: {"hp_mult": 1.30, "dmg_mult": 1.30, "aspd_mult": 1.16, "regen_pct": 0.05, "color_resist": 0.00, "range_mult": 1.00, "speed_mult": 1.00, "recolor_hit": false},
	3: {"hp_mult": 1.50, "dmg_mult": 1.50, "aspd_mult": 1.25, "regen_pct": 0.05, "color_resist": 0.25, "range_mult": 1.00, "speed_mult": 1.00, "recolor_hit": false},
	4: {"hp_mult": 1.75, "dmg_mult": 1.75, "aspd_mult": 1.35, "regen_pct": 0.05, "color_resist": 0.25, "range_mult": 1.15, "speed_mult": 1.15, "recolor_hit": false},
	5: {"hp_mult": 2.05, "dmg_mult": 2.05, "aspd_mult": 1.48, "regen_pct": 0.05, "color_resist": 0.50, "range_mult": 1.15, "speed_mult": 1.15, "recolor_hit": true},
}

static func calc_coat_color_cost(barracks_tier: String, unit_count: int, ink_color: String) -> int:
	var idx := clampi(maxi(1, unit_count) - 1, 0, 2)
	var is_r := (barracks_tier == "R")
	if ink_color == "prism":
		return 1
	if RARE_COLORS.has(ink_color):
		var arr_r := [1, 1, 2]
		return int(arr_r[idx])
	if UNCOMMON_COLORS.has(ink_color):
		var arr_u := [1, 2, 3] if is_r else [1, 2, 2]
		return int(arr_u[idx])
	if ink_color == "black" or ink_color == "white":
		var arr_bw := [2, 3, 4] if is_r else [1, 2, 3]
		return int(arr_bw[idx])
	# Common chromatic (red / yellow / sky_blue)
	var arr_cc := [3, 5, 7] if is_r else [2, 4, 6]
	return int(arr_cc[idx])

static func get_enemy_threat_rank(kind: String) -> int:
	return int(ENEMY_THREAT_RANK.get(kind, 1))

static func get_color_hex(color_id: String) -> Color:
	if color_id == "mini_prism":
		return Color("#f59e0b")
	var d: Dictionary = COLORS.get(color_id, {})
	return Color(String(d.get("hex", "#64748b")))

static func get_color_name(color_id: String) -> String:
	if color_id == "mini_prism":
		return "Tri-Color"
	return String(COLORS.get(color_id, {}).get("name", color_id))

static func get_tier_rank(tier: String) -> int:
	return int(TIER_RANK.get(tier, 1))

static func calc_spin_cost(spins_used_in_prep: int) -> int:
	if spins_used_in_prep <= 1:
		return 1
	if spins_used_in_prep <= 3:
		return spins_used_in_prep
	return 3 + (spins_used_in_prep - 3) * 2

static func get_tax_due(wave_num: int) -> int:
	var cycle_end := ((wave_num - 1) / 5 + 1) * 5
	return int(TAX_SCHEDULE.get(cycle_end, 28))

static func get_tower_by_color(color_id: String) -> String:
	if color_id == "mini_prism":
		return "t12b_mini_prism"
	for tid in TOWERS.keys():
		if String(TOWERS[tid]["color"]) == color_id:
			return tid
	return ""

static func get_unlocked_towers_of_tier(unlocked_towers: Dictionary, tier: String) -> Array[String]:
	var out: Array[String] = []
	for tid in TOWERS.keys():
		if bool(TOWERS[tid].get("draftable", true)) and String(TOWERS[tid]["tier"]) == tier and bool(unlocked_towers.get(tid, false)):
			out.append(tid)
	return out

static func get_unlocked_barracks_of_tier(unlocked_barracks: Dictionary, tier: String) -> Array[String]:
	var out: Array[String] = []
	for bid in BARRACKS.keys():
		if String(BARRACKS[bid]["tier"]) == tier and bool(unlocked_barracks.get(bid, false)):
			out.append(bid)
	return out

static func get_building_color_reqs(kind: String, item_id: String) -> Array[String]:
	var reqs: Array[String] = []
	if kind == "barracks":
		var bdef: Dictionary = BARRACKS.get(item_id, {})
		for uc in bdef.get("unlock_colors", []):
			var cs := String(uc)
			if not reqs.has(cs):
				reqs.append(cs)
	else:
		var tdef: Dictionary = TOWERS.get(item_id, {})
		var main_c := String(tdef.get("color", ""))
		if main_c != "" and not reqs.has(main_c):
			reqs.append(main_c)
		var cost_map: Dictionary = tdef.get("cost", {})
		for ck in cost_map.keys():
			var cs2 := String(ck)
			if not reqs.has(cs2):
				reqs.append(cs2)
	return reqs

static func get_builder_pair_weights(tiers: Array, has_r26: bool = false) -> Dictionary:
	# Determines rarity weights for each slot in the 1/3 (or 1/4 with R26) Draft
	var counts := {"C": 0, "U": 0, "R": 0, "RAINBOW": 0}
	for t in tiers:
		var ts := String(t)
		if counts.has(ts):
			counts[ts] += 1
	var total := tiers.size()
	var w := {"C": 100.0, "U": 0.0, "R": 0.0, "RAINBOW": 0.0}
	if total == 1:
		var only := String(tiers[0])
		if only == "C":
			w = {"C": 100.0, "U": 0.0, "R": 0.0, "RAINBOW": 0.0}
		elif only == "U":
			w = {"C": 50.0, "U": 50.0, "R": 0.0, "RAINBOW": 0.0}
		elif only == "R":
			w = {"C": 35.0, "U": 35.0, "R": 30.0, "RAINBOW": 0.0}
		else:
			w = {"C": 30.0, "U": 30.0, "R": 25.0, "RAINBOW": 15.0}
	else:
		# Pair-weighted (>=2 adjacent tower symbols)
		if counts["RAINBOW"] >= 2:
			w = {"C": 0.0, "U": 15.0, "R": 25.0, "RAINBOW": 60.0}
		elif counts["RAINBOW"] >= 1 and counts["R"] >= 1:
			w = {"C": 10.0, "U": 25.0, "R": 35.0, "RAINBOW": 30.0}
		elif counts["RAINBOW"] >= 1 and counts["U"] >= 1:
			w = {"C": 25.0, "U": 40.0, "R": 20.0, "RAINBOW": 15.0}
		elif counts["RAINBOW"] >= 1:
			w = {"C": 62.0, "U": 20.0, "R": 10.0, "RAINBOW": 8.0}
		elif counts["R"] >= 2:
			w = {"C": 0.0, "U": 20.0, "R": 80.0, "RAINBOW": 0.0}
		elif counts["R"] >= 1 and counts["U"] >= 1:
			w = {"C": 35.0, "U": 45.0, "R": 20.0, "RAINBOW": 0.0}
		elif counts["R"] >= 1:
			w = {"C": 70.0, "U": 18.0, "R": 12.0, "RAINBOW": 0.0}
		elif counts["U"] >= 2:
			w = {"C": 40.0, "U": 60.0, "R": 0.0, "RAINBOW": 0.0}
		elif counts["U"] >= 1:
			w = {"C": 75.0, "U": 25.0, "R": 0.0, "RAINBOW": 0.0}
		else:
			w = {"C": 100.0, "U": 0.0, "R": 0.0, "RAINBOW": 0.0}
	if has_r26:
		w["U"] = float(w["U"]) * 1.4
		w["R"] = float(w["R"]) * 1.6
		w["RAINBOW"] = float(w["RAINBOW"]) * 1.6
	return w
