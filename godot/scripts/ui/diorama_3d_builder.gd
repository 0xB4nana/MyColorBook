class_name Diorama3DBuilder
extends RefCounted

const WATER_Y := -0.14
const BASE_BOTTOM_Y := -0.68

static var _tex_cache: Dictionary = {}

static func _tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex_cache[path]

static func tile_center_3d(gx: int, gy: int, y: float = 0.0) -> Vector3:
	return Vector3(float(gx) + 0.5 - 7.5, y, float(gy) + 0.5 - 7.5)

static func world2d_to_3d(wpos: Vector2, y: float = 0.0) -> Vector3:
	var g := BattleEngine.world_to_grid(wpos)
	return Vector3(g.x - 7.5, y, g.y - 7.5)

static func terrain_surface_y(grid_tiles: Array, gx: int, gy: int) -> float:
	if gy < 0 or gy >= grid_tiles.size():
		return -0.68
	var row: Array = grid_tiles[gy]
	if gx < 0 or gx >= row.size():
		return -0.68
	var t: Dictionary = row[gx]
	var ter := String(t["terrain"])
	if ter == "MOUNTAIN":
		return 0.34
	if ter == "WATER" or ter == "MOAT" or ter == "SWAMP":
		return -0.18
	if ter == "BRIDGE":
		return 0.06
	if ter == "CITADEL" or ter == "CITADEL_WALL":
		return 0.03
	return 0.0

static func surface_y_at_world2d(grid_tiles: Array, wpos: Vector2) -> float:
	var g := BattleEngine.world_to_grid(wpos)
	var gx := clampi(int(floor(g.x)), 0, BattleEngine.GRID_N - 1)
	var gy := clampi(int(floor(g.y)), 0, BattleEngine.GRID_N - 1)
	return terrain_surface_y(grid_tiles, gx, gy)

static func _citadel_rainbow_tint(gx: int, gy: int) -> Color:
	var tx := clampf(float(gx - BattleEngine.CITADEL_MIN) / float(maxi(1, BattleEngine.CITADEL_MAX - BattleEngine.CITADEL_MIN)), 0.0, 1.0)
	var ty := clampf(float(gy - BattleEngine.CITADEL_MIN) / float(maxi(1, BattleEngine.CITADEL_MAX - BattleEngine.CITADEL_MIN)), 0.0, 1.0)
	var c_nw := Color("#fda4af")
	var c_ne := Color("#fdba74")
	var c_sw := Color("#93c5fd")
	var c_se := Color("#86efac")
	var top := c_nw.lerp(c_ne, tx)
	var bot := c_sw.lerp(c_se, tx)
	return top.lerp(bot, ty).lerp(Color("#fffef9"), 0.28)

static func _bastion_tint(gx: int, gy: int) -> Color:
	if gx == 5 and gy == 5: return Color("#fecdd3")
	if gx == 9 and gy == 5: return Color("#bbf7d0")
	if gx == 9 and gy == 9: return Color("#bfdbfe")
	if gx == 5 and gy == 9: return Color("#e9d5ff")
	if gy == 5: return Color("#fef08a")
	if gx == 9: return Color("#a7f3d0")
	if gy == 9: return Color("#fbcfe8")
	return Color("#fed7aa")

static func _add_quad(st: SurfaceTool, tl: Vector3, bl: Vector3, br: Vector3, tr: Vector3, uv_tl: Vector2, uv_bl: Vector2, uv_br: Vector2, uv_tr: Vector2, col: Color = Color.WHITE) -> void:
	var n := (bl - tl).cross(br - tl).normalized()
	if n.length_squared() < 0.001:
		n = Vector3.UP
	st.set_color(col)
	st.set_normal(n)
	# Godot 4 ArrayMesh front-face winding is CW
	st.set_uv(uv_tl)
	st.add_vertex(tl)
	st.set_uv(uv_tr)
	st.add_vertex(tr)
	st.set_uv(uv_br)
	st.add_vertex(br)

	st.set_uv(uv_tl)
	st.add_vertex(tl)
	st.set_uv(uv_br)
	st.add_vertex(br)
	st.set_uv(uv_bl)
	st.add_vertex(bl)

