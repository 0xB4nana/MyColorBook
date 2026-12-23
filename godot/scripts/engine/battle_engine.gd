class_name BattleEngine
extends RefCounted

const FIELD_W := 1536.0
const FIELD_H := 1024.0
const CITADEL_POS := Vector2(768.0, 504.0)
const V_N := Vector2(768.0, 388.0)
const V_E := Vector2(968.0, 504.0)
const V_S := Vector2(768.0, 620.0)
const V_W := Vector2(568.0, 504.0)
const DIAMOND_RX := 200.0
const DIAMOND_RY := 116.0
const BREACH_RADIUS := 68.0

const MAP_PRESETS := {
	"classic_15": {"name": "Classic 15×15", "grid_n": 15, "cit_min": 5, "cit_max": 9, "walls": 16, "towers": 8, "barracks": 6},
	"large_21": {"name": "Large 21×21", "grid_n": 21, "cit_min": 7, "cit_max": 13, "walls": 24, "towers": 8, "barracks": 12},
}
static var GRID_N: int = 15
static var CITADEL_MIN: int = 5
static var CITADEL_MAX: int = 9
const TILE_HW := 40.0
const TILE_HH := 23.2

static func configure_map_preset(preset_id: String) -> String:
	var key := preset_id if MAP_PRESETS.has(preset_id) else "classic_15"
	var cfg: Dictionary = MAP_PRESETS[key]
	GRID_N = int(cfg["grid_n"])
	CITADEL_MIN = int(cfg["cit_min"])
	CITADEL_MAX = int(cfg["cit_max"])
	return key

static func grid_half() -> float:
	return float(GRID_N) * 0.5

static func citadel_center_tile() -> int:
	return int(GRID_N / 2)

static func is_citadel_corner(gx: int, gy: int) -> bool:
	return (gx == CITADEL_MIN or gx == CITADEL_MAX) and (gy == CITADEL_MIN or gy == CITADEL_MAX)

static func damage_stage_for_ratio(hp_ratio: float, breached: bool = false) -> int:
	if breached or hp_ratio <= 0.0:
		return 3
	if hp_ratio < 0.30:
		return 2
	if hp_ratio < 0.65:
		return 1
	return 0

const TERRAIN_INFO := {
	"GRASS": {"name": "Sketch Meadow", "walkable": true, "desc": "Open storybook meadow. Ground units march freely."},
	"TALL_GRASS": {"name": "Tall Sketch Grass", "walkable": true, "desc": "Camouflages ground enemies (+20% dodge). Ignites rapidly from Red/Orange fire and burns clear for the wave!"},
	"CITADEL_WALL": {"name": "Citadel Wall Ring", "walkable": true, "desc": "1-tile fortified rainbow wall ring guarding the inner 3x3 courtyard."},
	"CITADEL": {"name": "Ari & Nami Citadel", "walkable": true, "desc": "Vibrant inner courtyard & central keep protecting the storybook page."},
	"FOREST": {"name": "Pine Woods", "walkable": true, "desc": "Slows ground speed -30%. Smolders with heavy fire damage when ignited by Red/Orange attacks!"},
	"WATER": {"name": "Ink River & Lake", "walkable": false, "desc": "Only Aquatic (Frog) and Flying (Crow) monsters cross directly; others use stone bridges."},
	"MOAT": {"name": "Castle Moat", "walkable": true, "desc": "Sunken moat circling the fortress: slows passing monsters -35%."},
	"BRIDGE": {"name": "Stone Arch Bridge", "walkable": true, "desc": "Arched bridge funneling units smoothly across river and moat."},
	"MOUNTAIN": {"name": "Rocky Cliff", "walkable": true, "desc": "Steep jagged rock outcrop: slows ground monsters -40%."},
	"RUINS": {"name": "Ancient Ruins", "walkable": false, "desc": "Impassable stone columns & fallen archways. Ground units must detour around."},
	"SWAMP": {"name": "Dark Ink Swamp", "walkable": true, "desc": "Bubbling tar bog: slows -35% and can swallow/kill non-boss enemies (6%/s)."},
	"CRACKED": {"name": "Cracked Paper", "walkable": true, "desc": "Cracked ground: enemies standing here take +15% armor shred."},
	"VOID": {"name": "Storybook Margin", "walkable": false, "desc": "Chasm beyond the sculpted island cliff."},
}

var map_preset: String = "classic_15"
var grid_n: int = 15
var citadel_min: int = 5
var citadel_max: int = 9
var gate_open_amount: Dictionary = {} # "gx,gy" -> 0.0 (closed) .. 1.0 (open)

var wave: int = 1
var wave_active: bool = false
var wave_cleared: bool = false
var wave_elapsed: float = 0.0
var page_color_progress: float = 0.0
var _victory_blooming: bool = false

var grid_tiles: Array = []
var burning_tiles: Dictionary = {} # "gx,gy" -> remaining fire seconds
var tile_color_dirty: bool = true
var _citadel_flow: Array = []
var _citadel_flow_aquatic: Array = []
var tower_plots: Array = [] # 8 combat tower slots
var barracks_plots: Array = [] # 6 (classic 15x15) or 12 (large 21x21) inner courtyard slots
var walls: Array = [] # 16 (classic 15x15) or 24 (large 21x21) individual perimeter wall tiles
var _wall_grid_map: Dictionary = {} # "gx,gy" -> wall idx
var collector_house_pos: Vector2 = Vector2.ZERO
var builder_house_pos: Vector2 = Vector2.ZERO

var enemies: Array = []
var _pending_spill_enemies: Array = []
var _in_step_enemies: bool = false
var soldiers: Array = []
var collectors: Array = []
var builders: Array = []
var projectiles: Array = []
var zones: Array = [] # green/turquoise/paint_trail AoE zones
var effects: Array = [] # visual explosions, lightning arcs, floating tags
var dropped_pigments: Array = [] # {"uid", "color", "pos", "claimed_by"}
var spawn_queue: Array = []

var ari: Dictionary = {}
var nami: Dictionary = {}
var nami_rally_pos: Vector2 = Vector2.ZERO
var nami_rally_custom: bool = false

var upcoming_wave_dirs: Array[String] = []
var is_grand_tide_wave: bool = false
var outer_traps: Array = [] # max scales with map size
var outer_barricades: Array = [] # max scales with map size
const MAX_OUTER_TRAPS := 18
const MAX_OUTER_BARRICADES := 10
const RALLY_GUARD_RADIUS := 135.0
const GATE_ENEMY_LOCK_RADIUS_TILES := 2.2
var _fire_spread_cd: float = 0.0

static func is_grand_beast_tide(w: int) -> bool:
	return w > 0 and (w % 5 == 0)

func get_max_outer_traps() -> int:
	return 26 if GRID_N > 15 else MAX_OUTER_TRAPS

func get_max_outer_barricades() -> int:
	return 16 if GRID_N > 15 else MAX_OUTER_BARRICADES

var city_dmg_accum: int = 0
var bw_earned_wave: int = 0
var black_earned_wave: int = 0
var white_earned_wave: int = 0
var black_pending_credit: int = 0
var white_pending_credit: int = 0
var recovered_pigments_wave: Dictionary = {}
var wave_stats: Dictionary = {}

var _wave_buffs: Dictionary = {}
var _relics: Array[String] = []
var _r16_drops_this_wave: int = 0
var _r23_cd: float = 0.0
var _next_uid: int = 1
var _rng: RandomNumberGenerator

func _init(rng_in: RandomNumberGenerator = null, preset_id: String = "classic_15") -> void:
	_rng = rng_in if rng_in != null else RandomNumberGenerator.new()
	if rng_in == null:
		_rng.randomize()
	map_preset = configure_map_preset(preset_id)
	grid_n = GRID_N
	citadel_min = CITADEL_MIN
	citadel_max = CITADEL_MAX
	_setup_map()

