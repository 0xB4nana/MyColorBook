class_name Fortress25DRenderer
extends RefCounted

static var _tex_cache: Dictionary = {}

static func _tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex_cache[path]

static func _draw_crayon_poly(cv: CanvasItem, pts: PackedVector2Array, fill: Color, outline: Color = UITheme.COL_INK, bw: float = 1.8) -> void:
	cv.draw_colored_polygon(pts, fill)
	var ring := pts.duplicate()
	ring.append(pts[0])
	cv.draw_polyline(ring, outline, bw)

static func draw_illustrated_ground_plate(cv: CanvasItem, citadel_pos: Vector2, zoom: float, to_screen: Callable, bloom: float) -> bool:
	var ptex := _tex("res://assets_zine/env/battlefield_page1_bw.png")
	if ptex == null:
		return false
	var tl := to_screen.call(citadel_pos + Vector2(-575.0, -305.0)) as Vector2
	var br := to_screen.call(citadel_pos + Vector2(505.0, 275.0)) as Vector2
	var mod := Color.WHITE.lerp(Color("#f0fdf4"), bloom * 0.40)
	cv.draw_texture_rect(ptex, Rect2(tl, br - tl), false, mod)
	return true

static func draw_citadel_floor_wash(cv: CanvasItem, grid_tiles: Array, zoom: float, to_screen: Callable, lift_y: float = -12.0) -> void:
	for row in grid_tiles:
		for tile in row:
			var terrain_u := String(tile["terrain"])
			if terrain_u != "CITADEL" and terrain_u != "CITADEL_WALL":
				continue
			var gx := int(tile["gx"])
			var gy := int(tile["gy"])
			var p_n := to_screen.call(BattleEngine.grid_to_world(float(gx), float(gy))) as Vector2
			var p_e := to_screen.call(BattleEngine.grid_to_world(float(gx + 1), float(gy))) as Vector2
			var p_s := to_screen.call(BattleEngine.grid_to_world(float(gx + 1), float(gy + 1))) as Vector2
			var p_w := to_screen.call(BattleEngine.grid_to_world(float(gx), float(gy + 1))) as Vector2
			var lift := Vector2(0.0, lift_y * zoom)
			var quad := PackedVector2Array([p_n + lift, p_e + lift, p_s + lift, p_w + lift])
			var tint := _citadel_rainbow_tint(gx, gy)
			tint.a = 0.68
			_draw_crayon_poly(cv, quad, tint, Color(0.12, 0.10, 0.08, 0.42), 1.1)
static func _draw_ground_dashes(cv: CanvasItem, c: Vector2, zoom: float) -> void:
	for i in range(3):
		var dy := float(i) * 2.5 * zoom
		var hw := (8.0 - float(i) * 2.0) * zoom
		cv.draw_line(c + Vector2(-hw, dy), c + Vector2(hw, dy), Color(0.11, 0.09, 0.08, 0.55), maxf(1.0, 1.3 * zoom))