static func _add_edge_line(lines: PackedVector3Array, a: Vector3, b: Vector3) -> void:
	lines.append(a)
	lines.append(b)

static func _add_box_with_ink(st: SurfaceTool, lines: PackedVector3Array, center: Vector3, sz: Vector3, col: Color) -> void:
	var hx := sz.x * 0.5
	var hy := sz.y * 0.5
	var hz := sz.z * 0.5
	var x0 := center.x - hx
	var x1 := center.x + hx
	var y0 := center.y - hy
	var y1 := center.y + hy
	var z0 := center.z - hz
	var z1 := center.z + hz

	var n0 := Vector3(x0, y1, z0)
	var n1 := Vector3(x1, y1, z0)
	var n2 := Vector3(x1, y1, z1)
	var n3 := Vector3(x0, y1, z1)
	var b0 := Vector3(x0, y0, z0)
	var b1 := Vector3(x1, y0, z0)
	var b2 := Vector3(x1, y0, z1)
	var b3 := Vector3(x0, y0, z1)

	var top_col := col.lightened(0.14)
	var f_col := col
	var r_col := col.darkened(0.10)
	var l_col := col.darkened(0.06)
	var back_col := col.darkened(0.14)

	_add_quad(st, n0, n3, n2, n1, Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), top_col)
	_add_quad(st, n3, b3, b2, n2, Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), f_col)
	_add_quad(st, n2, b2, b1, n1, Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), r_col)
	_add_quad(st, n1, b1, b0, n0, Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), back_col)
	_add_quad(st, n0, b0, b3, n3, Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), l_col)

	var o := 0.004
	var on0 := n0 + Vector3(-o, o, -o)
	var on1 := n1 + Vector3(o, o, -o)
	var on2 := n2 + Vector3(o, o, o)
	var on3 := n3 + Vector3(-o, o, o)
	var ob0 := b0 + Vector3(-o, 0.0, -o)
	var ob1 := b1 + Vector3(o, 0.0, -o)
	var ob2 := b2 + Vector3(o, 0.0, o)
	var ob3 := b3 + Vector3(-o, 0.0, o)
	_add_edge_line(lines, on0, on1)
	_add_edge_line(lines, on1, on2)
	_add_edge_line(lines, on2, on3)
	_add_edge_line(lines, on3, on0)
	_add_edge_line(lines, on0, ob0)
	_add_edge_line(lines, on1, ob1)
	_add_edge_line(lines, on2, ob2)
	_add_edge_line(lines, on3, ob3)
	_add_edge_line(lines, ob0, ob1)
	_add_edge_line(lines, ob1, ob2)
	_add_edge_line(lines, ob2, ob3)
	_add_edge_line(lines, ob3, ob0)

static func _commit_lines(parent: Node3D, pts: PackedVector3Array, col: Color) -> void:
	if pts.is_empty():
		return
	var am := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	am.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

static func _tile_terrain(grid: Array, gx: int, gy: int) -> String:
	if gy < 0 or gy >= grid.size():
		return "VOID"
	var row: Array = grid[gy]
	if gx < 0 or gx >= row.size():
		return "VOID"
	return String(row[gx]["terrain"])

static func _get_terrain_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_back;
uniform sampler2D albedo_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform float zoom_level = 1.0;
uniform float bloom_amount : hint_range(0.0, 1.0) = 0.0;
uniform bool courtyard = false;
uniform bool grass = false;
uniform bool cliff = false;
uniform float ink_weight = 0.4;
varying vec2 grid_pos;

void vertex() {
	grid_pos = VERTEX.xz + vec2(7.5);
}