static func dist_to_segment(pt: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 <= 0.0001:
		return pt.distance_to(a)
	var t := clampf((pt - a).dot(ab) / l2, 0.0, 1.0)
	return pt.distance_to(a + ab * t)

static func is_inside_diamond(pt: Vector2) -> bool:
	var cit_scale := float(CITADEL_MAX - CITADEL_MIN + 1) / 5.0
	return (absf(pt.x - CITADEL_POS.x) / (DIAMOND_RX * cit_scale) + absf(pt.y - CITADEL_POS.y) / (DIAMOND_RY * cit_scale)) <= 1.0

static func grid_to_world(gx: float, gy: float) -> Vector2:
	var h := grid_half()
	var dx := gx - h
	var dy := gy - h
	return Vector2(CITADEL_POS.x + (dx - dy) * TILE_HW, CITADEL_POS.y + (dx + dy) * TILE_HH)

static func tile_center_world(gx: int, gy: int) -> Vector2:
	return grid_to_world(float(gx) + 0.5, float(gy) + 0.5)

static func world_to_grid(pos: Vector2) -> Vector2:
	var h := grid_half()
	var rel := pos - CITADEL_POS
	var sum_xy := rel.y / TILE_HH
	var diff_xy := rel.x / TILE_HW
	return Vector2((sum_xy + diff_xy) * 0.5 + h, (sum_xy - diff_xy) * 0.5 + h)

func _setup_map() -> void:
	grid_tiles.clear()
	burning_tiles.clear()
	var map_rng := RandomNumberGenerator.new()
	map_rng.seed = _rng.randi()
	var c := citadel_center_tile()
	var moat_min := CITADEL_MIN - 1
	var moat_max := CITADEL_MAX + 1
	var is_large := GRID_N > 15

	for gy in range(GRID_N):
		var row: Array = []
		for gx in range(GRID_N):
			var terrain := "GRASS"
			var elev := 1
			if gx >= CITADEL_MIN and gx <= CITADEL_MAX and gy >= CITADEL_MIN and gy <= CITADEL_MAX:
				if gx == CITADEL_MIN or gx == CITADEL_MAX or gy == CITADEL_MIN or gy == CITADEL_MAX:
					terrain = "CITADEL_WALL"
				else:
					terrain = "CITADEL"
				elev = 1
			elif (gx == moat_min and gy >= moat_min and gy <= moat_max) or (gx == moat_max and gy >= moat_min and gy <= moat_max) or (gy == moat_min and gx >= moat_min and gx <= moat_max) or (gy == moat_max and gx >= moat_min and gx <= moat_max):
				terrain = "MOAT"
				elev = 0
			var col_v := 1.0 if (terrain == "CITADEL" or terrain == "CITADEL_WALL") else 0.0
			var is_cit := (terrain == "CITADEL" or terrain == "CITADEL_WALL")
			row.append({
				"gx": gx, "gy": gy, "terrain": terrain, "elev": elev,
				"color_val": col_v, "burned_clear": false,
				"color_locked": is_cit, "clean_waves": 3 if is_cit else 0,
				"drained_this_wave": false, "paint_color": "",
			})
		grid_tiles.append(row)

	# Moat bridges: always keep all 4 cardinal gate bridges open (N, E, S, W)
	for mb: Vector2i in [Vector2i(c, moat_min), Vector2i(moat_max, c), Vector2i(c, moat_max), Vector2i(moat_min, c)]:
		grid_tiles[mb.y][mb.x]["terrain"] = "BRIDGE"
		grid_tiles[mb.y][mb.x]["elev"] = 1

	# Organic cohesive island cutouts (VOID) at corners & 2-tile-wide coastal bays (no ugly 1-tile slits)
	var _is_protected_corridor := func(gx: int, gy: int) -> bool:
		if gx >= 2 and gx <= GRID_N - 3 and gy >= 2 and gy <= GRID_N - 3:
			return true
		if gx >= c - 1 and gx <= c + 1:
			return true
		if gy >= c - 1 and gy <= c + 1:
			return true
		return false

	var _carve_void := func(gx: int, gy: int) -> void:
		if gx < 0 or gx >= GRID_N or gy < 0 or gy >= GRID_N:
			return
		if _is_protected_corridor.call(gx, gy):
			return
		grid_tiles[gy][gx]["terrain"] = "VOID"
		grid_tiles[gy][gx]["elev"] = -1
		grid_tiles[gy][gx]["color_val"] = 0.0

	var corners: Array[Vector2i] = [Vector2i(0, 0), Vector2i(GRID_N - 1, 0), Vector2i(0, GRID_N - 1), Vector2i(GRID_N - 1, GRID_N - 1)]
	for c_pt: Vector2i in corners:
		var sx: int = 1 if c_pt.x == 0 else -1
		var sy: int = 1 if c_pt.y == 0 else -1
		# Cohesive corner shelf shapes (always contiguous, never checkerboarded)
		var shape_kind: int = map_rng.randi_range(0, 2)
		_carve_void.call(c_pt.x, c_pt.y)
		_carve_void.call(c_pt.x + sx, c_pt.y)
		_carve_void.call(c_pt.x, c_pt.y + sy)
		if shape_kind >= 1:
			_carve_void.call(c_pt.x + sx, c_pt.y + sy)
		if shape_kind == 2:
			_carve_void.call(c_pt.x + sx * 2, c_pt.y)
			_carve_void.call(c_pt.x, c_pt.y + sy * 2)

	# 1-2 cohesive 2-tile-wide outer bays outside cardinal lanes
	var bay_hi_a := GRID_N - 5
	var bay_hi_b := GRID_N - 4
	var bay_pairs := [
		[Vector2i(3, 0), Vector2i(4, 0)],
		[Vector2i(bay_hi_a, 0), Vector2i(bay_hi_b, 0)],
		[Vector2i(3, GRID_N - 1), Vector2i(4, GRID_N - 1)],
		[Vector2i(bay_hi_a, GRID_N - 1), Vector2i(bay_hi_b, GRID_N - 1)],
		[Vector2i(0, 3), Vector2i(0, 4)],
		[Vector2i(0, bay_hi_a), Vector2i(0, bay_hi_b)],
		[Vector2i(GRID_N - 1, 3), Vector2i(GRID_N - 1, 4)],
		[Vector2i(GRID_N - 1, bay_hi_a), Vector2i(GRID_N - 1, bay_hi_b)],
	]
	var bay_count: int = map_rng.randi_range(1, 2)
	for _bi in range(bay_count):
		var pair_i: int = map_rng.randi_range(0, bay_pairs.size() - 1)
		var bp: Array = bay_pairs[pair_i]
		for cell: Vector2i in bp:
			_carve_void.call(cell.x, cell.y)

	# Fill any isolated 1-tile VOID slit sandwiched between land on opposite sides
	for _clean in range(2):
		for cy_v in range(GRID_N):
			for cx_v in range(GRID_N):
				if String(grid_tiles[cy_v][cx_v]["terrain"]) != "VOID":
					continue
				var land_w := (cx_v > 0 and String(grid_tiles[cy_v][cx_v - 1]["terrain"]) != "VOID")
				var land_e := (cx_v < GRID_N - 1 and String(grid_tiles[cy_v][cx_v + 1]["terrain"]) != "VOID")
				var land_n := (cy_v > 0 and String(grid_tiles[cy_v - 1][cx_v]["terrain"]) != "VOID")
				var land_s := (cy_v < GRID_N - 1 and String(grid_tiles[cy_v + 1][cx_v]["terrain"]) != "VOID")
				if (land_w and land_e) or (land_n and land_s):
					grid_tiles[cy_v][cx_v]["terrain"] = "GRASS"
					grid_tiles[cy_v][cx_v]["elev"] = 1

	var _is_outer_grass := func(gx: int, gy: int) -> bool:
		if gx < 0 or gx >= GRID_N or gy < 0 or gy >= GRID_N:
			return false
		if gx >= moat_min and gx <= moat_max and gy >= moat_min and gy <= moat_max:
			return false
		return String(grid_tiles[gy][gx]["terrain"]) == "GRASS"

	var _near_bridge := func(gx: int, gy: int, radius: int) -> bool:
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				var nx := gx + dx
				var ny := gy + dy
				if nx >= 0 and nx < GRID_N and ny >= 0 and ny < GRID_N:
					if String(grid_tiles[ny][nx]["terrain"]) == "BRIDGE":
						return true
		return false

	# Meandering Ink River & Lakes (4 organic layouts, scaled parametrically)
	var river_layout := map_rng.randi_range(0, 3)
	var river_cells: Array[Vector2i] = []
	var candidate_bridges: Array[Vector2i] = []
	var r_lo_max := 2 if not is_large else 3
	var r_hi_min := GRID_N - 3 if not is_large else GRID_N - 4
	var r_hi_max := GRID_N - 2
	var r_end := GRID_N - 2
	if river_layout == 0:
		# West + South L-bend river extending cleanly to island edge (strictly 4-connected)
		var rx := 2
		for gy in range(0, r_end):
			var prev_rx := rx
			if gy in [moat_min, c + 2]:
				rx = clampi(rx + map_rng.randi_range(-1, 1), 1, r_lo_max)
			if prev_rx != rx:
				river_cells.append(Vector2i(prev_rx, gy))
			river_cells.append(Vector2i(rx, gy))
			if gy == c - 1 or gy == c:
				candidate_bridges.append(Vector2i(rx, c))
		var ry := r_hi_min
		for gx in range(rx + 1, GRID_N):
			var prev_ry := ry
			if gx in [moat_min + 2, moat_max]:
				ry = clampi(ry + map_rng.randi_range(-1, 1), r_hi_min, r_hi_max)
			if prev_ry != ry:
				river_cells.append(Vector2i(gx, prev_ry))
			river_cells.append(Vector2i(gx, ry))
			if gx == c:
				candidate_bridges.append(Vector2i(c, ry))
	elif river_layout == 1:
		# North + East L-bend river extending cleanly to island edge (strictly 4-connected)
		var ry := 2
		for gx in range(0, r_end):
			var prev_ry := ry
			if gx in [moat_min, c + 2]:
				ry = clampi(ry + map_rng.randi_range(-1, 1), 1, r_lo_max)
			if prev_ry != ry:
				river_cells.append(Vector2i(gx, prev_ry))
			river_cells.append(Vector2i(gx, ry))
			if gx == c:
				candidate_bridges.append(Vector2i(c, ry))
		var rx := r_hi_min
		for gy in range(ry + 1, GRID_N):
			var prev_rx := rx
			if gy in [moat_min + 2, moat_max]:
				rx = clampi(rx + map_rng.randi_range(-1, 1), r_hi_min, r_hi_max)
			if prev_rx != rx:
				river_cells.append(Vector2i(prev_rx, gy))
			river_cells.append(Vector2i(rx, gy))
			if gy == c:
				candidate_bridges.append(Vector2i(rx, c))
	elif river_layout == 2:
		# Winding West River + SE Ink Pond (strictly 4-connected)
		var rx := 2
		for gy in range(0, GRID_N):
			var prev_rx := rx
			if gy in [3, c + 1, r_hi_min]:
				rx = clampi(rx + map_rng.randi_range(-1, 1), 1, r_lo_max)
			if prev_rx != rx:
				river_cells.append(Vector2i(prev_rx, gy))
			river_cells.append(Vector2i(rx, gy))
			if gy == c - 1 or gy == moat_max:
				candidate_bridges.append(Vector2i(rx, gy))
		for py in range(GRID_N - 4, GRID_N - 2):
			for px in range(GRID_N - 4, GRID_N - 1):
				river_cells.append(Vector2i(px, py))
	else:
		# Winding East River + NW Ink Pond (strictly 4-connected)
		var rx := r_hi_min
		for gy in range(0, GRID_N):
			var prev_rx := rx
			if gy in [3, c + 1, r_hi_min]:
				rx = clampi(rx + map_rng.randi_range(-1, 1), r_hi_min, r_hi_max)
			if prev_rx != rx:
				river_cells.append(Vector2i(prev_rx, gy))
			river_cells.append(Vector2i(rx, gy))
			if gy == c - 2 or gy == c + 2:
				candidate_bridges.append(Vector2i(rx, gy))
		for py in range(1, 3):
			for px in range(1, 4):
				river_cells.append(Vector2i(px, py))

	for rc: Vector2i in river_cells:
		if _is_outer_grass.call(rc.x, rc.y):
			grid_tiles[rc.y][rc.x]["terrain"] = "WATER"
			grid_tiles[rc.y][rc.x]["elev"] = 0

	# Clean any isolated 1-tile WATER blocks that would jut out disconnectedly into VOID or land
	for _wpass in range(2):
		for gy in range(GRID_N):
			for gx in range(GRID_N):
				if String(grid_tiles[gy][gx]["terrain"]) != "WATER":
					continue
				var w_adj := 0
				var void_adj := 0
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var nx := gx + d.x
					var ny := gy + d.y
					if nx < 0 or nx >= GRID_N or ny < 0 or ny >= GRID_N:
						void_adj += 1
					else:
						var nt := String(grid_tiles[ny][nx]["terrain"])
						if nt == "WATER" or nt == "MOAT" or nt == "BRIDGE":
							w_adj += 1
						elif nt == "VOID":
							void_adj += 1
				if w_adj == 0:
					grid_tiles[gy][gx]["terrain"] = "VOID" if void_adj >= 2 else "GRASS"
					grid_tiles[gy][gx]["elev"] = 0 if void_adj >= 2 else 1

	# Ensure bridges across straight river channels, spaced cleanly (>= 3 Manhattan tiles apart)
	for cb: Vector2i in candidate_bridges:
		if cb.x > 0 and cb.x < GRID_N - 1 and cb.y > 0 and cb.y < GRID_N - 1:
			if String(grid_tiles[cb.y][cb.x]["terrain"]) != "VOID" and not _near_bridge.call(cb.x, cb.y, 2):
				grid_tiles[cb.y][cb.x]["terrain"] = "BRIDGE"
				grid_tiles[cb.y][cb.x]["elev"] = 1

	var _place_cluster := func(t_name: String, t_elev: int, target_size: int, edge_bias: bool) -> void:
		var starts: Array[Vector2i] = []
		for gy in range(GRID_N):
			for gx in range(GRID_N):
				if not _is_outer_grass.call(gx, gy):
					continue
				if _near_bridge.call(gx, gy, 1):
					continue
				if edge_bias and not (gx <= 2 or gx >= GRID_N - 3 or gy <= 2 or gy >= GRID_N - 3):
					continue
				starts.append(Vector2i(gx, gy))
		if starts.is_empty():
			return
		var seed_c: Vector2i = starts[map_rng.randi_range(0, starts.size() - 1)]
		var cluster: Array[Vector2i] = [seed_c]
		var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
		for _step in range(target_size * 3):
			if cluster.size() >= target_size:
				break
			var base: Vector2i = cluster[map_rng.randi_range(0, cluster.size() - 1)]
			var d: Vector2i = dirs[map_rng.randi_range(0, 3)]
			var np := base + d
			if _is_outer_grass.call(np.x, np.y) and not _near_bridge.call(np.x, np.y, 1) and not cluster.has(np):
				cluster.append(np)
		for cc: Vector2i in cluster:
			grid_tiles[cc.y][cc.x]["terrain"] = t_name
			grid_tiles[cc.y][cc.x]["elev"] = t_elev

	# Rocky Cliffs (MOUNTAIN, elev 2): substantial edge-biased clusters
	for _mi in range(map_rng.randi_range(2, 3) if is_large else map_rng.randi_range(1, 2)):
		_place_cluster.call("MOUNTAIN", 2, map_rng.randi_range(3, 5), true)

	# Dark Ink Swamp (SWAMP, elev 0): organic ink puddle cluster(s)
	for _swi in range(2 if is_large else 1):
		_place_cluster.call("SWAMP", 0, map_rng.randi_range(3, 4), false)

	# Pine Woods (FOREST, elev 1): cohesive groves
	for _fi in range(map_rng.randi_range(4, 5) if is_large else map_rng.randi_range(2, 3)):
		_place_cluster.call("FOREST", 1, map_rng.randi_range(3, 5), false)

	# Tall Sketch Grass (TALL_GRASS, elev 1): natural grassy hideout clusters
	for _tgi in range(map_rng.randi_range(5, 7) if is_large else map_rng.randi_range(3, 4)):
		_place_cluster.call("TALL_GRASS", 1, map_rng.randi_range(2, 4), false)

	tile_color_dirty = true

	# Ancient Ruins (RUINS, impassable): spaced archway ruins away from bridges & outer spawn ring
	var ruins_target := map_rng.randi_range(2, 4) if is_large else map_rng.randi_range(1, 2)
	var ruins_placed := 0
	for _attempt in range(50):
		if ruins_placed >= ruins_target:
			break
		var rgx := map_rng.randi_range(1, GRID_N - 2)
		var rgy := map_rng.randi_range(1, GRID_N - 2)
		if not _is_outer_grass.call(rgx, rgy) or _near_bridge.call(rgx, rgy, 2):
			continue
		var near_ruin := false
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var tx := rgx + dx
				var ty := rgy + dy
				if tx >= 0 and tx < GRID_N and ty >= 0 and ty < GRID_N:
					if String(grid_tiles[ty][tx]["terrain"]) == "RUINS":
						near_ruin = true
						break
		if not near_ruin:
			grid_tiles[rgy][rgx]["terrain"] = "RUINS"
			grid_tiles[rgy][rgx]["elev"] = 1
			ruins_placed += 1

	# Cracked Paper (CRACKED, +15% shred): 3-5 single tiles
	var cracked_target := map_rng.randi_range(3, 5)
	var cracked_placed := 0
	for _attempt in range(40):
		if cracked_placed >= cracked_target:
			break
		var cgx := map_rng.randi_range(1, GRID_N - 2)
		var cgy := map_rng.randi_range(1, GRID_N - 2)
		if _is_outer_grass.call(cgx, cgy):
			grid_tiles[cgy][cgx]["terrain"] = "CRACKED"
			grid_tiles[cgy][cgx]["elev"] = 1
			cracked_placed += 1

	# Parametric Perimeter Wall Tiles (16 on 5x5 Citadel, 24 on 7x7 Citadel; 4 Cardinal Gates)
	var wall_specs: Array = []
	var face_names := ["NE", "SE", "SW", "NW"]
	var corner_pids := ["P1", "P2", "P3", "P4"]
	var gate_pids := ["P5", "P6", "P7", "P8"]
	for face_i in range(4):
		var seg_num := 1
		var side_len := CITADEL_MAX - CITADEL_MIN
		for s_off in range(side_len):
			var wgx := CITADEL_MIN
			var wgy := CITADEL_MIN
			if face_i == 0:
				wgx = CITADEL_MIN + s_off
				wgy = CITADEL_MIN
			elif face_i == 1:
				wgx = CITADEL_MAX
				wgy = CITADEL_MIN + s_off
			elif face_i == 2:
				wgx = CITADEL_MAX - s_off
				wgy = CITADEL_MAX
			else:
				wgx = CITADEL_MIN
				wgy = CITADEL_MAX - s_off
			var wpid := ""
			var wname := ""
			if s_off == 0:
				wpid = corner_pids[face_i]
				wname = "%s Corner" % face_names[face_i]
			elif is_gate_tile(wgx, wgy):
				wpid = gate_pids[face_i]
				wname = "%s Gate" % face_names[face_i]
			else:
				wname = "%s Wall %d" % [face_names[face_i], seg_num]
				seg_num += 1
			wall_specs.append([wgx, wgy, wpid, wname, face_i])

	walls.clear()
	_wall_grid_map.clear()
	gate_open_amount.clear()
	var basic_wall_cols := ["red", "yellow", "sky_blue"]
	for wi in range(wall_specs.size()):
		var sp_w: Array = wall_specs[wi]
		var wgx := int(sp_w[0])
		var wgy := int(sp_w[1])
		var wpid := String(sp_w[2])
		var wname := String(sp_w[3])
		var wface := int(sp_w[4])
		var wp := tile_center_world(wgx, wgy)
		var htan := Vector2(TILE_HW * 0.5, TILE_HH * 0.5) if (wface == 0 or wface == 2) else Vector2(-TILE_HW * 0.5, TILE_HH * 0.5)
		var wcol := String(basic_wall_cols[map_rng.randi_range(0, basic_wall_cols.size() - 1)])
		var is_g := is_gate_tile(wgx, wgy)
		var base_hp := 150.0 if is_g else 120.0
		if is_g:
			gate_open_amount["%d,%d" % [wgx, wgy]] = 1.0
		walls.append({
			"idx": wi,
			"gx": wgx,
			"gy": wgy,
			"face": wface,
			"plot_id": wpid,
			"name": wname,
			"color": wcol,
			"p0": wp - htan,
			"p1": wp + htan,
			"pos": wp,
			"base_max_hp": base_hp,
			"hp": base_hp,
			"max_hp": base_hp,
			"breached": false,
			"shield_hp": 0.0,
			"shield_timer": 0.0,
			"repair_in_progress": false,
			"repair_pct": 1.0,
			"repair_start_hp": base_hp,
			"repair_target_hp": base_hp,
		})
		_wall_grid_map["%d,%d" % [wgx, wgy]] = wi

	# 8 Combat Tower Plots mounted atop the 1-tile perimeter wall ring (4 corners + 4 cardinal gates)
	var t_coords := [
		["P1", tile_center_world(CITADEL_MIN, CITADEL_MIN), "L3"],
		["P2", tile_center_world(CITADEL_MAX, CITADEL_MIN), "L3"],
		["P3", tile_center_world(CITADEL_MAX, CITADEL_MAX), "L3"],
		["P4", tile_center_world(CITADEL_MIN, CITADEL_MAX), "L3"],
		["P5", tile_center_world(c, CITADEL_MIN), "L1"],
		["P6", tile_center_world(CITADEL_MAX, c), "L1"],
		["P7", tile_center_world(c, CITADEL_MAX), "L1"],
		["P8", tile_center_world(CITADEL_MIN, c), "L1"],
	]
	tower_plots.clear()
	for tc in t_coords:
		tower_plots.append({"id": tc[0], "pos": tc[1], "layer": tc[2], "tower": {}, "cd_timer": 0.0, "haste_timer": 0.0, "target_mode": "nearest"})

	# Inner Courtyard Barracks Plots (6 on 5x5 Citadel; 12 on 7x7 Citadel with clear cardinal corridors)
	var b_coords: Array = []
	if CITADEL_MAX - CITADEL_MIN >= 6:
		b_coords = [
			["B1", tile_center_world(c - 1, c - 1)],
			["B2", tile_center_world(c + 1, c - 1)],
			["B3", tile_center_world(c - 1, c + 1)],
			["B4", tile_center_world(c + 1, c + 1)],
			["B5", tile_center_world(c - 1, c - 2)],
			["B6", tile_center_world(c + 1, c - 2)],
			["B7", tile_center_world(c + 2, c - 2)],
			["B8", tile_center_world(c + 2, c - 1)],
			["B9", tile_center_world(c + 2, c + 1)],
			["B10", tile_center_world(c + 1, c + 2)],
			["B11", tile_center_world(c - 1, c + 2)],
			["B12", tile_center_world(c - 2, c + 1)],
		]
		collector_house_pos = tile_center_world(c - 2, c - 2)
	else:
		b_coords = [
			["B1", tile_center_world(6, 7)],
			["B2", tile_center_world(8, 7)],
			["B3", tile_center_world(6, 8)],
			["B4", tile_center_world(8, 8)],
			["B5", tile_center_world(7, 6)],
			["B6", tile_center_world(8, 6)],
		]
		collector_house_pos = tile_center_world(6, 6)
	barracks_plots.clear()
	for bc in b_coords:
		barracks_plots.append({"id": bc[0], "pos": bc[1], "barracks": {}, "rally_pos": Vector2.ZERO, "rally_custom": false, "target_mode": "nearest"})

	builder_house_pos = CITADEL_POS
	sync_builders_for_cycle(1)

	ari = {
		"name": "Ari",
		"pos": CITADEL_POS,
		"colors": ["red"],
		"cd": 1.05,
		"cd_timer": 0.0,
		"base_dmg": 14.0,
		"range": 420.0,
		"attack_anim": 0.0,
		"facing_x": 1.0,
	}
	nami = {
		"name": "Nami",
		"pos": tile_center_world(c, moat_max),
		"home_pos": tile_center_world(c, moat_max),
		"hp": 220.0,
		"max_hp": 220.0,
		"dmg": 18.0,
		"speed": 96.0,
		"cd": 0.85,
		"cd_timer": 0.0,
		"level": 1,
		"ko": false,
		"respawn_timer": 0.0,
		"shield_hp": 0.0,
		"shield_timer": 0.0,
		"attack_anim": 0.0,
		"walk_phase": 0.0,
		"facing_x": -1.0,
		"hit_flash": 0.0,
	}
	nami_rally_pos = tile_center_world(c, moat_max)
	nami_rally_custom = false
	outer_traps.clear()
	outer_barricades.clear()
	_build_citadel_flow()
	_ensure_outer_edge_paths()
	roll_upcoming_wave_dirs(1)

func _is_island_perimeter(gx: int, gy: int) -> bool:
	if gx == 0 or gx == GRID_N - 1 or gy == 0 or gy == GRID_N - 1:
		return String(grid_tiles[gy][gx]["terrain"]) != "VOID"
	if String(grid_tiles[gy][gx]["terrain"]) == "VOID":
		return false
	for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var nx: int = gx + d.x
		var ny: int = gy + d.y
		if nx >= 0 and nx < GRID_N and ny >= 0 and ny < GRID_N:
			if String(grid_tiles[ny][nx]["terrain"]) == "VOID":
				return true
	return false

func _ensure_outer_edge_paths() -> void:
	for _pass in range(16):
		var fixed_any := false
		for gy in range(GRID_N):
			if fixed_any:
				break
			for gx in range(GRID_N):
				if not _is_island_perimeter(gx, gy):
					continue
				if not is_tile_walkable(gx, gy, false, true):
					continue
				if _citadel_flow[gy][gx] != Vector2i(gx, gy):
					continue
				# March inward from isolated perimeter tile and bridge/clear first blocker, then immediately rebuild flow
				var cx := gx
				var cy := gy
				for _step in range(GRID_N):
					if cx == 7 and cy == 7:
						break
					var nx := cx
					var ny := cy
					if absf(7 - cx) >= absf(7 - cy):
						nx += 1 if 7 > cx else -1
					else:
						ny += 1 if 7 > cy else -1
					var nter := String(grid_tiles[ny][nx]["terrain"])
					if nter == "WATER":
						grid_tiles[ny][nx]["terrain"] = "BRIDGE"
						grid_tiles[ny][nx]["elev"] = 1
						fixed_any = true
						break
					elif nter == "RUINS" or nter == "VOID":
						grid_tiles[ny][nx]["terrain"] = "GRASS"
						grid_tiles[ny][nx]["elev"] = 1
						fixed_any = true
						break
					cx = nx
					cy = ny
					if _citadel_flow[cy][cx] != Vector2i(cx, cy):
						break
				if fixed_any:
					break
		if not fixed_any:
			break
		_build_citadel_flow()

func is_gate_tile(gx: int, gy: int) -> bool:
	var c := citadel_center_tile()
	return (gx == c and gy == CITADEL_MIN) or (gx == CITADEL_MAX and gy == c) or (gx == c and gy == CITADEL_MAX) or (gx == CITADEL_MIN and gy == c)

func is_gate_threatened(gx: int, gy: int) -> bool:
	if not wave_active or not is_gate_tile(gx, gy):
		return false
	var wi := get_wall_idx_at_grid(gx, gy)
	if wi >= 0 and wi < walls.size() and bool(walls[wi]["breached"]):
		return false
	var gate_grid := Vector2(float(gx) + 0.5, float(gy) + 0.5)
	for e in enemies:
		if float(e.get("hp", 0.0)) > 0.0:
			if world_to_grid(Vector2(e["pos"])).distance_to(gate_grid) <= GATE_ENEMY_LOCK_RADIUS_TILES:
				return true
	return false

func is_tile_walkable(gx: int, gy: int, can_swim: bool = false, allow_walls: bool = false) -> bool:
	if gx < 0 or gx >= GRID_N or gy < 0 or gy >= GRID_N:
		return false
	var ter := String(grid_tiles[gy][gx]["terrain"])
	if ter == "VOID" or ter == "RUINS":
		return false
	if ter == "WATER":
		return can_swim
	if ter == "CITADEL_WALL" and not allow_walls:
		if is_gate_tile(gx, gy):
			var wi_g := get_wall_idx_at_grid(gx, gy)
			if wi_g >= 0 and wi_g < walls.size() and bool(walls[wi_g]["breached"]):
				return true
			if is_gate_threatened(gx, gy):
				return false
			return true
		var wi := get_wall_idx_at_grid(gx, gy)
		if wi >= 0 and wi < walls.size():
			return bool(walls[wi]["breached"])
		return false
	return true

func _build_flow_grid(can_swim: bool) -> Array:
	var flow: Array = []
	for gy in range(GRID_N):
		var row: Array = []
		for gx in range(GRID_N):
			row.append(Vector2i(gx, gy))
		flow.append(row)
	var visited: Array = []
	for gy in range(GRID_N):
		var vr: Array = []
		vr.resize(GRID_N)
		vr.fill(false)
		visited.append(vr)
	var c := citadel_center_tile()
	var goal := Vector2i(c, c)
	visited[goal.y][goal.x] = true
	var q: Array[Vector2i] = [goal]
	var head := 0
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while head < q.size():
		var cur: Vector2i = q[head]
		head += 1
		for d: Vector2i in dirs:
			var nx: int = cur.x + d.x
			var ny: int = cur.y + d.y
			if is_tile_walkable(nx, ny, can_swim, true) and not bool(visited[ny][nx]):
				visited[ny][nx] = true
				flow[ny][nx] = cur
				q.append(Vector2i(nx, ny))
	return flow

func _build_citadel_flow() -> void:
	_citadel_flow = _build_flow_grid(false)
	_citadel_flow_aquatic = _build_flow_grid(true)

func _bfs_next_tile(start_g: Vector2i, goal_g: Vector2i, can_swim: bool = false, allow_walls: bool = false) -> Vector2i:
	if start_g == goal_g:
		return goal_g
	var visited: Array = []
	var parent: Array = []
	for gy in range(GRID_N):
		var vr: Array = []
		vr.resize(GRID_N)
		vr.fill(false)
		visited.append(vr)
		var pr: Array = []
		pr.resize(GRID_N)
		pr.fill(Vector2i(-1, -1))
		parent.append(pr)
	visited[start_g.y][start_g.x] = true
	var q: Array[Vector2i] = [start_g]
	var head := 0
	var found := false
	var best_g := start_g
	var best_d: int = absi(start_g.x - goal_g.x) + absi(start_g.y - goal_g.y)
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while head < q.size():
		var cur: Vector2i = q[head]
		head += 1
		if cur == goal_g:
			found = true
			break
		var cd: int = absi(cur.x - goal_g.x) + absi(cur.y - goal_g.y)
		if cd < best_d:
			best_d = cd
			best_g = cur
		for d: Vector2i in dirs:
			var nx: int = cur.x + d.x
			var ny: int = cur.y + d.y
			if is_tile_walkable(nx, ny, can_swim, allow_walls) and not bool(visited[ny][nx]):
				visited[ny][nx] = true
				parent[ny][nx] = cur
				q.append(Vector2i(nx, ny))
	var target_step := goal_g if found else best_g
	if target_step == start_g:
		return start_g
	var step := target_step
	while parent[step.y][step.x] != start_g and parent[step.y][step.x] != Vector2i(-1, -1):
		step = parent[step.y][step.x]
	return step

func _move_ground_towards(cur_pos: Vector2, target_pos: Vector2, max_step: float, to_citadel: bool = false, can_swim: bool = false) -> Vector2:
	var sg_v := world_to_grid(cur_pos)
	var gg_v := world_to_grid(target_pos)
	var sg := Vector2i(clampi(int(floor(sg_v.x)), 0, GRID_N - 1), clampi(int(floor(sg_v.y)), 0, GRID_N - 1))
	var gg := Vector2i(clampi(int(floor(gg_v.x)), 0, GRID_N - 1), clampi(int(floor(gg_v.y)), 0, GRID_N - 1))
	var allow_walls := to_citadel
	var dest := target_pos
	if sg != gg:
		var nxt: Vector2i = sg
		if to_citadel and _citadel_flow.size() == GRID_N:
			nxt = _citadel_flow_aquatic[sg.y][sg.x] if can_swim else _citadel_flow[sg.y][sg.x]
		else:
			nxt = _bfs_next_tile(sg, gg, can_swim, allow_walls)
		if nxt != sg and nxt != gg:
			dest = tile_center_world(nxt.x, nxt.y)
		elif nxt == sg:
			return cur_pos
	var d := cur_pos.distance_to(dest)
	if d <= 0.001:
		return cur_pos
	var cand := cur_pos + (dest - cur_pos) / d * minf(d, max_step)
	var cg_v := world_to_grid(cand)
	var cg := Vector2i(clampi(int(floor(cg_v.x)), 0, GRID_N - 1), clampi(int(floor(cg_v.y)), 0, GRID_N - 1))
	if not is_tile_walkable(cg.x, cg.y, can_swim, allow_walls):
		return cur_pos
	if not allow_walls and sg != cg:
		var mid_v := world_to_grid(cur_pos.lerp(cand, 0.5))
		var mg := Vector2i(clampi(int(floor(mid_v.x)), 0, GRID_N - 1), clampi(int(floor(mid_v.y)), 0, GRID_N - 1))
		if mg != sg and mg != cg and not is_tile_walkable(mg.x, mg.y, can_swim, false):
			return cur_pos
	return cand

func get_tower_plot(plot_id: String) -> Dictionary:
	for tp in tower_plots:
		if String(tp["id"]) == plot_id:
			return tp
	return {}

func get_barracks_plot(plot_id: String) -> Dictionary:
	for bp in barracks_plots:
		if String(bp["id"]) == plot_id:
			return bp
	return {}

func can_place_tower_on(plot_id: String) -> bool:
	var tp := get_tower_plot(plot_id)
	return not tp.is_empty() and tp["tower"].is_empty()

func can_place_barracks_on(plot_id: String) -> bool:
	var bp := get_barracks_plot(plot_id)
	return not bp.is_empty() and bp["barracks"].is_empty()

func get_wall_idx_at_grid(gx: int, gy: int) -> int:
	return int(_wall_grid_map.get("%d,%d" % [gx, gy], -1))

func get_wall_idx_for_plot(plot_id: String) -> int:
	for wi in range(walls.size()):
		if String(walls[wi].get("plot_id", "")) == plot_id:
			return wi
	return -1

func sync_wall_tower_bonus(plot_id: String) -> void:
	var wi := get_wall_idx_for_plot(plot_id)
	if wi < 0 or wi >= walls.size():
		return
	var w: Dictionary = walls[wi]
	var tp := get_tower_plot(plot_id)
	var has_tower: bool = (not tp.is_empty()) and (not Dictionary(tp["tower"]).is_empty())
	var base_max := float(w.get("base_max_hp", 120.0))
	var new_max := roundf(base_max * (1.25 if has_tower else 1.0))
	var old_max := float(w["max_hp"])
	w["max_hp"] = new_max
	if new_max > old_max and not bool(w["breached"]):
		w["hp"] = minf(new_max, float(w["hp"]) + (new_max - old_max))
	elif float(w["hp"]) > new_max:
		w["hp"] = new_max
	if bool(w.get("repair_in_progress", false)):
		w["repair_target_hp"] = new_max

func sync_builders_for_cycle(cycle_num: int) -> void:
	var target_cnt := maxi(1, cycle_num)
	while builders.size() < target_cnt:
		builders.append({
			"uid": _next_uid,
			"pos": CITADEL_POS,
			"home_pos": CITADEL_POS,
			"build_pos": CITADEL_POS,
			"build_timer": 0.0,
			"target_wall_idx": -1,
			"target_struct_id": "",
			"speed": 110.0,
			"work_rate": 0.24,
			"working": false,
			"facing_x": 1.0,
			"walk_phase": 0.0,
			"work_anim": 0.0,
		})
		_next_uid += 1

func dispatch_builder_for_construction(target_pos: Vector2) -> void:
	if builders.is_empty():
		return
	var chosen: Dictionary = {}
	for b in builders:
		if int(b.get("target_wall_idx", -1)) < 0 and float(b.get("build_timer", 0.0)) <= 0.0:
			chosen = b
			break
	if chosen.is_empty():
		if wave_active:
			return
		chosen = builders[0]
	chosen["build_pos"] = target_pos
	chosen["build_timer"] = 0.95

func place_tower(plot_id: String, tower_id: String, cost_paid: Dictionary) -> void:
	var tp := get_tower_plot(plot_id)
	if tp.is_empty():
		return
	var tdef: Dictionary = GameData.TOWERS.get(tower_id, {})
	tp["tower"] = {
		"tower_id": tower_id,
		"primary_color": String(tdef.get("color", "red")),
		"star": 1,
		"secondary_color": "",
		"resonance_stacks": 0,
		"fusion_track": "NONE",
		"prism_catalyst": "",
		"invested_colors": cost_paid.duplicate(true),
		"hp": 140.0,
		"max_hp": 140.0,
		"repair_in_progress": false,
		"repair_pct": 1.0,
		"repair_start_hp": 140.0,
		"repair_target_hp": 140.0,
	}
	sync_wall_tower_bonus(plot_id)
	dispatch_builder_for_construction(Vector2(tp["pos"]))

func place_barracks(plot_id: String, barracks_id: String, cost_paid: Dictionary) -> void:
	var bp := get_barracks_plot(plot_id)
	if bp.is_empty():
		return
	bp["barracks"] = {
		"barracks_id": barracks_id,
		"star": 0,
		"skills": [],
		"invested_colors": cost_paid.duplicate(true),
		"coat_color": "",
		"hp": 150.0,
		"max_hp": 150.0,
		"repair_in_progress": false,
		"repair_pct": 1.0,
		"repair_start_hp": 150.0,
		"repair_target_hp": 150.0,
	}
	bp["rally_pos"] = Vector2.ZERO
	bp["rally_custom"] = false
	bp["target_mode"] = "nearest"
	dispatch_builder_for_construction(Vector2(bp["pos"]))

func level_up_nami(new_level: int) -> void:
	nami["level"] = new_level
	nami["max_hp"] = 220.0 + float(new_level - 1) * 55.0
	nami["hp"] = nami["max_hp"]
	nami["dmg"] = 18.0 + float(new_level - 1) * 6.0

func mend_weakest_wall(pct: float) -> void:
	var best_w := {}
	var best_ratio := 99.0
	for w in walls:
		if not bool(w["breached"]):
			var r := float(w["hp"]) / maxf(1.0, float(w["max_hp"]))
			if r < best_ratio:
				best_ratio = r
				best_w = w
	if not best_w.is_empty():
		best_w["hp"] = minf(float(best_w["max_hp"]), float(best_w["hp"]) + float(best_w["max_hp"]) * pct)

func is_wall_breach_locked(seg_idx: int) -> bool:
	if seg_idx < 0 or seg_idx >= walls.size():
		return false
	var w: Dictionary = walls[seg_idx]
	if not bool(w["breached"]):
		return false
	var wpos: Vector2 = w["pos"]
	for e in enemies:
		if float(e["hp"]) > 0.0 and Vector2(e["pos"]).distance_to(wpos) <= BREACH_RADIUS:
			return true
	return false

func can_repair_wall(seg_idx: int) -> bool:
	if seg_idx < 0 or seg_idx >= walls.size():
		return false
	var w: Dictionary = walls[seg_idx]
	if bool(w["breached"]) and is_wall_breach_locked(seg_idx):
		return false
	if bool(w.get("repair_in_progress", false)):
		return false
	return float(w["hp"]) < float(w["max_hp"]) - 0.1

func repair_wall(seg_idx: int, pct: float) -> void:
	if not can_repair_wall(seg_idx):
		return
	var w: Dictionary = walls[seg_idx]
	w["breached"] = false
	w["repair_in_progress"] = false
	w["repair_pct"] = 1.0
	w["hp"] = minf(float(w["max_hp"]), float(w["hp"]) + float(w["max_hp"]) * pct)

func repair_wall_instant(seg_idx: int) -> void:
	if not can_repair_wall(seg_idx):
		return
	var w: Dictionary = walls[seg_idx]
	w["breached"] = false
	w["repair_in_progress"] = false
	w["repair_pct"] = 1.0
	w["hp"] = float(w["max_hp"])
	dispatch_builder_for_construction(Vector2(w["pos"]))

func start_wall_repair_combat(seg_idx: int) -> void:
	if not can_repair_wall(seg_idx):
		return
	var w: Dictionary = walls[seg_idx]
	w["repair_in_progress"] = true
	w["repair_start_hp"] = 0.0 if bool(w["breached"]) else float(w["hp"])
	w["repair_target_hp"] = float(w["max_hp"])
	w["repair_pct"] = 0.0

func get_structure_data(plot_id: String) -> Dictionary:
	var tp := get_tower_plot(plot_id)
	if not tp.is_empty() and not Dictionary(tp["tower"]).is_empty():
		return {"kind": "tower", "plot": tp, "data": tp["tower"], "pos": Vector2(tp["pos"])}
	var bp := get_barracks_plot(plot_id)
	if not bp.is_empty() and not Dictionary(bp["barracks"]).is_empty():
		return {"kind": "barracks", "plot": bp, "data": bp["barracks"], "pos": Vector2(bp["pos"])}
	return {}

func can_repair_structure(plot_id: String) -> bool:
	var sd := get_structure_data(plot_id)
	if sd.is_empty():
		return false
	var data: Dictionary = sd["data"]
	if bool(data.get("repair_in_progress", false)):
		return false
	return float(data.get("hp", 0.0)) < float(data.get("max_hp", 1.0)) - 0.1

func repair_structure_instant(plot_id: String) -> void:
	if not can_repair_structure(plot_id):
		return
	var sd := get_structure_data(plot_id)
	var data: Dictionary = sd["data"]
	data["repair_in_progress"] = false
	data["repair_pct"] = 1.0
	data["hp"] = float(data.get("max_hp", 140.0))
	dispatch_builder_for_construction(Vector2(sd["pos"]))

func start_structure_repair_combat(plot_id: String) -> void:
	if not can_repair_structure(plot_id):
		return
	var sd := get_structure_data(plot_id)
	var data: Dictionary = sd["data"]
	data["repair_in_progress"] = true
	data["repair_start_hp"] = float(data.get("hp", 0.0))
	data["repair_target_hp"] = float(data.get("max_hp", 140.0))
	data["repair_pct"] = 0.0

func complete_pending_repairs() -> void:
	for wi in range(walls.size()):
		var w: Dictionary = walls[wi]
		if bool(w.get("repair_in_progress", false)):
			w["breached"] = false
			w["repair_in_progress"] = false
			w["repair_pct"] = 1.0
			w["hp"] = float(w["max_hp"])
	for tp in tower_plots:
		var tw: Dictionary = tp["tower"]
		if not tw.is_empty() and bool(tw.get("repair_in_progress", false)):
			tw["repair_in_progress"] = false
			tw["repair_pct"] = 1.0
			tw["hp"] = float(tw.get("max_hp", 140.0))
	for bp in barracks_plots:
		var bd: Dictionary = bp["barracks"]
		if not bd.is_empty() and bool(bd.get("repair_in_progress", false)):
			bd["repair_in_progress"] = false
			bd["repair_pct"] = 1.0
			bd["hp"] = float(bd.get("max_hp", 150.0))
	for b in builders:
		b["working"] = false
		b["target_wall_idx"] = -1
		b["target_struct_id"] = ""
		b["build_timer"] = 0.0
		b["home_pos"] = CITADEL_POS
		b["pos"] = CITADEL_POS

func trigger_victory_color_bloom() -> void:
	_victory_blooming = true
	page_color_progress = maxf(0.01, page_color_progress)
	tile_color_dirty = true

func step_victory_bloom(delta: float) -> void:
	if _victory_blooming:
		page_color_progress = minf(1.0, page_color_progress + delta * 0.45)
		var c_b := float(citadel_center_tile())
		var bloom_r := page_color_progress * (grid_half() * 1.55)
		for gy in range(GRID_N):
			for gx in range(GRID_N):
				var tile: Dictionary = grid_tiles[gy][gx]
				var dist := Vector2(float(gx) - c_b, float(gy) - c_b).length()
				if dist <= bloom_r:
					var cur := float(tile.get("color_val", 0.0))
					if cur < 1.0:
						tile["color_val"] = minf(1.0, cur + delta * 1.8)
		tile_color_dirty = true

func restore_color_at_world(wpos: Vector2, amount: float, splash_neighbors: float = 0.0) -> void:
	if amount <= 0.0 and splash_neighbors <= 0.0:
		return
	var gv := world_to_grid(wpos)
	var cx := clampi(int(floor(gv.x)), 0, GRID_N - 1)
	var cy := clampi(int(floor(gv.y)), 0, GRID_N - 1)
	var center_t: Dictionary = grid_tiles[cy][cx]
	var ter := String(center_t["terrain"])
	if ter != "CITADEL" and ter != "CITADEL_WALL" and ter != "VOID":
		var prev := float(center_t.get("color_val", 0.0))
		var next_v := clampf(prev + amount, 0.0, 1.0)
		if next_v > prev:
			center_t["color_val"] = next_v
			tile_color_dirty = true
	if splash_neighbors > 0.0:
		for step_d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var nx: int = cx + step_d.x
			var ny: int = cy + step_d.y
			if nx < 0 or nx >= GRID_N or ny < 0 or ny >= GRID_N:
				continue
			var nt: Dictionary = grid_tiles[ny][nx]
			var nter := String(nt["terrain"])
			if nter != "CITADEL" and nter != "CITADEL_WALL" and nter != "VOID":
				var prev_n := float(nt.get("color_val", 0.0))
				var next_n := clampf(prev_n + splash_neighbors, 0.0, 1.0)
				if next_n > prev_n:
					nt["color_val"] = next_n
					tile_color_dirty = true

func drain_color_at_world(wpos: Vector2, amount: float, is_boss_or_special: bool = false) -> void:
	if _victory_blooming or amount <= 0.0:
		return
	var gv := world_to_grid(wpos)
	var cx := clampi(int(floor(gv.x)), 0, GRID_N - 1)
	var cy := clampi(int(floor(gv.y)), 0, GRID_N - 1)
	var tile: Dictionary = grid_tiles[cy][cx]
	var ter := String(tile["terrain"])
	if ter == "CITADEL" or ter == "CITADEL_WALL" or ter == "VOID":
		return
	if bool(tile.get("color_locked", false)):
		if not is_boss_or_special:
			return
		tile["color_locked"] = false
		tile["clean_waves"] = 0
		tile["paint_color"] = ""
		tile_color_dirty = true
	var prev := float(tile.get("color_val", 0.0))
	if prev > 0.0:
		tile["color_val"] = maxf(0.0, prev - amount)
		tile["drained_this_wave"] = true
		tile["clean_waves"] = 0
		tile_color_dirty = true

func on_wave_cleared_tile_hardening() -> void:
	for gy in range(GRID_N):
		for gx in range(GRID_N):
			var tile: Dictionary = grid_tiles[gy][gx]
			var ter := String(tile["terrain"])
			if ter == "CITADEL" or ter == "CITADEL_WALL" or ter == "VOID":
				continue
			if not bool(tile.get("color_locked", false)):
				if not bool(tile.get("drained_this_wave", false)) and float(tile.get("color_val", 0.0)) >= 0.85:
					var cw := int(tile.get("clean_waves", 0)) + 1
					tile["clean_waves"] = cw
					if cw >= 3:
						tile["color_locked"] = true
						tile["color_val"] = 1.0
						tile_color_dirty = true
				elif bool(tile.get("drained_this_wave", false)):
					tile["clean_waves"] = 0
			tile["drained_this_wave"] = false
	tile_color_dirty = true

func is_tile_colored_for_rally(gx: int, gy: int) -> bool:
	if gx < 0 or gx >= GRID_N or gy < 0 or gy >= GRID_N:
		return false
	var tile: Dictionary = grid_tiles[gy][gx]
	var ter := String(tile["terrain"])
	if ter == "VOID":
		return false
	if ter == "CITADEL" or ter == "CITADEL_WALL":
		return true
	if bool(tile.get("color_locked", false)):
		return true
	return float(tile.get("color_val", 0.0)) >= 0.25

func is_pos_colored_for_rally(wpos: Vector2) -> bool:
	var gv := world_to_grid(wpos)
	var gx := clampi(int(floor(gv.x)), 0, GRID_N - 1)
	var gy := clampi(int(floor(gv.y)), 0, GRID_N - 1)
	return is_tile_colored_for_rally(gx, gy)

func can_hard_color_tile(gx: int, gy: int, hard_mode: bool) -> bool:
	if gx < 0 or gx >= GRID_N or gy < 0 or gy >= GRID_N:
		return false
	var tile: Dictionary = grid_tiles[gy][gx]
	var ter := String(tile["terrain"])
	if ter == "VOID" or ter == "CITADEL" or ter == "CITADEL_WALL":
		return false
	if bool(tile.get("color_locked", false)):
		return false
	if not hard_mode:
		return true
	for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var nx := gx + d.x
		var ny := gy + d.y
		if is_tile_colored_for_rally(nx, ny):
			return true
	return false

func get_hard_color_common_cost(gx: int, gy: int, hard_mode: bool) -> int:
	if gx < 0 or gx >= GRID_N or gy < 0 or gy >= GRID_N:
		return 3
	var cv := float(grid_tiles[gy][gx].get("color_val", 0.0))
	if cv >= 0.70:
		return 1
	if cv >= 0.25:
		return 2
	return 4 if hard_mode else 3

func get_hard_color_brush_tiles(gx: int, gy: int, ink_color: String) -> Array[Vector2i]:
	var raw: Array[Vector2i] = []
	if ink_color == "prism":
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				raw.append(Vector2i(gx + dx, gy + dy))
	elif GameData.RARE_COLORS.has(ink_color):
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				raw.append(Vector2i(gx + dx, gy + dy))
	elif GameData.UNCOMMON_COLORS.has(ink_color):
		raw = [Vector2i(gx, gy), Vector2i(gx + 1, gy), Vector2i(gx - 1, gy), Vector2i(gx, gy + 1), Vector2i(gx, gy - 1)]
	else:
		raw = [Vector2i(gx, gy)]
	var out: Array[Vector2i] = []
	for pt in raw:
		if pt.x < 0 or pt.x >= GRID_N or pt.y < 0 or pt.y >= GRID_N:
			continue
		var tile: Dictionary = grid_tiles[pt.y][pt.x]
		var ter := String(tile["terrain"])
		if ter == "VOID" or ter == "CITADEL" or ter == "CITADEL_WALL":
			continue
		if bool(tile.get("color_locked", false)):
			continue
		out.append(pt)
	return out

func apply_hard_color_tiles(tiles: Array[Vector2i], ink_color: String) -> int:
	var count := 0
	for pt in tiles:
		if pt.x < 0 or pt.x >= GRID_N or pt.y < 0 or pt.y >= GRID_N:
			continue
		var tile: Dictionary = grid_tiles[pt.y][pt.x]
		var ter := String(tile["terrain"])
		if ter == "VOID" or ter == "CITADEL" or ter == "CITADEL_WALL":
			continue
		tile["color_val"] = 1.0
		tile["color_locked"] = true
		tile["clean_waves"] = 3
		tile["drained_this_wave"] = false
		tile["paint_color"] = ink_color
		count += 1
	if count > 0:
		tile_color_dirty = true
	return count

func get_hard_colored_ratio() -> float:
	var locked := 0
	var count := 0
	for gy in range(GRID_N):
		for gx in range(GRID_N):
			var tile: Dictionary = grid_tiles[gy][gx]
			var ter := String(tile["terrain"])
			if ter != "CITADEL" and ter != "CITADEL_WALL" and ter != "VOID":
				count += 1
				if bool(tile.get("color_locked", false)):
					locked += 1
	return (float(locked) / float(count)) if count > 0 else 0.0

func _tile_dir_edge(px: int, py: int) -> String:
	var c := citadel_center_tile()
	var dx := px - c
	var dy := py - c
	if absf(float(dy)) >= absf(float(dx)):
		return "N" if dy < 0 else "S"
	return "W" if dx < 0 else "E"

func roll_upcoming_wave_dirs(next_wave: int) -> void:
	var all_dirs: Array[String] = ["N", "E", "S", "W"]
	is_grand_tide_wave = is_grand_beast_tide(next_wave)
	if next_wave >= 30:
		upcoming_wave_dirs = all_dirs.duplicate()
		return
	var base_cnt := 1 if next_wave <= 10 else (2 if next_wave <= 20 else 3)
	var dir_cnt := mini(4, base_cnt + (1 if is_grand_tide_wave else 0))
	var pool: Array[String] = all_dirs.duplicate()
	for i in range(pool.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp := pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	upcoming_wave_dirs.clear()
	for i in range(dir_cnt):
		upcoming_wave_dirs.append(pool[i])

func toggle_target_mode(plot_id: String) -> String:
	var tp := get_tower_plot(plot_id)
	if not tp.is_empty():
		var nxt := "threat" if String(tp.get("target_mode", "nearest")) == "nearest" else "nearest"
		tp["target_mode"] = nxt
		return nxt
	var bp := get_barracks_plot(plot_id)
	if not bp.is_empty():
		var nxt_b := "threat" if String(bp.get("target_mode", "nearest")) == "nearest" else "nearest"
		bp["target_mode"] = nxt_b
		for s in soldiers:
			if String(s.get("plot_id", "")) == plot_id:
				s["target_mode"] = nxt_b
		return nxt_b
	return ""

func set_barracks_rally(plot_id: String, wpos: Vector2) -> bool:
	var bp := get_barracks_plot(plot_id)
	if bp.is_empty() or Dictionary(bp["barracks"]).is_empty():
		return false
	if not is_pos_colored_for_rally(wpos):
		return false
	var gv := world_to_grid(wpos)
	var gx := clampi(int(floor(gv.x)), 0, GRID_N - 1)
	var gy := clampi(int(floor(gv.y)), 0, GRID_N - 1)
	if not is_tile_walkable(gx, gy, false):
		return false
	bp["rally_pos"] = wpos
	bp["rally_custom"] = true
	for s in soldiers:
		if String(s.get("plot_id", "")) == plot_id:
			s["home_pos"] = wpos
			s["rally_custom"] = true
	effects.append({"kind": "ring", "pos": wpos, "radius": 24.0, "color": Color("#22c55e"), "timer": 0.35, "max_timer": 0.35})
	return true

func set_nami_rally(wpos: Vector2) -> bool:
	if not is_pos_colored_for_rally(wpos):
		return false
	var gv := world_to_grid(wpos)
	var gx := clampi(int(floor(gv.x)), 0, GRID_N - 1)
	var gy := clampi(int(floor(gv.y)), 0, GRID_N - 1)
	if not is_tile_walkable(gx, gy, false):
		return false
	nami_rally_pos = wpos
	nami_rally_custom = true
	nami["home_pos"] = wpos
	effects.append({"kind": "ring", "pos": wpos, "radius": 24.0, "color": Color("#f43f5e"), "timer": 0.35, "max_timer": 0.35})
	return true

func get_barracks_unit_count(plot_id: String) -> int:
	var bp := get_barracks_plot(plot_id)
	if bp.is_empty() or Dictionary(bp["barracks"]).is_empty():
		return 1
	var bd: Dictionary = bp["barracks"]
	var bdef: Dictionary = GameData.BARRACKS.get(String(bd.get("barracks_id", "")), {})
	var counts: Array = bdef.get("unit_counts", [1])
	var st := clampi(int(bd.get("star", 0)), 0, counts.size() - 1)
	return maxi(1, int(counts[st]))

func apply_barracks_coat(plot_id: String, color_id: String) -> void:
	var bp := get_barracks_plot(plot_id)
	if bp.is_empty() or Dictionary(bp["barracks"]).is_empty():
		return
	var bd: Dictionary = bp["barracks"]
	bd["coat_color"] = color_id
	for s in soldiers:
		if String(s.get("plot_id", "")) == plot_id and float(s.get("hp", 0.0)) > 0.0:
			s["coat_color"] = color_id
			s["color_integrity"] = 100.0
			_apply_soldier_veterancy_and_coat(s)
			if color_id == "white":
				s["shield_hp"] = float(s["max_hp"]) * 0.15
				s["shield_timer"] = 20.0

func clear_all_barracks_coats() -> void:
	for bp in barracks_plots:
		var bd: Dictionary = bp["barracks"]
		if not bd.is_empty():
			bd["coat_color"] = ""
	for s in soldiers:
		s["coat_color"] = ""
		_apply_soldier_veterancy_and_coat(s)

func can_place_outer_defense(gx: int, gy: int, kind: String) -> bool:
	if gx < 0 or gx >= GRID_N or gy < 0 or gy >= GRID_N:
		return false
	var tile: Dictionary = grid_tiles[gy][gx]
	var ter := String(tile["terrain"])
	if ter == "CITADEL" or ter == "CITADEL_WALL" or ter == "VOID" or ter == "RUINS" or ter == "WATER" or ter == "MOAT":
		return false
	# Replace-only rule: allow replacing an existing trap/barricade on the same tile!
	var already_here := false
	for tr in outer_traps:
		if int(tr["gx"]) == gx and int(tr["gy"]) == gy:
			already_here = true
			break
	if not already_here:
		for bar in outer_barricades:
			if int(bar["gx"]) == gx and int(bar["gy"]) == gy:
				already_here = true
				break
	if kind == "barricade":
		return already_here or outer_barricades.size() < get_max_outer_barricades()
	if kind in ["trap", "trap_net", "trap_spike", "trap_oil"]:
		return already_here or outer_traps.size() < get_max_outer_traps()
	return false

func _clear_outer_at(gx: int, gy: int) -> bool:
	var replaced := false
	var kept_t: Array = []
	for tr in outer_traps:
		if int(tr["gx"]) == gx and int(tr["gy"]) == gy:
			replaced = true
		else:
			kept_t.append(tr)
	outer_traps = kept_t
	var kept_b: Array = []
	for bar in outer_barricades:
		if int(bar["gx"]) == gx and int(bar["gy"]) == gy:
			replaced = true
		else:
			kept_b.append(bar)
	outer_barricades = kept_b
	return replaced

func place_outer_trap(gx: int, gy: int, color_id: String, trap_kind: String = "trap_spike") -> bool:
	var resolved_kind := "trap_spike" if trap_kind == "trap" else trap_kind
	if not (resolved_kind in ["trap_net", "trap_spike", "trap_oil"]):
		resolved_kind = "trap_spike"
	if not can_place_outer_defense(gx, gy, resolved_kind):
		return false
	var was_replaced := _clear_outer_at(gx, gy)
	var wpos := tile_center_world(gx, gy)
	var max_hp := 120.0 if resolved_kind == "trap_spike" else 100.0
	outer_traps.append({
		"uid": _next_uid,
		"gx": gx,
		"gy": gy,
		"pos": wpos,
		"kind": resolved_kind,
		"color": color_id,
		"hp": max_hp,
		"max_hp": max_hp,
		"charges": 5 if resolved_kind == "trap_net" else 0,
		"max_charges": 5 if resolved_kind == "trap_net" else 0,
		"tick_cd": 0.0,
		"flash": 0.30,
	})
	_next_uid += 1
	var tc := GameData.get_color_hex(color_id)
	var tag := "NET!" if resolved_kind == "trap_net" else ("OIL!" if resolved_kind == "trap_oil" else "SPIKE!")
	if was_replaced:
		tag = "REPLACED!"
	effects.append({"kind": "ring", "pos": wpos, "radius": 26.0, "color": tc, "timer": 0.35, "max_timer": 0.35})
	effects.append({"kind": "dmg_num", "pos": wpos + Vector2(0.0, -18.0), "text": tag, "color": tc, "timer": 0.55, "max_timer": 0.55})
	return true

func place_outer_barricade(gx: int, gy: int, color_id: String) -> bool:
	if not can_place_outer_defense(gx, gy, "barricade"):
		return false
	var was_replaced := _clear_outer_at(gx, gy)
	var wpos := tile_center_world(gx, gy)
	outer_barricades.append({
		"uid": _next_uid,
		"gx": gx,
		"gy": gy,
		"pos": wpos,
		"color": color_id,
		"hp": 220.0,
		"max_hp": 220.0,
		"hit_flash": 0.25,
	})
	_next_uid += 1
	var bc := GameData.get_color_hex(color_id)
	effects.append({"kind": "ring", "pos": wpos, "radius": 28.0, "color": bc, "timer": 0.35, "max_timer": 0.35})
	effects.append({"kind": "dmg_num", "pos": wpos + Vector2(0.0, -20.0), "text": "REPLACED!" if was_replaced else "WALL!", "color": bc, "timer": 0.55, "max_timer": 0.55})
	return true

func _step_outer_traps(delta: float) -> void:
	for bar in outer_barricades:
		bar["hit_flash"] = maxf(0.0, float(bar.get("hit_flash", 0.0)) - delta)
	if outer_traps.is_empty():
		return
	var kept: Array = []
	for tr in outer_traps:
		tr["flash"] = maxf(0.0, float(tr.get("flash", 0.0)) - delta)
		tr["tick_cd"] = maxf(0.0, float(tr.get("tick_cd", 0.0)) - delta)
		var tpos: Vector2 = tr["pos"]
		var tcol := String(tr["color"])
		var tkind := String(tr.get("kind", "trap_spike"))
		var hp := float(tr["hp"])
		var tc := GameData.get_color_hex(tcol)

		if tkind == "trap_net":
			# Net Trap catches BOTH ground AND flying enemies, rooting & grounding flyers!
			var caught: Array = []
			for e in enemies:
				if float(e["hp"]) <= 0.0:
					continue
				if Vector2(e["pos"]).distance_to(tpos) <= 38.0:
					caught.append(e)
			if not caught.is_empty() and float(tr["tick_cd"]) <= 0.0:
				tr["tick_cd"] = 1.6
				tr["flash"] = 0.45
				var ch_left := maxi(0, int(tr.get("charges", 5)) - 1)
				tr["charges"] = ch_left
				hp = float(tr["max_hp"]) * (float(ch_left) / float(maxi(1, int(tr.get("max_charges", 5)))))
				for e in caught:
					e["root_timer"] = maxf(float(e.get("root_timer", 0.0)), 2.6)
					if bool(e.get("flying", false)):
						e["grounded_timer"] = maxf(float(e.get("grounded_timer", 0.0)), 3.5)
				effects.append({"kind": "ring", "pos": tpos, "radius": 34.0, "color": tc, "timer": 0.40, "max_timer": 0.40})
				effects.append({"kind": "dmg_num", "pos": tpos + Vector2(0.0, -22.0), "text": "NETTED!", "color": Color("#fde047"), "timer": 0.60, "max_timer": 0.60})
		elif tkind == "trap_oil":
			# Oil & Fire Trap: heavy -45% slow; erupts & spreads fire on >=3 enemies or nearby burning tile
			var inside_o: Array = []
			for e in enemies:
				if float(e["hp"]) <= 0.0:
					continue
				var is_eff_fly := bool(e.get("flying", false)) and float(e.get("grounded_timer", 0.0)) <= 0.0
				if is_eff_fly:
					continue
				if Vector2(e["pos"]).distance_to(tpos) <= 36.0:
					inside_o.append(e)
					e["slow_pct"] = maxf(float(e["slow_pct"]), 0.45)
					e["slow_timer"] = maxf(float(e["slow_timer"]), 0.55)
			var tgx := int(tr["gx"])
			var tgy := int(tr["gy"])
			var near_fire := burning_tiles.has("%d,%d" % [tgx, tgy])
			if not near_fire:
				for d_f: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					if burning_tiles.has("%d,%d" % [tgx + d_f.x, tgy + d_f.y]):
						near_fire = true
						break
			if (inside_o.size() >= 3 or (not inside_o.is_empty() and near_fire)) and float(tr["tick_cd"]) <= 0.0:
				tr["tick_cd"] = 0.85
				tr["flash"] = 0.45
				hp -= 34.0
				burning_tiles["%d,%d" % [tgx, tgy]] = 5.5
				tile_color_dirty = true
				_ignite_flammable_near(tpos)
				for e in inside_o:
					_damage_enemy(e, 28.0, true, "trap", null, "orange")
				effects.append({"kind": "splash", "pos": tpos, "color": Color("#f97316"), "radius": 38.0, "timer": 0.35, "max_timer": 0.35})
				effects.append({"kind": "dmg_num", "pos": tpos + Vector2(0.0, -22.0), "text": "IGNITE!", "color": Color("#fb923c"), "timer": 0.65, "max_timer": 0.65})
		else:
			# Spike Trap: rapid AoE damage + armor shred against dense ground/grounded swarms
			var inside: Array = []
			for e in enemies:
				if float(e["hp"]) <= 0.0:
					continue
				var is_eff_fly_s := bool(e.get("flying", false)) and float(e.get("grounded_timer", 0.0)) <= 0.0
				if is_eff_fly_s:
					continue
				if Vector2(e["pos"]).distance_to(tpos) <= 34.0:
					inside.append(e)
					e["armor_shred"] = maxf(float(e["armor_shred"]), 0.25)
					e["shred_timer"] = maxf(float(e["shred_timer"]), 0.60)
			if not inside.is_empty() and float(tr["tick_cd"]) <= 0.0:
				var tick_dt := 0.35
				tr["tick_cd"] = tick_dt
				tr["flash"] = 0.25
				for e in inside:
					hp -= 8.0 * tick_dt
					var sw_mult := 1.35 if bool(e.get("is_swarm", false)) else 1.0
					_damage_enemy(e, 22.0 * tick_dt * sw_mult, false, "trap", null, tcol)
				effects.append({"kind": "splash", "pos": tpos, "color": tc, "radius": 18.0, "timer": 0.22, "max_timer": 0.22})
				effects.append({"kind": "ring", "pos": tpos, "radius": 26.0, "color": tc, "timer": 0.22, "max_timer": 0.22})

		tr["hp"] = hp
		if hp > 0.0:
			kept.append(tr)
		else:
			effects.append({"kind": "poof", "pos": tpos, "color": Color("#94a3b8"), "radius": 18.0, "timer": 0.32, "max_timer": 0.32})
	outer_traps = kept

func _find_blocking_barricade(ep: Vector2) -> Dictionary:
	var best := {}
	var best_d := 32.0
	for bar in outer_barricades:
		if float(bar["hp"]) <= 0.0:
			continue
		var d := ep.distance_to(Vector2(bar["pos"]))
		if d <= best_d:
			best_d = d
			best = bar
	return best

func _damage_barricade(bar: Dictionary, dmg: float) -> void:
	bar["hp"] = maxf(0.0, float(bar["hp"]) - dmg)
	bar["hit_flash"] = 0.18
	effects.append({"kind": "splash", "pos": Vector2(bar["pos"]), "color": Color("#f59e0b"), "radius": 14.0, "timer": 0.20, "max_timer": 0.20})
	effects.append({"kind": "dmg_num", "pos": Vector2(bar["pos"]) + Vector2(0.0, -16.0), "text": "-%d" % int(round(dmg)), "color": Color("#fbbf24"), "timer": 0.45, "max_timer": 0.45})
	if float(bar["hp"]) <= 0.0:
		effects.append({"kind": "poof", "pos": Vector2(bar["pos"]), "color": Color("#78716c"), "radius": 22.0, "timer": 0.38, "max_timer": 0.38})
		outer_barricades.erase(bar)

func _apply_soldier_veterancy_and_coat(s: Dictionary) -> void:
	var pid := String(s.get("plot_id", ""))
	var bp_ref := get_barracks_plot(pid)
	var b_star := 0
	if not bp_ref.is_empty() and not Dictionary(bp_ref["barracks"]).is_empty():
		b_star = int(Dictionary(bp_ref["barracks"]).get("star", 0))
	var v_star := clampi(int(s.get("vet_star", 0)), 0, 5)
	var vb: Dictionary = GameData.VETERAN_BONUSES.get(v_star, GameData.VETERAN_BONUSES[0])
	var coat := String(s.get("coat_color", ""))

	var base_hp := float(s.get("base_hp", s.get("max_hp", 80.0)))
	var base_dmg := float(s.get("base_dmg", s.get("dmg", 10.0)))
	var base_cd := float(s.get("base_cd", 1.0))
	var base_spd := float(s.get("base_speed", s.get("speed", 68.0)))

	var hp_mult := (1.0 + 0.25 * float(b_star)) * float(vb["hp_mult"])
	var dmg_mult := (1.0 + 0.20 * float(b_star)) * float(vb["dmg_mult"])
	var aspd_mult := float(vb["aspd_mult"])
	var spd_mult := float(vb["speed_mult"])

	if coat == "red":
		dmg_mult *= 1.10
	elif coat == "yellow":
		aspd_mult *= 1.10
	elif GameData.UNCOMMON_COLORS.has(coat):
		hp_mult *= 1.15
		if coat == "purple":
			aspd_mult *= 1.12
	elif GameData.RARE_COLORS.has(coat):
		dmg_mult *= 1.20
	elif coat == "prism":
		dmg_mult *= 1.25
		aspd_mult *= 1.25

	var old_max := maxf(1.0, float(s.get("max_hp", base_hp)))
	var hp_ratio := clampf(float(s.get("hp", old_max)) / old_max, 0.0, 1.0)
	s["max_hp"] = base_hp * hp_mult
	s["hp"] = minf(float(s["max_hp"]), float(s["max_hp"]) * hp_ratio) if hp_ratio > 0.0 else 0.0
	s["dmg"] = base_dmg * dmg_mult
	s["cd"] = base_cd / maxf(0.1, aspd_mult)
	s["speed"] = base_spd * spd_mult
	s["vet_range_mult"] = float(vb["range_mult"])
	s["vet_regen_pct"] = float(vb["regen_pct"]) + (0.02 if coat == "green" else 0.0)
	s["vet_color_resist"] = float(vb["color_resist"])
	s["vet_recolor_hit"] = bool(vb["recolor_hit"])

func _award_soldier_kill(s: Dictionary, amount: int = 1) -> void:
	if s.is_empty() or float(s.get("hp", 0.0)) <= 0.0:
		return
	var next_k := int(s.get("vet_kills", 0)) + amount
	s["vet_kills"] = next_k
	var old_star := int(s.get("vet_star", 0))
	var new_star := old_star
	for st in range(1, GameData.VETERAN_KILL_THRESHOLDS.size()):
		if next_k >= int(GameData.VETERAN_KILL_THRESHOLDS[st]):
			new_star = st
	if new_star > old_star:
		s["vet_star"] = new_star
		_apply_soldier_veterancy_and_coat(s)
		s["hp"] = s["max_hp"]
		effects.append({
			"kind": "dmg_num",
			"pos": Vector2(s["pos"]) + Vector2(0.0, -26.0),
			"text": "★%d!" % new_star,
			"color": Color("#facc15"),
			"timer": 0.72,
			"max_timer": 0.72,
		})

func _convert_soldier_to_enemy(s: Dictionary) -> void:
	if bool(s.get("converted", false)):
		return
	s["converted"] = true
	s["hp"] = 0.0
	var cpos := Vector2(s["pos"])
	var edef: Dictionary = GameData.ENEMIES["corrupted_soldier"]
	var wf := float(wave - 1)
	var scale := 1.0 + wf * 0.12 + wf * wf * 0.008
	enemies.append({
		"uid": _next_uid,
		"kind": "corrupted_soldier",
		"pos": cpos,
		"hp": float(edef["hp"]) * scale,
		"max_hp": float(edef["hp"]) * scale,
		"armor": float(edef["armor"]),
		"armor_shred": 0.0,
		"shred_timer": 0.0,
		"slow_pct": 0.0,
		"slow_timer": 0.0,
		"freeze_timer": 0.0,
		"stun_timer": 0.0,
		"root_timer": 0.0,
		"grounded_timer": 0.0,
		"is_swarm": false,
		"shocked_timer": 0.0,
		"shocked_dmg": 0.0,
		"shocked_explosive": false,
		"marked_timer": 0.0,
		"color_amp": 0.0,
		"speed": float(edef["speed"]),
		"dmg": float(edef["dmg"]) * (1.0 + wf * 0.08),
		"cd_timer": 0.65,
		"flying": false,
		"aquatic": false,
		"ranged": false,
		"is_thief": false,
		"stolen_color": "",
		"bw_chance": float(edef["bw_chance"]),
		"bw_qty": int(edef["bw_qty"]),
		"radius": float(edef["radius"]),
		"walk_phase": 0.0,
		"facing_x": 1.0,
		"attack_anim": 0.0,
		"hit_flash": 0.0,
	})
	_next_uid += 1
	effects.append({"kind": "poof", "pos": cpos, "radius": 20.0, "color": Color("#09090b"), "timer": 0.40, "max_timer": 0.40})
	effects.append({"kind": "dmg_num", "pos": cpos + Vector2(0.0, -24.0), "text": "CORRUPTED!", "color": Color("#09090b"), "timer": 0.78, "max_timer": 0.78})

func get_restored_color_ratio() -> float:
	if _victory_blooming and page_color_progress >= 0.99:
		return 1.0
	var total := 0.0
	var count := 0
	for gy in range(GRID_N):
		for gx in range(GRID_N):
			var tile: Dictionary = grid_tiles[gy][gx]
			var ter := String(tile["terrain"])
			if ter != "CITADEL" and ter != "CITADEL_WALL" and ter != "VOID":
				total += float(tile.get("color_val", 0.0))
				count += 1
	return (total / float(count)) if count > 0 else 0.0

func setup_wave(wave_num: int, wave_buffs: Dictionary, ari_colors: Array[String], relics: Array[String], tax_cycle: int) -> void:
	wave = wave_num
	wave_active = true
	wave_cleared = false
	wave_elapsed = 0.0
	_wave_buffs = wave_buffs.duplicate(true)
	_relics = relics.duplicate()
	_r16_drops_this_wave = 0
	_r23_cd = 0.0
	bw_earned_wave = 0
	black_earned_wave = 0
	white_earned_wave = 0
	black_pending_credit = 0
	white_pending_credit = 0
	burning_tiles.clear()
	for gy in range(GRID_N):
		for gx in range(GRID_N):
			grid_tiles[gy][gx]["burned_clear"] = false
	tile_color_dirty = true
	recovered_pigments_wave.clear()
	city_dmg_accum = 0
	_reset_wave_stats()
	projectiles.clear()
	zones.clear()
	effects.clear()
	dropped_pigments.clear()
	enemies.clear()
	spawn_queue.clear()

	# Ari loads colors from PREP spin
	ari["colors"] = ari_colors.duplicate() if not ari_colors.is_empty() else ["red"]
	ari["cd_timer"] = 0.0

	# Nami heals full & upgrades stats
	level_up_nami(tax_cycle)
	nami["ko"] = false
	nami["respawn_timer"] = 0.0
	if nami_rally_custom:
		nami["home_pos"] = nami_rally_pos
	nami["pos"] = nami["home_pos"]
	var r16_spd := 1.25 if _relics.has("r16") else 1.0
	nami["speed"] = 96.0 * r16_spd
	nami["cd"] = 0.85 / (1.15 if _relics.has("r16") else 1.0)

	# Wall start-of-wave shields
	var shield_pct := float(_wave_buffs.get("wall_shield_pct", 0.0))
	if shield_pct > 0.0:
		for w in walls:
			if not bool(w["breached"]):
				w["shield_hp"] = float(w["max_hp"]) * shield_pct
				w["shield_timer"] = 10.0

	# Roller front gate slow zone
	if bool(_wave_buffs.get("roller_slow", false)):
		zones.append({"pos": Vector2(V_S.x, V_S.y + 30.0), "radius": 95.0, "timer": 45.0, "max_timer": 45.0, "slow": 0.20, "dps": 0.0, "color": Color("#e11d48"), "freeze_on_end": false})

	# Spawn / top-up Barracks soldiers (preserve survivors)
	_spawn_barracks_units()

	# Spawn Collectors (1 base, 2 with R05)
	collectors.clear()
	var col_cnt := 2 if _relics.has("r05") else 1
	for i in range(col_cnt):
		collectors.append({
			"uid": _next_uid,
			"pos": collector_house_pos + Vector2(float(i) * 6.0, 0.0),
			"carrying": "",
			"target_uid": -1,
			"speed": 95.0 * (1.15 if _relics.has("r05") else 1.0) * (1.0 + float(_wave_buffs.get("collector_speed", 0.0))),
		})
		_next_uid += 1

	# Sync Castle Builders (1 in Cycle 1, +1 per cleared Cycle)
	sync_builders_for_cycle(tax_cycle)

	# Build 30-wave enemy spawn queue
	_build_wave_spawns(wave_num)

func get_barracks_type_plots(barracks_id: String) -> Array[String]:
	var out: Array[String] = []
	for bp in barracks_plots:
		var bd: Dictionary = bp["barracks"]
		if not bd.is_empty() and String(bd.get("barracks_id", "")) == barracks_id:
			out.append(String(bp["id"]))
	return out

func get_barracks_type_cap(barracks_id: String) -> int:
	var cap := 0
	var bdef: Dictionary = GameData.BARRACKS.get(barracks_id, {})
	var base_cap := int(bdef.get("pop_cap_base", 4))
	for bp in barracks_plots:
		var bd: Dictionary = bp["barracks"]
		if not bd.is_empty() and String(bd.get("barracks_id", "")) == barracks_id:
			cap += base_cap + int(bd.get("star", 0))
	return cap

func get_barracks_type_count(barracks_id: String) -> int:
	var cnt := 0
	for s in soldiers:
		if float(s.get("hp", 0.0)) > 0.0 and String(s.get("barracks_id", "")) == barracks_id:
			cnt += 1
	return cnt

func get_barracks_type_avg_star(barracks_id: String) -> float:
	var total := 0.0
	var cnt := 0
	for s in soldiers:
		if float(s.get("hp", 0.0)) > 0.0 and String(s.get("barracks_id", "")) == barracks_id:
			total += float(s.get("vet_star", 0))
			cnt += 1
	return (total / float(cnt)) if cnt > 0 else 0.0

func set_barracks_type_rally(barracks_id: String, wpos: Vector2) -> bool:
	var plot_ids := get_barracks_type_plots(barracks_id)
	if plot_ids.is_empty():
		return false
	if not is_pos_colored_for_rally(wpos):
		return false
	var gv := world_to_grid(wpos)
	var gx := clampi(int(floor(gv.x)), 0, GRID_N - 1)
	var gy := clampi(int(floor(gv.y)), 0, GRID_N - 1)
	if not is_tile_walkable(gx, gy, false):
		return false
	for pid in plot_ids:
		var bp := get_barracks_plot(pid)
		if not bp.is_empty():
			bp["rally_pos"] = wpos
			bp["rally_custom"] = true
	for s in soldiers:
		if float(s.get("hp", 0.0)) > 0.0 and String(s.get("barracks_id", "")) == barracks_id:
			s["home_pos"] = wpos
			s["rally_custom"] = true
	effects.append({"kind": "ring", "pos": wpos, "radius": 28.0, "color": Color("#22c55e"), "timer": 0.40, "max_timer": 0.40})
	return true

func recruit_soldier_from_barracks(barracks_id: String) -> Dictionary:
	var plot_ids := get_barracks_type_plots(barracks_id)
	if plot_ids.is_empty():
		return {}
	if get_barracks_type_count(barracks_id) >= get_barracks_type_cap(barracks_id):
		return {}
	# Pick the built plot with fewest alive soldiers for even rally distribution
	var chosen_pid := plot_ids[0]
	var min_alive := 9999
	for pid in plot_ids:
		var c_p := 0
		for s in soldiers:
			if float(s.get("hp", 0.0)) > 0.0 and String(s.get("plot_id", "")) == pid:
				c_p += 1
		if c_p < min_alive:
			min_alive = c_p
			chosen_pid = pid
	var bp := get_barracks_plot(chosen_pid)
	if bp.is_empty() or Dictionary(bp["barracks"]).is_empty():
		return {}
	var b_data: Dictionary = bp["barracks"]
	var bdef: Dictionary = GameData.BARRACKS[barracks_id]
	var b_coat := String(b_data.get("coat_color", ""))
	var is_rc := bool(bp.get("rally_custom", false))
	var c_gt := citadel_center_tile()
	var spawn_anchor := Vector2(bp["pos"]) + Vector2(_rng.randf_range(-14.0, 14.0), _rng.randf_range(-10.0, 10.0))
	var home_anchor := tile_center_world(c_gt, CITADEL_MAX + 1) + Vector2(_rng.randf_range(-12.0, 12.0), _rng.randf_range(-10.0, 10.0))
	if is_rc:
		home_anchor = Vector2(bp["rally_pos"]) + Vector2(_rng.randf_range(-10.0, 10.0), _rng.randf_range(-10.0, 10.0))
	elif String(bdef["role"]) == "ranged_hunter" or String(bdef["role"]) == "mage":
		home_anchor = Vector2(bp["pos"]) + Vector2(_rng.randf_range(-16.0, 16.0), _rng.randf_range(-14.0, 14.0))
	var new_s := {
		"uid": _next_uid,
		"plot_id": chosen_pid,
		"barracks_id": barracks_id,
		"role": String(bdef["role"]),
		"skills": b_data.get("skills", []).duplicate(),
		"pos": spawn_anchor,
		"home_pos": home_anchor,
		"rally_custom": is_rc,
		"target_mode": String(bp.get("target_mode", "nearest")),
		"base_hp": float(bdef["unit_hp"]),
		"base_dmg": float(bdef["unit_dmg"]),
		"base_cd": 1.0,
		"base_speed": float(bdef["unit_speed"]),
		"hp": float(bdef["unit_hp"]),
		"max_hp": float(bdef["unit_hp"]),
		"dmg": float(bdef["unit_dmg"]),
		"speed": float(bdef["unit_speed"]),
		"cd": 1.0,
		"cd_timer": 0.15,
		"shot_count": 0,
		"skill_cd": 2.0,
		"shield_hp": 0.0,
		"shield_timer": 0.0,
		"walk_phase": 0.0,
		"facing_x": 1.0,
		"attack_anim": 0.0,
		"hit_flash": 0.0,
		"vet_kills": 0,
		"vet_star": 0,
		"vet_range_mult": 1.0,
		"vet_regen_pct": 0.0,
		"vet_color_resist": 0.0,
		"vet_recolor_hit": false,
		"heal_xp_accum": 0,
		"out_of_combat_t": 0.0,
		"color_integrity": 100.0,
		"coat_color": b_coat,
		"converted": false,
	}
	_apply_soldier_veterancy_and_coat(new_s)
	new_s["hp"] = new_s["max_hp"]
	if b_coat == "white":
		new_s["shield_hp"] = float(new_s["max_hp"]) * 0.15
		new_s["shield_timer"] = 20.0
	soldiers.append(new_s)
	_next_uid += 1
	effects.append({"kind": "ring", "pos": spawn_anchor, "radius": 20.0, "color": Color("#fde047"), "timer": 0.30, "max_timer": 0.30})
	return new_s

func _spawn_barracks_units() -> void:
	# Pure They Are Billions rule: NO free auto-spawned soldiers!
	# Keep alive veterans across waves (preserving stars, kills, coat & rally) and heal them to full HP.
	var kept: Array = []
	for s in soldiers:
		if float(s["hp"]) > 0.0:
			var pid := String(s["plot_id"])
			var bp_ref := get_barracks_plot(pid)
			if not bp_ref.is_empty() and not Dictionary(bp_ref["barracks"]).is_empty():
				var bd_ref: Dictionary = bp_ref["barracks"]
				var bdef_ref: Dictionary = GameData.BARRACKS[String(bd_ref["barracks_id"])]
				s["base_hp"] = float(bdef_ref["unit_hp"])
				s["base_dmg"] = float(bdef_ref["unit_dmg"])
				s["base_cd"] = 1.0
				s["base_speed"] = float(bdef_ref["unit_speed"])
				s["skills"] = bd_ref.get("skills", []).duplicate()
				s["coat_color"] = String(bd_ref.get("coat_color", ""))
				s["target_mode"] = String(bp_ref.get("target_mode", "nearest"))
				s["color_integrity"] = 100.0
				s["out_of_combat_t"] = 0.0
				s["converted"] = false
				if bool(bp_ref.get("rally_custom", false)):
					s["home_pos"] = Vector2(bp_ref["rally_pos"])
					s["rally_custom"] = true
				_apply_soldier_veterancy_and_coat(s)
				s["hp"] = s["max_hp"]
				if String(s["coat_color"]) == "white":
					s["shield_hp"] = float(s["max_hp"]) * 0.15
					s["shield_timer"] = 20.0
				kept.append(s)
	soldiers = kept

func _build_wave_spawns(w: int) -> void:
	# 3-Beat Beast Tide ("Thú Triều Tu Chân Giới") Surge Choreography
	# Grand Beast Tide surges hard on cycle finale waves: 5, 10, 15, 20, 25, 30!
	is_grand_tide_wave = is_grand_beast_tide(w)
	var wf := float(w - 1)
	var base_count := maxi(8, int(round(7.0 + 2.4 * wf + 0.09 * wf * wf)))
	var total_count := mini(240, int(round(float(base_count) * (1.75 if is_grand_tide_wave else 1.0))))
	var s1_cnt := maxi(2, int(round(float(total_count) * 0.20)))
	var s2_cnt := maxi(4, int(round(float(total_count) * 0.55)))
	var s3_cnt := maxi(2, total_count - s1_cnt - s2_cnt)
	var t := 0.35

	# Surge 1: Scout Vanguard
	for i in range(s1_cnt):
		var kind := "e01_bug"
		if w >= 3 and i % 3 == 1:
			kind = "e02_frog"
		elif w >= 4 and i % 4 == 2:
			kind = "e03_bird"
		spawn_queue.append({"kind": kind, "time": t, "is_swarm": false})
		t += maxf(0.16, 0.52 / pow(1.04, wf))

	# Dramatic breather before main Beast Tide flood
	t += 1.5
	# Surge 2: Main Beast Tide Flood (dense rapid packs!)
	for i in range(s2_cnt):
		var kind := "e01_bug"
		if w >= 2 and i % 3 == 1:
			kind = "e02_frog"
		elif w >= 4 and i % 5 == 2:
			kind = "e03_bird"
		spawn_queue.append({"kind": kind, "time": t, "is_swarm": true})
		t += maxf(0.08, 0.22 / pow(1.03, wf))

	# Dramatic breather before Elite / Boss Push
	t += 1.6
	# Surge 3: Elite / Siege Breakers
	for i in range(s3_cnt):
		var kind := "e01_bug"
		if w >= 8 and i % 3 == 0:
			kind = "e05_hippo"
		elif w >= 6 and i % 3 == 1:
			kind = "e04_cat_mage"
		elif w >= 5 and i % 4 == 2:
			kind = "e06_thief"
		elif w >= 2:
			kind = "e02_frog"
		spawn_queue.append({"kind": kind, "time": t, "is_swarm": false})
		t += maxf(0.18, 0.44 / pow(1.04, wf))

	if is_grand_tide_wave and w < 30:
		spawn_queue.append({"kind": "mini_boss", "time": t + 0.4, "is_swarm": false})
		effects.append({"kind": "dmg_num", "pos": CITADEL_POS + Vector2(0, -110), "text": "GRAND BEAST TIDE!", "color": Color("#be123c"), "timer": 2.4, "max_timer": 2.4})
	elif w == 30:
		spawn_queue.append({"kind": "boss_ink_tyrant", "time": t + 0.8, "is_swarm": false})
		effects.append({"kind": "dmg_num", "pos": CITADEL_POS + Vector2(0, -110), "text": "FINAL BEAST TIDE!", "color": Color("#be123c"), "timer": 2.8, "max_timer": 2.8})
	if w % 5 == 0 and w < 30:
		spawn_queue.append({"kind": "mini_boss", "time": t + 0.5})
	elif w == 30:
		spawn_queue.append({"kind": "boss_ink_tyrant", "time": t + 1.0})

func _spawn_enemy(kind: String, is_swarm: bool = false) -> void:
	var edef: Dictionary = GameData.ENEMIES[kind]
	var wf := float(wave - 1)
	var scale := (1.0 + wf * 0.16 + wf * wf * 0.012) * (0.78 if is_swarm else 1.0)
	var can_swim := bool(edef.get("aquatic", false))
	var is_fly := bool(edef["flying"])
	var candidates: Array[Vector2i] = []
	var flow_ref: Array = _citadel_flow_aquatic if can_swim else _citadel_flow
	for py in range(GRID_N):
		for px in range(GRID_N):
			if not _is_island_perimeter(px, py):
				continue
			if is_fly:
				candidates.append(Vector2i(px, py))
			elif is_tile_walkable(px, py, can_swim):
				if flow_ref.size() == GRID_N and flow_ref[py][px] != Vector2i(px, py):
					candidates.append(Vector2i(px, py))
	var dir_candidates: Array[Vector2i] = []
	for c_pt in candidates:
		if upcoming_wave_dirs.is_empty() or upcoming_wave_dirs.has(_tile_dir_edge(c_pt.x, c_pt.y)):
			dir_candidates.append(c_pt)
	var use_pool := dir_candidates if not dir_candidates.is_empty() else candidates
	var spawn_cell := Vector2i(citadel_center_tile(), 0)
	if not use_pool.is_empty():
		spawn_cell = use_pool[_rng.randi_range(0, use_pool.size() - 1)]
	var sgx: int = spawn_cell.x
	var sgy: int = spawn_cell.y
	var sp := tile_center_world(sgx, sgy)

	var is_thief := bool(edef["is_thief"])
	var marked := is_thief and (bool(_wave_buffs.get("thief_mark", false)) or _relics.has("r07"))
	enemies.append({
		"uid": _next_uid,
		"kind": kind,
		"pos": sp,
		"hp": float(edef["hp"]) * scale,
		"max_hp": float(edef["hp"]) * scale,
		"armor": float(edef["armor"]),
		"armor_shred": 0.0,
		"shred_timer": 0.0,
		"slow_pct": 0.25 if (is_thief and bool(_wave_buffs.get("thief_slow", false))) else 0.0,
		"slow_timer": 4.0 if (is_thief and bool(_wave_buffs.get("thief_slow", false))) else 0.0,
		"freeze_timer": 0.0,
		"stun_timer": 0.0,
		"root_timer": 0.0,
		"grounded_timer": 0.0,
		"is_swarm": is_swarm,
		"shocked_timer": 0.0,
		"shocked_dmg": 0.0,
		"shocked_explosive": false,
		"marked_timer": 10.0 if marked else 0.0,
		"color_amp": 0.0,
		"speed": float(edef["speed"]),
		"dmg": float(edef["dmg"]) * (1.0 + wf * 0.10 + wf * wf * 0.003),
		"cd_timer": 0.0,
		"flying": bool(edef["flying"]),
		"aquatic": can_swim,
		"ranged": bool(edef["ranged"]),
		"is_thief": is_thief,
		"stolen_color": "",
		"bw_chance": float(edef["bw_chance"]),
		"bw_qty": int(edef["bw_qty"]),
		"radius": float(edef["radius"]),
		"walk_phase": 0.0,
		"facing_x": 1.0,
		"attack_anim": 0.0,
		"hit_flash": 0.0,
	})
	var es_map: Dictionary = wave_stats.get("enemies_spawned", {})
	es_map[kind] = int(es_map.get(kind, 0)) + 1
	wave_stats["enemies_spawned"] = es_map
	_next_uid += 1

func _reset_wave_stats() -> void:
	wave_stats = {
		"enemies_spawned": {},
		"enemies_killed": {},
		"enemies_leaked": {},
		"damage_by_source": {},
		"damage_by_color": {},
		"wall_dmg_taken": {},
		"walls_breached": [],
		"towers_destroyed_breach": 0,
		"pigments_stolen_escaped": {},
		"tall_grass_dodges": 0,
	}

func get_wave_telemetry() -> Dictionary:
	if wave_stats.is_empty():
		_reset_wave_stats()
	var dmg_src_out: Dictionary = {}
	var raw_src: Dictionary = wave_stats.get("damage_by_source", {})
	for k in raw_src.keys():
		dmg_src_out[k] = snappedf(float(raw_src[k]), 0.1)
	var dmg_col_out: Dictionary = {}
	var raw_col: Dictionary = wave_stats.get("damage_by_color", {})
	for k in raw_col.keys():
		dmg_col_out[k] = snappedf(float(raw_col[k]), 0.1)
	var wdmg_out: Dictionary = {}
	var raw_wdmg: Dictionary = wave_stats.get("wall_dmg_taken", {})
	for k in raw_wdmg.keys():
		wdmg_out[k] = snappedf(float(raw_wdmg[k]), 0.1)
	return {
		"duration_s": snappedf(wave_elapsed, 0.01),
		"page_color_pct": int(round(get_restored_color_ratio() * 100.0)),
		"enemies_spawned": Dictionary(wave_stats.get("enemies_spawned", {})).duplicate(true),
		"enemies_killed": Dictionary(wave_stats.get("enemies_killed", {})).duplicate(true),
		"enemies_leaked": Dictionary(wave_stats.get("enemies_leaked", {})).duplicate(true),
		"damage_by_source": dmg_src_out,
		"damage_by_color": dmg_col_out,
		"wall_dmg_taken": wdmg_out,
		"walls_breached": Array(wave_stats.get("walls_breached", [])).duplicate(true),
		"towers_destroyed_breach": int(wave_stats.get("towers_destroyed_breach", 0)),
		"pigments_stolen_escaped": Dictionary(wave_stats.get("pigments_stolen_escaped", {})).duplicate(true),
		"tall_grass_dodges": int(wave_stats.get("tall_grass_dodges", 0)),
	}

func is_wave_done() -> bool:
	return wave_cleared or (wave_active and spawn_queue.is_empty() and enemies.is_empty())

func step_ambient_vfx(delta: float) -> void:
	_step_effects(delta)
	_step_zones(delta)
	_step_burning_tiles(delta)
	_step_builders(delta)
	_step_gates(delta)
	if not projectiles.is_empty():
		projectiles.clear()
	if not ari.is_empty():
		ari["attack_anim"] = maxf(0.0, float(ari.get("attack_anim", 0.0)) - delta)
	if not nami.is_empty():
		nami["attack_anim"] = maxf(0.0, float(nami.get("attack_anim", 0.0)) - delta)
		nami["hit_flash"] = maxf(0.0, float(nami.get("hit_flash", 0.0)) - delta)
	for tp in tower_plots:
		tp["recoil"] = maxf(0.0, float(tp.get("recoil", 0.0)) - delta)
	for tr in outer_traps:
		tr["flash"] = maxf(0.0, float(tr.get("flash", 0.0)) - delta)
	for bar in outer_barricades:
		bar["hit_flash"] = maxf(0.0, float(bar.get("hit_flash", 0.0)) - delta)

func _step_burning_tiles(delta: float) -> void:
	if burning_tiles.is_empty():
		return
	_fire_spread_cd = maxf(0.0, _fire_spread_cd - delta)
	var do_spread := _fire_spread_cd <= 0.0
	if do_spread:
		_fire_spread_cd = 1.0
	var keys := burning_tiles.keys()
	for k in keys:
		var prev_rem: float = float(burning_tiles[k])
		var rem: float = prev_rem - delta
		var parts := String(k).split(",")
		if parts.size() == 2 and ((prev_rem > 2.4 and rem <= 2.4) or do_spread):
			var gx := int(parts[0])
			var gy := int(parts[1])
			if gx >= 0 and gx < GRID_N and gy >= 0 and gy < GRID_N:
				var src_ter := String(grid_tiles[gy][gx]["terrain"])
				if src_ter == "TALL_GRASS" or src_ter == "FOREST":
					for step_d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
						var nx: int = gx + step_d.x
						var ny: int = gy + step_d.y
						if nx < 0 or nx >= GRID_N or ny < 0 or ny >= GRID_N:
							continue
						var nkey := "%d,%d" % [nx, ny]
						var ntile: Dictionary = grid_tiles[ny][nx]
						var nter := String(ntile["terrain"])
						var spread_ok := (prev_rem > 2.4 and rem <= 2.4) or (_rng.randf() < 0.18)
						if not spread_ok:
							continue
						if nter == "TALL_GRASS" and not bool(ntile.get("burned_clear", false)) and not burning_tiles.has(nkey):
							burning_tiles[nkey] = 3.5
							ntile["burned_clear"] = true
							tile_color_dirty = true
						elif nter == "FOREST" and not burning_tiles.has(nkey):
							burning_tiles[nkey] = 4.8
							tile_color_dirty = true
		if rem <= 0.0:
			burning_tiles.erase(k)
			tile_color_dirty = true
		else:
			burning_tiles[k] = rem

func _step_gates(delta: float) -> void:
	for w in walls:
		var gx := int(w["gx"])
		var gy := int(w["gy"])
		if not is_gate_tile(gx, gy):
			continue
		var key := "%d,%d" % [gx, gy]
		if bool(w["breached"]):
			gate_open_amount[key] = 1.0
			continue
		var target_open := 1.0
		if wave_active:
			target_open = 0.0
			if not is_gate_threatened(gx, gy):
				var gate_grid := Vector2(float(gx) + 0.5, float(gy) + 0.5)
				if not nami.is_empty() and not bool(nami.get("ko", false)):
					if world_to_grid(Vector2(nami["pos"])).distance_to(gate_grid) <= 1.25:
						target_open = 1.0
				if target_open < 0.5:
					for s in soldiers:
						if float(s.get("hp", 0.0)) > 0.0:
							if world_to_grid(Vector2(s["pos"])).distance_to(gate_grid) <= 1.25:
								target_open = 1.0
								break
				if target_open < 0.5:
					for col in collectors:
						if world_to_grid(Vector2(col["pos"])).distance_to(gate_grid) <= 1.25:
							target_open = 1.0
							break
		var cur := float(gate_open_amount.get(key, 1.0))
		var speed := 5.0 * delta
		if absf(target_open - cur) <= speed:
			gate_open_amount[key] = target_open
		else:
			gate_open_amount[key] = cur + signf(target_open - cur) * speed

func step(delta: float) -> void:
	if not wave_active:
		step_ambient_vfx(delta)
		return
	wave_elapsed += delta
	_r23_cd = maxf(0.0, _r23_cd - delta)

	while not spawn_queue.is_empty() and float(spawn_queue[0]["time"]) <= wave_elapsed:
		var next_s: Dictionary = spawn_queue.pop_front()
		_spawn_enemy(String(next_s["kind"]), bool(next_s.get("is_swarm", false)))

	_step_ari_and_towers(delta)
	_step_nami(delta)
	_step_soldiers(delta)
	_step_collectors(delta)
	_step_builders(delta)
	_step_gates(delta)
	_step_projectiles(delta)
	_step_zones(delta)
	_step_outer_traps(delta)
	_step_burning_tiles(delta)
	_step_enemies(delta)
	_step_effects(delta)

	if spawn_queue.is_empty() and enemies.is_empty():
		wave_cleared = true
		wave_active = false
		projectiles.clear()

func _step_ari_and_towers(delta: float) -> void:
	# Ari (Citadel Keep)
	ari["attack_anim"] = maxf(0.0, float(ari.get("attack_anim", 0.0)) - delta)
	ari["cd_timer"] = maxf(0.0, float(ari["cd_timer"]) - delta)
	if float(ari["cd_timer"]) <= 0.0:
		var tgt := _find_closest_enemy(Vector2(ari["pos"]), float(ari["range"]), false)
		if not tgt.is_empty():
			var cols: Array = ari.get("colors", ["red"])
			var primary := String(cols[0])
			var sec := String(cols[1]) if cols.size() >= 2 else ""
			var tier_r := GameData.get_tier_rank(String(GameData.COLORS.get(primary, {}).get("tier", "C")))
			var dmg := float(ari["base_dmg"]) * (1.0 + 0.35 * float(tier_r - 1))
			_spawn_projectile(Vector2(ari["pos"]), int(tgt["uid"]), dmg, 450.0, primary, sec, 0, {"tower_id": "ari"})
			ari["cd_timer"] = float(ari["cd"])
			ari["attack_anim"] = 0.28
			ari["facing_x"] = -1.0 if Vector2(tgt["pos"]).x < float(ari["pos"].x) else 1.0

	# Towers
	for tp in tower_plots:
		tp["recoil"] = maxf(0.0, float(tp.get("recoil", 0.0)) - delta)
		var tw: Dictionary = tp["tower"]
		if tw.is_empty():
			continue
		tp["haste_timer"] = maxf(0.0, float(tp["haste_timer"]) - delta)
		var haste_mult := 1.25 if float(tp["haste_timer"]) > 0.0 else 1.0
		var tid := String(tw["tower_id"])
		if tid == "t12_prism":
			haste_mult *= (1.0 + float(_wave_buffs.get("prism_aspd", 0.0)))
		var tdef: Dictionary = GameData.TOWERS[tid]
		var star := int(tw.get("star", 1))
		tp["cd_timer"] = maxf(0.0, float(tp["cd_timer"]) - delta * haste_mult)
		if float(tp["cd_timer"]) <= 0.0:
			var rng_dist := float(tdef["range"]) * (1.0 + 0.08 * float(star - 1))
			var tgt := _find_target_for_mode(Vector2(tp["pos"]), rng_dist, String(tp.get("target_mode", "nearest")))
			if not tgt.is_empty():
				var dmg := float(tdef["dmg"]) * (1.0 + 0.38 * float(star - 1))
				if String(tw["primary_color"]) == "orange":
					dmg *= (1.0 + float(_wave_buffs.get("orange_dmg", 0.0)))
				_spawn_projectile(
					Vector2(tp["pos"]), int(tgt["uid"]), dmg, float(tdef["proj_speed"]),
					String(tw["primary_color"]), String(tw.get("secondary_color", "")),
					int(tw.get("resonance_stacks", 0)), tw
				)
				tp["cd_timer"] = float(tdef["cd"]) / (1.0 + 0.12 * float(star - 1))
				tp["recoil"] = 0.18

func _step_nami(delta: float) -> void:
	if bool(nami["ko"]):
		nami["respawn_timer"] = float(nami["respawn_timer"]) - delta
		if float(nami["respawn_timer"]) <= 0.0:
			nami["ko"] = false
			nami["hp"] = nami["max_hp"]
			nami["pos"] = nami["home_pos"]
		return
	nami["shield_timer"] = maxf(0.0, float(nami["shield_timer"]) - delta)
	if float(nami["shield_timer"]) <= 0.0:
		nami["shield_hp"] = 0.0
	nami["cd_timer"] = maxf(0.0, float(nami["cd_timer"]) - delta)
	nami["attack_anim"] = maxf(0.0, float(nami.get("attack_anim", 0.0)) - delta)
	nami["hit_flash"] = maxf(0.0, float(nami.get("hit_flash", 0.0)) - delta)

	# Prioritize loot-carrying thief, else enemy near Nami's rally flag / within leash
	var n_home := Vector2(nami["home_pos"])
	var search_n := RALLY_GUARD_RADIUS + 40.0 if nami_rally_custom else 380.0
	var tgt := _find_priority_enemy(n_home if nami_rally_custom else Vector2(nami["pos"]), search_n, true)
	var dest: Vector2 = tgt["pos"] if not tgt.is_empty() else n_home
	var np: Vector2 = nami["pos"]
	var dist := np.distance_to(dest)
	if dist > 22.0:
		var moved := _move_ground_towards(np, dest, float(nami["speed"]) * delta, false)
		if moved.distance_to(np) > 0.1:
			nami["walk_phase"] = float(nami.get("walk_phase", 0.0)) + delta * 12.0
			nami["facing_x"] = -1.0 if moved.x < np.x else 1.0
		nami["pos"] = moved
	if not tgt.is_empty() and float(nami["cd_timer"]) <= 0.0:
		var cur_d := Vector2(nami["pos"]).distance_to(Vector2(tgt["pos"]))
		var dmg := float(nami["dmg"]) * (1.0 + float(_wave_buffs.get("nami_dmg", 0.0)))
		if cur_d <= 34.0:
			effects.append({"kind": "slash", "pos": Vector2(tgt["pos"]), "p0": Vector2(nami["pos"]), "color": Color("#fb7185"), "timer": 0.22, "max_timer": 0.22})
			_damage_enemy(tgt, dmg, false, "nami")
			nami["cd_timer"] = float(nami["cd"])
			nami["attack_anim"] = 0.26
			nami["facing_x"] = -1.0 if Vector2(tgt["pos"]).x < float(nami["pos"].x) else 1.0
		elif cur_d <= 155.0:
			_spawn_projectile(Vector2(nami["pos"]), int(tgt["uid"]), dmg * 0.85, 380.0, "red", "", 0, {"nami_shot": true})
			nami["cd_timer"] = float(nami["cd"]) * 1.05
			nami["attack_anim"] = 0.26
			nami["facing_x"] = -1.0 if Vector2(tgt["pos"]).x < float(nami["pos"].x) else 1.0

func _step_soldiers(delta: float) -> void:
	for s in soldiers:
		if float(s["hp"]) <= 0.0:
			continue
		s["shield_timer"] = maxf(0.0, float(s["shield_timer"]) - delta)
		if float(s["shield_timer"]) <= 0.0:
			s["shield_hp"] = 0.0
		s["cd_timer"] = maxf(0.0, float(s["cd_timer"]) - delta)
		s["skill_cd"] = maxf(0.0, float(s["skill_cd"]) - delta)
		s["attack_anim"] = maxf(0.0, float(s.get("attack_anim", 0.0)) - delta)
		s["hit_flash"] = maxf(0.0, float(s.get("hit_flash", 0.0)) - delta)
		s["out_of_combat_t"] = float(s.get("out_of_combat_t", 0.0)) + delta

		var role := String(s["role"])
		var skills: Array = s.get("skills", [])
		var sp: Vector2 = s["pos"]
		var home_p := Vector2(s["home_pos"])
		var is_rc := bool(s.get("rally_custom", false))
		var t_mode := String(s.get("target_mode", "nearest"))
		var coat := String(s.get("coat_color", ""))
		var c_resist := float(s.get("vet_color_resist", 0.0))

		# Out-of-combat veteran regen & green coat regen
		var regen_pct := float(s.get("vet_regen_pct", 0.0))
		if regen_pct > 0.0 and (float(s["out_of_combat_t"]) >= 3.5 or coat == "green"):
			var use_r := regen_pct if float(s["out_of_combat_t"]) >= 3.5 else (0.02 if coat == "green" else 0.0)
			if use_r > 0.0:
				s["hp"] = minf(float(s["max_hp"]), float(s["hp"]) + float(s["max_hp"]) * use_r * delta)

		# Rare-coated soldier footsteps recolor tiles
		if GameData.RARE_COLORS.has(coat):
			restore_color_at_world(sp, 0.25 * delta, 0.0)
		# Prism-coated ally color aura
		if coat == "prism":
			for ally_o in soldiers:
				if float(ally_o["hp"]) > 0.0 and Vector2(ally_o["pos"]).distance_to(sp) <= RALLY_GUARD_RADIUS:
					ally_o["color_integrity"] = minf(100.0, float(ally_o.get("color_integrity", 100.0)) + 10.0 * delta)

		# Color integrity drain / restore based on tile color
		var on_colored := is_pos_colored_for_rally(sp)
		var gvs := world_to_grid(sp)
		var s_gx := clampi(int(floor(gvs.x)), 0, GRID_N - 1)
		var s_gy := clampi(int(floor(gvs.y)), 0, GRID_N - 1)
		var s_locked := bool(grid_tiles[s_gy][s_gx].get("color_locked", false))
		if not s_locked and coat == "":
			var ci := float(s.get("color_integrity", 100.0))
			if on_colored:
				ci = minf(100.0, ci + 8.0 * delta)
			else:
				ci = maxf(0.0, ci - 4.5 * (1.0 - c_resist) * delta)
			s["color_integrity"] = ci
			if ci <= 0.0:
				_convert_soldier_to_enemy(s)
				continue
		else:
			s["color_integrity"] = minf(100.0, float(s.get("color_integrity", 100.0)) + 14.0 * delta)

		if role == "healer":
			var heal_range := 220.0 * float(s.get("vet_range_mult", 1.0))
			var search_r := (RALLY_GUARD_RADIUS + heal_range * 0.65) if is_rc else 520.0
			var search_origin := home_p if is_rc else sp
			var ally := _find_injured_ally(search_origin, search_r)
			if not ally.is_empty():
				var a_pos := Vector2(ally["pos"])
				if sp.distance_to(a_pos) > heal_range * 0.85 and (not is_rc or sp.distance_to(home_p) <= RALLY_GUARD_RADIUS):
					var mh_a := _move_ground_towards(sp, a_pos, float(s["speed"]) * delta, false)
					if mh_a.distance_to(sp) > 0.1:
						s["walk_phase"] = float(s.get("walk_phase", 0.0)) + delta * 10.0
						s["facing_x"] = -1.0 if mh_a.x < sp.x else 1.0
					s["pos"] = mh_a
			elif is_rc:
				if sp.distance_to(home_p) > 22.0:
					var mh_h := _move_ground_towards(sp, home_p, float(s["speed"]) * delta, false)
					if mh_h.distance_to(sp) > 0.1:
						s["walk_phase"] = float(s.get("walk_phase", 0.0)) + delta * 10.0
						s["facing_x"] = -1.0 if mh_h.x < sp.x else 1.0
					s["pos"] = mh_h
			else:
				var follow_pos := Vector2.ZERO
				var has_follow := false
				if not bool(nami["ko"]):
					follow_pos = Vector2(nami["pos"])
					has_follow = true
				else:
					var best_fd := 99999.0
					for o_s in soldiers:
						if float(o_s["hp"]) > 0.0 and String(o_s["role"]) != "healer":
							var od := sp.distance_to(Vector2(o_s["pos"]))
							if od < best_fd:
								best_fd = od
								follow_pos = Vector2(o_s["pos"])
								has_follow = true
				if has_follow and sp.distance_to(follow_pos) > 110.0:
					var mh_f := _move_ground_towards(sp, follow_pos, float(s["speed"]) * delta, false)
					if mh_f.distance_to(sp) > 0.1:
						s["walk_phase"] = float(s.get("walk_phase", 0.0)) + delta * 10.0
						s["facing_x"] = -1.0 if mh_f.x < sp.x else 1.0
					s["pos"] = mh_f
			var cur_sp_h := Vector2(s["pos"])
			if float(s["cd_timer"]) <= 0.0:
				if not ally.is_empty() and cur_sp_h.distance_to(Vector2(ally["pos"])) <= heal_range:
					var heal_amt := float(s["dmg"]) * 2.2
					ally["hp"] = minf(float(ally["max_hp"]), float(ally["hp"]) + heal_amt)
					if ally != nami:
						ally["color_integrity"] = minf(100.0, float(ally.get("color_integrity", 100.0)) + 25.0)
					var a_pos2 := Vector2(ally["pos"])
					s["attack_anim"] = 0.28
					s["out_of_combat_t"] = 0.0
					s["facing_x"] = -1.0 if a_pos2.x < cur_sp_h.x else 1.0
					effects.append({"kind": "beam", "p0": cur_sp_h, "p1": a_pos2, "color": Color("#14b8a6"), "timer": 0.32, "max_timer": 0.32})
					effects.append({"kind": "ring", "pos": a_pos2, "radius": 22.0, "color": Color("#2dd4bf"), "timer": 0.32, "max_timer": 0.32})
					effects.append({"kind": "dmg_num", "pos": a_pos2 + Vector2(0.0, -20.0), "text": "+%d" % int(round(heal_amt)), "color": Color("#2dd4bf"), "timer": 0.55, "max_timer": 0.55})
					if skills.has("b04_s1"):
						var ally2 := _find_injured_ally(a_pos2, heal_range, ally)
						if not ally2.is_empty():
							var h2 := heal_amt * 0.6
							ally2["hp"] = minf(float(ally2["max_hp"]), float(ally2["hp"]) + h2)
							if ally2 != nami:
								ally2["color_integrity"] = minf(100.0, float(ally2.get("color_integrity", 100.0)) + 15.0)
							var a2_pos := Vector2(ally2["pos"])
							effects.append({"kind": "beam", "p0": a_pos2, "p1": a2_pos, "color": Color("#14b8a6"), "timer": 0.30, "max_timer": 0.30})
							effects.append({"kind": "dmg_num", "pos": a2_pos + Vector2(0.0, -20.0), "text": "+%d" % int(round(h2)), "color": Color("#2dd4bf"), "timer": 0.50, "max_timer": 0.50})
					s["heal_xp_accum"] = int(s.get("heal_xp_accum", 0)) + 1
					if int(s["heal_xp_accum"]) >= 2:
						s["heal_xp_accum"] = 0
						_award_soldier_kill(s, 1)
					s["cd_timer"] = float(s["cd"]) * 1.45
				elif ally.is_empty():
					var best_w := {}
					var best_wr := 99.0
					for w_h in walls:
						if not bool(w_h["breached"]) and float(w_h["hp"]) < float(w_h["max_hp"]) - 0.5:
							if cur_sp_h.distance_to(Vector2(w_h["pos"])) <= heal_range * 1.35:
								var wr := float(w_h["hp"]) / maxf(1.0, float(w_h["max_hp"]))
								if wr < best_wr:
									best_wr = wr
									best_w = w_h
					if not best_w.is_empty():
						var w_heal := 14.0 if skills.has("b04_s3") else 8.0
						best_w["hp"] = minf(float(best_w["max_hp"]), float(best_w["hp"]) + w_heal)
						var w_pos := Vector2(best_w["pos"])
						s["attack_anim"] = 0.25
						s["facing_x"] = -1.0 if w_pos.x < cur_sp_h.x else 1.0
						effects.append({"kind": "beam", "p0": cur_sp_h, "p1": w_pos, "color": Color("#5eead4"), "timer": 0.30, "max_timer": 0.30})
						effects.append({"kind": "dmg_num", "pos": w_pos + Vector2(0.0, -18.0), "text": "+%d" % int(round(w_heal)), "color": Color("#5eead4"), "timer": 0.50, "max_timer": 0.50})
						s["cd_timer"] = 1.8
			if skills.has("b04_s2") and float(s["skill_cd"]) <= 0.0:
				var shielded_any := false
				if not bool(nami["ko"]) and cur_sp_h.distance_to(Vector2(nami["pos"])) <= 260.0:
					nami["shield_hp"] = maxf(float(nami["shield_hp"]), float(nami["max_hp"]) * 0.15)
					nami["shield_timer"] = maxf(float(nami["shield_timer"]), 4.5)
					shielded_any = true
				for o_s2 in soldiers:
					if float(o_s2["hp"]) > 0.0 and cur_sp_h.distance_to(Vector2(o_s2["pos"])) <= 220.0:
						o_s2["shield_hp"] = maxf(float(o_s2["shield_hp"]), float(o_s2["max_hp"]) * 0.15)
						o_s2["shield_timer"] = maxf(float(o_s2["shield_timer"]), 4.5)
						shielded_any = true
				if shielded_any:
					effects.append({"kind": "ring", "pos": cur_sp_h, "radius": 75.0, "color": Color("#38bdf8"), "timer": 0.42, "max_timer": 0.42})
					s["skill_cd"] = 8.0
			if skills.has("b04_s3"):
				mend_weakest_wall(0.005 * delta)
			continue

		if role == "ranged_hunter" or role == "mage":
			var r_mult := float(s.get("vet_range_mult", 1.0))
			var rng_r := (260.0 if role == "ranged_hunter" else 235.0) * r_mult
			var detect_r := (RALLY_GUARD_RADIUS + rng_r * 0.65) if is_rc else (440.0 if role == "ranged_hunter" else 380.0)
			var search_origin := home_p if is_rc else sp
			var tgt: Dictionary
			if t_mode == "threat":
				tgt = _find_target_for_mode(search_origin, detect_r, "threat")
			else:
				tgt = _find_ranged_hunter_target(search_origin, detect_r) if role == "ranged_hunter" else _find_priority_enemy(search_origin, detect_r, false)
			if not tgt.is_empty():
				var tpos := Vector2(tgt["pos"])
				var dist_t := sp.distance_to(tpos)
				s["facing_x"] = -1.0 if tpos.x < sp.x else 1.0
				if dist_t > rng_r * 0.88 and (not is_rc or sp.distance_to(home_p) <= RALLY_GUARD_RADIUS):
					var moved_r := _move_ground_towards(sp, tpos, float(s["speed"]) * delta, false)
					if moved_r.distance_to(sp) > 0.1:
						s["walk_phase"] = float(s.get("walk_phase", 0.0)) + delta * 11.0
						s["facing_x"] = -1.0 if moved_r.x < sp.x else 1.0
					s["pos"] = moved_r
				elif role == "ranged_hunter" and dist_t < 68.0 and sp.distance_to(home_p) > 6.0:
					var moved_k := _move_ground_towards(sp, home_p, float(s["speed"]) * 0.7 * delta, false)
					if moved_k.distance_to(sp) > 0.1:
						s["walk_phase"] = float(s.get("walk_phase", 0.0)) + delta * 10.0
					s["pos"] = moved_k
				var cur_sp := Vector2(s["pos"])
				if cur_sp.distance_to(tpos) <= rng_r and float(s["cd_timer"]) <= 0.0:
					s["shot_count"] = int(s["shot_count"]) + 1
					s["out_of_combat_t"] = 0.0
					var col := "sky_blue" if role == "ranged_hunter" else "magenta"
					_spawn_projectile(cur_sp, int(tgt["uid"]), float(s["dmg"]), 410.0, col, "", 0, {"soldier": s})
					if role == "ranged_hunter" and skills.has("b02_s2") and int(s["shot_count"]) % 4 == 0:
						_spawn_projectile(cur_sp + Vector2(6, -6), int(tgt["uid"]), float(s["dmg"]) * 0.85, 410.0, col, "", 0, {"soldier": s})
					if role == "mage" and skills.has("b05_s3") and int(s["shot_count"]) % 3 == 0:
						_spawn_projectile(cur_sp + Vector2(-8, 4), int(tgt["uid"]), float(s["dmg"]) * 0.75, 410.0, "purple", "", 0, {"soldier": s})
					if bool(s.get("vet_recolor_hit", false)):
						restore_color_at_world(tpos, 0.35, 0.0)
					s["cd_timer"] = float(s["cd"])
					s["attack_anim"] = 0.28
					s["facing_x"] = -1.0 if tpos.x < cur_sp.x else 1.0
			elif sp.distance_to(home_p) > 14.0:
				var moved_home := _move_ground_towards(sp, home_p, float(s["speed"]) * delta, false)
				if moved_home.distance_to(sp) > 0.1:
					s["walk_phase"] = float(s.get("walk_phase", 0.0)) + delta * 10.0
					s["facing_x"] = -1.0 if moved_home.x < sp.x else 1.0
				s["pos"] = moved_home
			continue

		# Melee guard, cavalry, siege cart
		var prio_thief := (role == "cavalry")
		var search_r := RALLY_GUARD_RADIUS if is_rc else (360.0 if role == "cavalry" else 210.0)
		var search_orig := home_p if is_rc else sp
		var tgt: Dictionary
		if t_mode == "threat":
			tgt = _find_target_for_mode(search_orig, search_r, "threat")
		else:
			tgt = _find_priority_enemy(search_orig, search_r, prio_thief)
		var dest: Vector2 = tgt["pos"] if not tgt.is_empty() else home_p
		if sp.distance_to(dest) > 20.0:
			var moved_s := _move_ground_towards(sp, dest, float(s["speed"]) * delta, false)
			if moved_s.distance_to(sp) > 0.1:
				s["walk_phase"] = float(s.get("walk_phase", 0.0)) + delta * 11.0
				s["facing_x"] = -1.0 if moved_s.x < sp.x else 1.0
			s["pos"] = moved_s
		if not tgt.is_empty() and Vector2(s["pos"]).distance_to(tgt["pos"]) <= 28.0 and float(s["cd_timer"]) <= 0.0:
			var dmg := float(s["dmg"])
			s["out_of_combat_t"] = 0.0
			if role == "cavalry" and skills.has("b03_s1") and bool(tgt["is_thief"]):
				dmg *= 2.0
				tgt["stun_timer"] = maxf(float(tgt["stun_timer"]), 1.2)
			effects.append({"kind": "slash", "pos": Vector2(tgt["pos"]), "p0": Vector2(s["pos"]), "color": Color("#fde047"), "timer": 0.20, "max_timer": 0.20})
			s["attack_anim"] = 0.24
			s["facing_x"] = -1.0 if Vector2(tgt["pos"]).x < float(s["pos"].x) else 1.0
			_damage_enemy(tgt, dmg, false, "soldier", s)
			if coat == "sky_blue":
				tgt["slow_pct"] = maxf(float(tgt["slow_pct"]), 0.15)
				tgt["slow_timer"] = maxf(float(tgt["slow_timer"]), 2.5)
			elif coat == "black":
				tgt["armor_shred"] = maxf(float(tgt["armor_shred"]), 0.10)
				tgt["shred_timer"] = maxf(float(tgt["shred_timer"]), 3.0)
			elif coat == "orange":
				_trigger_aoe(Vector2(tgt["pos"]), 42.0, dmg * 0.10, Color("#f97316"), 0.0, 0.0, "orange")
			if bool(s.get("vet_recolor_hit", false)):
				restore_color_at_world(Vector2(tgt["pos"]), 0.35, 0.0)
			if role == "siege_cart":
				if skills.has("b06_s1"):
					tgt["armor_shred"] = maxf(float(tgt["armor_shred"]), 0.30)
					tgt["shred_timer"] = maxf(float(tgt["shred_timer"]), 4.0)
				if skills.has("b06_s2"):
					var push_dir := (Vector2(tgt["pos"]) - CITADEL_POS).normalized()
					tgt["pos"] = Vector2(tgt["pos"]) + push_dir * 26.0
			var aspd_mult := (1.0 + float(_wave_buffs.get("cavalry_aspd", 0.0))) if role == "cavalry" else 1.0
			s["cd_timer"] = float(s["cd"]) / aspd_mult

func _step_collectors(delta: float) -> void:
	for col in collectors:
		var cp: Vector2 = col["pos"]
		if String(col["carrying"]) != "":
			if cp.distance_to(collector_house_pos) <= 18.0:
				var c_id := String(col["carrying"])
				recovered_pigments_wave[c_id] = int(recovered_pigments_wave.get(c_id, 0)) + 1
				col["carrying"] = ""
				col["target_uid"] = -1
				if _relics.has("r23") and _r23_cd <= 0.0:
					_r23_cd = 6.0
					for w in walls:
						if not bool(w["breached"]):
							w["shield_hp"] = float(w["max_hp"]) * 0.12
							w["shield_timer"] = 8.0
							break
			else:
				var m_c := _move_ground_towards(cp, collector_house_pos, float(col["speed"]) * delta, false)
				if m_c.distance_to(cp) > 0.1:
					col["walk_phase"] = float(col.get("walk_phase", 0.0)) + delta * 12.0
					col["facing_x"] = -1.0 if m_c.x < cp.x else 1.0
				col["pos"] = m_c
		else:
			var pick := _find_best_dropped_pigment(cp, _relics.has("r22"))
			if not pick.is_empty():
				if cp.distance_to(pick["pos"]) <= 18.0:
					col["carrying"] = String(pick["color"])
					dropped_pigments.erase(pick)
				else:
					var m_p := _move_ground_towards(cp, Vector2(pick["pos"]), float(col["speed"]) * delta, false)
					if m_p.distance_to(cp) > 0.1:
						col["walk_phase"] = float(col.get("walk_phase", 0.0)) + delta * 12.0
						col["facing_x"] = -1.0 if m_p.x < cp.x else 1.0
					col["pos"] = m_p
			elif cp.distance_to(collector_house_pos) > 12.0:
				var m_h := _move_ground_towards(cp, collector_house_pos, float(col["speed"]) * delta, false)
				if m_h.distance_to(cp) > 0.1:
					col["walk_phase"] = float(col.get("walk_phase", 0.0)) + delta * 12.0
					col["facing_x"] = -1.0 if m_h.x < cp.x else 1.0
				col["pos"] = m_h

func _step_builders(delta: float) -> void:
	if builders.is_empty():
		return
	var active_walls: Array[int] = []
	var active_structs: Array[String] = []
	if wave_active:
		for wi in range(walls.size()):
			var w: Dictionary = walls[wi]
			if bool(w.get("repair_in_progress", false)):
				if bool(w["breached"]) and is_wall_breach_locked(wi):
					continue
				active_walls.append(wi)
		for tp in tower_plots:
			var tw_s: Dictionary = tp["tower"]
			if not tw_s.is_empty() and bool(tw_s.get("repair_in_progress", false)):
				active_structs.append(String(tp["id"]))
		for bp in barracks_plots:
			var bd_s: Dictionary = bp["barracks"]
			if not bd_s.is_empty() and bool(bd_s.get("repair_in_progress", false)):
				active_structs.append(String(bp["id"]))
	var claimed_walls := {}
	var claimed_structs := {}
	for b in builders:
		var bp: Vector2 = b["pos"]
		var cur_wi := int(b.get("target_wall_idx", -1))
		var cur_sid := String(b.get("target_struct_id", ""))
		if cur_wi >= 0 and not active_walls.has(cur_wi):
			cur_wi = -1
		if cur_sid != "" and not active_structs.has(cur_sid):
			cur_sid = ""
		if cur_wi < 0 and cur_sid == "":
			# Prefer unclaimed structure or wall first
			for cand_sid in active_structs:
				if not claimed_structs.has(cand_sid):
					cur_sid = cand_sid
					break
			if cur_sid == "":
				for cand_wi in active_walls:
					if not claimed_walls.has(cand_wi):
						cur_wi = cand_wi
						break
			# Otherwise assist the job with lowest repair progress
			if cur_wi < 0 and cur_sid == "":
				var best_pct := 99.0
				for cand_sid in active_structs:
					var sd_c := get_structure_data(cand_sid)
					if not sd_c.is_empty():
						var cp := float(Dictionary(sd_c["data"]).get("repair_pct", 0.0))
						if cp < best_pct:
							best_pct = cp
							cur_sid = cand_sid
							cur_wi = -1
				for cand_wi in active_walls:
					var wp := float(walls[cand_wi].get("repair_pct", 0.0))
					if wp < best_pct:
						best_pct = wp
						cur_wi = cand_wi
						cur_sid = ""
		b["target_wall_idx"] = cur_wi
		b["target_struct_id"] = cur_sid
		if cur_sid != "":
			claimed_structs[cur_sid] = true
			var sd := get_structure_data(cur_sid)
			if sd.is_empty():
				b["target_struct_id"] = ""
				b["working"] = false
				continue
			var sdata: Dictionary = sd["data"]
			var spos: Vector2 = sd["pos"]
			var s_work_pos := spos.lerp(CITADEL_POS, 0.25)
			if bp.distance_to(s_work_pos) > 24.0:
				b["working"] = false
				var ms := _move_ground_towards(bp, s_work_pos, float(b["speed"]) * delta, false)
				if ms.distance_to(bp) > 0.1:
					b["walk_phase"] = float(b.get("walk_phase", 0.0)) + delta * 12.0
					b["facing_x"] = -1.0 if ms.x < bp.x else 1.0
				b["pos"] = ms
			else:
				b["working"] = true
				b["work_anim"] = float(b.get("work_anim", 0.0)) + delta * 12.0
				b["facing_x"] = -1.0 if spos.x < bp.x else 1.0
				var s_next_pct := minf(1.0, float(sdata.get("repair_pct", 0.0)) + float(b["work_rate"]) * delta)
				sdata["repair_pct"] = s_next_pct
				var s_cur_hp := lerpf(float(sdata.get("repair_start_hp", 0.0)), float(sdata.get("repair_target_hp", float(sdata.get("max_hp", 140.0)))), s_next_pct)
				sdata["hp"] = maxf(float(sdata.get("hp", 0.0)), s_cur_hp)
				if s_next_pct >= 1.0:
					sdata["repair_in_progress"] = false
					sdata["repair_pct"] = 1.0
					sdata["hp"] = float(sdata.get("max_hp", 140.0))
					b["working"] = false
					b["target_struct_id"] = ""
			continue
		if cur_wi < 0:
			var btimer := float(b.get("build_timer", 0.0))
			if btimer > 0.0:
				var btarget := Vector2(b.get("build_pos", CITADEL_POS)).lerp(CITADEL_POS, 0.25)
				if bp.distance_to(btarget) > 24.0:
					b["working"] = false
					var mb := _move_ground_towards(bp, btarget, float(b["speed"]) * 1.25 * delta, false)
					if mb.distance_to(bp) > 0.1:
						b["walk_phase"] = float(b.get("walk_phase", 0.0)) + delta * 12.0
						b["facing_x"] = -1.0 if mb.x < bp.x else 1.0
					b["pos"] = mb
				else:
					b["working"] = true
					b["work_anim"] = float(b.get("work_anim", 0.0)) + delta * 14.0
					b["facing_x"] = -1.0 if Vector2(b.get("build_pos", CITADEL_POS)).x < bp.x else 1.0
					b["build_timer"] = maxf(0.0, btimer - delta)
				continue
			b["working"] = false
			if bp.distance_to(CITADEL_POS) > 6.0:
				var mh := _move_ground_towards(bp, CITADEL_POS, float(b["speed"]) * delta, false)
				if mh.distance_to(bp) > 0.1:
					b["walk_phase"] = float(b.get("walk_phase", 0.0)) + delta * 11.0
					b["facing_x"] = -1.0 if mh.x < bp.x else 1.0
				b["pos"] = mh
			else:
				b["pos"] = CITADEL_POS
			continue
		claimed_walls[cur_wi] = true
		var tw: Dictionary = walls[cur_wi]
		var work_pos := Vector2(tw["pos"]).lerp(CITADEL_POS, 0.30)
		var dist_w := bp.distance_to(work_pos)
		if dist_w > 22.0:
			b["working"] = false
			var mw := _move_ground_towards(bp, work_pos, float(b["speed"]) * delta, false)
			if mw.distance_to(bp) > 0.1:
				b["walk_phase"] = float(b.get("walk_phase", 0.0)) + delta * 12.0
				b["facing_x"] = -1.0 if mw.x < bp.x else 1.0
			b["pos"] = mw
		else:
			b["working"] = true
			b["work_anim"] = float(b.get("work_anim", 0.0)) + delta * 12.0
			b["facing_x"] = -1.0 if Vector2(tw["pos"]).x < bp.x else 1.0
			var next_pct := minf(1.0, float(tw.get("repair_pct", 0.0)) + float(b["work_rate"]) * delta)
			tw["repair_pct"] = next_pct
			var cur_hp := lerpf(float(tw.get("repair_start_hp", 0.0)), float(tw.get("repair_target_hp", float(tw["max_hp"]))), next_pct)
			if not bool(tw["breached"]):
				tw["hp"] = maxf(float(tw["hp"]), cur_hp)
			if next_pct >= 1.0:
				tw["breached"] = false
				tw["repair_in_progress"] = false
				tw["repair_pct"] = 1.0
				tw["hp"] = float(tw["max_hp"])
				b["working"] = false
				b["target_wall_idx"] = -1

func _step_projectiles(delta: float) -> void:
	var kept: Array = []
	for p in projectiles:
		var tgt := _find_enemy_by_uid(int(p["target_uid"]))
		var dest: Vector2 = tgt["pos"] if not tgt.is_empty() else Vector2(p["last_pos"])
		p["last_pos"] = dest
		var pp: Vector2 = p["pos"]
		var step_d := float(p["speed"]) * delta
		if pp.distance_to(dest) <= step_d + 10.0:
			if not tgt.is_empty():
				_on_projectile_hit(p, tgt)
		else:
			p["prev_pos"] = pp
			p["pos"] = pp + (dest - pp).normalized() * step_d
			kept.append(p)
	projectiles = kept

func _terrain_at_pos(wpos: Vector2) -> Dictionary:
	var gv := world_to_grid(wpos)
	var gx := clampi(int(floor(gv.x)), 0, GRID_N - 1)
	var gy := clampi(int(floor(gv.y)), 0, GRID_N - 1)
	return {"gx": gx, "gy": gy, "terrain": String(grid_tiles[gy][gx]["terrain"]), "key": "%d,%d" % [gx, gy]}

func _ignite_flammable_near(wpos: Vector2) -> void:
	var gv := world_to_grid(wpos)
	var cx := clampi(int(floor(gv.x)), 0, GRID_N - 1)
	var cy := clampi(int(floor(gv.y)), 0, GRID_N - 1)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var nx := cx + dx
			var ny := cy + dy
			if nx >= 0 and nx < GRID_N and ny >= 0 and ny < GRID_N:
				var ntile: Dictionary = grid_tiles[ny][nx]
				var nter := String(ntile["terrain"])
				var nkey := "%d,%d" % [nx, ny]
				if nter == "FOREST":
					burning_tiles[nkey] = maxf(float(burning_tiles.get(nkey, 0.0)), 5.5)
					tile_color_dirty = true
				elif nter == "TALL_GRASS" and not bool(ntile.get("burned_clear", false)):
					burning_tiles[nkey] = maxf(float(burning_tiles.get(nkey, 0.0)), 3.2)
					ntile["burned_clear"] = true
					tile_color_dirty = true

func _on_projectile_hit(p: Dictionary, tgt: Dictionary) -> void:
	var dmg := float(p["dmg"])
	var primary := String(p["primary"])
	var sec := String(p.get("secondary", ""))
	var res := int(p.get("res_stacks", 0))
	var res_mult := 1.0 + float(res) * (0.25 if _relics.has("r27") else 0.15)
	var is_true := false

	# Fire colors ignite Forest and Tall Grass tiles near target even on dodge
	if primary == "red" or primary == "orange" or primary == "magenta" or sec == "red" or sec == "orange":
		_ignite_flammable_near(Vector2(tgt["pos"]))

	# Unburned Tall Sketch Grass grants +20% evasion against projectiles
	var t_info := _terrain_at_pos(Vector2(tgt["pos"]))
	var tg_tile: Dictionary = grid_tiles[int(t_info["gy"])][int(t_info["gx"])]
	if not bool(tgt.get("flying", false)) and String(t_info["terrain"]) == "TALL_GRASS" and not burning_tiles.has(String(t_info["key"])) and not bool(tg_tile.get("burned_clear", false)):
		if _rng.randf() < 0.20:
			wave_stats["tall_grass_dodges"] = int(wave_stats.get("tall_grass_dodges", 0)) + 1
			effects.append({
				"kind": "dmg_num",
				"pos": Vector2(tgt["pos"]) + Vector2(0.0, -22.0),
				"text": "DODGE!",
				"color": Color("#bae6fd"),
				"timer": 0.48,
				"max_timer": 0.48,
			})
			return

	# Soldier skill tags
	var soldier_ref = p.get("soldier", null)
	if soldier_ref is Dictionary:
		var sk: Array = soldier_ref.get("skills", [])
		if sk.has("b02_s1") and bool(tgt["is_thief"]):
			tgt["marked_timer"] = maxf(float(tgt["marked_timer"]), 5.0)
		if sk.has("b02_s3") and bool(tgt["is_thief"]) and String(tgt["stolen_color"]) != "":
			tgt["slow_pct"] = maxf(float(tgt["slow_pct"]), 0.25)
			tgt["slow_timer"] = maxf(float(tgt["slow_timer"]), 2.5)
		if sk.has("b05_s2"):
			tgt["color_amp"] = maxf(float(tgt["color_amp"]), 0.12)
		if sk.has("b05_s1"):
			zones.append({"pos": tgt["pos"], "radius": 38.0, "timer": 2.5, "max_timer": 2.5, "slow": 0.0, "dps": 6.0, "color": Color("#db2777"), "freeze_on_end": false})

	# Prism & Mini-Prism deterministic random roll
	var active_primary := primary
	if primary == "prism":
		active_primary = String(GameData.RARE_COLORS[_rng.randi_range(0, 2)])
	elif primary == "mini_prism":
		active_primary = String(GameData.UNCOMMON_COLORS[_rng.randi_range(0, 2)])

	is_true = _apply_color_effect(active_primary, p, tgt, dmg, false, res_mult)
	if sec != "":
		_apply_color_effect(sec, p, tgt, dmg * 0.55, true, 1.0)

	effects.append({
		"kind": "splash",
		"pos": Vector2(tgt["pos"]),
		"color": GameData.get_color_hex(active_primary),
		"radius": 18.0,
		"timer": 0.24,
		"max_timer": 0.24,
	})
	_damage_enemy(tgt, dmg, is_true, String(p.get("source_tag", "tower")), p.get("soldier", null), active_primary)

func _apply_color_effect(col: String, p: Dictionary, tgt: Dictionary, base_dmg: float, is_secondary: bool, res_mult: float) -> bool:
	var chance := 0.32 if is_secondary else 0.55
	if col != "white" and col != "purple" and col != "magenta" and _rng.randf() > chance:
		return false

	if col == "red":
		return true
	elif col == "yellow":
		for tp in tower_plots:
			if not tp["tower"].is_empty() and Vector2(tp["pos"]).distance_to(Vector2(p["origin"])) <= 170.0:
				tp["haste_timer"] = maxf(float(tp["haste_timer"]), 2.5 * res_mult)
	elif col == "sky_blue":
		tgt["slow_pct"] = maxf(float(tgt["slow_pct"]), 0.28)
		tgt["slow_timer"] = maxf(float(tgt["slow_timer"]), 3.0 * res_mult)
	elif col == "black":
		tgt["armor_shred"] = maxf(float(tgt["armor_shred"]), 0.25 + float(_wave_buffs.get("black_shred", 0.0)))
		tgt["shred_timer"] = maxf(float(tgt["shred_timer"]), 4.0 * res_mult)
	elif col == "white":
		# Pierce up to 2 extra enemies (100% -> 70% -> 49%)
		var hit_uids := [int(tgt["uid"])]
		var cur_pos: Vector2 = tgt["pos"]
		var cur_dmg := base_dmg
		for _step_i in range(2):
			cur_dmg *= 0.70
			var nxt := _find_closest_enemy(cur_pos, 110.0, false, hit_uids)
			if nxt.is_empty():
				break
			hit_uids.append(int(nxt["uid"]))
			_damage_enemy(nxt, cur_dmg, false, "white_pierce", null, "white")
			effects.append({"kind": "beam", "p0": cur_pos, "p1": nxt["pos"], "color": Color("#cbd5e1"), "timer": 0.16, "max_timer": 0.16})
			cur_pos = nxt["pos"]
	elif col == "orange":
		var rad := 62.0 * res_mult * (1.0 + float(_wave_buffs.get("orange_aoe", 0.0)))
		_trigger_aoe(tgt["pos"], rad, base_dmg * 0.60, Color("#f97316"), 0.0, 0.0, "orange")
	elif col == "green":
		var dur := 3.5 * res_mult + float(_wave_buffs.get("green_dur", 0.0))
		zones.append({"pos": tgt["pos"], "radius": 58.0 * res_mult, "timer": dur, "max_timer": dur, "slow": 0.25, "dps": base_dmg * 0.45, "color": Color("#16a34a"), "freeze_on_end": false})
	elif col == "purple" or col == "magenta":
		var chain_cnt := 2 + int(_wave_buffs.get("purple_chain", 0))
		var chain_r := 115.0 * res_mult * (1.0 + float(_wave_buffs.get("purple_range", 0.0)))
		var visited := [int(tgt["uid"])]
		var prev_p: Vector2 = tgt["pos"]
		tgt["shocked_timer"] = 4.0
		tgt["shocked_dmg"] = base_dmg
		tgt["shocked_explosive"] = (col == "magenta")
		for _c in range(chain_cnt):
			var nxt := _find_closest_enemy(prev_p, chain_r, false, visited)
			if nxt.is_empty():
				break
			visited.append(int(nxt["uid"]))
			nxt["shocked_timer"] = 4.0
			nxt["shocked_dmg"] = base_dmg
			nxt["shocked_explosive"] = (col == "magenta")
			_damage_enemy(nxt, base_dmg * 0.65, false, "lightning", null, col)
			effects.append({"kind": "beam", "p0": prev_p, "p1": nxt["pos"], "color": GameData.get_color_hex(col), "timer": 0.20, "max_timer": 0.20})
			prev_p = nxt["pos"]
	elif col == "brown":
		var rad := 72.0 * res_mult * (1.0 + float(_wave_buffs.get("prism_radius", 0.0)))
		var sdur := 4.5 * (1.0 + float(_wave_buffs.get("brown_shred_dur", 0.0)))
		_trigger_aoe(tgt["pos"], rad, base_dmg * 0.70, Color("#92400e"), 0.30, sdur, "brown")
	elif col == "turquoise":
		var dur := 3.6 * res_mult
		var fdur := 1.4 + float(_wave_buffs.get("turquoise_freeze", 0.0))
		zones.append({"pos": tgt["pos"], "radius": 68.0 * res_mult, "timer": dur, "max_timer": dur, "slow": 0.35, "dps": base_dmg * 0.50, "color": Color("#0d9488"), "freeze_on_end": true, "freeze_dur": fdur})
	return false

func _trigger_aoe(pos: Vector2, rad: float, dmg: float, col: Color, shred_amt: float = 0.0, shred_dur: float = 0.0, color_tag: String = "") -> void:
	effects.append({"kind": "ring", "pos": pos, "radius": rad, "color": col, "timer": 0.28, "max_timer": 0.28})
	for e in enemies:
		if float(e["hp"]) > 0.0 and Vector2(e["pos"]).distance_to(pos) <= rad:
			if shred_amt > 0.0:
				e["armor_shred"] = maxf(float(e["armor_shred"]), shred_amt)
				e["shred_timer"] = maxf(float(e["shred_timer"]), shred_dur)
			_damage_enemy(e, dmg, false, "aoe", null, color_tag)

func _damage_enemy(e: Dictionary, raw_dmg: float, is_true: bool, source_tag: String, soldier_ref = null, color_tag: String = "") -> void:
	if float(e["hp"]) <= 0.0:
		return
	var eff_armor := 0.0 if is_true else maxf(0.0, float(e["armor"]) - float(e["armor_shred"]))
	var mult := 1.0 - eff_armor
	if float(e["marked_timer"]) > 0.0:
		mult *= 1.15
	if float(e["armor_shred"]) > 0.0 and _relics.has("r20"):
		mult *= 1.18
	if float(e["color_amp"]) > 0.0:
		mult *= (1.0 + float(e["color_amp"]))
	# Terrain Synergy: wet enemies on WATER / MOAT take +25% Electric/Frost damage!
	if color_tag in ["purple", "magenta", "sky_blue", "turquoise"]:
		var wet_ter := String(_terrain_at_pos(Vector2(e["pos"]))["terrain"])
		if wet_ter == "WATER" or wet_ter == "MOAT":
			mult *= 1.25

	var final_dmg := maxf(1.0, raw_dmg * mult)
	e["hp"] = float(e["hp"]) - final_dmg
	e["hit_flash"] = 0.14
	var dsrc_map: Dictionary = wave_stats.get("damage_by_source", {})
	dsrc_map[source_tag] = float(dsrc_map.get(source_tag, 0.0)) + final_dmg
	wave_stats["damage_by_source"] = dsrc_map
	if color_tag != "":
		var dcol_map: Dictionary = wave_stats.get("damage_by_color", {})
		dcol_map[color_tag] = float(dcol_map.get(color_tag, 0.0)) + final_dmg
		wave_stats["damage_by_color"] = dcol_map
	if (source_tag == "tower" or source_tag == "ari" or source_tag == "nami" or source_tag == "soldier") and raw_dmg > 0.0:
		restore_color_at_world(Vector2(e["pos"]), 0.38, 0.0)
	effects.append({
		"kind": "dmg_num",
		"pos": Vector2(e["pos"]) + Vector2(_rng.randf_range(-8.0, 8.0), -18.0),
		"text": "-%d" % int(round(final_dmg)),
		"color": Color("#fef08a") if is_true else Color("#ffffff"),
		"timer": 0.55,
		"max_timer": 0.55,
	})
	if float(e["hp"]) <= 0.0:
		_on_enemy_killed(e, source_tag, soldier_ref)

func _on_enemy_killed(e: Dictionary, source_tag: String, soldier_ref = null) -> void:
	if soldier_ref is Dictionary:
		_award_soldier_kill(soldier_ref, 1)
	var ek_map: Dictionary = wave_stats.get("enemies_killed", {})
	var ek_kind := String(e["kind"])
	ek_map[ek_kind] = int(ek_map.get(ek_kind, 0)) + 1
	wave_stats["enemies_killed"] = ek_map
	restore_color_at_world(Vector2(e["pos"]), 1.0, 0.55)
	effects.append({
		"kind": "poof",
		"pos": Vector2(e["pos"]),
		"radius": 22.0,
		"color": Color("#1c1917"),
		"timer": 0.30,
		"max_timer": 0.30,
	})
	# 4-outcome drop: None, +Black, +White, or +Both Black & White
	if _rng.randf() <= float(e["bw_chance"]):
		var qty := int(e["bw_qty"])
		var r := _rng.randf()
		var drop_kind := "black"
		if r < 0.42:
			black_earned_wave += qty
			black_pending_credit += qty
			drop_kind = "black"
		elif r < 0.84:
			white_earned_wave += qty
			white_pending_credit += qty
			drop_kind = "white"
		else:
			black_earned_wave += qty
			white_earned_wave += qty
			black_pending_credit += qty
			white_pending_credit += qty
			drop_kind = "both"
		bw_earned_wave = black_earned_wave + white_earned_wave
		effects.append({
			"kind": "ink_drop",
			"pos": Vector2(e["pos"]) + Vector2(0.0, -10.0),
			"drop_type": drop_kind,
			"qty": qty,
			"timer": 0.78,
			"max_timer": 0.78,
		})
	if source_tag == "nami" and bool(e["is_thief"]) and _relics.has("r16") and _r16_drops_this_wave < 3:
		_r16_drops_this_wave += 1
		if _r16_drops_this_wave % 2 == 1:
			black_earned_wave += 1
			black_pending_credit += 1
		else:
			white_earned_wave += 1
			white_pending_credit += 1
		bw_earned_wave = black_earned_wave + white_earned_wave

	# Drop stolen color back onto ground
	if String(e["stolen_color"]) != "":
		dropped_pigments.append({"uid": _next_uid, "color": String(e["stolen_color"]), "pos": e["pos"], "claimed_by": -1})
		_next_uid += 1
		e["stolen_color"] = ""

	# Purple / Magenta death orbs (7 base, 9 with R21)
	if float(e["shocked_timer"]) > 0.0:
		var orb_cnt := 9 if _relics.has("r21") else 7
		var orb_dmg := float(e["shocked_dmg"]) * 0.30 * (1.15 if _relics.has("r21") else 1.0)
		var explosive := bool(e["shocked_explosive"])
		var nearby := _find_enemies_sorted(e["pos"], 220.0)
		for i in range(orb_cnt):
			if nearby.is_empty():
				break
			var t_e: Dictionary = nearby[i % nearby.size()]
			if explosive:
				var r := 45.0 * (1.0 + float(_wave_buffs.get("magenta_aoe", 0.0)))
				_trigger_aoe(t_e["pos"], r, orb_dmg, Color("#db2777"))
			else:
				_damage_enemy(t_e, orb_dmg, false, "orb")

func _step_zones(delta: float) -> void:
	var kept: Array = []
	for z in zones:
		z["timer"] = float(z["timer"]) - delta
		var zp: Vector2 = z["pos"]
		var zr := float(z["radius"])
		var dps := float(z["dps"])
		for e in enemies:
			if float(e["hp"]) > 0.0 and Vector2(e["pos"]).distance_to(zp) <= zr:
				if float(z["slow"]) > 0.0:
					e["slow_pct"] = maxf(float(e["slow_pct"]), float(z["slow"]))
					e["slow_timer"] = maxf(float(e["slow_timer"]), 0.4)
				if dps > 0.0:
					_damage_enemy(e, dps * delta, false, "zone")
		if float(z["timer"]) <= 0.0:
			if bool(z.get("freeze_on_end", false)):
				var fdur := float(z.get("freeze_dur", 1.4))
				for e in enemies:
					if float(e["hp"]) > 0.0 and Vector2(e["pos"]).distance_to(zp) <= zr:
						e["freeze_timer"] = maxf(float(e["freeze_timer"]), fdur)
		else:
			kept.append(z)
	zones = kept

func _flush_pending_spill_enemies() -> void:
	if _pending_spill_enemies.is_empty():
		return
	for pe in _pending_spill_enemies:
		enemies.append(pe)
	_pending_spill_enemies.clear()

func _step_enemies(delta: float) -> void:
	_in_step_enemies = true
	var kept: Array = []
	for e in enemies:
		if float(e["hp"]) <= 0.0:
			continue
		e["cd_timer"] = maxf(0.0, float(e["cd_timer"]) - delta)
		e["attack_anim"] = maxf(0.0, float(e.get("attack_anim", 0.0)) - delta)
		e["hit_flash"] = maxf(0.0, float(e.get("hit_flash", 0.0)) - delta)
		e["shred_timer"] = maxf(0.0, float(e["shred_timer"]) - delta)
		if float(e["shred_timer"]) <= 0.0: e["armor_shred"] = 0.0
		e["slow_timer"] = maxf(0.0, float(e["slow_timer"]) - delta)
		if float(e["slow_timer"]) <= 0.0: e["slow_pct"] = 0.0
		e["freeze_timer"] = maxf(0.0, float(e["freeze_timer"]) - delta)
		e["stun_timer"] = maxf(0.0, float(e["stun_timer"]) - delta)
		e["root_timer"] = maxf(0.0, float(e.get("root_timer", 0.0)) - delta)
		e["grounded_timer"] = maxf(0.0, float(e.get("grounded_timer", 0.0)) - delta)
		e["shocked_timer"] = maxf(0.0, float(e["shocked_timer"]) - delta)
		e["marked_timer"] = maxf(0.0, float(e["marked_timer"]) - delta)

		if float(e["freeze_timer"]) > 0.0 or float(e["stun_timer"]) > 0.0 or float(e.get("root_timer", 0.0)) > 0.0:
			kept.append(e)
			continue

		var ep: Vector2 = e["pos"]
		var can_swim := bool(e.get("aquatic", false))
		var eff_flying := bool(e["flying"]) and float(e.get("grounded_timer", 0.0)) <= 0.0
		var spd := float(e["speed"]) * (1.0 - minf(0.65, float(e["slow_pct"])))
		if not eff_flying:
			var ter_d := _terrain_at_pos(ep)
			var ter := String(ter_d["terrain"])
			var t_key := String(ter_d["key"])
			if ter == "MOAT":
				spd *= 0.65
			elif ter == "MOUNTAIN":
				spd *= 0.60
			elif ter == "FOREST":
				if burning_tiles.has(t_key):
					_damage_enemy(e, 26.0 * delta, true, "fire")
					if float(e["hp"]) <= 0.0:
						continue
				else:
					spd *= 0.70
			elif ter == "TALL_GRASS":
				if burning_tiles.has(t_key):
					_damage_enemy(e, 18.0 * delta, true, "fire")
					if float(e["hp"]) <= 0.0:
						continue
			elif ter == "SWAMP":
				spd *= 0.60
				var kind_s := String(e["kind"])
				var is_small := (bool(e.get("is_swarm", false)) or float(e.get("max_hp", 999.0)) <= 120.0)
				if kind_s != "mini_boss" and kind_s != "boss_ink_tyrant" and is_small and _rng.randf() < 0.10 * delta:
					e["hp"] = 0.0
					effects.append({"kind": "dmg_num", "pos": ep + Vector2(0, -18), "text": "SUNK!", "color": Color("#1c1917"), "timer": 0.60, "max_timer": 0.60})
					_on_enemy_killed(e, "swamp")
					continue
			elif ter == "CRACKED":
				e["armor_shred"] = maxf(float(e["armor_shred"]), 0.15)
				e["shred_timer"] = maxf(float(e["shred_timer"]), 0.4)

		# E06 Color Thief behavior
		if bool(e["is_thief"]):
			if String(e["stolen_color"]) != "":
				var esc_dir := (ep - CITADEL_POS).normalized()
				ep += esc_dir * spd * delta
				e["pos"] = ep
				if ep.x < 30.0 or ep.x > FIELD_W - 30.0 or ep.y < 30.0 or ep.y > FIELD_H - 30.0:
					# Thief escaped with the stolen pigment!
					var st_map: Dictionary = wave_stats.get("pigments_stolen_escaped", {})
					var st_c := String(e["stolen_color"])
					st_map[st_c] = int(st_map.get(st_c, 0)) + 1
					wave_stats["pigments_stolen_escaped"] = st_map
					continue
				kept.append(e)
				continue
			elif not dropped_pigments.is_empty():
				var drop: Dictionary = dropped_pigments[0]
				if ep.distance_to(drop["pos"]) <= 18.0:
					e["stolen_color"] = String(drop["color"])
					dropped_pigments.erase(drop)
				else:
					var m_t := Vector2(drop["pos"]) - ep
					var next_t := (ep + m_t.normalized() * spd * delta) if bool(e["flying"]) else _move_ground_towards(ep, Vector2(drop["pos"]), spd * delta, false, can_swim)
					if next_t.distance_to(ep) > 0.1:
						e["walk_phase"] = float(e.get("walk_phase", 0.0)) + delta * 10.0
						e["facing_x"] = -1.0 if next_t.x < ep.x else 1.0
					e["pos"] = next_t
				kept.append(e)
				continue

		# Standard attack/siege progression: walls -> structures (barracks/towers) -> Citadel Keep
		var is_fly := bool(e["flying"])
		if is_fly:
			var f_struct := _find_nearest_intact_structure(ep, false)
			if not f_struct.is_empty():
				var fs_pos := Vector2(f_struct["pos"])
				if ep.distance_to(fs_pos) <= 30.0:
					if float(e["cd_timer"]) <= 0.0:
						if String(f_struct["kind"]) == "barracks":
							_damage_barracks(f_struct["plot"], float(e["dmg"]))
						else:
							_damage_tower(f_struct["plot"], float(e["dmg"]))
						e["cd_timer"] = 1.15
						e["attack_anim"] = 0.24
						effects.append({"kind": "slash", "pos": fs_pos, "p0": ep, "color": Color("#cbd5e1"), "timer": 0.18, "max_timer": 0.18})
				else:
					var next_fs := ep + (fs_pos - ep).normalized() * spd * delta
					if next_fs.distance_to(ep) > 0.1:
						e["walk_phase"] = float(e.get("walk_phase", 0.0)) + delta * 10.0
						e["facing_x"] = -1.0 if next_fs.x < ep.x else 1.0
					e["pos"] = next_fs
			elif ep.distance_to(CITADEL_POS) <= 44.0:
				city_dmg_accum += 1
				var el_map_f: Dictionary = wave_stats.get("enemies_leaked", {})
				var el_kind_f := String(e["kind"])
				el_map_f[el_kind_f] = int(el_map_f.get(el_kind_f, 0)) + 1
				wave_stats["enemies_leaked"] = el_map_f
				continue
			else:
				var next_fc := ep + (CITADEL_POS - ep).normalized() * spd * delta
				if next_fc.distance_to(ep) > 0.1:
					e["walk_phase"] = float(e.get("walk_phase", 0.0)) + delta * 10.0
					e["facing_x"] = -1.0 if next_fc.x < ep.x else 1.0
				e["pos"] = next_fc
		else:
			var gv_e := world_to_grid(ep)
			var in_courtyard := gv_e.x >= 5.4 and gv_e.x <= 9.6 and gv_e.y >= 5.4 and gv_e.y <= 9.6
			var breached_gap := _nearest_breached_wall(ep)
			var through_breach := (not breached_gap.is_empty()) and ep.distance_to(Vector2(breached_gap["pos"])) <= 30.0
			var target_wall := {} if (in_courtyard or through_breach) else _nearest_intact_wall(ep)
			var wall_dist := dist_to_segment(ep, target_wall["p0"], target_wall["p1"]) if not target_wall.is_empty() else 9999.0

			if not in_courtyard and not through_breach and not target_wall.is_empty() and wall_dist <= 26.0:
				if float(e["cd_timer"]) <= 0.0:
					_damage_wall(target_wall, float(e["dmg"]))
					e["cd_timer"] = 1.15
					e["attack_anim"] = 0.24
					effects.append({"kind": "slash", "pos": Vector2(target_wall["pos"]), "p0": ep, "color": Color("#cbd5e1"), "timer": 0.18, "max_timer": 0.18})
			else:
				var hit_bar := _find_blocking_barricade(ep)
				if not hit_bar.is_empty():
					if float(e["cd_timer"]) <= 0.0:
						_damage_barricade(hit_bar, float(e["dmg"]))
						e["cd_timer"] = 1.15
						e["attack_anim"] = 0.24
						effects.append({"kind": "slash", "pos": Vector2(hit_bar["pos"]), "p0": ep, "color": Color("#cbd5e1"), "timer": 0.18, "max_timer": 0.18})
				else:
					# Check Nami or blocking melee soldier first
					var blocker := _find_blocking_ally(ep)
					if not blocker.is_empty() and Vector2(blocker["pos"]).distance_to(ep) <= 26.0:
						if float(e["cd_timer"]) <= 0.0:
							_damage_ally(blocker, float(e["dmg"]))
							e["cd_timer"] = 1.1
							e["attack_anim"] = 0.24
							effects.append({"kind": "slash", "pos": Vector2(blocker["pos"]), "p0": ep, "color": Color("#cbd5e1"), "timer": 0.18, "max_timer": 0.18})
					elif in_courtyard or through_breach:
						var g_struct := _find_nearest_intact_structure(ep, true)
						if not g_struct.is_empty():
							var gs_pos := Vector2(g_struct["pos"])
							if ep.distance_to(gs_pos) <= 34.0:
								if float(e["cd_timer"]) <= 0.0:
									if String(g_struct["kind"]) == "barracks":
										_damage_barracks(g_struct["plot"], float(e["dmg"]))
									else:
										_damage_tower(g_struct["plot"], float(e["dmg"]))
									e["cd_timer"] = 1.15
									e["attack_anim"] = 0.24
									effects.append({"kind": "slash", "pos": gs_pos, "p0": ep, "color": Color("#cbd5e1"), "timer": 0.18, "max_timer": 0.18})
							else:
								var d_gs := ep.distance_to(gs_pos)
								var next_gs := ep + (gs_pos - ep) / maxf(0.001, d_gs) * minf(d_gs, spd * delta)
								if next_gs.distance_to(ep) > 0.1:
									e["walk_phase"] = float(e.get("walk_phase", 0.0)) + delta * 10.0
									e["facing_x"] = -1.0 if next_gs.x < ep.x else 1.0
								e["pos"] = next_gs
						elif ep.distance_to(CITADEL_POS) <= 44.0:
							city_dmg_accum += 1
							var el_map: Dictionary = wave_stats.get("enemies_leaked", {})
							var el_kind := String(e["kind"])
							el_map[el_kind] = int(el_map.get(el_kind, 0)) + 1
							wave_stats["enemies_leaked"] = el_map
							continue
						else:
							var next_gc := _move_ground_towards(ep, CITADEL_POS, spd * delta, true, can_swim)
							if next_gc.distance_to(ep) > 0.1:
								e["walk_phase"] = float(e.get("walk_phase", 0.0)) + delta * 10.0
								e["facing_x"] = -1.0 if next_gc.x < ep.x else 1.0
							e["pos"] = next_gc
					elif ep.distance_to(CITADEL_POS) <= 44.0:
						city_dmg_accum += 1
						var el_map2: Dictionary = wave_stats.get("enemies_leaked", {})
						var el_kind2 := String(e["kind"])
						el_map2[el_kind2] = int(el_map2.get(el_kind2, 0)) + 1
						wave_stats["enemies_leaked"] = el_map2
						continue
					else:
						var next_e := _move_ground_towards(ep, CITADEL_POS, spd * delta, true, can_swim)
						if next_e.distance_to(ep) > 0.1:
							e["walk_phase"] = float(e.get("walk_phase", 0.0)) + delta * 10.0
							e["facing_x"] = -1.0 if next_e.x < ep.x else 1.0
						e["pos"] = next_e
		var e_kind_d := String(e["kind"])
		var is_boss_d := (e_kind_d == "mini_boss" or e_kind_d == "boss_ink_tyrant")
		drain_color_at_world(Vector2(e["pos"]), 0.42 * delta, is_boss_d)
		kept.append(e)
	enemies = kept
	_in_step_enemies = false
	_flush_pending_spill_enemies()

func _damage_wall(w: Dictionary, raw_dmg: float) -> void:
	var dmg := raw_dmg
	if wave_elapsed <= 15.0:
		if _relics.has("r04"):
			dmg *= 0.85
		if bool(_wave_buffs.get("wall_dr_15s", false)):
			dmg *= 0.88
	if float(w["shield_hp"]) > 0.0 and float(w["shield_timer"]) > 0.0:
		var abs_d := minf(float(w["shield_hp"]), dmg)
		w["shield_hp"] = float(w["shield_hp"]) - abs_d
		dmg -= abs_d
	var wname := String(w["name"])
	var wd_map: Dictionary = wave_stats.get("wall_dmg_taken", {})
	wd_map[wname] = float(wd_map.get(wname, 0.0)) + dmg
	wave_stats["wall_dmg_taken"] = wd_map
	w["hp"] = maxf(0.0, float(w["hp"]) - dmg)
	if float(w["hp"]) <= 0.0 and not bool(w["breached"]):
		w["breached"] = true
		w["repair_in_progress"] = false
		w["repair_pct"] = 0.0
		var wb_arr: Array = wave_stats.get("walls_breached", [])
		wb_arr.append(wname)
		wave_stats["walls_breached"] = wb_arr
		var wpid := String(w.get("plot_id", ""))
		if wpid != "":
			_destroy_tower_on_plot(wpid)

func _destroy_tower_on_plot(plot_id: String) -> void:
	var tp := get_tower_plot(plot_id)
	if not tp.is_empty() and not tp["tower"].is_empty():
		var tw: Dictionary = tp["tower"]
		_drop_invested_pigments(tw.get("invested_colors", {}), tp["pos"])
		tp["tower"] = {}
		sync_wall_tower_bonus(plot_id)
		wave_stats["towers_destroyed_breach"] = int(wave_stats.get("towers_destroyed_breach", 0)) + 1
		effects.append({"kind": "poof", "pos": Vector2(tp["pos"]), "color": Color("#94a3b8"), "radius": 24.0, "timer": 0.45, "max_timer": 0.45})
		effects.append({"kind": "dmg_num", "pos": Vector2(tp["pos"]) + Vector2(0, -18), "text": "DESTROYED!", "color": Color("#dc2626"), "timer": 0.70, "max_timer": 0.70})

func _damage_tower(tp: Dictionary, dmg: float) -> void:
	if tp.is_empty() or Dictionary(tp["tower"]).is_empty():
		return
	var tw: Dictionary = tp["tower"]
	tw["hp"] = maxf(0.0, float(tw.get("hp", 140.0)) - dmg)
	if float(tw["hp"]) <= 0.0:
		_destroy_tower_on_plot(String(tp["id"]))

func _destroy_barracks_on_plot(bp: Dictionary) -> void:
	if bp.is_empty() or Dictionary(bp["barracks"]).is_empty():
		return
	var bd: Dictionary = bp["barracks"]
	var bid := String(bp["id"])
	var btype := String(bd.get("barracks_id", ""))
	var btier := String(GameData.BARRACKS.get(btype, {}).get("tier", "U"))
	var bpos := Vector2(bp["pos"])
	_drop_invested_pigments(bd.get("invested_colors", {}), bpos)
	var kept_s: Array = []
	for s in soldiers:
		if String(s.get("plot_id", "")) != bid:
			kept_s.append(s)
	soldiers = kept_s
	bp["barracks"] = {}
	# Ink Spill Domino: spawn 2 (U) or 3 (R) corrupted_soldier enemies
	var spill_cnt := 3 if btier == "R" else 2
	var edef: Dictionary = GameData.ENEMIES["corrupted_soldier"]
	var wf := float(wave - 1)
	var scale := 1.0 + wf * 0.12 + wf * wf * 0.008
	var out_dir := (bpos - CITADEL_POS).normalized()
	if out_dir.length_squared() < 0.01:
		out_dir = Vector2(-1.0, 0.5).normalized()
	for si in range(spill_cnt):
		var spread := (float(si) - float(spill_cnt - 1) * 0.5) * 0.65
		var sp_dir := out_dir.rotated(spread)
		var sp_pos := bpos + sp_dir * 16.0
		_pending_spill_enemies.append({
			"uid": _next_uid,
			"kind": "corrupted_soldier",
			"pos": sp_pos,
			"hp": float(edef["hp"]) * scale,
			"max_hp": float(edef["hp"]) * scale,
			"armor": float(edef["armor"]),
			"armor_shred": 0.0,
			"shred_timer": 0.0,
			"slow_pct": 0.0,
			"slow_timer": 0.0,
			"freeze_timer": 0.0,
			"stun_timer": 0.0,
			"shocked_timer": 0.0,
			"shocked_dmg": 0.0,
			"shocked_explosive": false,
			"marked_timer": 0.0,
			"color_amp": 0.0,
			"speed": float(edef["speed"]),
			"dmg": float(edef["dmg"]) * (1.0 + wf * 0.08),
			"cd_timer": 0.85,
			"flying": false,
			"aquatic": false,
			"ranged": false,
			"is_thief": false,
			"stolen_color": "",
			"bw_chance": float(edef["bw_chance"]),
			"bw_qty": int(edef["bw_qty"]),
			"radius": float(edef["radius"]),
			"walk_phase": 0.0,
			"facing_x": 1.0,
			"attack_anim": 0.0,
			"hit_flash": 0.0,
		})
		_next_uid += 1
	if not _in_step_enemies:
		_flush_pending_spill_enemies()
	effects.append({"kind": "poof", "pos": bpos, "color": Color("#09090b"), "radius": 28.0, "timer": 0.50, "max_timer": 0.50})
	effects.append({"kind": "dmg_num", "pos": bpos + Vector2(0, -18), "text": "INK SPILL!", "color": Color("#dc2626"), "timer": 0.80, "max_timer": 0.80})

func _damage_barracks(bp: Dictionary, dmg: float) -> void:
	if bp.is_empty() or Dictionary(bp["barracks"]).is_empty():
		return
	var bd: Dictionary = bp["barracks"]
	bd["hp"] = maxf(0.0, float(bd.get("hp", 150.0)) - dmg)
	if float(bd["hp"]) <= 0.0:
		_destroy_barracks_on_plot(bp)

func _find_nearest_intact_structure(ep: Vector2, prefer_barracks: bool) -> Dictionary:
	var best_b := {}
	var best_bd := 99999.0
	for bp in barracks_plots:
		if not Dictionary(bp["barracks"]).is_empty():
			var d := ep.distance_to(Vector2(bp["pos"]))
			if d < best_bd:
				best_bd = d
				best_b = {"kind": "barracks", "plot": bp, "pos": Vector2(bp["pos"])}
	if prefer_barracks and not best_b.is_empty():
		return best_b
	var best_t := {}
	var best_td := 99999.0
	for tp in tower_plots:
		if not Dictionary(tp["tower"]).is_empty():
			var d := ep.distance_to(Vector2(tp["pos"]))
			if d < best_td:
				best_td = d
				best_t = {"kind": "tower", "plot": tp, "pos": Vector2(tp["pos"])}
	if prefer_barracks:
		return best_t
	if best_b.is_empty():
		return best_t
	if best_t.is_empty():
		return best_b
	return best_b if best_bd <= best_td else best_t

func _find_ranged_hunter_target(pos: Vector2, max_r: float) -> Dictionary:
	var best_thief := {}
	var best_td := max_r
	var best_fly := {}
	var best_fd := max_r
	var best_any := {}
	var best_ad := max_r
	for e in enemies:
		if float(e["hp"]) <= 0.0:
			continue
		var d := pos.distance_to(Vector2(e["pos"]))
		if d > max_r:
			continue
		if bool(e["is_thief"]) and d <= best_td:
			best_td = d
			best_thief = e
		if bool(e["flying"]) and d <= best_fd:
			best_fd = d
			best_fly = e
		if d <= best_ad:
			best_ad = d
			best_any = e
	if not best_thief.is_empty():
		return best_thief
	if not best_fly.is_empty():
		return best_fly
	return best_any

func _drop_invested_pigments(invested: Dictionary, pos: Vector2) -> void:
	var flat: Array[String] = []
	for col in invested.keys():
		for _i in range(int(invested[col])):
			flat.append(String(col))
	if flat.is_empty():
		return
	var drop_count := maxi(1, flat.size() / 2 + (_rng.randi_range(0, 1)))
	if _relics.has("r15"):
		drop_count = mini(flat.size(), drop_count + 1)
	for i in range(mini(drop_count, flat.size())):
		var pick := String(flat[_rng.randi_range(0, flat.size() - 1)])
		var off := Vector2(_rng.randf_range(-24.0, 24.0), _rng.randf_range(-16.0, 16.0))
		dropped_pigments.append({"uid": _next_uid, "color": pick, "pos": pos + off, "claimed_by": -1})
		_next_uid += 1

func _damage_ally(a: Dictionary, dmg: float) -> void:
	a["hit_flash"] = 0.14
	if a == nami:
		if float(nami["shield_hp"]) > 0.0:
			var abs_d := minf(float(nami["shield_hp"]), dmg)
			nami["shield_hp"] = float(nami["shield_hp"]) - abs_d
			dmg -= abs_d
		nami["hp"] = maxf(0.0, float(nami["hp"]) - dmg)
		if float(nami["hp"]) <= 0.0:
			nami["ko"] = true
			nami["respawn_timer"] = 12.0
		return
	a["out_of_combat_t"] = 0.0
	if float(a.get("shield_hp", 0.0)) > 0.0 and float(a.get("shield_timer", 0.0)) > 0.0:
		var abs_s := minf(float(a["shield_hp"]), dmg)
		a["shield_hp"] = float(a["shield_hp"]) - abs_s
		dmg -= abs_s
	if a.get("skills", []).has("b01_s1"):
		dmg *= 0.75
	# Color loss on hit unless on color_locked tile or coated
	var ap := Vector2(a["pos"])
	var gva := world_to_grid(ap)
	var a_gx := clampi(int(floor(gva.x)), 0, GRID_N - 1)
	var a_gy := clampi(int(floor(gva.y)), 0, GRID_N - 1)
	var a_locked := bool(grid_tiles[a_gy][a_gx].get("color_locked", false))
	var a_coat := String(a.get("coat_color", ""))
	if not a_locked and a_coat == "":
		var c_res := float(a.get("vet_color_resist", 0.0))
		a["color_integrity"] = maxf(0.0, float(a.get("color_integrity", 100.0)) - 12.0 * (1.0 - c_res))
	a["hp"] = maxf(0.0, float(a["hp"]) - dmg)
	if float(a["hp"]) <= 0.0 and not a_locked and a_coat == "" and float(a.get("color_integrity", 100.0)) < 30.0:
		_convert_soldier_to_enemy(a)
	elif float(a.get("color_integrity", 100.0)) <= 0.0 and not a_locked and a_coat == "":
		_convert_soldier_to_enemy(a)

func _step_effects(delta: float) -> void:
	var kept: Array = []
	for fx in effects:
		fx["timer"] = float(fx["timer"]) - delta
		if float(fx["timer"]) > 0.0:
			kept.append(fx)
	effects = kept

func _spawn_projectile(origin: Vector2, target_uid: int, dmg: float, speed: float, primary: String, sec: String, res_stacks: int, meta: Dictionary) -> void:
	var tgt := _find_enemy_by_uid(target_uid)
	var dest: Vector2 = tgt["pos"] if not tgt.is_empty() else origin
	var is_ari := String(meta.get("tower_id", "")) == "ari"
	var is_nami := bool(meta.get("nami_shot", false))
	var is_soldier := meta.get("soldier", null) != null
	var start_lift := -112.0 if is_ari else (-18.0 if (is_soldier or is_nami) else -92.0)
	var arc_h := 36.0 if is_ari else (28.0 if (not is_soldier and not is_nami) else 16.0)
	projectiles.append({
		"origin": origin,
		"pos": origin,
		"prev_pos": origin,
		"last_pos": dest,
		"total_dist": maxf(16.0, origin.distance_to(dest)),
		"start_lift": start_lift,
		"arc_h": arc_h,
		"target_uid": target_uid,
		"dmg": dmg,
		"speed": speed,
		"primary": primary,
		"secondary": sec,
		"res_stacks": res_stacks,
		"soldier": meta.get("soldier", null),
		"source_tag": "ari" if is_ari else ("nami" if is_nami else ("soldier" if is_soldier else "tower")),
	})

func _find_enemy_by_uid(uid: int) -> Dictionary:
	for e in enemies:
		if int(e["uid"]) == uid and float(e["hp"]) > 0.0:
			return e
	return {}

func _find_target_for_mode(pos: Vector2, max_r: float, mode: String, exclude_uids: Array = []) -> Dictionary:
	if mode != "threat":
		return _find_closest_enemy(pos, max_r, false, exclude_uids)
	var best := {}
	var best_rank := -1
	var best_d := max_r
	for e in enemies:
		if float(e["hp"]) <= 0.0 or exclude_uids.has(int(e["uid"])):
			continue
		var d := pos.distance_to(Vector2(e["pos"]))
		if d > max_r:
			continue
		var rnk := GameData.get_enemy_threat_rank(String(e.get("kind", "")))
		if rnk > best_rank or (rnk == best_rank and d < best_d):
			best_rank = rnk
			best_d = d
			best = e
	return best

func _find_closest_enemy(pos: Vector2, max_r: float, _unused: bool = false, exclude_uids: Array = []) -> Dictionary:
	var best := {}
	var best_d := max_r
	for e in enemies:
		if float(e["hp"]) <= 0.0 or exclude_uids.has(int(e["uid"])):
			continue
		var d := pos.distance_to(Vector2(e["pos"]))
		if d <= best_d:
			best_d = d
			best = e
	return best

func _find_priority_enemy(pos: Vector2, max_r: float, prioritize_thief: bool) -> Dictionary:
	if prioritize_thief:
		var best_t := {}
		var best_td := max_r
		for e in enemies:
			if float(e["hp"]) > 0.0 and bool(e["is_thief"]):
				var d := pos.distance_to(Vector2(e["pos"]))
				if d <= best_td:
					best_td = d
					best_t = e
		if not best_t.is_empty():
			return best_t
	return _find_closest_enemy(pos, max_r)

func _find_enemies_sorted(pos: Vector2, max_r: float) -> Array:
	var list: Array = []
	for e in enemies:
		if float(e["hp"]) > 0.0 and pos.distance_to(Vector2(e["pos"])) <= max_r:
			list.append(e)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return pos.distance_to(Vector2(a["pos"])) < pos.distance_to(Vector2(b["pos"]))
	)
	return list

func _find_injured_ally(pos: Vector2, max_r: float, exclude = null) -> Dictionary:
	var best := {}
	var best_score := 0.99
	if not bool(nami["ko"]) and nami != exclude and pos.distance_to(Vector2(nami["pos"])) <= max_r:
		var nr := float(nami["hp"]) / maxf(1.0, float(nami["max_hp"]))
		if nr < best_score:
			best_score = nr
			best = nami
	for s in soldiers:
		if float(s["hp"]) > 0.0 and s != exclude and pos.distance_to(Vector2(s["pos"])) <= max_r:
			var sr := float(s["hp"]) / maxf(1.0, float(s["max_hp"]))
			var cr := float(s.get("color_integrity", 100.0)) / 100.0
			var needs_heal := (sr < 0.99) or (cr < 0.85)
			var score := minf(sr, cr)
			if needs_heal and score < best_score:
				best_score = score
				best = s
	return best

func _find_blocking_ally(ep: Vector2) -> Dictionary:
	if not bool(nami["ko"]) and ep.distance_to(Vector2(nami["pos"])) <= 26.0:
		return nami
	for s in soldiers:
		if float(s["hp"]) > 0.0 and (String(s["role"]) == "melee_guard" or String(s["role"]) == "cavalry" or String(s["role"]) == "siege_cart"):
			if ep.distance_to(Vector2(s["pos"])) <= 26.0:
				return s
	return {}

func _nearest_intact_wall(ep: Vector2) -> Dictionary:
	var best := {}
	var best_d := 99999.0
	for w in walls:
		if not bool(w["breached"]):
			var d := dist_to_segment(ep, Vector2(w["p0"]), Vector2(w["p1"]))
			if d < best_d:
				best_d = d
				best = w
	return best

func _nearest_breached_wall(ep: Vector2) -> Dictionary:
	var best := {}
	var best_d := 99999.0
	for w in walls:
		if bool(w["breached"]):
			var d := ep.distance_to(Vector2(w["pos"]))
			if d < best_d:
				best_d = d
				best = w
	return best

func _find_best_dropped_pigment(pos: Vector2, prioritize_rarity: bool) -> Dictionary:
	var best := {}
	var best_score := -99999.0
	for dp in dropped_pigments:
		var tier := String(GameData.COLORS.get(String(dp["color"]), {}).get("tier", "C"))
		var rank := float(GameData.get_tier_rank(tier))
		var dist := pos.distance_to(Vector2(dp["pos"]))
		var score := (rank * 500.0 if prioritize_rarity else 0.0) - dist
		if score > best_score:
			best_score = score
			best = dp
	return best