static func _draw_stars_badge(cv: CanvasItem, font: Font, center_pos: Vector2, star: int, extra: String, fsz: int) -> void:
	var txt := "★".repeat(maxi(1, star)) + extra
	var sz := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
	var r := Rect2(center_pos.x - sz.x * 0.5 - 4.0, center_pos.y - sz.y + 1.0, sz.x + 8.0, sz.y + 3.0)
	cv.draw_rect(r, Color(1.0, 0.99, 0.94, 0.88), true)
	cv.draw_rect(r, Color(0.12, 0.10, 0.08, 0.45), false, 1.0)
	cv.draw_string(font, Vector2(r.position.x + 4.0, center_pos.y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color("#b45309"))

static func _draw_tag_pill(cv: CanvasItem, font: Font, center_pos: Vector2, text: String, text_col: Color, fsz: int) -> void:
	var sz := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
	var r := Rect2(center_pos.x - sz.x * 0.5 - 4.0, center_pos.y - sz.y + 1.0, sz.x + 8.0, sz.y + 3.0)
	cv.draw_rect(r, Color(1.0, 0.99, 0.95, 0.88), true)
	cv.draw_rect(r, Color(0.12, 0.10, 0.08, 0.55), false, 1.0)
	cv.draw_string(font, Vector2(r.position.x + 4.0, center_pos.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, text_col)

static func _draw_hatched_quad(cv: CanvasItem, q: PackedVector2Array, fill: Color, hatch_col: Color, outline: Color, bw: float, steps: int = 5) -> void:
	_draw_crayon_poly(cv, q, fill, outline, bw)
	# q = [top_left, top_right, bot_right, bot_left]
	for i in range(1, steps):
		var t := float(i) / float(steps)
		var p_top := q[0].lerp(q[1], t)
		var p_bot := q[3].lerp(q[2], t)
		cv.draw_line(p_top, p_bot, hatch_col, 1.1)

static func _tile_elev_at(grid_tiles: Array, gx: int, gy: int) -> int:
	if gy < 0 or gy >= grid_tiles.size():
		return -2
	var row: Array = grid_tiles[gy]
	if gx < 0 or gx >= row.size():
		return -2
	var t: Dictionary = row[gx]
	var ter := String(t["terrain"])
	if ter == "WATER" or ter == "MOAT" or ter == "SWAMP" or ter == "BRIDGE":
		return -1
	return int(t.get("elev", 1))

static func _tile_terrain_at(grid_tiles: Array, gx: int, gy: int) -> String:
	if gy < 0 or gy >= grid_tiles.size():
		return "VOID"
	var row: Array = grid_tiles[gy]
	if gx < 0 or gx >= row.size():
		return "VOID"
	return String(row[gx]["terrain"])

static func _citadel_rainbow_tint(gx: int, gy: int) -> Color:
	var tx := clampf(float(gx - BattleEngine.CITADEL_MIN) / float(maxi(1, BattleEngine.CITADEL_MAX - BattleEngine.CITADEL_MIN)), 0.0, 1.0)
	var ty := clampf(float(gy - BattleEngine.CITADEL_MIN) / float(maxi(1, BattleEngine.CITADEL_MAX - BattleEngine.CITADEL_MIN)), 0.0, 1.0)
	var c_nw := Color("#fda4af") # Red-pink
	var c_ne := Color("#fdba74") # Warm orange
	var c_sw := Color("#93c5fd") # Sky blue
	var c_se := Color("#86efac") # Meadow green
	var top := c_nw.lerp(c_ne, tx)
	var bot := c_sw.lerp(c_se, tx)
	return top.lerp(bot, ty).lerp(Color("#fffef9"), 0.35)

static func _draw_textured_quad(cv: CanvasItem, quad: PackedVector2Array, tex: Texture2D, mod: Color, uvs: PackedVector2Array) -> bool:
	if tex == null:
		return false
	cv.draw_polygon(quad, PackedColorArray([mod, mod, mod, mod]), uvs, tex)
	return true

static func draw_25d_tile(cv: CanvasItem, tile: Dictionary, zoom: float, to_screen: Callable, bloom: float, time_s: float, grid_tiles: Array = []) -> void:
	var gx := int(tile["gx"])
	var gy := int(tile["gy"])
	var terrain := String(tile["terrain"])
	var elev := int(tile.get("elev", 1))
	var is_sunken := (terrain == "WATER" or terrain == "MOAT" or terrain == "SWAMP" or terrain == "BRIDGE")
	var eff_elev := -1 if is_sunken else elev

	var p_n := to_screen.call(BattleEngine.grid_to_world(float(gx), float(gy))) as Vector2
	var p_e := to_screen.call(BattleEngine.grid_to_world(float(gx + 1), float(gy))) as Vector2
	var p_s := to_screen.call(BattleEngine.grid_to_world(float(gx + 1), float(gy + 1))) as Vector2
	var p_w := to_screen.call(BattleEngine.grid_to_world(float(gx), float(gy + 1))) as Vector2

	var lift := Vector2(0.0, -float(eff_elev) * 9.0 * zoom)
	var top := PackedVector2Array([p_n + lift, p_e + lift, p_s + lift, p_w + lift])

	var is_cit := (terrain == "CITADEL" or terrain == "CITADEL_WALL")
	var is_water_bed := (terrain == "WATER" or terrain == "MOAT" or terrain == "BRIDGE")
	var on_moat_ring := ((gx == 4 or gx == 10 or gy == 4 or gy == 10) and gx >= 4 and gx <= 10 and gy >= 4 and gy <= 10)
	var bw_fill := Color("#fbf5e6")
	if terrain == "WATER":
		bw_fill = Color("#dbe8ee")
	elif terrain == "MOAT" or (terrain == "BRIDGE" and on_moat_ring):
		bw_fill = Color("#cedee7")
	elif terrain == "SWAMP":
		bw_fill = Color("#dad4c5")
	elif terrain == "RUINS":
		bw_fill = Color("#efe7d7")
	elif terrain == "BRIDGE":
		bw_fill = Color("#dbe8ee")
	elif elev == 2:
		bw_fill = Color("#f3ecdc")
	elif is_cit:
		bw_fill = _citadel_rainbow_tint(gx, gy)

	var col_fill := bw_fill
	if not is_cit and bloom > 0.0:
		var target := Color("#dcfce7")
		if is_water_bed: target = Color("#bae6fd")
		elif terrain == "SWAMP": target = Color("#a3b899")
		elif terrain == "FOREST": target = Color("#bbf7d0")
		elif terrain == "MOUNTAIN" or terrain == "RUINS": target = Color("#e7e5e4")
		col_fill = bw_fill.lerp(target, bloom)

	# 2.5D Textured & Inked Cliff / Riverbank Extrusions for diorama depth
	var sw_neighbor := _tile_elev_at(grid_tiles, gx, gy + 1) if not grid_tiles.is_empty() else (0 if gy == 14 else 1)
	var se_neighbor := _tile_elev_at(grid_tiles, gx + 1, gy) if not grid_tiles.is_empty() else (0 if gx == 14 else 1)
	var cliff_tex := _tex("res://assets_zine/env/tile_cliff_side.png")

	if eff_elev > sw_neighbor:
		var drop_lvl_sw := -1.85 if sw_neighbor == -2 else float(maxi(-1, sw_neighbor))
		var drop_sw := Vector2(0.0, -drop_lvl_sw * 9.0 * zoom)
		var left_face := PackedVector2Array([p_w + lift, p_s + lift, p_s + drop_sw, p_w + drop_sw])
		var cu_off := float((gx + gy) % 3) * 0.25
		var cliff_uvs := PackedVector2Array([Vector2(cu_off, 0.0), Vector2(cu_off + 0.5, 0.0), Vector2(cu_off + 0.5, 0.72), Vector2(cu_off, 0.72)])
		var wall_mod := Color("#fffaf0") if not is_cit else col_fill.lerp(Color.WHITE, 0.35)
		if _draw_textured_quad(cv, left_face, cliff_tex, wall_mod, cliff_uvs):
			var ring_l := left_face.duplicate()
			ring_l.append(left_face[0])
			cv.draw_polyline(ring_l, UITheme.COL_INK, 1.35)
		else:
			var wall_col := Color("#ebe1cc") if not is_cit else col_fill.darkened(0.14)
			_draw_hatched_quad(cv, left_face, wall_col, Color(0.16, 0.13, 0.10, 0.45), UITheme.COL_INK, 1.4, 6 if sw_neighbor == -2 else 4)
	if eff_elev > se_neighbor:
		var drop_lvl_se := -1.85 if se_neighbor == -2 else float(maxi(-1, se_neighbor))
		var drop_se := Vector2(0.0, -drop_lvl_se * 9.0 * zoom)
		var right_face := PackedVector2Array([p_s + lift, p_e + lift, p_e + drop_se, p_s + drop_se])
		var cu_off_r := float((gx * 2 + gy) % 3) * 0.25
		var cliff_uvs_r := PackedVector2Array([Vector2(cu_off_r, 0.12), Vector2(cu_off_r + 0.5, 0.12), Vector2(cu_off_r + 0.5, 0.86), Vector2(cu_off_r, 0.86)])
		var wall_mod_r := Color("#e9dec8") if not is_cit else col_fill.darkened(0.12)
		if _draw_textured_quad(cv, right_face, cliff_tex, wall_mod_r, cliff_uvs_r):
			var ring_r := right_face.duplicate()
			ring_r.append(right_face[0])
			cv.draw_polyline(ring_r, UITheme.COL_INK, 1.35)
		else:
			var wall_col_r := Color("#ddd0b6") if not is_cit else col_fill.darkened(0.22)
			_draw_hatched_quad(cv, right_face, wall_col_r, Color(0.16, 0.13, 0.10, 0.55), UITheme.COL_INK, 1.4, 6 if se_neighbor == -2 else 4)

	# Determine Illustrated Tile Asset + Mod Tint
	var tex_name := "tile_grass_b" if ((gx * 3 + gy * 5) % 3 == 0) else "tile_grass_a"
	if terrain == "FOREST":
		tex_name = "tile_forest_floor"
	elif terrain == "MOAT" or (terrain == "BRIDGE" and on_moat_ring):
		tex_name = "tile_moat"
	elif terrain == "WATER" or terrain == "BRIDGE":
		tex_name = "tile_water"
	elif terrain == "SWAMP":
		tex_name = "tile_swamp"
	elif terrain == "MOUNTAIN":
		tex_name = "tile_mountain_base"
	elif terrain == "RUINS":
		tex_name = "tile_ruins_base"
	elif terrain == "CRACKED":
		tex_name = "tile_cracked"
	elif is_cit:
		tex_name = "tile_courtyard"

	var tile_tex := _tex("res://assets_zine/env/%s.png" % tex_name)
	var tex_mod := Color.WHITE
	if is_cit:
		tex_mod = _citadel_rainbow_tint(gx, gy)
	elif elev == 2 and terrain == "GRASS":
		tex_mod = Color("#f6efe0")
	if not is_cit and bloom > 0.0:
		var bloom_wash := Color("#dcfce7")
		if is_water_bed: bloom_wash = Color("#bae6fd")
		elif terrain == "SWAMP": bloom_wash = Color("#a7bd9e")
		elif terrain == "FOREST": bloom_wash = Color("#bbf7d0")
		elif terrain == "MOUNTAIN" or terrain == "RUINS": bloom_wash = Color("#ede9df")
		tex_mod = Color.WHITE.lerp(bloom_wash, bloom * 0.48)

	if is_water_bed or terrain == "SWAMP":
		if tile_tex != null:
			if is_water_bed:
				# Layer 1: Seamless flowing ink river/moat texture across shared world UVs
				var uv_sc := 0.45
				var drift1 := Vector2(time_s * 0.11 + sin(time_s * 1.1 + float(gy) * 0.4) * 0.02, time_s * 0.075)
				var uvs1 := PackedVector2Array([
					Vector2(float(gx), float(gy)) * uv_sc + drift1,
					Vector2(float(gx + 1), float(gy)) * uv_sc + drift1,
					Vector2(float(gx + 1), float(gy + 1)) * uv_sc + drift1,
					Vector2(float(gx), float(gy + 1)) * uv_sc + drift1,
				])
				_draw_textured_quad(cv, top, tile_tex, tex_mod, uvs1)
				# Layer 2: Counter-drifting shimmering watercolor foam & wave crests
				var foam_tex := _tex("res://assets_zine/env/tile_water_foam.png")
				if foam_tex != null:
					var drift2 := Vector2(-time_s * 0.07, time_s * 0.115)
					var uvs2 := PackedVector2Array([
						Vector2(float(gx), float(gy)) * 0.62 + drift2,
						Vector2(float(gx + 1), float(gy)) * 0.62 + drift2,
						Vector2(float(gx + 1), float(gy + 1)) * 0.62 + drift2,
						Vector2(float(gx), float(gy + 1)) * 0.62 + drift2,
					])
					var foam_a := 0.50 + 0.22 * sin(time_s * 2.4 + float(gx * 2 + gy) * 0.7)
					_draw_textured_quad(cv, top, foam_tex, Color(1.0, 1.0, 1.0, foam_a), uvs2)
			else:
				var suv := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
				_draw_textured_quad(cv, top, tile_tex, tex_mod, suv)
		else:
			cv.draw_colored_polygon(top, col_fill)

		var t_n := _tile_terrain_at(grid_tiles, gx, gy - 1)
		var t_e := _tile_terrain_at(grid_tiles, gx + 1, gy)
		var t_s := _tile_terrain_at(grid_tiles, gx, gy + 1)
		var t_w := _tile_terrain_at(grid_tiles, gx - 1, gy)
		var same_water := func(nt: String) -> bool:
			if terrain == "SWAMP":
				return nt == "SWAMP"
			return nt == "WATER" or nt == "MOAT" or nt == "BRIDGE"
		var bcol := Color(0.16, 0.14, 0.12, 0.82)
		var c_center := (top[0] + top[2]) * 0.5
		var foam_pulse := 0.38 + 0.22 * sin(time_s * 2.8 + float(gx + gy))
		var shore_foam := Color(0.96, 0.99, 1.0, foam_pulse)
		if not same_water.call(t_n):
			if is_water_bed: cv.draw_line(top[0].lerp(c_center, 0.08), top[1].lerp(c_center, 0.08), shore_foam, 2.0 * zoom)
			cv.draw_line(top[0], top[1], bcol, 1.45)
		if not same_water.call(t_e):
			if is_water_bed: cv.draw_line(top[1].lerp(c_center, 0.08), top[2].lerp(c_center, 0.08), shore_foam, 2.0 * zoom)
			cv.draw_line(top[1], top[2], bcol, 1.45)
		if not same_water.call(t_s):
			if is_water_bed: cv.draw_line(top[2].lerp(c_center, 0.08), top[3].lerp(c_center, 0.08), shore_foam, 2.0 * zoom)
			cv.draw_line(top[2], top[3], bcol, 1.45)
		if not same_water.call(t_w):
			if is_water_bed: cv.draw_line(top[3].lerp(c_center, 0.08), top[0].lerp(c_center, 0.08), shore_foam, 2.0 * zoom)
			cv.draw_line(top[3], top[0], bcol, 1.45)
	else:
		var uv_top := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		if terrain == "GRASS" or terrain == "FOREST":
			var uv_g := 0.58
			uv_top = PackedVector2Array([
				Vector2(float(gx), float(gy)) * uv_g,
				Vector2(float(gx + 1), float(gy)) * uv_g,
				Vector2(float(gx + 1), float(gy + 1)) * uv_g,
				Vector2(float(gx), float(gy + 1)) * uv_g,
			])
		if not _draw_textured_quad(cv, top, tile_tex, tex_mod, uv_top):
			cv.draw_colored_polygon(top, col_fill)
		var edge_alpha := 0.24 if (terrain == "GRASS" or terrain == "FOREST" or terrain == "MOUNTAIN") else (0.48 if is_cit else 0.58)
		var ring_top := top.duplicate()
		ring_top.append(top[0])
		cv.draw_polyline(ring_top, Color(0.20, 0.17, 0.14, edge_alpha), 1.15)

	# Animated Swamp Ink Bubbles
	if terrain == "SWAMP":
		var center := (top[0] + top[2]) * 0.5
		var rip := sin(time_s * 2.0 + float(gx * 2 + gy)) * 2.0 * zoom
		var bub_t := fmod(time_s * 0.8 + float(gx + gy) * 0.37, 1.0)
		var bx := center.x + sin(float(gx * 5 + gy)) * 6.0 * zoom + rip * 0.3
		var by := center.y + (2.0 - bub_t * 8.0) * zoom
		cv.draw_circle(Vector2(bx, by), (2.2 - bub_t * 0.6) * zoom, Color(0.14, 0.13, 0.12, 0.72 - bub_t * 0.45))

static func draw_pop_up_props(cv: CanvasItem, tile: Dictionary, zoom: float, to_screen: Callable, bloom: float, rot_steps: int = 0, battle: BattleEngine = null, time_s: float = 0.0) -> void:
	var terrain := String(tile["terrain"])
	var gx := int(tile["gx"])
	var gy := int(tile["gy"])
	var elev := int(tile.get("elev", 1))
	var eff_elev := -1 if (terrain == "WATER" or terrain == "MOAT" or terrain == "SWAMP" or terrain == "BRIDGE") else elev
	var c := (to_screen.call(BattleEngine.tile_center_world(gx, gy)) as Vector2) + Vector2(0.0, -float(eff_elev) * 9.0 * zoom)
	var gt: Array = battle.grid_tiles if battle != null else []

	# Subtle bush on scattered grass tiles outside citadel/moat
	if terrain == "GRASS":
		if (gx < 4 or gx > 10 or gy < 4 or gy > 10) and ((gx * 17 + gy * 31) % 29 == 0):
			var bsh := _tex("res://assets_zine/env/prop_bush.png")
			if bsh != null:
				var bsz := Vector2(36.0, 32.0) * zoom
				cv.draw_texture_rect(bsh, Rect2(c - Vector2(bsz.x * 0.5, bsz.y - 6.0 * zoom), bsz), false)
		return

	if terrain != "FOREST" and terrain != "MOUNTAIN" and terrain != "BRIDGE" and terrain != "RUINS" and terrain != "SWAMP":
		return

	if terrain == "BRIDGE":
		# Raise deck cleanly above sunken water bed & orient across water direction
		var deck_c := (to_screen.call(BattleEngine.tile_center_world(gx, gy)) as Vector2) + Vector2(0.0, -10.0 * zoom)
		var btex := _tex("res://assets_zine/env/prop_bridge.png")
		if btex != null:
			var bsz := Vector2(64.0, 52.0) * zoom
			var w_ns := (_tile_terrain_at(gt, gx, gy - 1) in ["WATER", "MOAT"]) or (_tile_terrain_at(gt, gx, gy + 1) in ["WATER", "MOAT"])
			var w_ew := (_tile_terrain_at(gt, gx - 1, gy) in ["WATER", "MOAT"]) or (_tile_terrain_at(gt, gx + 1, gy) in ["WATER", "MOAT"])
			var spans_ew := (not w_ew) or w_ns
			var flip_x := (spans_ew != (rot_steps % 2 == 1))
			if flip_x:
				cv.draw_set_transform(deck_c + Vector2(0.0, -bsz.y * 0.12), 0.0, Vector2(-1.0, 1.0))
				cv.draw_texture_rect(btex, Rect2(-bsz * 0.5, bsz), false)
				cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			else:
				cv.draw_texture_rect(btex, Rect2(deck_c - Vector2(bsz.x * 0.5, bsz.y * 0.62), bsz), false)
			return
		var arch := Rect2(deck_c - Vector2(24.0, 8.0) * zoom, Vector2(48.0, 16.0) * zoom)
		cv.draw_rect(arch, Color("#fafaf9") if bloom < 0.5 else Color("#fef3c7"), true)
		cv.draw_rect(arch, UITheme.COL_INK, false, 1.8)
		return

	if terrain == "RUINS":
		var ru_name := "prop_ruins_2" if ((gx + gy) % 2 == 1) else "prop_ruins"
		var rutex := _tex("res://assets_zine/env/%s.png" % ru_name)
		if rutex != null:
			var rusz := Vector2(68.0, 68.0) * zoom
			cv.draw_texture_rect(rutex, Rect2(c - Vector2(rusz.x * 0.5, rusz.y - 10.0 * zoom), rusz), false)
			return
	elif terrain == "SWAMP":
		if (gx + gy) % 2 == 0:
			var swtex := _tex("res://assets_zine/env/prop_swamp.png")
			if swtex != null:
				var swsz := Vector2(74.0, 52.0) * zoom
				cv.draw_texture_rect(swtex, Rect2(c - Vector2(swsz.x * 0.48, swsz.y * 0.54), swsz), false)
		return

	if terrain == "FOREST":
		var f_key := "%d,%d" % [gx, gy]
		var is_burning: bool = (battle != null and battle.burning_tiles.has(f_key))
		_draw_ground_dashes(cv, c + Vector2(0, 4 * zoom), zoom)
		var pname := "prop_pine_1" if (gx + gy) % 2 == 0 else "prop_pine_2"
		var ptex := _tex("res://assets_zine/env/%s.png" % pname)
		if ptex != null:
			var psz := Vector2(58.0, 66.0) * zoom
			var mod := Color.WHITE.lerp(Color("#86efac"), bloom * 0.55)
			if is_burning:
				mod = mod.lerp(Color("#fb923c"), 0.58)
			cv.draw_texture_rect(ptex, Rect2(c - Vector2(psz.x * 0.5, psz.y - 6.0 * zoom), psz), false, mod)
		else:
			var tree_col := Color("#fffef9").lerp(Color("#4ade80"), bloom)
			if is_burning:
				tree_col = Color("#fb923c")
			var tri := PackedVector2Array([c + Vector2(0, -28 * zoom), c + Vector2(12 * zoom, -2 * zoom), c + Vector2(-12 * zoom, -2 * zoom)])
			_draw_crayon_poly(cv, tri, tree_col, UITheme.COL_INK, 1.8)
			cv.draw_line(c + Vector2(0, -2 * zoom), c + Vector2(0, 5 * zoom), UITheme.COL_INK, 2.2)
		if is_burning:
			# Flickering wax-crayon fire tongues & rising ember sparks
			var phase := time_s * 9.0 + float(gx * 3 + gy * 5)
			for fi in range(3):
				var fx_off := (float(fi) - 1.0) * 8.5 * zoom
				var fh := (15.0 + 6.0 * sin(phase + float(fi) * 2.1)) * zoom
				var sway := sin(phase * 1.3 + float(fi)) * 3.0 * zoom
				var fbase := c + Vector2(fx_off, -2.0 * zoom)
				var outer_tri := PackedVector2Array([
					fbase + Vector2(-5.5 * zoom, 2.0 * zoom),
					fbase + Vector2(sway, -fh),
					fbase + Vector2(5.5 * zoom, 2.0 * zoom),
				])
				_draw_crayon_poly(cv, outer_tri, Color("#ef4444").lerp(Color("#f97316"), 0.45), UITheme.COL_INK, 1.2)
				var inner_tri := PackedVector2Array([
					fbase + Vector2(-2.8 * zoom, 1.5 * zoom),
					fbase + Vector2(sway * 0.7, -fh * 0.62),
					fbase + Vector2(2.8 * zoom, 1.5 * zoom),
				])
				cv.draw_colored_polygon(inner_tri, Color("#fef08a"))
			var spark_p := fmod(time_s * 1.4 + float(gx + gy) * 0.3, 1.0)
			cv.draw_circle(c + Vector2(sin(phase) * 7.0 * zoom, (-12.0 - spark_p * 24.0) * zoom), 2.3 * zoom, Color(1.0, 0.85, 0.25, 1.0 - spark_p))
	elif terrain == "MOUNTAIN":
		var ctex := _tex("res://assets_zine/env/prop_cliff.png")
		if ctex != null:
			var csz := Vector2(68.0, 54.0) * zoom
			cv.draw_texture_rect(ctex, Rect2(c - Vector2(csz.x * 0.5, csz.y - 12.0 * zoom), csz), false)
			return
		var rtex := _tex("res://assets_zine/env/prop_rock.png")
		if rtex != null:
			var rsz := Vector2(46.0, 42.0) * zoom
			cv.draw_texture_rect(rtex, Rect2(c - Vector2(rsz.x * 0.5, rsz.y - 8.0 * zoom), rsz), false)
			return
		var rock_col := Color("#e7e5e4").lerp(Color("#d6d3d1"), bloom)
		var peak := PackedVector2Array([c + Vector2(0, -24 * zoom), c + Vector2(18 * zoom, 4 * zoom), c + Vector2(-18 * zoom, 4 * zoom)])
		_draw_crayon_poly(cv, peak, rock_col, UITheme.COL_INK, 2.0)

static func _bastion_tint(gx: int, gy: int) -> Color:
	if gx == 5 and gy == 5: return Color("#fecdd3")
	if gx == 9 and gy == 5: return Color("#bbf7d0")
	if gx == 9 and gy == 9: return Color("#bfdbfe")
	if gx == 5 and gy == 9: return Color("#e9d5ff")
	if gy == 5: return Color("#fef08a")
	if gx == 9: return Color("#a7f3d0")
	if gy == 9: return Color("#fbcfe8")
	return Color("#fed7aa")

static func draw_wall_tile_25d(cv: CanvasItem, gx: int, gy: int, wall_dict: Dictionary, is_tower_slot: bool, is_selected: bool, breach_locked: bool, zoom: float, to_screen: Callable, font: Font, lift_y: float = -27.0) -> void:
	var c := (to_screen.call(BattleEngine.tile_center_world(gx, gy)) as Vector2) + Vector2(0, lift_y * zoom)
	var w_idx := int(wall_dict["idx"])
	var breached := bool(wall_dict["breached"])
	var hp := float(wall_dict["hp"])
	var max_hp := maxf(1.0, float(wall_dict["max_hp"]))
	var wsz := Vector2(108.0, 108.0) * zoom
	var dst := Rect2(c - Vector2(wsz.x * 0.5, wsz.y * 0.75), wsz)
	var is_mid := (gx == 7 and gy == 5) or (gx == 9 and gy == 7) or (gx == 7 and gy == 9) or (gx == 5 and gy == 7)

	# Keep bastions intact under towers even when adjacent wall is breached
	if breached and not is_tower_slot:
		var br_tex := _tex("res://assets_zine/env/wall_breach.png")
		if br_tex != null:
			var bsz := Vector2(68.0, 54.0) * zoom
			cv.draw_texture_rect(br_tex, Rect2(c - Vector2(bsz.x * 0.5, bsz.y * 0.75), bsz), false)
		return

	if breached and gx == 7 and gy == 9:
		var btxt := "BREACH LOCKED!" if breach_locked else "BREACHED!"
		var bcol := Color("#e11d48") if breach_locked else Color("#f97316")
		_draw_tag_pill(cv, font, c + Vector2(0, -68 * zoom), btxt, bcol, maxi(8, int(9 * zoom)))

	var edge_d := Vector2(1, 0) if (gy == 5 or gy == 9) else Vector2(0, 1)
	var p_a := to_screen.call(BattleEngine.tile_center_world(gx, gy)) as Vector2
	var p_b := to_screen.call(BattleEngine.tile_center_world(gx + int(edge_d.x), gy + int(edge_d.y))) as Vector2
	var scr_dir := p_b - p_a
	var slopes_slash := (scr_dir.x * scr_dir.y) < 0.0

	var tex_name := "wall_tile_bastion"
	var native_slash := false
	var flip_x := false
	var mod := Color.WHITE

	if gx == 7 and gy == 9:
		tex_name = "wall_tile_sw_gate"
		native_slash = false
		flip_x = slopes_slash
	elif is_tower_slot:
		tex_name = "wall_tile_bastion"
		mod = _bastion_tint(gx, gy).lerp(Color.WHITE, 0.52)
	else:
		if w_idx == 0:
			tex_name = "wall_tile_ne"
			native_slash = false
		elif w_idx == 1:
			tex_name = "wall_tile_se"
			native_slash = true
		elif w_idx == 2:
			tex_name = "wall_tile_nw"
			native_slash = true
		else:
			tex_name = "wall_tile_nw"
			native_slash = true
		flip_x = (slopes_slash != native_slash)

	var has_shield := float(wall_dict.get("shield_hp", 0.0)) > 0.0
	if has_shield:
		mod = mod.lerp(Color("#bae6fd"), 0.24)
	if is_selected:
		mod = mod.lightened(0.18)

	var wtex := _tex("res://assets_zine/env/%s.png" % tex_name)
	if wtex != null:
		if flip_x:
			cv.draw_set_transform(dst.get_center(), 0.0, Vector2(-1.0, 1.0))
			cv.draw_texture_rect(wtex, Rect2(-dst.size * 0.5, dst.size), false, mod)
			cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			cv.draw_texture_rect(wtex, dst, false, mod)

	if is_mid and (hp < max_hp - 0.5 or has_shield):
		var bar_c := c + Vector2(0, -68.0 * zoom)
		var bw := 36.0 * zoom
		cv.draw_rect(Rect2(bar_c - Vector2(bw * 0.5, 2.0), Vector2(bw, 4.5 * zoom)), Color("#1c1917"), true)
		cv.draw_rect(Rect2(bar_c - Vector2(bw * 0.5, 2.0), Vector2(bw * clampf(hp / max_hp, 0.0, 1.0), 4.5 * zoom)), Color("#22c55e"), true)
		if has_shield:
			var sratio := clampf(float(wall_dict.get("shield_hp", 0.0)) / max_hp, 0.12, 1.0)
			cv.draw_rect(Rect2(bar_c - Vector2(bw * 0.5, 2.0 + 4.0 * zoom), Vector2(bw * sratio, 3.2 * zoom)), Color("#38bdf8"), true)

static func draw_corner_bastion_pier(cv: CanvasItem, wpos: Vector2, col: Color, zoom: float, to_screen: Callable, lift_y: float = -27.0) -> void:
	var c := (to_screen.call(wpos) as Vector2) + Vector2(0, lift_y * zoom)
	var ph := 28.0 * zoom
	var rx := 13.0 * zoom
	var ry := 7.5 * zoom
	var p_w := c + Vector2(-rx, 0.0)
	var p_s := c + Vector2(0.0, ry)
	var p_e := c + Vector2(rx, 0.0)
	var p_n := c + Vector2(0.0, -ry)
	var up := Vector2(0.0, -ph)

	var left_f := PackedVector2Array([p_w + up, p_s + up, p_s, p_w])
	var right_f := PackedVector2Array([p_s + up, p_e + up, p_e, p_s])
	_draw_hatched_quad(cv, left_f, col.lightened(0.08), Color(col.r * 0.5, col.g * 0.5, col.b * 0.5, 0.35), UITheme.COL_INK, 1.8, 3)
	_draw_hatched_quad(cv, right_f, col.darkened(0.14), Color(col.r * 0.45, col.g * 0.45, col.b * 0.45, 0.42), UITheme.COL_INK, 1.8, 3)
	var cap := PackedVector2Array([p_n + up, p_e + up, p_s + up, p_w + up])
	_draw_crayon_poly(cv, cap, col.lightened(0.28), UITheme.COL_INK, 1.8)

static func draw_diamond_wall_25d(cv: CanvasItem, w: Dictionary, zoom: float, to_screen: Callable, is_selected: bool, breach_locked: bool, font: Font, lift_y: float = -27.0) -> void:
	var a_raw := (to_screen.call(w["p0"]) as Vector2) + Vector2(0, lift_y * zoom)
	var b_raw := (to_screen.call(w["p1"]) as Vector2) + Vector2(0, lift_y * zoom)
	var a := a_raw.lerp(b_raw, 0.05)
	var b := b_raw.lerp(a_raw, 0.05)
	var breached := bool(w["breached"])
	var hp := float(w["hp"])
	var max_hp := maxf(1.0, float(w["max_hp"]))
	var wall_h := 22.0 * zoom
	var mh := 6.0 * zoom
	var w_idx := int(w["idx"])

	if breached:
		var mid := (a + b) * 0.5
		var br_tex := _tex("res://assets_zine/env/wall_breach.png")
		if br_tex != null:
			var bsz := Vector2(68.0, 54.0) * zoom
			cv.draw_texture_rect(br_tex, Rect2(mid - Vector2(bsz.x * 0.5, bsz.y * 0.72), bsz), false)
		else:
			cv.draw_line(a, a.lerp(b, 0.30), Color("#f97316"), 4.0 * zoom)
			cv.draw_line(b, b.lerp(a, 0.30), Color("#f97316"), 4.0 * zoom)
		var btxt := "BREACH LOCKED!" if breach_locked else "BREACHED!"
		var bcol := Color("#e11d48") if breach_locked else Color("#f97316")
		cv.draw_circle(mid, 14.0 * zoom, Color(bcol.r, bcol.g, bcol.b, 0.22))
		_draw_tag_pill(cv, font, mid + Vector2(0, -14 * zoom), btxt, bcol, maxi(8, int(9 * zoom)))
		return

	# Slender Image-2-style hand-inked 2.5D crenellated rainbow-crayon ramparts
	var wall_grad_pairs := [
		[Color("#fb923c"), Color("#4ade80")], # 0: NE orange -> green
		[Color("#38bdf8"), Color("#a855f7")], # 1: SE sky blue -> purple
		[Color("#a855f7"), Color("#ef4444")], # 2: SW Gate purple/amber -> red
		[Color("#fb7185"), Color("#facc15")], # 3: NW red-pink -> yellow
	]
	var pair: Array = wall_grad_pairs[w_idx % 4]
	var c0: Color = pair[0]
	var c1: Color = pair[1]
	if is_selected:
		c0 = c0.lightened(0.20)
		c1 = c1.lightened(0.20)

	# Determine inward perpendicular offset for 3D parapet walkway bevel
	var citadel_c := (to_screen.call(BattleEngine.CITADEL_POS) as Vector2) + Vector2(0, lift_y * zoom)
	var mid_ab := (a + b) * 0.5
	var inward := (citadel_c - mid_ab).normalized() * (5.5 * zoom)
	var segs := 5

	# Parapet top walkway & wall elevation segments with smooth rainbow crayon gradient
	for si in range(segs):
		var t0 := float(si) / float(segs)
		var t1 := float(si + 1) / float(segs)
		var p0 := a.lerp(b, t0)
		var p1 := a.lerp(b, t1)
		var scol := c0.lerp(c1, (t0 + t1) * 0.5)
		var top_q := PackedVector2Array([p0 - Vector2(0, wall_h) + inward, p1 - Vector2(0, wall_h) + inward, p1 - Vector2(0, wall_h), p0 - Vector2(0, wall_h)])
		_draw_crayon_poly(cv, top_q, scol.lightened(0.28), Color(0.11, 0.09, 0.08, 0.65), 1.3)

		var face_q := PackedVector2Array([p0 - Vector2(0, wall_h), p1 - Vector2(0, wall_h), p1, p0])
		_draw_hatched_quad(cv, face_q, scol, Color(scol.r * 0.52, scol.g * 0.52, scol.b * 0.52, 0.36), UITheme.COL_INK, 1.8, 3)

	# Horizontal stone masonry course across wall face
	var mid_h0 := a - Vector2(0, wall_h * 0.52)
	var mid_h1 := b - Vector2(0, wall_h * 0.52)
	cv.draw_line(mid_h0, mid_h1, Color(0.11, 0.09, 0.08, 0.42), 1.2)

	# 5 Crenellated Merlons along top edge
	for mi in range(5):
		var mt0 := 0.06 + float(mi) * 0.19
		var mt1 := mt0 + 0.11
		var mp0 := a.lerp(b, mt0) - Vector2(0, wall_h)
		var mp1 := a.lerp(b, mt1) - Vector2(0, wall_h)
		var mcol := c0.lerp(c1, (mt0 + mt1) * 0.5).lightened(0.10)
		var mq := PackedVector2Array([mp0 - Vector2(0, mh), mp1 - Vector2(0, mh), mp1, mp0])
		_draw_crayon_poly(cv, mq, mcol, UITheme.COL_INK, 1.6)
		var mtop := PackedVector2Array([mp0 - Vector2(0, mh) + inward * 0.65, mp1 - Vector2(0, mh) + inward * 0.65, mp1 - Vector2(0, mh), mp0 - Vector2(0, mh)])
		_draw_crayon_poly(cv, mtop, mcol.lightened(0.24), UITheme.COL_INK, 1.2)

	# SW Gate Wall: dark iron-barred semicircular archway gate
	if w_idx == 2:
		var gm := (a + b) * 0.5
		var gd := (b - a).normalized()
		var gh := wall_h * 0.72
		var gw := 9.5 * zoom
		var arch := PackedVector2Array([
			gm - gd * gw,
			gm - gd * (gw * 0.88) - Vector2(0, gh * 0.65),
			gm - Vector2(0, gh),
			gm + gd * (gw * 0.88) - Vector2(0, gh * 0.65),
			gm + gd * gw,
		])
		_draw_crayon_poly(cv, arch, Color("#292524"), UITheme.COL_INK, 2.0)
		for bi in [-0.45, 0.0, 0.45]:
			cv.draw_line(gm + gd * (gw * bi), gm + gd * (gw * bi) - Vector2(0, gh * 0.85), Color("#d6d3d1"), 1.3)

	# Shield aura
	if float(w.get("shield_hp", 0.0)) > 0.0:
		cv.draw_line(a - Vector2(0, wall_h + mh), b - Vector2(0, wall_h + mh), Color("#38bdf8"), 3.5)

	# Decluttered HP bar: only visible when damaged or shielded
	if hp < max_hp - 0.5 or float(w.get("shield_hp", 0.0)) > 0.0:
		var mid := (a + b) * 0.5 - Vector2(0, wall_h + mh + 6.0 * zoom)
		var bw := 36.0 * zoom
		cv.draw_rect(Rect2(mid - Vector2(bw * 0.5, 2.0), Vector2(bw, 4.5 * zoom)), Color("#1c1917"), true)
		cv.draw_rect(Rect2(mid - Vector2(bw * 0.5, 2.0), Vector2(bw * clampf(hp / max_hp, 0.0, 1.0), 4.5 * zoom)), Color("#22c55e"), true)

static func draw_tower_plot(cv: CanvasItem, tp: Dictionary, zoom: float, to_screen: Callable, selected: bool, hovered: bool, merge_preview: Dictionary, font: Font, lift_y: float = -14.0, show_sockets: bool = false) -> void:
	var pos := (to_screen.call(tp["pos"]) as Vector2) + Vector2(0, lift_y * zoom)
	var tw: Dictionary = tp["tower"]
	if tw.is_empty():
		var stex := _tex("res://assets_zine/env/plot_socket_tower.png")
		var hi := (selected or hovered or show_sockets)
		if stex != null:
			var ssz := Vector2(36.0, 24.0) * zoom
			var smod := Color("#fef08a") if (selected or hovered) else (Color.WHITE if show_sockets else Color(1.0, 1.0, 1.0, 0.80))
			cv.draw_texture_rect(stex, Rect2(pos - ssz * 0.5, ssz), false, smod)
			if hi:
				cv.draw_arc(pos, 15.0 * zoom, 0.0, TAU, 18, Color("#eab308") if (selected or hovered) else UITheme.COL_INK, 1.8)
				_draw_tag_pill(cv, font, pos + Vector2(0, -14.0 * zoom), String(tp["id"]), UITheme.COL_INK, maxi(7, int(8 * zoom)))
		else:
			var r := 9.0 * zoom
			if not hi:
				cv.draw_arc(pos, r * 0.72, 0.0, TAU, 14, Color(0.15, 0.12, 0.10, 0.25), 1.2)
				return
			var pad_col := Color("#fde047") if (selected or hovered) else Color(1.0, 0.99, 0.94, 0.88)
			cv.draw_circle(pos, r, pad_col)
			cv.draw_arc(pos, r, 0.0, TAU, 18, UITheme.COL_INK, 2.0 if selected else 1.5)
			cv.draw_string(font, pos + Vector2(-6 * zoom, 3.5 * zoom), String(tp["id"]), HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(7, int(8 * zoom)), UITheme.COL_INK)
		return

	var tid := String(tw["tower_id"])
	var p_col := GameData.get_color_hex(String(tw["primary_color"]))
	var s_col_id := String(tw.get("secondary_color", ""))
	var star := int(tw.get("star", 1))
	var res_stacks := int(tw.get("resonance_stacks", 0))
	var ftrack := String(tw.get("fusion_track", "NONE"))

	# 2.5D cardstock drop shadow
	_draw_ground_dashes(cv, pos + Vector2(0, 6 * zoom), zoom)
	var tex_id := "t12_prism" if tid == "t12b_mini_prism" else tid
	var ttex := _tex("res://assets_zine/towers/%s.png" % tex_id)
	var tw_h := (50.0 + float(star) * 4.0) * zoom
	var rec := clampf(float(tp.get("recoil", 0.0)) / 0.18, 0.0, 1.0)
	var rec_pop := sin(rec * PI) * 5.0 * zoom
	if ttex != null:
		var tsz := Vector2(64.0, 82.0) * (1.0 + 0.08 * float(star - 1)) * zoom
		var mod := Color("#fde68a") if tid == "t12b_mini_prism" else Color.WHITE
		if selected:
			mod = mod.lightened(0.22)
		if rec > 0.45:
			cv.draw_arc(pos + Vector2(0, -tsz.y * 0.55), 14.0 * (1.4 - rec) * zoom, 0.0, TAU, 14, p_col, 2.2)
		cv.draw_texture_rect(ttex, Rect2(pos - Vector2(tsz.x * 0.5, tsz.y - 6.0 * zoom + rec_pop), tsz), false, mod)
		if selected:
			cv.draw_arc(pos, 22.0 * zoom, 0.0, TAU, 18, Color("#fde047"), 2.6)
		tw_h = tsz.y - 8.0 * zoom
	else:
		var tw_w := 24.0 * zoom
		tw_h = (26.0 + float(star) * 4.0) * zoom
		var body := Rect2(pos + Vector2(-tw_w * 0.5, -tw_h), Vector2(tw_w, tw_h))
		cv.draw_rect(Rect2(body.position + Vector2(3, 3), body.size), Color(0, 0, 0, 0.20), true)
		cv.draw_rect(body, p_col, true)
		cv.draw_rect(body, Color("#fde047") if selected else UITheme.COL_INK, false, 2.5 if selected else 2.0)
		var roof := PackedVector2Array([body.position + Vector2(-3 * zoom, 0), Vector2(pos.x, body.position.y - 12 * zoom), Vector2(body.end.x + 3 * zoom, body.position.y)])
		_draw_crayon_poly(cv, roof, p_col.darkened(0.15), UITheme.COL_INK, 1.8)

	# Secondary Paint Accent Dot/Collar
	if s_col_id != "":
		var scol := GameData.get_color_hex(s_col_id)
		cv.draw_circle(pos + Vector2(14 * zoom, -10 * zoom), 6.5 * zoom, scol)
		cv.draw_arc(pos + Vector2(14 * zoom, -10 * zoom), 6.5 * zoom, 0.0, TAU, 12, UITheme.COL_INK, 1.6)

	# Minimal golden stars & optional fusion status badge (no cluttered text ID)
	var extra := ""
	if res_stacks > 0:
		extra += " R%d" % res_stacks
	if ftrack == "TRI_UNCOMMON_2_OF_3" or ftrack == "DUAL_RARE_2_OF_3":
		extra += " 2/3"
	if star > 1 or extra != "" or selected:
		_draw_stars_badge(cv, font, pos + Vector2(0.0, -tw_h - 4.0 * zoom), star, extra, maxi(8, int(9 * zoom)))

	if not merge_preview.is_empty() and bool(merge_preview.get("valid", false)):
		cv.draw_arc(pos, 24.0 * zoom, 0.0, TAU, 20, Color("#22c55e"), 2.8)

static func draw_barracks_plot(cv: CanvasItem, bp: Dictionary, zoom: float, to_screen: Callable, selected: bool, hovered: bool, font: Font, lift_y: float = -14.0, show_sockets: bool = false) -> void:
	var pos := (to_screen.call(bp["pos"]) as Vector2) + Vector2(0, lift_y * zoom)
	var b_data: Dictionary = bp["barracks"]
	if b_data.is_empty():
		var bsock := _tex("res://assets_zine/env/plot_socket_barracks.png")
		var hi_b := (selected or hovered or show_sockets)
		if bsock != null:
			var bssz := Vector2(44.0, 29.0) * zoom
			var bmod := Color("#fef08a") if (selected or hovered) else (Color.WHITE if show_sockets else Color(1.0, 1.0, 1.0, 0.86))
			cv.draw_texture_rect(bsock, Rect2(pos - bssz * 0.5, bssz), false, bmod)
			if hi_b:
				var rr := Rect2(pos - bssz * 0.52, bssz * 1.04)
				cv.draw_rect(rr, Color("#eab308") if (selected or hovered) else UITheme.COL_INK, false, 1.6)
				_draw_tag_pill(cv, font, pos + Vector2(0, -15.0 * zoom), String(bp["id"]), UITheme.COL_INK, maxi(7, int(8 * zoom)))
		else:
			if not hi_b:
				cv.draw_arc(pos, 7.5 * zoom, 0.0, TAU, 12, Color(0.15, 0.12, 0.10, 0.25), 1.2)
				return
			var r := Rect2(pos - Vector2(11, 8) * zoom, Vector2(22, 16) * zoom)
			cv.draw_rect(r, Color("#fef08a") if selected else Color("#fffef9"), true)
			cv.draw_rect(r, UITheme.COL_INK, false, 1.4)
			cv.draw_string(font, pos + Vector2(-6 * zoom, 4 * zoom), String(bp["id"]), HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(7, int(8 * zoom)), UITheme.COL_INK_SOFT)
		return

	var bid := String(b_data["barracks_id"])
	var star := int(b_data["star"])
	var btex := _tex("res://assets_zine/barracks/%s.png" % bid)
	if btex != null:
		var bsz := Vector2(48.0, 48.0) * zoom
		cv.draw_texture_rect(btex, Rect2(pos - Vector2(bsz.x * 0.5, bsz.y - 8.0 * zoom), bsz), false, Color(1.18, 1.15, 0.96, 1.0) if selected else Color.WHITE)
		if selected:
			cv.draw_arc(pos, 20.0 * zoom, 0.0, TAU, 16, Color("#fde047"), 2.4)
	else:
		var col := Color("#f97316") if GameData.BARRACKS[bid]["tier"] == "U" else Color("#db2777")
		var box := Rect2(pos - Vector2(14, 16) * zoom, Vector2(28, 20) * zoom)
		cv.draw_rect(box, col.lerp(Color.WHITE, 0.25), true)
		cv.draw_rect(box, Color("#fde047") if selected else UITheme.COL_INK, false, 2.0)
		var roof := PackedVector2Array([box.position + Vector2(-2 * zoom, 0), Vector2(pos.x, box.position.y - 10 * zoom), Vector2(box.end.x + 2 * zoom, box.position.y)])
		_draw_crayon_poly(cv, roof, col, UITheme.COL_INK, 1.8)
	if star >= 1 or selected:
		_draw_stars_badge(cv, font, pos + Vector2(0.0, -44 * zoom), star, "", maxi(8, int(8.5 * zoom)))

static func draw_citadel_keep(cv: CanvasItem, battle: BattleEngine, zoom: float, to_screen: Callable, time_s: float = 0.0, lift_y: float = -27.0) -> void:
	# Tall proud 1-tile rainbow Central Keep + Ari perched atop the crown battlements
	var kp := (to_screen.call(BattleEngine.CITADEL_POS) as Vector2) + Vector2(0, lift_y * zoom)
	var ktex := _tex("res://assets_zine/barracks/citadel_keep.png")
	if ktex != null:
		var ksz := Vector2(62.0, 134.0) * zoom
		cv.draw_texture_rect(ktex, Rect2(kp - Vector2(ksz.x * 0.5, ksz.y - 18.0 * zoom), ksz), false)
	else:
		var keep := Rect2(kp - Vector2(20, 72) * zoom, Vector2(40, 78) * zoom)
		cv.draw_rect(keep, Color("#fbbf24"), true)
		cv.draw_rect(keep, UITheme.COL_INK, false, 2.2)
		var roof := PackedVector2Array([keep.position + Vector2(-4 * zoom, 0), Vector2(kp.x, keep.position.y - 18 * zoom), Vector2(keep.end.x + 4 * zoom, keep.position.y)])
		_draw_crayon_poly(cv, roof, Color("#e11d48"), UITheme.COL_INK, 2.0)

	# Ari perched atop the tall keep crown deck with cast animation & rainbow sparkles
	var ari_atk := clampf(float(battle.ari.get("attack_anim", 0.0)) / 0.28, 0.0, 1.0)
	var ari_hop := sin(ari_atk * PI) * 6.0 * zoom
	var ap := kp + Vector2(0.0, -90.0 * zoom - ari_hop)
	var atex := _unit_tex("ari")
	if atex != null:
		var asz := Vector2(54.0, 54.0) * zoom
		var ari_mod := Color(1.15, 1.15, 1.05, 1.0) if ari_atk > 0.1 else Color.WHITE
		var ar := Rect2(ap - Vector2(asz.x * 0.5, asz.y - 8.0 * zoom), asz)
		if atex.get_width() >= atex.get_height() * 3:
			var a_frame := 3 if ari_atk > 0.12 else (int(floor(time_s * 2.2)) % 2)
			_draw_sheet_frame(cv, atex, ar, a_frame, float(battle.ari.get("facing_x", 1.0)) < 0.0, ari_mod)
		else:
			cv.draw_texture_rect(atex, ar, false, ari_mod)
	else:
		cv.draw_circle(ap + Vector2(0, -8 * zoom), 6.5 * zoom, Color("#fffdf9"))
		cv.draw_arc(ap + Vector2(0, -8 * zoom), 6.5 * zoom, 0.0, TAU, 12, UITheme.COL_INK, 1.8)
	var ari_cols: Array = battle.ari.get("colors", ["red"])
	var ari_c := GameData.get_color_hex(String(ari_cols[0]))
	if ari_atk > 0.05:
		cv.draw_circle(ap + Vector2(10.0 * zoom, -18.0 * zoom), (6.0 + ari_atk * 7.0) * zoom, Color(ari_c.r, ari_c.g, ari_c.b, 0.45 * ari_atk))
		cv.draw_arc(ap + Vector2(10.0 * zoom, -18.0 * zoom), (9.0 + (1.0 - ari_atk) * 14.0) * zoom, 0.0, TAU, 16, ari_c, 2.0)
	var sparkle_cols := [Color("#ef4444"), Color("#facc15"), Color("#38bdf8"), Color("#22c55e"), Color("#a855f7")]
	for si in range(sparkle_cols.size()):
		var ang := -0.75 + float(si) * 0.34 + sin(time_s * 3.0 + float(si)) * 0.12
		var dist := (14.0 + float(si) * 4.5 + ari_atk * 8.0) * zoom
		var sp_pt := ap + Vector2(10.0 * zoom, -20.0 * zoom) + Vector2(cos(ang), sin(ang)) * dist
		cv.draw_circle(sp_pt, (2.5 + ari_atk * 1.2) * zoom, sparkle_cols[si])

static func draw_collector_house(cv: CanvasItem, battle: BattleEngine, zoom: float, to_screen: Callable, lift_y: float = -14.0) -> void:
	var cp := (to_screen.call(battle.collector_house_pos) as Vector2) + Vector2(0, lift_y * zoom)
	var ctex := _tex("res://assets_zine/barracks/collector_house.png")
	if ctex != null:
		var csz := Vector2(48.0, 48.0) * zoom
		cv.draw_texture_rect(ctex, Rect2(cp - Vector2(csz.x * 0.5, csz.y - 8.0 * zoom), csz), false)
	else:
		var ch := Rect2(cp - Vector2(12, 12) * zoom, Vector2(24, 16) * zoom)
		cv.draw_rect(ch, Color("#38bdf8"), true)
		cv.draw_rect(ch, UITheme.COL_INK, false, 1.8)

static func _unit_tex(uname: String) -> Texture2D:
	var sp := "res://assets_zine/units/%s_sheet.png" % uname
	if ResourceLoader.exists(sp):
		return _tex(sp)
	return _tex("res://assets_zine/units/%s.png" % uname)

static func _draw_sheet_frame(cv: CanvasItem, sheet_tex: Texture2D, dest_rect: Rect2, frame_idx: int, flip_x: bool, mod: Color) -> void:
	var fw := float(sheet_tex.get_width()) * 0.25
	var fh := float(sheet_tex.get_height())
	var src_r := Rect2(float(clampi(frame_idx, 0, 3)) * fw, 0.0, fw, fh)
	if flip_x:
		cv.draw_set_transform(dest_rect.get_center(), 0.0, Vector2(-1.0, 1.0))
		cv.draw_texture_rect_region(sheet_tex, Rect2(-dest_rect.size * 0.5, dest_rect.size), src_r, mod)
		cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		cv.draw_texture_rect_region(sheet_tex, dest_rect, src_r, mod)

static func _draw_animated_sprite(cv: CanvasItem, tex: Texture2D, base_pos: Vector2, sz: Vector2, obj: Dictionary, zoom: float, extra_lift: float = 0.0) -> Vector2:
	var wphase := float(obj.get("walk_phase", 0.0))
	var hop := absf(sin(wphase)) * 4.5 * zoom
	var atk_t := clampf(float(obj.get("attack_anim", 0.0)) / 0.24, 0.0, 1.0)
	var face := -1.0 if float(obj.get("facing_x", 1.0)) < 0.0 else 1.0
	var lunge := face * sin(atk_t * PI) * 5.0 * zoom
	var mod := Color(1.38, 0.72, 0.72, 1.0) if float(obj.get("hit_flash", 0.0)) > 0.0 else Color.WHITE
	var draw_pos := base_pos + Vector2(lunge, -hop - extra_lift)
	var r := Rect2(draw_pos - Vector2(sz.x * 0.5, sz.y - 6.0 * zoom), sz)
	if tex.get_width() >= tex.get_height() * 3:
		var frame_idx := 0
		if atk_t > 0.12:
			frame_idx = 3
		elif wphase > 0.01:
			frame_idx = 1 if sin(wphase) >= 0.0 else 2
		_draw_sheet_frame(cv, tex, r, frame_idx, face < 0.0, mod)
	elif face < 0.0:
		cv.draw_set_transform(r.get_center(), 0.0, Vector2(-1.0, 1.0))
		cv.draw_texture_rect(tex, Rect2(-r.size * 0.5, r.size), false, mod)
		cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		cv.draw_texture_rect(tex, r, false, mod)
	return draw_pos

static func draw_single_unit_or_enemy(cv: CanvasItem, kind_tag: String, obj: Dictionary, zoom: float, to_screen: Callable, lift_y: float = 0.0) -> void:
	if kind_tag == "nami":
		var np := (to_screen.call(obj["pos"]) as Vector2) + Vector2(0, lift_y * zoom)
		_draw_ground_dashes(cv, np + Vector2(0, 4 * zoom), zoom)
		var ntex := _unit_tex("nami")
		if ntex != null:
			var nsz := Vector2(56.0, 56.0) * zoom
			var dp := _draw_animated_sprite(cv, ntex, np, nsz, obj, zoom)
			var nhp := float(obj.get("hp", 1.0))
			var nmhp := maxf(1.0, float(obj.get("max_hp", 1.0)))
			if nhp < nmhp - 0.5:
				var bw := 28.0 * zoom
				var br := Rect2(dp + Vector2(-bw * 0.5, -nsz.y - 2.0 * zoom), Vector2(bw, 3.5 * zoom))
				cv.draw_rect(br, Color("#1c1917"), true)
				cv.draw_rect(Rect2(br.position, Vector2(bw * clampf(nhp / nmhp, 0.0, 1.0), br.size.y)), Color("#38bdf8"), true)
		return
	if kind_tag == "soldier":
		var sp := (to_screen.call(obj["pos"]) as Vector2) + Vector2(0, lift_y * zoom)
		_draw_ground_dashes(cv, sp + Vector2(0, 4 * zoom), zoom)
		var bid_s := String(obj.get("barracks_id", "b01_infantry"))
		var uid_tex := "unit_" + bid_s.substr(0, 3)
		var stex := _unit_tex(uid_tex)
		if stex != null:
			var ssz := Vector2(46.0, 46.0) * zoom
			_draw_animated_sprite(cv, stex, sp, ssz, obj, zoom)
		return
	if kind_tag == "collector":
		var cp := (to_screen.call(obj["pos"]) as Vector2) + Vector2(0, lift_y * zoom)
		_draw_ground_dashes(cv, cp + Vector2(0, 4 * zoom), zoom)
		var ctex_u := _unit_tex("unit_collector")
		var dpos := cp
		if ctex_u != null:
			var csz := Vector2(46.0, 46.0) * zoom
			dpos = _draw_animated_sprite(cv, ctex_u, cp, csz, obj, zoom)
		if String(obj["carrying"]) != "":
			cv.draw_circle(dpos + Vector2(8 * zoom, -18 * zoom), 5.5 * zoom, GameData.get_color_hex(String(obj["carrying"])))
		return
	if kind_tag == "enemy":
		var ep := (to_screen.call(obj["pos"]) as Vector2) + Vector2(0, lift_y * zoom)
		var r := float(obj.get("radius", 10.0)) * zoom
		_draw_ground_dashes(cv, ep + Vector2(0, 4 * zoom), zoom)
		var kind := String(obj["kind"])
		var ekind := "boss_ink_tyrant" if kind == "mini_boss" else kind
		var fly_lift := 14.0 * zoom if bool(obj.get("flying", false)) else 0.0
		var etex := _unit_tex(ekind)
		var esz := Vector2(54.0, 54.0) * zoom
		if kind == "mini_boss":
			esz = Vector2(72.0, 72.0) * zoom
		elif kind == "boss_ink_tyrant":
			esz = Vector2(88.0, 88.0) * zoom
		elif kind == "e05_hippo":
			esz = Vector2(64.0, 64.0) * zoom
		var dp_e := ep - Vector2(0.0, fly_lift)
		if etex != null:
			dp_e = _draw_animated_sprite(cv, etex, ep, esz, obj, zoom, fly_lift)
		else:
			var fill := UITheme.COL_INK if (kind == "e01_bug" or kind == "e03_bird" or kind == "e04_cat_mage" or kind == "e06_thief" or kind == "boss_ink_tyrant") else Color("#fffef9")
			cv.draw_circle(dp_e + Vector2(0, -r * 0.4), r, fill)
			cv.draw_arc(dp_e + Vector2(0, -r * 0.4), r, 0.0, TAU, 14, UITheme.COL_INK, 1.8)
		var ehp := float(obj.get("hp", 1.0))
		var emhp := maxf(1.0, float(obj.get("max_hp", 1.0)))
		if ehp < emhp - 0.5:
			var ebw := 26.0 * zoom
			var ebr := Rect2(dp_e + Vector2(-ebw * 0.5, -esz.y - 1.0 * zoom), Vector2(ebw, 3.5 * zoom))
			cv.draw_rect(ebr, Color("#1c1917"), true)
			cv.draw_rect(Rect2(ebr.position, Vector2(ebw * clampf(ehp / emhp, 0.0, 1.0), ebr.size.y)), Color("#ef4444"), true)
		if String(obj.get("stolen_color", "")) != "":
			var orb_c := GameData.get_color_hex(String(obj["stolen_color"]))
			cv.draw_circle(dp_e + Vector2(14 * zoom, -18 * zoom), 6.0 * zoom, orb_c)
			cv.draw_arc(dp_e + Vector2(14 * zoom, -18 * zoom), 6.0 * zoom, 0.0, TAU, 10, UITheme.COL_INK, 1.6)
		if float(obj.get("freeze_timer", 0.0)) > 0.0:
			cv.draw_arc(dp_e + Vector2(0, -16 * zoom), 18.0 * zoom, 0.0, TAU, 12, Color("#0d9488"), 2.2)

static func draw_battle_ground_vfx(cv: CanvasItem, battle: BattleEngine, zoom: float, to_screen: Callable) -> void:
	for dp in battle.dropped_pigments:
		var p := (to_screen.call(dp["pos"]) as Vector2) + Vector2(0, -9.0 * zoom)
		var col := GameData.get_color_hex(String(dp["color"]))
		cv.draw_circle(p, 7.0 * zoom, col)
		cv.draw_arc(p, 7.0 * zoom, 0.0, TAU, 12, UITheme.COL_INK, 1.8)
	for z in battle.zones:
		var zp := (to_screen.call(z["pos"]) as Vector2) + Vector2(0, -9.0 * zoom)
		var zc: Color = z["color"]
		zc.a = 0.25
		cv.draw_circle(zp, float(z["radius"]) * zoom, zc)
		cv.draw_arc(zp, float(z["radius"]) * zoom, 0.0, TAU, 20, z["color"], 1.5)

static func _proj_screen_pos(origin: Vector2, wpos: Vector2, total_dist: float, start_lift: float, arc_h: float, zoom: float, to_screen: Callable) -> Vector2:
	var t := clampf(origin.distance_to(wpos) / maxf(16.0, total_dist), 0.0, 1.0)
	var lift := lerpf(start_lift, -14.0, t) - sin(t * PI) * arc_h
	return (to_screen.call(wpos) as Vector2) + Vector2(0.0, lift * zoom)

static func draw_battle_air_vfx(cv: CanvasItem, battle: BattleEngine, zoom: float, to_screen: Callable, font: Font = null) -> void:
	for p in battle.projectiles:
		var orig: Vector2 = p.get("origin", p["pos"])
		var cur: Vector2 = p["pos"]
		var tot := float(p.get("total_dist", 60.0))
		var sl := float(p.get("start_lift", -70.0))
		var ah := float(p.get("arc_h", 24.0))
		var p_col := GameData.get_color_hex(String(p["primary"]))
		var head := _proj_screen_pos(orig, cur, tot, sl, ah, zoom, to_screen)
		# Tapered 3-dot comet trail
		var prev: Vector2 = p.get("prev_pos", cur)
		var dir := (cur - prev)
		if dir.length_squared() < 1.0:
			dir = (cur - orig)
		var back_dir := dir.normalized() * 14.0 if dir.length_squared() > 0.1 else Vector2.ZERO
		for ti in range(3, 0, -1):
			var w_tail := cur - back_dir * (float(ti) * 0.45)
			var s_tail := _proj_screen_pos(orig, w_tail, tot, sl, ah, zoom, to_screen)
			var alpha := 0.55 - float(ti) * 0.14
			cv.draw_circle(s_tail, (5.2 - float(ti) * 1.1) * zoom, Color(p_col.r, p_col.g, p_col.b, alpha))
		cv.draw_circle(head, 5.5 * zoom, p_col)
		cv.draw_circle(head + Vector2(-1.5, -1.5) * zoom, 1.8 * zoom, Color(1, 1, 1, 0.75))
		cv.draw_arc(head, 5.5 * zoom, 0.0, TAU, 12, UITheme.COL_INK, 1.5)

	for fx in battle.effects:
		var k := String(fx["kind"])
		var max_t := maxf(0.01, float(fx.get("max_timer", 0.25)))
		var ratio := clampf(float(fx["timer"]) / max_t, 0.0, 1.0)
		var prog := 1.0 - ratio
		var fc: Color = fx.get("color", Color.WHITE)
		if k == "beam":
			var p0 := (to_screen.call(fx["p0"]) as Vector2) + Vector2(0, -18.0 * zoom)
			var p1 := (to_screen.call(fx["p1"]) as Vector2) + Vector2(0, -18.0 * zoom)
			cv.draw_line(p0, p1, Color(fc.r, fc.g, fc.b, ratio), 3.0 * zoom)
		elif k == "ring":
			var rp := (to_screen.call(fx["pos"]) as Vector2) + Vector2(0, -10.0 * zoom)
			cv.draw_arc(rp, float(fx["radius"]) * (0.4 + 0.6 * prog) * zoom, 0.0, TAU, 22, Color(fc.r, fc.g, fc.b, ratio), 2.5 * zoom)
		elif k == "slash":
			var sp_s := (to_screen.call(fx["pos"]) as Vector2) + Vector2(0, -18.0 * zoom)
			var p0_s := (to_screen.call(fx.get("p0", fx["pos"])) as Vector2) + Vector2(0, -18.0 * zoom)
			var ang := (sp_s - p0_s).angle()
			cv.draw_arc(sp_s, 18.0 * zoom, ang - 1.1, ang + 1.1, 12, Color(fc.r, fc.g, fc.b, ratio), 4.0 * zoom)
			cv.draw_arc(sp_s, 15.0 * zoom, ang - 0.85, ang + 0.85, 10, Color(1, 1, 1, ratio * 0.85), 1.8 * zoom)
		elif k == "splash":
			var spp := (to_screen.call(fx["pos"]) as Vector2) + Vector2(0, -16.0 * zoom)
			var rad := float(fx.get("radius", 18.0)) * zoom
			for bi in range(6):
				var a := float(bi) * TAU / 6.0 + 0.3
				var pt := spp + Vector2(cos(a), sin(a)) * rad * (0.25 + prog * 0.95)
				cv.draw_circle(pt, (4.0 * ratio + 1.0) * zoom, Color(fc.r, fc.g, fc.b, ratio))
		elif k == "poof":
			var pf := (to_screen.call(fx["pos"]) as Vector2) + Vector2(0, (-12.0 - prog * 18.0) * zoom)
			for pi in range(3):
				var off := Vector2((float(pi) - 1.0) * 9.0, sin(float(pi) * 2.0) * 5.0) * zoom
				cv.draw_circle(pf + off, (8.0 * ratio + 2.0) * zoom, Color(0.18, 0.16, 0.15, ratio * 0.72))
		elif k == "ink_drop":
			var id_pos := (to_screen.call(fx["pos"]) as Vector2) + Vector2(0, (-14.0 - prog * 26.0) * zoom)
			var dtype := String(fx.get("drop_type", "black"))
			var q_txt := "+%d" % int(fx.get("qty", 1))
			var rad := 5.5 * zoom
			if dtype == "black" or dtype == "both":
				var bc := id_pos + (Vector2(-10.0 * zoom, 0.0) if dtype == "both" else Vector2(-4.0 * zoom, 0.0))
				cv.draw_circle(bc, rad, Color(0.10, 0.09, 0.08, ratio))
				cv.draw_arc(bc, rad, 0.0, TAU, 12, Color(0.08, 0.06, 0.05, ratio), 1.4)
			if dtype == "white" or dtype == "both":
				var wc := id_pos + (Vector2(4.0 * zoom, 0.0) if dtype == "both" else Vector2(-4.0 * zoom, 0.0))
				cv.draw_circle(wc, rad, Color(0.99, 0.98, 0.94, ratio))
				cv.draw_arc(wc, rad, 0.0, TAU, 12, Color(0.08, 0.06, 0.05, ratio), 1.4)
			if font != null:
				var tx_off := Vector2(12.0 * zoom, 4.0 * zoom) if dtype == "both" else Vector2(5.0 * zoom, 4.0 * zoom)
				cv.draw_string(font, id_pos + tx_off, q_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(10, int(12.0 * zoom)), Color(0.12, 0.10, 0.08, ratio))
		elif k == "dmg_num" and font != null:
			var dn := (to_screen.call(fx["pos"]) as Vector2) + Vector2(0, (-16.0 - prog * 26.0) * zoom)
			var txt := String(fx.get("text", ""))
			var fsz := maxi(10, int(13.0 * zoom))
			cv.draw_string(font, dn + Vector2(1.0, 1.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0.08, 0.06, 0.05, ratio))
			cv.draw_string(font, dn, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(fc.r, fc.g, fc.b, ratio))

static func draw_battle_vfx(cv: CanvasItem, battle: BattleEngine, zoom: float, to_screen: Callable) -> void:
	draw_battle_ground_vfx(cv, battle, zoom, to_screen)
	draw_battle_air_vfx(cv, battle, zoom, to_screen)