float paper_hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	float detail = smoothstep(0.88, 1.85, zoom_level);
	vec3 pencil = vec3(0.37, 0.23, 0.15);
	vec3 paper = vec3(0.995, 0.915, 0.800);
	vec3 col;
	if (cliff) {
		// Negative V marks the narrow paper lip outside the playable grid.
		if (UV.y < 0.0) {
			col = mix(paper, pencil, 0.23 * (1.0 - smoothstep(0.0, 0.12, abs(UV.y + 0.55))));
		} else {
			float fibers = texture(albedo_tex, UV * vec2(0.48, 0.23)).r;
			float edge = min(UV.y, 1.0 - UV.y);
			float seam = abs(UV.y - 0.51 + 0.012 * sin(UV.x * 8.0));
			float aa = clamp(fwidth(UV.y), 0.025, 0.22);
			col = mix(vec3(0.99, 0.84, 0.66), pencil, 0.42 * (1.0 - fibers));
			col *= COLOR.rgb * (1.0 - 0.08 * step(0.51, UV.y));
			col = mix(col, pencil, 0.70 * (1.0 - smoothstep(0.0, aa, edge)));
			col = mix(col, pencil, 0.57 * (1.0 - smoothstep(0.0, aa * 0.82, seam)));
		}
	} else {
		vec2 cell = fract(grid_pos);
		vec2 dist = min(cell, 1.0 - cell) / max(fwidth(grid_pos), vec2(0.001));
		float line = 1.0 - smoothstep(0.0, 0.86, min(dist.x, dist.y));
		vec3 source = texture(albedo_tex, UV).rgb;
		if (courtyard) {
			col = source * COLOR.rgb;
		} else {
			float ink = clamp((0.94 - source.r) * 1.35, 0.0, 1.0);
			float weight = ink_weight * mix(0.55, 1.0, detail);
			if (grass) {
				// Reveal small clusters of tufts first, then the surrounding strokes.
				float seed = paper_hash(floor(grid_pos));
				vec2 center = 0.27 + 0.46 * vec2(seed, paper_hash(floor(grid_pos) + 17.0));
				float tuft = 1.0 - smoothstep(0.11, 0.27, length(cell - center));
				weight = mix(0.25 * tuft * step(0.59, seed), 0.47, detail);
				paper *= mix(vec3(1.0), vec3(0.91, 1.0, 0.94), bloom_amount * 0.45);
			}
			col = mix(paper, pencil, ink * weight);
			col += (paper_hash(floor(grid_pos * 32.0)) - 0.5) * 0.017;
		}
		col = mix(col, pencil, line * mix(0.19, 0.34, detail));
	}
	// These are print colors. Directional lighting clips the page in Compatibility.
	ALBEDO = col;
}
"""
	return sh

# Add a decorative border without moving any of the tile corners or centers.
static func _add_paper_edge(st: SurfaceTool, lines: PackedVector3Array, a: Vector3, b: Vector3, shade: float) -> void:
	var outward := (b - a).cross(Vector3.UP)
	var start := a
	var phase := a.x * 3.7 + a.z * 1.9
	for i in range(1, 9):
		var t := float(i) / 8.0
		var width := (0.135 + 0.055 * sin(phase + t * 4.0)) * sin(PI * t)
		var finish := a.lerp(b, t) + outward * width
		var u := t - 0.125
		_add_quad(st, a.lerp(b, u), start, finish, a.lerp(b, t),
			Vector2(u, -1), Vector2(u, -0.01), Vector2(t, -0.01), Vector2(t, -1))
		_add_quad(st, start, Vector3(start.x, BASE_BOTTOM_Y, start.z),
			Vector3(finish.x, BASE_BOTTOM_Y, finish.z), finish,
			Vector2(u, 0), Vector2(u, 1), Vector2(t, 1), Vector2(t, 0), Color(shade, shade, shade))
		_add_edge_line(lines, start, finish)
		start = finish

static func _is_channel(terrain: String) -> bool:
	return terrain in ["WATER", "MOAT", "BRIDGE"]

static func _has_bank(grid: Array, x: int, y: int, swamp: bool) -> float:
	var neighbor := _tile_terrain(grid, x, y)
	var connected := neighbor == "SWAMP" if swamp else _is_channel(neighbor)
	return 0.0 if connected else 1.0

static func build_terrain_node(battle: BattleEngine) -> Dictionary:
	var root := Node3D.new()
	root.name = "TerrainDiorama"

	# Soft shadow of the paper stack on the page, underneath the playable grid.
	var shadow := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(18, 18)
	shadow.mesh = plane
	shadow.position = Vector3(0.15, BASE_BOTTOM_Y - 0.05, 0.06)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = """
