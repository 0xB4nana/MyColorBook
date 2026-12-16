class_name Diorama3DBuilder
extends RefCounted

const INK_COL := Color("#211c18")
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
render_mode blend_mix, depth_draw_opaque, cull_back;
uniform sampler2D albedo_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform float zoom_level = 1.0;
uniform float bloom_amount : hint_range(0.0, 1.0) = 0.0;
uniform float use_vertex_color = 0.0;
uniform float border_strength = 0.72;
uniform float is_cliff = 0.0;
varying vec3 v_world_pos;
varying vec3 v_color;
varying vec2 v_uv;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_color = COLOR.rgb;
	v_uv = UV;
}

void fragment() {
	// Zoom-adaptive ink line thickening: ~3x bolder when zoomed out, crisp fine pen when zoomed in
	float zoom_inv = clamp(1.30 / max(zoom_level, 0.45), 0.55, 2.8);
	float spread = clamp((zoom_inv - 0.50) * 0.0068, 0.0, 0.015);
	vec3 c0 = texture(albedo_tex, v_uv).rgb;
	vec3 eroded = c0;
	if (spread > 0.0004) {
		eroded = min(eroded, texture(albedo_tex, v_uv + vec2(spread, 0.0)).rgb);
		eroded = min(eroded, texture(albedo_tex, v_uv + vec2(-spread, 0.0)).rgb);
		eroded = min(eroded, texture(albedo_tex, v_uv + vec2(0.0, spread)).rgb);
		eroded = min(eroded, texture(albedo_tex, v_uv + vec2(0.0, -spread)).rgb);
		float ds = spread * 0.72;
		eroded = min(eroded, texture(albedo_tex, v_uv + vec2(ds, ds)).rgb);
		eroded = min(eroded, texture(albedo_tex, v_uv + vec2(-ds, ds)).rgb);
		eroded = min(eroded, texture(albedo_tex, v_uv + vec2(ds, -ds)).rgb);
		eroded = min(eroded, texture(albedo_tex, v_uv + vec2(-ds, -ds)).rgb);
	}
	float bold_amt = clamp((1.65 - zoom_level) / 0.80, 0.0, 1.0);
	vec3 col = mix(c0, eroded, bold_amt * 0.88);

	if (use_vertex_color > 0.5) {
		col *= v_color;
	} else if (is_cliff < 0.5 && bloom_amount > 0.001) {
		col = mix(col, col * vec3(0.88, 0.99, 0.90), bloom_amount * 0.48);
	} else if (is_cliff > 0.5) {
		col *= v_color;
	}

	if (is_cliff < 0.5) {
		vec2 cell = fract(v_world_pos.xz + vec2(7.5));
		float ed = min(min(cell.x, 1.0 - cell.x), min(cell.y, 1.0 - cell.y));
		float bw = clamp(0.036 / max(zoom_level, 0.45), 0.011, 0.075);
		float line_mask = smoothstep(bw, bw * 0.40, ed) * border_strength;
		col = mix(col, vec3(0.13, 0.11, 0.09), line_mask);
	} else {
		float cy_edge = min(v_uv.y, 1.0 - v_uv.y);
		float bw_c = clamp(0.042 / max(zoom_level, 0.45), 0.014, 0.088);
		float cline = smoothstep(bw_c, bw_c * 0.40, cy_edge) * 0.75;
		col = mix(col, vec3(0.13, 0.11, 0.09), cline);
	}

	ALBEDO = col;
	ROUGHNESS = 0.96;
	SPECULAR = 0.0;
}
"""
	return sh

static func build_terrain_node(battle: BattleEngine) -> Dictionary:
	var root := Node3D.new()
	root.name = "TerrainDiorama"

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
			var is_water_bed := (ter == "WATER" or ter == "MOAT" or ter == "BRIDGE")
			var sy := terrain_surface_y(grid, gx, gy)
			var x0 := float(gx) - 7.5
			var x1 := x0 + 1.0
			var z0 := float(gy) - 7.5
			var z1 := z0 + 1.0

			if is_water_bed:
				var is_moat_val := 1.0 if (ter == "MOAT" or (ter == "BRIDGE" and gx >= 4 and gx <= 10 and gy >= 4 and gy <= 10)) else 0.0
				var wcol := Color(is_moat_val, 0.0, 0.0, 1.0)
				for sz in range(2):
					for sx in range(2):
						var sx0 := x0 + float(sx) * 0.5
						var sx1 := sx0 + 0.5
						var sz0 := z0 + float(sz) * 0.5
						var sz1 := sz0 + 0.5
						_add_quad(
							water_st,
							Vector3(sx0, WATER_Y, sz0), Vector3(sx0, WATER_Y, sz1),
							Vector3(sx1, WATER_Y, sz1), Vector3(sx1, WATER_Y, sz0),
							Vector2(sx0, sz0) * 0.45, Vector2(sx0, sz1) * 0.45,
							Vector2(sx1, sz1) * 0.45, Vector2(sx1, sz0) * 0.45,
							wcol
						)
				has_water = true

			if ter == "BRIDGE":
				var w_ns := (_tile_terrain(grid, gx, gy - 1) in ["WATER", "MOAT"]) or (_tile_terrain(grid, gx, gy + 1) in ["WATER", "MOAT"])
				var w_ew := (_tile_terrain(grid, gx - 1, gy) in ["WATER", "MOAT"]) or (_tile_terrain(grid, gx + 1, gy) in ["WATER", "MOAT"])
				var spans_x := (not w_ns) and w_ew
				var bc := Vector3((x0 + x1) * 0.5, 0.02, (z0 + z1) * 0.5)
				var deck_col := Color("#ede6d8")
				var rail_col := Color("#ded5c4")
				if spans_x:
					_add_box_with_ink(bridge_st, bridge_lines, bc, Vector3(1.04, 0.12, 0.68), deck_col)
					_add_box_with_ink(bridge_st, bridge_lines, bc + Vector3(0.0, 0.11, -0.28), Vector3(1.04, 0.12, 0.12), rail_col)
					_add_box_with_ink(bridge_st, bridge_lines, bc + Vector3(0.0, 0.11, 0.28), Vector3(1.04, 0.12, 0.12), rail_col)
				else:
					_add_box_with_ink(bridge_st, bridge_lines, bc, Vector3(0.68, 0.12, 1.04), deck_col)
					_add_box_with_ink(bridge_st, bridge_lines, bc + Vector3(-0.28, 0.11, 0.0), Vector3(0.12, 0.12, 1.04), rail_col)
					_add_box_with_ink(bridge_st, bridge_lines, bc + Vector3(0.28, 0.11, 0.0), Vector3(0.12, 0.12, 1.04), rail_col)
				has_bridge = true

			if not is_water_bed:
				var tex_key := "tile_grass_b" if ((gx * 3 + gy * 5) % 3 == 0) else "tile_grass_a"
				if ter == "FOREST": tex_key = "tile_forest_floor"
				elif ter == "SWAMP": tex_key = "tile_swamp"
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
					var n_wat := (nter == "WATER" or nter == "MOAT" or nter == "BRIDGE")
					ny_h = WATER_Y if n_wat else terrain_surface_y(grid, nx, ny)
				if top_y > ny_h + 0.01:
					var tl: Vector3 = sp[2]
					var tr: Vector3 = sp[3]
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
					_add_edge_line(bold_lines, tl, bl)
					_add_edge_line(bold_lines, tr, br)

	var ter_shader := _get_terrain_shader()
	var terrain_mats: Array[ShaderMaterial] = []
	for tex_key in groups.keys():
		var st: SurfaceTool = groups[tex_key]
		var smat := ShaderMaterial.new()
		smat.shader = ter_shader
		smat.set_shader_parameter("albedo_tex", _tex("res://assets_zine/env/%s.png" % String(tex_key)))
		smat.set_shader_parameter("zoom_level", 1.0)
		smat.set_shader_parameter("bloom_amount", battle.page_color_progress)
		smat.set_shader_parameter("use_vertex_color", 1.0 if String(tex_key) == "tile_courtyard" else 0.0)
		smat.set_shader_parameter("border_strength", 0.32 if String(tex_key) == "tile_swamp" else 0.72)
		smat.set_shader_parameter("is_cliff", 0.0)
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
		cmat.set_shader_parameter("use_vertex_color", 1.0)
		cmat.set_shader_parameter("border_strength", 0.75)
		cmat.set_shader_parameter("is_cliff", 1.0)
		var cmi := MeshInstance3D.new()
		cmi.mesh = cliff_st.commit()
		cmi.material_override = cmat
		root.add_child(cmi)
		terrain_mats.append(cmat)

	if has_bridge:
		var bmat := StandardMaterial3D.new()
		bmat.albedo_texture = _tex("res://assets_zine/env/tile_ruins_base.png")
		bmat.vertex_color_use_as_albedo = true
		bmat.roughness = 0.94
		bmat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		var bmi := MeshInstance3D.new()
		bmi.mesh = bridge_st.commit()
		bmi.material_override = bmat
		root.add_child(bmi)
		_commit_lines(root, bridge_lines, INK_COL)

	var water_mat: ShaderMaterial = null
	if has_water:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
uniform sampler2D water_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D moat_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D foam_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform float bloom_amount : hint_range(0.0, 1.0) = 0.0;
uniform float zoom_level = 1.0;
varying vec3 v_world_pos;
varying float v_is_moat;
void vertex() {
	v_is_moat = COLOR.r;
	VERTEX.y += sin(TIME * 2.3 + VERTEX.x * 2.1 + VERTEX.z * 1.7) * 0.015;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 xz = v_world_pos.xz;
	vec2 uv1 = xz * 0.42 + vec2(TIME * 0.095, TIME * 0.068 + sin(TIME * 1.1 + xz.y * 0.5) * 0.018);
	vec2 muv1 = uv1 * 1.12;
	float sp = clamp((1.35 / max(zoom_level, 0.45) - 0.50) * 0.0065, 0.0, 0.014);
	float bamt = clamp((1.65 - zoom_level) / 0.80, 0.0, 1.0);
	vec3 wt0 = texture(water_tex, uv1).rgb;
	vec3 mt0 = texture(moat_tex, muv1).rgb;
	if (sp > 0.0004) {
		vec3 w_er = min(wt0, min(
			min(texture(water_tex, uv1 + vec2(sp, 0.0)).rgb, texture(water_tex, uv1 - vec2(sp, 0.0)).rgb),
			min(texture(water_tex, uv1 + vec2(0.0, sp)).rgb, texture(water_tex, uv1 - vec2(0.0, sp)).rgb)
		));
		vec3 m_er = min(mt0, min(
			min(texture(moat_tex, muv1 + vec2(sp, 0.0)).rgb, texture(moat_tex, muv1 - vec2(sp, 0.0)).rgb),
			min(texture(moat_tex, muv1 + vec2(0.0, sp)).rgb, texture(moat_tex, muv1 - vec2(0.0, sp)).rgb)
		));
		wt0 = mix(wt0, w_er, bamt * 0.85);
		mt0 = mix(mt0, m_er, bamt * 0.85);
	}
	vec3 base_bw = mix(wt0, mt0, v_is_moat);
	vec2 uv2 = xz * 0.65 + vec2(-TIME * 0.065, TIME * 0.11);
	vec4 foam = texture(foam_tex, uv2);
	float shimmer = 0.55 + 0.25 * sin(TIME * 2.5 + xz.x * 1.4 + xz.y * 1.1);
	vec3 col = mix(base_bw, vec3(0.98, 0.97, 0.94), foam.a * shimmer * 0.72);
	vec3 bloom_col = mix(col, col * vec3(0.75, 0.92, 1.03) + vec3(0.02, 0.08, 0.14), bloom_amount * 0.70);
	ALBEDO = bloom_col;
	ROUGHNESS = 0.28;
	SPECULAR = 0.50;
}
"""
		water_mat = ShaderMaterial.new()
		water_mat.shader = sh
		water_mat.set_shader_parameter("water_tex", _tex("res://assets_zine/env/tile_water.png"))
		water_mat.set_shader_parameter("moat_tex", _tex("res://assets_zine/env/tile_moat.png"))
		water_mat.set_shader_parameter("foam_tex", _tex("res://assets_zine/env/tile_water_foam.png"))
		water_mat.set_shader_parameter("bloom_amount", battle.page_color_progress)
		water_mat.set_shader_parameter("zoom_level", 1.0)
		var wmi := MeshInstance3D.new()
		wmi.mesh = water_st.commit()
		wmi.material_override = water_mat
		root.add_child(wmi)

	_commit_lines(root, bold_lines, INK_COL)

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
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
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
	var wall_px := 0.0074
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
			sp.position = base_p + Vector3(0.0, float(wtex.get_height()) * wall_px * 0.40, 0.0)
			root.add_child(sp)

			var bsp: Sprite3D = null
			if not is_slot and br_tex != null:
				bsp = _make_castle_sprite(br_tex, 0.0086, Color.WHITE)
				bsp.position = base_p + Vector3(0.0, float(br_tex.get_height()) * 0.0086 * 0.42, 0.0)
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
	var keep_top_y := 2.05
	var ktex := _tex("res://assets_zine/barracks/citadel_keep.png")
	if ktex != null:
		var k_px := 1.28 / maxf(1.0, float(ktex.get_width()))
		var ksp := _make_castle_sprite(ktex, k_px, Color.WHITE)
		var kh := float(ktex.get_height()) * k_px
		ksp.position = tile_center_3d(7, 7, 0.03 + kh * 0.44)
		root.add_child(ksp)
		keep_top_y = 0.03 + kh * 0.85

	return {"root": root, "wall_tile_entries": wall_tile_entries, "keep_top_y": keep_top_y}