shader_type spatial;
render_mode unshaded, depth_draw_never;
void fragment() {
	vec2 edge = abs((UV - 0.5) * 18.0) - vec2(7.14);
	float dist = length(max(edge, vec2(0.0)));
	ALBEDO = vec3(0.28, 0.13, 0.05);
	ALPHA = (1.0 - smoothstep(0.22, 1.12, dist)) * 0.32;
}
"""
	shadow.material_override = material
	root.add_child(shadow)

	var groups: Dictionary = {}
	var cliff_st := SurfaceTool.new()
	cliff_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var water_st := SurfaceTool.new()
	water_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bridge_st := SurfaceTool.new()
	bridge_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var bold_lines := PackedVector3Array()
	var bridge_lines := PackedVector3Array()

	var grid := battle.grid_tiles
	var has_cliff := false
	var has_water := false
	var has_bridge := false

	for gy in range(BattleEngine.GRID_N):
		for gx in range(BattleEngine.GRID_N):
			var ter := String(grid[gy][gx]["terrain"])
			var is_cit := (ter == "CITADEL" or ter == "CITADEL_WALL")
			var is_water_bed := _is_channel(ter)
			var sy := terrain_surface_y(grid, gx, gy)
			var x0 := float(gx) - 7.5
			var x1 := x0 + 1.0
			var z0 := float(gy) - 7.5
			var z1 := z0 + 1.0

			if is_water_bed or ter == "SWAMP":
				var swamp := ter == "SWAMP"
				var moat := ter == "MOAT" or (ter == "BRIDGE" and gx >= 4 and gx <= 10 and gy >= 4 and gy <= 10)
				var level := sy if swamp else WATER_Y
				# Encode the four exposed edges separately from the water type.
				var banks := Color(
					_has_bank(grid, gx - 1, gy, swamp), _has_bank(grid, gx, gy - 1, swamp),
					_has_bank(grid, gx + 1, gy, swamp), _has_bank(grid, gx, gy + 1, swamp))
				water_st.set_uv2(Vector2(1.0 if moat else 0.0, 1.0 if swamp else 0.0))
				_add_quad(water_st, Vector3(x0, level, z0), Vector3(x0, level, z1),
					Vector3(x1, level, z1), Vector3(x1, level, z0),
					Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.RIGHT, banks)
				has_water = true

			if ter == "BRIDGE":
				# Span across the channel, perpendicular to the neighboring water.
				var w_ns := int(_is_channel(_tile_terrain(grid, gx, gy - 1))) + int(_is_channel(_tile_terrain(grid, gx, gy + 1)))
				var w_ew := int(_is_channel(_tile_terrain(grid, gx - 1, gy))) + int(_is_channel(_tile_terrain(grid, gx + 1, gy)))
				var along := Vector3.RIGHT if w_ns > w_ew else Vector3.BACK
				var across := Vector3.BACK if w_ns > w_ew else Vector3.RIGHT
				var bc := tile_center_3d(gx, gy, 0.0)
				var deck_col := Color("#ead1a6")
				var rail_col := Color("#dbb381")
				_add_box_with_ink(bridge_st, bridge_lines, bc, along * 1.08 + across * 0.77 + Vector3.UP * 0.12, deck_col)
				for side in [-1.0, 1.0]:
					var rail := bc + across * (float(side) * 0.33)
					_add_box_with_ink(bridge_st, bridge_lines, rail + Vector3.UP * 0.125,
						along * 0.86 + across * 0.11 + Vector3.UP * 0.13, rail_col)
					for end in [-1.0, 1.0]:
						_add_box_with_ink(bridge_st, bridge_lines, rail + along * (float(end) * 0.47) + Vector3.UP * 0.10,
							Vector3(0.15, 0.33, 0.15), deck_col)
				has_bridge = true

			if not is_water_bed and ter != "SWAMP":
				var tex_key := "tile_grass_b" if ((gx * 3 + gy * 5) % 3 == 0) else "tile_grass_a"
				if ter == "FOREST": tex_key = "tile_forest_floor"
				elif ter == "MOUNTAIN": tex_key = "tile_mountain_base"
				elif ter == "RUINS": tex_key = "tile_ruins_base"
				elif ter == "CRACKED": tex_key = "tile_cracked"
				elif is_cit: tex_key = "tile_courtyard"

				if not groups.has(tex_key):
					var st := SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					groups[tex_key] = st
				var grp_st: SurfaceTool = groups[tex_key]
				var vcol := _citadel_rainbow_tint(gx, gy) if is_cit else Color.WHITE
				var u0 := Vector2(0, 0)
				var u1 := Vector2(0, 1)
				var u2 := Vector2(1, 1)
				var u3 := Vector2(1, 0)
				if ter == "GRASS" or ter == "FOREST":
					var ug := 0.56
					u0 = Vector2(float(gx), float(gy)) * ug
					u1 = Vector2(float(gx), float(gy + 1)) * ug
					u2 = Vector2(float(gx + 1), float(gy + 1)) * ug
					u3 = Vector2(float(gx + 1), float(gy)) * ug
				_add_quad(
					grp_st,
					Vector3(x0, sy, z0), Vector3(x0, sy, z1),
					Vector3(x1, sy, z1), Vector3(x1, sy, z0),
					u0, u1, u2, u3, vcol
				)

			# 3D extruded cliff / riverbank / island-slab faces against lower neighbors
			var top_y := WATER_Y if is_water_bed else sy
			var nb_specs := [
				[0, 1, Vector3(x0, top_y, z1), Vector3(x1, top_y, z1), 1.0],
				[1, 0, Vector3(x1, top_y, z1), Vector3(x1, top_y, z0), 0.88],
				[0, -1, Vector3(x1, top_y, z0), Vector3(x0, top_y, z0), 0.82],
				[-1, 0, Vector3(x0, top_y, z0), Vector3(x0, top_y, z1), 0.94],
			]
			for sp in nb_specs:
				var nx: int = gx + int(sp[0])
				var ny: int = gy + int(sp[1])
				var nter := _tile_terrain(grid, nx, ny)
				var ny_h := BASE_BOTTOM_Y
				if nter != "VOID":
					var n_wat := _is_channel(nter)
					ny_h = WATER_Y if n_wat else terrain_surface_y(grid, nx, ny)
				if top_y > ny_h + 0.01:
					var tl: Vector3 = sp[2]
					var tr: Vector3 = sp[3]
					if nter == "VOID":
						_add_paper_edge(cliff_st, bold_lines, tl, tr, float(sp[4]))
						has_cliff = true
						continue
					var bl := Vector3(tl.x, ny_h, tl.z)
					var br := Vector3(tr.x, ny_h, tr.z)
					var shade := float(sp[4])
					var face_col := Color(shade, shade, shade, 1.0)
					var cu := float((gx + gy) % 3) * 0.30
					_add_quad(
						cliff_st, tl, bl, br, tr,
						Vector2(cu, 0.02), Vector2(cu, 0.98), Vector2(cu + 0.5, 0.98), Vector2(cu + 0.5, 0.02),
						face_col
					)
					has_cliff = true
					_add_edge_line(bold_lines, tl, tr)

	var ter_shader := _get_terrain_shader()
	var terrain_mats: Array[ShaderMaterial] = []
	for tex_key in groups.keys():
		var st: SurfaceTool = groups[tex_key]
		var smat := ShaderMaterial.new()
		smat.shader = ter_shader
		smat.set_shader_parameter("albedo_tex", _tex("res://assets_zine/env/%s.png" % String(tex_key)))
		smat.set_shader_parameter("zoom_level", 1.0)
		smat.set_shader_parameter("bloom_amount", battle.page_color_progress)
		smat.set_shader_parameter("courtyard", tex_key == "tile_courtyard")
		smat.set_shader_parameter("grass", String(tex_key).begins_with("tile_grass"))
		smat.set_shader_parameter("ink_weight", 0.87 if tex_key == "tile_cracked" else 0.42)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = smat
		root.add_child(mi)
		terrain_mats.append(smat)

	if has_cliff:
		var cmat := ShaderMaterial.new()
		cmat.shader = ter_shader
		cmat.set_shader_parameter("albedo_tex", _tex("res://assets_zine/env/tile_cliff_side.png"))
		cmat.set_shader_parameter("zoom_level", 1.0)
		cmat.set_shader_parameter("bloom_amount", 0.0)
		cmat.set_shader_parameter("cliff", true)
		var cmi := MeshInstance3D.new()
		cmi.mesh = cliff_st.commit()
		cmi.material_override = cmat
		root.add_child(cmi)
		terrain_mats.append(cmat)

	if has_bridge:
		var bmat := StandardMaterial3D.new()
		bmat.vertex_color_use_as_albedo = true
		bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var bmi := MeshInstance3D.new()
		bmi.mesh = bridge_st.commit()
		bmi.material_override = bmat
		root.add_child(bmi)
		_commit_lines(root, bridge_lines, Color("#65452e"))

	var water_mat: ShaderMaterial = null
	if has_water:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_back;
uniform sampler2D water_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D moat_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D swamp_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform float bloom_amount : hint_range(0.0, 1.0) = 0.0;
uniform float zoom_level = 1.0;
varying vec2 pos;

void vertex() {
	pos = VERTEX.xz;
}

void fragment() {
	float detail = smoothstep(0.9, 1.8, zoom_level);
	float moat = UV2.x;
	float swamp = UV2.y;
	vec2 drift = vec2(0.016, 0.023) * TIME;
	vec3 wash = mix(vec3(0.61, 0.62, 0.62), vec3(0.72, 0.72, 0.70), moat);
	wash = mix(wash, vec3(0.28, 0.23, 0.22), swamp);
	float ripple = mix(texture(water_tex, pos * 0.42 + drift).r,
		texture(moat_tex, pos * 0.49 - drift).r, moat);
	ripple = mix(ripple, texture(swamp_tex, pos * 0.67 + drift * 0.18).r, swamp);
	vec3 col = wash + (ripple - 0.65) * mix(0.37, 0.65, detail);
	col += vec3(-0.035, 0.0, 0.018) * bloom_amount * (1.0 - swamp);

	// Only exterior banks receive a contour. Soften the join at exposed corners.
	vec4 sides = mix(vec4(2.0), vec4(UV, 1.0 - UV), COLOR);
	vec2 d = min(sides.xy, sides.zw);
	float bank = min(d.x, d.y) - 0.09 * pow(max(0.0, 1.0 - abs(d.x - d.y) / 0.34), 2.0);
	bank += 0.018 * sin(dot(pos, vec2(8.1, 5.3))) + 0.009 * sin(dot(pos, vec2(12.1, -16.3)));
	float aa = clamp(fwidth(bank), 0.01, 0.06);
	float rim = mix(0.052, 0.115, swamp);
	col *= mix(0.69, 1.0, smoothstep(rim, rim + 0.14, bank));
	col = mix(col, vec3(0.98, 0.92, 0.79), 0.68 * (1.0 - smoothstep(0.0, aa + 0.014, abs(bank - rim - 0.045))));
	col = mix(col, vec3(0.39, 0.27, 0.20), 1.0 - smoothstep(rim - aa, rim + aa, bank));
	col = mix(col, vec3(0.94, 0.84, 0.70), 1.0 - smoothstep(rim - 0.043 - aa, rim - 0.043 + aa, bank));
	ALBEDO = col;
}
"""
		water_mat = ShaderMaterial.new()
		water_mat.shader = sh
		water_mat.set_shader_parameter("water_tex", _tex("res://assets_zine/env/tile_water.png"))
		water_mat.set_shader_parameter("moat_tex", _tex("res://assets_zine/env/tile_moat.png"))
		water_mat.set_shader_parameter("swamp_tex", _tex("res://assets_zine/env/tile_swamp.png"))
		water_mat.set_shader_parameter("bloom_amount", battle.page_color_progress)
		water_mat.set_shader_parameter("zoom_level", 1.0)
		var wmi := MeshInstance3D.new()
		wmi.mesh = water_st.commit()
		wmi.material_override = water_mat
		root.add_child(wmi)

	_commit_lines(root, bold_lines, Color("#83593b"))

	return {"root": root, "water_mat": water_mat, "terrain_mats": terrain_mats}

static func _wall_idx_for_tile(gx: int, gy: int) -> int:
	if gy == 5 and gx >= 5 and gx < 9: return 0
	if gx == 9 and gy >= 5 and gy < 9: return 1
	if gy == 9 and gx > 5 and gx <= 9: return 2
	return 3

static func _make_castle_sprite(tex: Texture2D, px_sz: float, mod: Color) -> Sprite3D:
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.pixel_size = px_sz
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.alpha_scissor_threshold = 0.36
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.shaded = false
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sp.modulate = mod
	sp.centered = true
	return sp

static func build_citadel_node(battle: BattleEngine) -> Dictionary:
	var root := Node3D.new()
	root.name = "IllustratedCitadel3D"

	var wall_slots := {
		"5,5": true, "9,5": true, "9,9": true, "5,9": true,
		"7,5": true, "9,7": true, "7,9": true, "5,7": true,
	}
	var wall_px := 0.00752
	var wall_tile_entries: Array = []
	var br_tex := _tex("res://assets_zine/env/wall_breach.png")

	for gy in range(BattleEngine.CITADEL_MIN, BattleEngine.CITADEL_MAX + 1):
		for gx in range(BattleEngine.CITADEL_MIN, BattleEngine.CITADEL_MAX + 1):
			var on_ring := (gx == BattleEngine.CITADEL_MIN or gx == BattleEngine.CITADEL_MAX or gy == BattleEngine.CITADEL_MIN or gy == BattleEngine.CITADEL_MAX)
			if not on_ring:
				continue
			var w_idx := _wall_idx_for_tile(gx, gy)
			var is_slot := wall_slots.has("%d,%d" % [gx, gy])
			var tex_name := "wall_tile_bastion"
			var native_slash := false
			var base_mod := Color.WHITE
			if gx == 7 and gy == 9:
				tex_name = "wall_tile_sw_gate"
				native_slash = false
			elif is_slot:
				tex_name = "wall_tile_bastion"
				base_mod = _bastion_tint(gx, gy).lerp(Color.WHITE, 0.42)
			else:
				if w_idx == 0:
					tex_name = "wall_tile_ne"
					native_slash = false
				elif w_idx == 1:
					tex_name = "wall_tile_se"
					native_slash = true
				else:
					tex_name = "wall_tile_nw"
					native_slash = true

			var wtex := _tex("res://assets_zine/env/%s.png" % tex_name)
			if wtex == null:
				continue
			var sp := _make_castle_sprite(wtex, wall_px, base_mod)
			var base_p := tile_center_3d(gx, gy, 0.03)
			# Exact pitch=0.610 rad isometric grounding so y=248 meets the tile front diamond vertex
			sp.position = base_p + Vector3(0.0, 0.607, 0.0)
			root.add_child(sp)

			var bsp: Sprite3D = null
			if not is_slot and br_tex != null:
				bsp = _make_castle_sprite(br_tex, 0.0086, Color.WHITE)
				bsp.position = base_p + Vector3(0.0, 0.42, 0.0)
				bsp.visible = false
				root.add_child(bsp)

			wall_tile_entries.append({
				"gx": gx,
				"gy": gy,
				"w_idx": w_idx,
				"is_slot": is_slot,
				"sprite": sp,
				"breach_sprite": bsp,
				"base_mod": base_mod,
				"native_slash": native_slash,
				"allow_flip": not (is_slot and not (gx == 7 and gy == 9)),
			})

	# Tall Illustrated Rainbow Central Keep at (7, 7)
	var keep_top_y := 2.15
	var ktex := _tex("res://assets_zine/barracks/citadel_keep.png")
	if ktex != null:
		var k_px := 1.32 / maxf(1.0, float(ktex.get_width()))
		var ksp := _make_castle_sprite(ktex, k_px, Color.WHITE)
		ksp.position = tile_center_3d(7, 7, 0.03 + 1.18)
		root.add_child(ksp)
		keep_top_y = 2.15

	return {"root": root, "wall_tile_entries": wall_tile_entries, "keep_top_y": keep_top_y}
