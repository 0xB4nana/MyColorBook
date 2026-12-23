class_name Diorama3DBuilder
extends RefCounted

const CITADEL_Y := 0.08
const LAND_Y := 0.0
const WATER_Y := -0.30
const SWAMP_Y := -0.04
const CLIFF_BOTTOM_Y := -1.15
const BASE_BOTTOM_Y := -1.15
const Building3DProp := preload("res://scripts/ui/building_3d_prop.gd")

static var _tex_cache: Dictionary = {}

static func _tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex_cache[path]

static func tile_center_3d(gx: int, gy: int, y: float = 0.0) -> Vector3:
	var h := BattleEngine.grid_half()
	return visual_position(Vector3(float(gx) + 0.5 - h, y, float(gy) + 0.5 - h))

static func world2d_to_3d(wpos: Vector2, y: float = 0.0) -> Vector3:
	var g := BattleEngine.world_to_grid(wpos)
	var h := BattleEngine.grid_half()
	return visual_position(Vector3(g.x - h, y, g.y - h))

# Presentation coordinates stay 100% flat & square so grid tiles and plots never sag or warp.
static func visual_position(p: Vector3) -> Vector3:
	return p

static func logical_position(p: Vector3) -> Vector3:
	return p

static func _island_radius(theta: float) -> float:
	var p := 4.4
	var sq := pow(pow(absf(cos(theta)), p) + pow(absf(sin(theta)), p), -1.0 / p)
	return (BattleEngine.grid_half() + 0.65) * sq + 0.24 * sin(theta * 5.0 + 0.6) + 0.14 * cos(theta * 9.0 - 0.8) + 0.08 * sin(theta * 15.0 + 0.3)

static func terrain_surface_y(grid_tiles: Array, gx: int, gy: int) -> float:
	if gy < 0 or gy >= grid_tiles.size():
		return CLIFF_BOTTOM_Y
	var row: Array = grid_tiles[gy]
	if gx < 0 or gx >= row.size():
		return CLIFF_BOTTOM_Y
	var t: Dictionary = row[gx]
	var ter := String(t["terrain"])
	if ter == "VOID":
		return CLIFF_BOTTOM_Y
	if ter == "WATER" or ter == "MOAT":
		return WATER_Y
	if ter == "SWAMP":
		return SWAMP_Y
	if ter == "BRIDGE":
		return 0.08
	if ter == "CITADEL" or ter == "CITADEL_WALL":
		return CITADEL_Y
	return LAND_Y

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
	var cmin := BattleEngine.CITADEL_MIN
	var cmax := BattleEngine.CITADEL_MAX
	if gx == cmin and gy == cmin: return Color("#fecdd3")
	if gx == cmax and gy == cmin: return Color("#bbf7d0")
	if gx == cmax and gy == cmax: return Color("#bfdbfe")
	if gx == cmin and gy == cmax: return Color("#e9d5ff")
	if gy == cmin: return Color("#fef08a")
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

static func _commit_ink_silhouette_lines(parent: Node3D, pts: PackedVector3Array, col: Color, half_w: float = 0.022) -> void:
	if pts.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, pts.size() - 1, 2):
		var a := pts[i]
		var b := pts[i + 1]
		var seg := b - a
		var dir := seg.normalized() if seg.length_squared() > 0.00001 else Vector3.UP
		st.set_normal(dir)
		st.set_uv(Vector2(-half_w, 0.0))
		st.add_vertex(a)
		st.set_uv(Vector2(half_w, 0.0))
		st.add_vertex(a)
		st.set_uv(Vector2(half_w, 1.0))
		st.add_vertex(b)

		st.set_normal(dir)
		st.set_uv(Vector2(-half_w, 0.0))
		st.add_vertex(a)
		st.set_uv(Vector2(half_w, 1.0))
		st.add_vertex(b)
		st.set_uv(Vector2(-half_w, 1.0))
		st.add_vertex(b)
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_disabled;
uniform vec4 ink_color : source_color = vec4(0.094, 0.086, 0.078, 1.0);
void vertex() {
	vec3 vp = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 vdir = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xy;
	float len2 = dot(vdir, vdir);
	vec2 perp = (len2 > 0.00001) ? normalize(vec2(-vdir.y, vdir.x)) : vec2(1.0, 0.0);
	vp.xy += perp * UV.x;
	vp.z += 0.015;
	POSITION = PROJECTION_MATRIX * vec4(vp, 1.0);
}
void fragment() {
	ALBEDO = ink_color.rgb;
}
"""
	mat.shader = sh
	mat.set_shader_parameter("ink_color", col)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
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

static func _is_channel(terrain: String) -> bool:
	return terrain in ["WATER", "MOAT", "BRIDGE"]

static func _corner_hash(vx: int, vz: int) -> Vector2:
	var h1 := sin(float(vx) * 12.9898 + float(vz) * 78.233) * 43758.5453
	var h2 := sin(float(vx) * 39.3468 + float(vz) * 11.135) * 24634.6345
	return Vector2((h1 - floor(h1)) * 2.0 - 1.0, (h2 - floor(h2)) * 2.0 - 1.0)

static func _grid_corner_xz(grid: Array, vx: int, vz: int) -> Vector2:
	var h := BattleEngine.grid_half()
	var base := Vector2(float(vx) - h, float(vz) - h)
	# Keep central Citadel corners razor-square so castle walls sit cleanly
	if vx >= BattleEngine.CITADEL_MIN and vx <= BattleEngine.CITADEL_MAX + 1 and vz >= BattleEngine.CITADEL_MIN and vz <= BattleEngine.CITADEL_MAX + 1:
		return base
	var has_void := false
	var has_water := false
	var has_bridge := false
	for oy in [-1, 0]:
		for ox in [-1, 0]:
			var ter := _tile_terrain(grid, vx + ox, vz + oy)
			if ter == "VOID":
				has_void = true
			elif ter == "WATER" or ter == "MOAT":
				has_water = true
			elif ter == "BRIDGE":
				has_bridge = true
	if has_bridge:
		return base
	if has_void or has_water:
		var mag := 0.10 if has_void else 0.075
		return base + _corner_hash(vx, vz) * mag
	return base

static func _is_low_border(ter: String, top_y: float, grid: Array, nx: int, ny: int) -> bool:
	if nx < 0 or nx >= BattleEngine.GRID_N or ny < 0 or ny >= BattleEngine.GRID_N:
		return true
	var nter := _tile_terrain(grid, nx, ny)
	if nter == "VOID":
		return true
	if nter == "WATER" or nter == "MOAT":
		return top_y > WATER_Y + 0.02
	return terrain_surface_y(grid, nx, ny) < top_y - 0.02

static func _organic_edge_midpoints(a_xz: Vector2, b_xz: Vector2, outward: Vector2, is_citadel_or_bridge: bool) -> Array[Vector2]:
	if is_citadel_or_bridge:
		return [a_xz, b_xz]
	var m1 := a_xz.lerp(b_xz, 0.3333)
	var m2 := a_xz.lerp(b_xz, 0.6667)
	var w1 := sin(m1.x * 2.1 + m1.y * 1.4) * 0.055 + cos(m1.x * 3.7 - m1.y * 2.9) * 0.030
	var w2 := sin(m2.x * 2.1 + m2.y * 1.4) * 0.055 + cos(m2.x * 3.7 - m2.y * 2.9) * 0.030
	return [a_xz, m1 + outward * w1, m2 + outward * w2, b_xz]

static func _add_poly_top(st: SurfaceTool, pts_xz: Array[Vector2], pts_fade: Array[float], y: float, col: Color, tag_x: float) -> void:
	if pts_xz.size() < 3:
		return
	var lin := col.srgb_to_linear()
	var center := Vector2.ZERO
	var c_fade := 0.0
	for i in range(pts_xz.size()):
		center += pts_xz[i]
		c_fade += pts_fade[i]
	center /= float(pts_xz.size())
	c_fade = lerpf(c_fade / float(pts_xz.size()), 1.0, 0.65)
	var h := BattleEngine.grid_half()
	var hv := Vector2(h, h)
	var n := pts_xz.size()
	for i in range(n):
		var ni := (i + 1) % n
		var a: Vector2 = pts_xz[i]
		var b: Vector2 = pts_xz[ni]
		var fa: float = pts_fade[i]
		var fb: float = pts_fade[ni]
		st.set_normal(Vector3.UP)
		st.set_color(lin)
		st.set_uv(center + hv)
		st.set_uv2(Vector2(tag_x, c_fade))
		st.add_vertex(Vector3(center.x, y, center.y))
		st.set_uv(a + hv)
		st.set_uv2(Vector2(tag_x, fa))
		st.add_vertex(Vector3(a.x, y, a.y))
		st.set_uv(b + hv)
		st.set_uv2(Vector2(tag_x, fb))
		st.add_vertex(Vector3(b.x, y, b.y))

static func _quant_key(pt: Vector2, y_top: float) -> String:
	return "%d,%d,%d" % [int(round(pt.x * 50.0)), int(round(pt.y * 50.0)), int(round(y_top * 20.0))]

static func _cliff_bot_y(pt: Vector2, bot_y: float, is_outer: bool) -> float:
	if not is_outer:
		return bot_y
	return bot_y + 0.085 * sin(pt.x * 1.9 + pt.y * 1.5) + 0.050 * cos(pt.x * 3.7 - pt.y * 2.9)

static func _add_cliff_strip_continuous(st: SurfaceTool, lines: PackedVector3Array,
		pts_sub: Array[Vector2], top_y: float, bot_y: float, gx: int, gy: int, is_outer_cliff: bool,
		corner_graph: Dictionary) -> void:
	if pts_sub.size() < 2 or top_y <= bot_y + 0.005:
		return
	var uv_tile := Vector2(float(gx), float(gy))
	var first_a: Vector2 = pts_sub[0]
	var last_b: Vector2 = pts_sub[pts_sub.size() - 1]
	var chord := last_b - first_a
	var chord_out := Vector2(chord.y, -chord.x).normalized() if chord.length_squared() > 0.00001 else Vector2(0.0, 1.0)
	var chord_n3 := Vector3(chord_out.x, 0.0, chord_out.y)
	if chord.length_squared() > 0.00001:
		var chord_dir := chord.normalized()
		var ka := _quant_key(first_a, top_y)
		var kb := _quant_key(last_b, top_y)
		if not corner_graph.has(ka):
			corner_graph[ka] = {"pt": first_a, "top_y": top_y, "bot_y": bot_y, "outer": is_outer_cliff, "in": [], "out": []}
		if not corner_graph.has(kb):
			corner_graph[kb] = {"pt": last_b, "top_y": top_y, "bot_y": bot_y, "outer": is_outer_cliff, "in": [], "out": []}
		corner_graph[ka]["out"].append(chord_dir)
		corner_graph[kb]["in"].append(chord_dir)
		corner_graph[ka]["bot_y"] = minf(float(corner_graph[ka]["bot_y"]), bot_y)
		corner_graph[kb]["bot_y"] = minf(float(corner_graph[kb]["bot_y"]), bot_y)

	var total_len := 0.0
	for si in range(pts_sub.size() - 1):
		total_len += (pts_sub[si + 1] - pts_sub[si]).length()
	var u_span := maxf(1.0, roundf(total_len))
	var u_acc := 0.0
	for si in range(pts_sub.size() - 1):
		var a_xz: Vector2 = pts_sub[si]
		var b_xz: Vector2 = pts_sub[si + 1]
		var seg := b_xz - a_xz
		var seg_len := seg.length()
		if seg_len < 0.001:
			continue
		var outward := Vector2(seg.y, -seg.x).normalized()
		var ab_y := _cliff_bot_y(a_xz, bot_y, is_outer_cliff)
		var bb_y := _cliff_bot_y(b_xz, bot_y, is_outer_cliff)
		var a_top := Vector3(a_xz.x, top_y, a_xz.y)
		var b_top := Vector3(b_xz.x, top_y, b_xz.y)
		var a_bot := Vector3(a_xz.x, ab_y, a_xz.y)
		var b_bot := Vector3(b_xz.x, bb_y, b_xz.y)
		# Continuous world-locked arc-length U coordinate along perimeter (zero camera slide!)
		var u0 := (u_acc / maxf(total_len, 0.001)) * u_span
		u_acc += seg_len
		var u1 := (u_acc / maxf(total_len, 0.001)) * u_span

		if is_outer_cliff and (top_y - minf(ab_y, bb_y)) > 0.65:
			var a_mid_y := lerpf(top_y, ab_y, 0.52)
			var b_mid_y := lerpf(top_y, bb_y, 0.52)
			var ha := sin(a_xz.x * 3.1 + a_xz.y * 4.3)
			var hb := sin(b_xz.x * 3.1 + b_xz.y * 4.3)
			var a_mid := Vector3(a_xz.x + outward.x * (0.015 + 0.010 * ha), a_mid_y, a_xz.y + outward.y * (0.015 + 0.010 * ha))
			var b_mid := Vector3(b_xz.x + outward.x * (0.015 + 0.010 * hb), b_mid_y, b_xz.y + outward.y * (0.015 + 0.010 * hb))
			_add_cliff_quad(st, a_top, a_mid, b_mid, b_top, chord_n3, 0.0, 0.5, u0, u1, uv_tile)
			_add_cliff_quad(st, a_mid, a_bot, b_bot, b_mid, chord_n3, 0.5, 1.0, u0, u1, uv_tile)
			_add_edge_line(lines, a_top, b_top)
			_add_edge_line(lines, a_bot, b_bot)
		else:
			_add_cliff_quad(st, a_top, a_bot, b_bot, b_top, chord_n3, 0.0, 1.0, u0, u1, uv_tile)
			_add_edge_line(lines, a_top, b_top)
			_add_edge_line(lines, a_bot, b_bot)

static func _add_cliff_quad(st: SurfaceTool, tl: Vector3, bl: Vector3, br: Vector3, tr: Vector3,
		normal_v: Vector3, v0: float, v1: float, u0: float, u1: float, tile_xy: Vector2) -> void:
	st.set_color(Color.WHITE)
	st.set_normal(normal_v)
	st.set_uv(Vector2(u0, v0))
	st.set_uv2(tile_xy)
	st.add_vertex(tl)
	st.set_uv(Vector2(u1, v0))
	st.set_uv2(tile_xy)
	st.add_vertex(tr)
	st.set_uv(Vector2(u1, v1))
	st.set_uv2(tile_xy)
	st.add_vertex(br)

	st.set_uv(Vector2(u0, v0))
	st.set_uv2(tile_xy)
	st.add_vertex(tl)
	st.set_uv(Vector2(u1, v1))
	st.set_uv2(tile_xy)
	st.add_vertex(br)
	st.set_uv(Vector2(u0, v1))
	st.set_uv2(tile_xy)
	st.add_vertex(bl)

static func _make_island_top_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_disabled;
uniform sampler2D tile_state_tex : filter_nearest, repeat_disable;
uniform float bloom_amount : hint_range(0.0, 1.0) = 0.0;
uniform float grid_n = 15.0;
uniform float grid_half = 7.5;
uniform float cit_min = 5.0;
uniform float cit_max = 9.0;

varying vec2 v_world_xz;
varying float v_tag;
varying float v_edge_fade;

vec3 srgb_to_lin(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void vertex() {
	v_world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	v_tag = UV2.x;
	v_edge_fade = UV2.y;
}

void fragment() {
	vec2 gxy = clamp(floor(v_world_xz + vec2(grid_half)), vec2(0.0), vec2(grid_n - 1.0));
	vec2 state_uv = (gxy + vec2(0.5)) / grid_n;
	vec4 st_val = texture(tile_state_tex, state_uv);

	float is_cit = step(0.85, v_tag);
	float color_amt = (is_cit > 0.5) ? 1.0 : max(st_val.r, bloom_amount);
	float blend_t = smoothstep(0.0, 1.0, clamp(color_amt, 0.0, 1.0));

	vec3 paper_lin = srgb_to_lin(vec3(0.996, 0.994, 0.988));
	vec3 ink_lin = srgb_to_lin(vec3(0.085, 0.080, 0.075));

	// Colored-pencil wax stroke & paper-tooth grain (unifies restored ground with rainbow castle & symbols)
	vec2 p_rot = vec2(v_world_xz.x * 0.819 + v_world_xz.y * 0.574, -v_world_xz.x * 0.574 + v_world_xz.y * 0.819);
	float p_str1 = vnoise2(vec2(p_rot.x * 6.5, p_rot.y * 54.0));
	float p_str2 = vnoise2(vec2(p_rot.x * 11.5 + 4.3, p_rot.y * 78.0 - 2.1));
	float p_tooth = vnoise2(v_world_xz * 38.0);
	float p_pat = p_str1 * 0.52 + p_str2 * 0.30 + p_tooth * 0.18;
	float p_peek = smoothstep(0.68, 0.94, p_tooth) * (1.0 - smoothstep(0.32, 0.72, p_str1)) * (1.0 - is_cit * 0.55);
	vec3 pencil_col = clamp(COLOR.rgb * (1.0 + (p_pat - 0.50) * 0.34), vec3(0.0), vec3(1.15));
	pencil_col = mix(pencil_col, paper_lin, p_peek * 0.26);

	vec3 base_col = mix(paper_lin, pencil_col, blend_t);

	vec2 tile_uv = fract(v_world_xz + vec2(grid_half));

	// Procedural Cracked Earth cracks (v_tag ~ 0.33) on clean 2x3 jittered cells
	if (v_tag > 0.20 && v_tag < 0.50) {
		float d1 = 9.0;
		float d2 = 9.0;
		for (int cy_c = 0; cy_c < 3; cy_c++) {
			for (int cx_c = 0; cx_c < 2; cx_c++) {
				vec2 cell_id = vec2(float(cx_c), float(cy_c));
				vec2 sp = vec2(
					(float(cx_c) + 0.22 + 0.56 * hash21(gxy + cell_id * 3.1)) / 2.0,
					(float(cy_c) + 0.22 + 0.56 * hash21(gxy + cell_id * 5.7 + vec2(4.2, 1.9))) / 3.0
				);
				float d = length(tile_uv - sp);
				if (d < d1) { d2 = d1; d1 = d; }
				else if (d < d2) { d2 = d; }
			}
		}
		float edge_d = d2 - d1;
		float crack = 1.0 - smoothstep(0.006, 0.018, edge_d);
		base_col = mix(base_col, ink_lin, crack * 0.52);
	}
	// Continuous organic world-space Ink Swamp puddles (v_tag ~ 0.66, no repeating bullseye circles!)
	else if (v_tag >= 0.50 && v_tag < 0.85) {
		float n_sw = sin(v_world_xz.x * 2.6 + cos(v_world_xz.y * 2.3)) * cos(v_world_xz.y * 2.9 - sin(v_world_xz.x * 1.9));
		float center_d = length(tile_uv - vec2(0.5));
		float pool_f = clamp(0.62 - center_d * 0.85 + n_sw * 0.22, 0.0, 1.0);
		float pool_mask = smoothstep(0.18, 0.34, pool_f);
		float bank_ink = (1.0 - smoothstep(0.0, 0.06, abs(pool_f - 0.24))) * 0.55;
		vec3 bog_bw = srgb_to_lin(vec3(0.86, 0.855, 0.845));
		vec3 bog_col = srgb_to_lin(vec3(0.54, 0.63, 0.44));
		bog_col = mix(clamp(bog_col * (1.0 + (p_pat - 0.50) * 0.32), vec3(0.0), vec3(1.1)), paper_lin, p_peek * 0.20);
		base_col = mix(base_col, mix(bog_bw, bog_col, blend_t), pool_mask * 0.74);
		float rip = smoothstep(0.92, 0.99, abs(sin((v_world_xz.x + n_sw) * 5.0 + TIME * 0.45))) * pool_mask;
		base_col = mix(base_col, ink_lin, max(bank_ink, rip * 0.28));
	}

	// Delicate ~0.75px pen grid lines that smoothly fade before curved cliff edges!
	vec2 d_edge = min(tile_uv, vec2(1.0) - tile_uv);
	vec2 fw = max(fwidth(v_world_xz), vec2(0.002));
	vec2 g_mask = 1.0 - smoothstep(fw * 0.10, fw * 0.75, d_edge);
	float grid_line = max(g_mask.x, g_mask.y);
	float fade = smoothstep(0.06, 0.38, v_edge_fade);
	base_col = mix(base_col, ink_lin, grid_line * fade * (is_cit > 0.5 ? 0.38 : 0.34));

	if (st_val.b > 0.5) {
		base_col = mix(base_col, srgb_to_lin(vec3(0.45, 0.40, 0.36)), 0.38);
	}
	if (st_val.g > 0.5) {
		base_col = mix(base_col, srgb_to_lin(vec3(0.98, 0.55, 0.20)), 0.36 + 0.14 * sin(TIME * 12.0));
	}
	if (st_val.a > 0.5 && is_cit < 0.5) {
		float tw = 0.5 + 0.5 * sin(TIME * 3.8 + gxy.x * 1.7 + gxy.y * 2.3);
		float sweep = smoothstep(0.62, 1.0, sin((v_world_xz.x + v_world_xz.y) * 2.1 - TIME * 2.5) * 0.5 + 0.5);
		float glow = 0.08 + 0.14 * tw + 0.16 * sweep;
		base_col = mix(base_col, srgb_to_lin(vec3(1.0, 0.99, 0.86)), glow);
	}

	ALBEDO = base_col;
}
"""
	return sh

static func _make_cliff_hatch_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_disabled;
uniform sampler2D tile_state_tex : filter_nearest, repeat_disable;
uniform float bloom_amount : hint_range(0.0, 1.0) = 0.0;
uniform float grid_n = 15.0;
uniform float grid_half = 7.5;
uniform float cit_min = 5.0;
uniform float cit_max = 9.0;

varying vec2 v_tile_xy;
varying vec3 v_world_n;
varying vec3 v_world_pos;
varying vec2 v_cuv;

vec3 srgb_to_lin(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void vertex() {
	v_tile_xy = UV2;
	v_world_n = NORMAL;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_cuv = UV;
}

void fragment() {
	vec2 state_uv = (clamp(v_tile_xy, vec2(0.0), vec2(grid_n - 1.0)) + vec2(0.5)) / grid_n;
	float col_v = texture(tile_state_tex, state_uv).r;
	float is_cit = step(cit_min, v_tile_xy.x) * step(v_tile_xy.x, cit_max) * step(cit_min, v_tile_xy.y) * step(v_tile_xy.y, cit_max);
	float blend_t = smoothstep(0.0, 1.0, (is_cit > 0.5) ? 1.0 : max(col_v, bloom_amount));

	float sun_x = dot(normalize(v_world_n.xz + vec2(0.0001, 0.0)), vec2(0.70710678, -0.70710678));
	float shadow_side = smoothstep(-0.08, 0.22, sun_x);

	vec3 bw_lit = srgb_to_lin(vec3(0.999, 0.998, 0.995));
	vec3 bw_sh = srgb_to_lin(vec3(0.980, 0.978, 0.972));
	vec3 col_lit = srgb_to_lin(vec3(0.910, 0.835, 0.700));
	vec3 col_sh = srgb_to_lin(vec3(0.765, 0.665, 0.525));
	float cliff_p = fract(sin(dot(floor(vec2(v_world_pos.x * 36.0 + v_cuv.y * 12.0, v_cuv.y * 44.0)), vec2(12.9898, 78.233))) * 43758.5453);
	float cliff_st = 0.5 + 0.5 * sin(v_world_pos.x * 46.0 + v_world_pos.z * 46.0 + v_cuv.y * 28.0);
	float cliff_tooth = smoothstep(0.68, 0.95, cliff_p) * (1.0 - smoothstep(0.35, 0.75, cliff_st));
	vec3 rock_bw = mix(bw_lit, bw_sh, shadow_side);
	vec3 rock_pencil = mix(col_lit, col_sh, shadow_side) * (0.90 + 0.22 * cliff_st);
	rock_pencil = mix(rock_pencil, bw_lit, cliff_tooth * 0.22);
	vec3 rock_col = mix(rock_bw, rock_pencil, blend_t);

	// World-locked arc-length coordinate (ZERO camera slide, ZERO view-dependent swimming!)
	float tile_seed = v_tile_xy.x * 13.7 + v_tile_xy.y * 29.3;
	float u_scr = v_cuv.x;

	// 1. Sparse organic wavy vertical rock cracks locked to 3D cliff face
	float u_crack = u_scr + sin(v_cuv.y * 5.2 + u_scr * 2.1 + tile_seed * 0.17) * 0.042 + cos(v_cuv.y * 8.7 - u_scr * 3.4) * 0.014;
	float c_freq = 1.0;
	float cp = u_crack * c_freq;
	float cid = floor(cp);
	float cf = fract(cp);
	float cr = hash11(cid * 3.7 + tile_seed * 0.31 + 7.1);
	float cpos = 0.22 + 0.56 * cr;
	float cdist = abs(cf - cpos);
	float cfw = max(fwidth(cp), 0.012);
	float crack_w = 0.018 + 0.010 * cr * (1.0 - v_cuv.y * 0.35);
	float c_top_in = 0.03 + 0.16 * hash11(cid + tile_seed * 0.19 + 1.9);
	float crack_v = smoothstep(c_top_in, c_top_in + 0.09, v_cuv.y) * smoothstep(0.02, 0.14, 1.0 - v_cuv.y * (0.20 + 0.55 * cr));
	float crack_line = (1.0 - smoothstep(crack_w - cfw, crack_w + cfw, cdist)) * crack_v;

	// 2. Lit face (left): >80% crisp clean white paper with ONLY sparse cracks & clustered bottom-rim pen ticks
	float lp = u_scr * 16.0;
	float lid = floor(lp);
	float lf = fract(lp);
	float lr = hash11(lid * 2.1 + tile_seed * 0.13 + 3.1);
	float lfw = max(fwidth(lp), 0.045);
	float lit_stroke = (1.0 - smoothstep(0.11 - lfw, 0.11 + lfw, abs(lf - (0.36 + 0.28 * lr)))) * clamp(1.0 - lfw * 0.55, 0.35, 1.0);
	float lit_cluster = smoothstep(0.28, 0.72, sin(u_scr * 2.7 + 0.6) * 0.5 + 0.5);
	float lit_ticks = lit_stroke * smoothstep(0.62 + 0.18 * lr, 0.84 + 0.10 * lr, v_cuv.y) * lit_cluster * 0.78;
	float crack_hug_ticks = lit_stroke * (1.0 - smoothstep(0.015, 0.10, cdist)) * smoothstep(0.28, 0.58, v_cuv.y) * 0.52;
	lit_ticks = max(lit_ticks, crack_hug_ticks);

	// 3. Shadow face (right): straight, fine parallel slanted-vertical (/) pen hatching with analytic fwidth AA
	float u_hat = u_scr + v_cuv.y * 0.23 + sin(v_cuv.y * 3.1 + u_scr * 1.4) * 0.008;
	float h_freq = 15.0;
	float hp = u_hat * h_freq;
	float hid = floor(hp);
	float hf = fract(hp);
	float hr = hash11(hid * 1.73 + tile_seed * 0.11 + 0.31);
	float hpos = 0.36 + 0.28 * hr;
	float hdist = abs(hf - hpos);
	float hfw = max(fwidth(hp), 0.045);
	float hw = 0.14 + 0.04 * hr;
	float h_aa = clamp(1.0 - hfw * 0.55, 0.32, 1.0);
	float h_stroke = (1.0 - smoothstep(hw - hfw, hw + hfw, hdist)) * h_aa;
	float h_v_mask = smoothstep(0.01 + 0.08 * hr, 0.09 + 0.12 * hr, v_cuv.y)
		* smoothstep(0.0, 0.08 + 0.12 * hash11(hid + 5.7), 1.0 - v_cuv.y);
	float ridge_hi = 0.62 + 0.38 * smoothstep(0.12, 0.80, sin(u_scr * 2.4 - 0.5) * 0.5 + 0.5);
	float shadow_hatch = h_stroke * max(h_v_mask * ridge_hi, 0.36);
	float crevice_dark = (1.0 - smoothstep(0.01, 0.09, cdist)) * smoothstep(0.15, 0.85, v_cuv.y) * 0.45;
	shadow_hatch = max(shadow_hatch, crevice_dark);

	float hatch_amt = max(crack_line * 0.92, max(lit_ticks * (1.0 - shadow_side * 0.65), shadow_hatch * shadow_side * 0.78));

	vec3 ink_lin = srgb_to_lin(vec3(0.075, 0.070, 0.065));
	ALBEDO = mix(rock_col, ink_lin, clamp(hatch_amt, 0.0, 0.88));
}
"""
	return sh

static func _make_ink_water_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_disabled;
uniform sampler2D tile_state_tex : filter_nearest, repeat_disable;
uniform float bloom_amount : hint_range(0.0, 1.0) = 0.0;
uniform float zoom_level = 1.0;
uniform float grid_n = 15.0;
uniform float grid_half = 7.5;

varying vec2 v_world_xz;

vec3 srgb_to_lin(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	v_world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 gxy = clamp(floor(v_world_xz + vec2(grid_half)), vec2(0.0), vec2(grid_n - 1.0));
	vec2 state_uv = (gxy + vec2(0.5)) / grid_n;
	vec4 st_w = texture(tile_state_tex, state_uv);
	float col_v = st_w.r;
	float blend_t = smoothstep(0.0, 1.0, max(col_v, bloom_amount));

	vec3 water_bw = srgb_to_lin(vec3(0.968, 0.972, 0.976));
	vec3 water_col = srgb_to_lin(vec3(0.465, 0.775, 0.895));
	vec2 w_rot = vec2(v_world_xz.x * 0.819 + v_world_xz.y * 0.574, -v_world_xz.x * 0.574 + v_world_xz.y * 0.819);
	float w_st = vnoise2(vec2(w_rot.x * 7.5, w_rot.y * 46.0));
	float w_tooth = vnoise2(v_world_xz * 36.0);
	water_col = clamp(water_col * (0.90 + 0.22 * w_st), vec3(0.0), vec3(1.1));
	water_col = mix(water_col, srgb_to_lin(vec3(0.985, 0.992, 0.998)), smoothstep(0.70, 0.95, w_tooth) * (1.0 - smoothstep(0.35, 0.72, w_st)) * 0.24);
	vec3 base = mix(water_bw, water_col, blend_t);
	if (st_w.a > 0.5) {
		float w_tw = 0.5 + 0.5 * sin(TIME * 3.8 + gxy.x * 1.7 + gxy.y * 2.3);
		base = mix(base, srgb_to_lin(vec3(1.0, 0.99, 0.86)), 0.06 + 0.12 * w_tw);
	}

	// Long graceful calligraphic flowing ink ribbons + visible continuous surface shimmer (NO polka dots!)
	float stream_u = (v_world_xz.x + v_world_xz.y * 0.65) * 2.3 + sin(v_world_xz.y * 1.9 - v_world_xz.x * 1.1) * 0.85;
	float s1 = sin(stream_u * 2.1 + TIME * 1.75);
	float r1 = smoothstep(0.76, 0.96, abs(s1));
	float stream_v = (v_world_xz.y - v_world_xz.x * 0.45) * 2.1 + cos(v_world_xz.x * 1.7 + v_world_xz.y * 1.3) * 0.75;
	float r2 = smoothstep(0.82, 0.97, abs(sin(stream_v * 2.4 - TIME * 1.35)));
	float ribbon = max(r1, r2 * 0.70);
	float detail = smoothstep(0.85, 1.75, zoom_level);

	vec3 ink_rip = srgb_to_lin(vec3(0.18, 0.17, 0.16));
	vec3 foam_rip = srgb_to_lin(vec3(0.92, 0.98, 1.00));
	vec3 rip_col = mix(ink_rip, foam_rip, blend_t);
	vec3 water_out = mix(base, rip_col, ribbon * mix(0.38, 0.52, detail));
	water_out += mix(vec3(-0.042), vec3(-0.025, 0.012, 0.038), blend_t) * s1;
	ALBEDO = water_out;
}
"""
	return sh

static func _make_ink_prop_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_disabled;
uniform sampler2D art : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D tile_state_tex : filter_nearest, repeat_disable;
uniform float bloom_amount : hint_range(0.0, 1.0) = 0.0;
uniform float is_tall_grass = 0.0;
uniform float is_tuft = 0.0;
uniform float grid_n = 15.0;
uniform float grid_half = 7.5;

varying vec3 v_tile_state;
varying vec2 v_gxy;

vec3 srgb_to_lin(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

void vertex() {
	vec2 gxy = clamp(floor(MODEL_MATRIX[3].xz + vec2(grid_half)), vec2(0.0), vec2(grid_n - 1.0));
	v_gxy = gxy;
	v_tile_state = texture(tile_state_tex, (gxy + vec2(0.5)) / grid_n).rgb;
	mat4 facing = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	facing[0].xyz *= length(MODEL_MATRIX[0].xyz);
	facing[1].xyz *= length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * facing;
}

void fragment() {
	vec2 uv = UV;
	if (is_tall_grass > 0.5 && v_tile_state.b < 0.5 && uv.y < 0.85) {
		float sway_amt = clamp((0.85 - uv.y) * 1.4, 0.0, 1.0);
		uv.x += sin(TIME * 2.3 + v_gxy.x * 1.7 + v_gxy.y * 2.3) * 0.014 * sway_amt;
	}
	vec4 tex = texture(art, uv, -0.65);
	if (tex.a < 0.34) {
		discard;
	}

	// GL Compatibility samples source_color directly in sRGB (no double pow(1/2.2) washout!)
	vec3 rgb = tex.rgb;
	float lum = dot(rgb, vec3(0.299, 0.587, 0.114));
	float c_max = max(rgb.r, max(rgb.g, rgb.b));
	float c_min = min(rgb.r, min(rgb.g, rgb.b));
	float sat = c_max - c_min;

	// 5-tap 1-texel dark-ink preservation keeps thin pen outlines & cross-hatching solid when zoomed out
	vec2 px = vec2(1.0 / 256.0);
	vec4 tL = texture(art, uv - vec2(px.x, 0.0), -0.65);
	vec4 tR = texture(art, uv + vec2(px.x, 0.0), -0.65);
	vec4 tU = texture(art, uv - vec2(0.0, px.y), -0.65);
	vec4 tD = texture(art, uv + vec2(0.0, px.y), -0.65);
	float lum_min = lum;
	if (tL.a > 0.34) lum_min = min(lum_min, dot(tL.rgb, vec3(0.299, 0.587, 0.114)));
	if (tR.a > 0.34) lum_min = min(lum_min, dot(tR.rgb, vec3(0.299, 0.587, 0.114)));
	if (tU.a > 0.34) lum_min = min(lum_min, dot(tU.rgb, vec3(0.299, 0.587, 0.114)));
	if (tD.a > 0.34) lum_min = min(lum_min, dot(tD.rgb, vec3(0.299, 0.587, 0.114)));

	float ink_val = mix(lum, lum_min, (is_tuft > 0.5) ? 0.18 : 0.54);
	float fill_lift = sat * 1.15 * smoothstep(0.26, 0.46, lum);
	float sketch_v = clamp(ink_val + fill_lift, 0.0, 1.0);
	vec3 ink_col = mix(vec3(0.055, 0.050, 0.045), vec3(0.16, 0.15, 0.14), is_tuft);
	vec3 paper_col = vec3(0.996, 0.994, 0.988);
	float t_sk = smoothstep(0.26, 0.72, sketch_v);
	vec3 sketch_lin = mix(ink_col, paper_col, t_sk);

	float color_amt = max(v_tile_state.r, bloom_amount);
	float blend_t = smoothstep(0.0, 1.0, clamp(color_amt, 0.0, 1.0));
	// Colored-pencil wax stroke grain on colored prop interior while keeping pen ink outlines sharp
	vec2 pr = vec2(uv.x * 0.819 + uv.y * 0.574, -uv.x * 0.574 + uv.y * 0.819);
	float pg = fract(sin(dot(floor(pr * vec2(44.0, 145.0)), vec2(12.9898, 78.233))) * 43758.5453);
	float p_stroke = 0.5 + 0.5 * sin(pr.y * 190.0 + pg * 1.4);
	float p_interior = smoothstep(0.24, 0.52, ink_val);
	vec3 pencil_tex = mix(tex.rgb, clamp(tex.rgb * (0.90 + 0.22 * p_stroke), vec3(0.0), vec3(1.0)), p_interior);
	pencil_tex = mix(pencil_tex, paper_col, smoothstep(0.76, 0.98, pg) * (1.0 - p_stroke) * p_interior * 0.20);
	vec3 col = mix(sketch_lin, pencil_tex, blend_t);

	if (is_tall_grass > 0.5 && v_tile_state.b > 0.5) {
		col = mix(col, srgb_to_lin(vec3(0.32, 0.27, 0.23)), 0.58);
	}
	if (v_tile_state.g > 0.5) {
		col = mix(col, srgb_to_lin(vec3(0.98, 0.55, 0.20)), 0.45 + 0.15 * sin(TIME * 12.0));
	}
	ALBEDO = col;
}
"""
	return sh

static func sync_tile_state_texture(battle: BattleEngine, img: Image, tex: ImageTexture) -> void:
	if battle == null or img == null or tex == null:
		return
	for gy in range(BattleEngine.GRID_N):
		for gx in range(BattleEngine.GRID_N):
			var tile: Dictionary = battle.grid_tiles[gy][gx]
			var r := clampf(float(tile.get("color_val", 0.0)), 0.0, 1.0)
			var g := 1.0 if battle.burning_tiles.has("%d,%d" % [gx, gy]) else 0.0
			var b := 1.0 if bool(tile.get("burned_clear", false)) else 0.0
			var ter := String(tile["terrain"])
			var a := 1.0 if (bool(tile.get("color_locked", false)) and ter != "CITADEL" and ter != "CITADEL_WALL" and ter != "VOID") else 0.0
			img.set_pixel(gx, gy, Color(r, g, b, a))
	tex.update(img)

static func _tile_top_color(ter: String, gx: int, gy: int) -> Color:
	if ter == "CITADEL" or ter == "CITADEL_WALL":
		return _citadel_rainbow_tint(gx, gy)
	if ter == "CRACKED":
		return Color("#e0a968")
	if ter == "SWAMP":
		return Color("#7c8b64")
	if ter == "TALL_GRASS":
		return Color("#9fd46c")
	if ter == "FOREST":
		return Color("#94cb68")
	if ter == "MOUNTAIN":
		return Color("#d6c8ad")
	if ter == "RUINS":
		return Color("#dfd6c0")
	if ter == "BRIDGE":
		return Color("#ece3d0")
	return Color("#a9dc7c")

static func build_terrain_node(battle: BattleEngine) -> Dictionary:
	var root := Node3D.new()
	root.name = "TerrainDiorama"

	var tile_state_img := Image.create(BattleEngine.GRID_N, BattleEngine.GRID_N, false, Image.FORMAT_RGBA8)
	var tile_state_tex := ImageTexture.create_from_image(tile_state_img)
	sync_tile_state_texture(battle, tile_state_img, tile_state_tex)

	var shadow := MeshInstance3D.new()
	shadow.name = "PageShadow"
	var plane := PlaneMesh.new()
	plane.size = Vector2(18, 18)
	shadow.mesh = plane
	shadow.position = Vector3(0.18, CLIFF_BOTTOM_Y - 0.05, 0.08)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s_mat := ShaderMaterial.new()
	s_mat.shader = Shader.new()
	s_mat.shader.code = """
shader_type spatial;
render_mode unshaded, depth_draw_never;
void fragment() {
	vec2 edge = abs((UV - 0.5) * 18.0);
	float dist = length(max(edge - vec2(7.35), 0.0));
	ALBEDO = vec3(0.24, 0.14, 0.07);
	ALPHA = (1.0 - smoothstep(0.15, 1.15, dist)) * 0.24;
}
"""
	shadow.material_override = s_mat
	root.add_child(shadow)

	var top_st := SurfaceTool.new()
	top_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cliff_st := SurfaceTool.new()
	cliff_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var water_st := SurfaceTool.new()
	water_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var island_lines := PackedVector3Array()

	var bridge_st := SurfaceTool.new()
	bridge_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bridge_lines := PackedVector3Array()
	var has_bridge := false
	var has_water := false
	var has_cliff := false

	var grid := battle.grid_tiles
	var dir_offsets: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	var corner_graph: Dictionary = {}

	for gy in range(BattleEngine.GRID_N):
		for gx in range(BattleEngine.GRID_N):
			var ter := String(grid[gy][gx]["terrain"])
			if ter == "VOID":
				continue

			var p00 := _grid_corner_xz(grid, gx, gy)
			var p10 := _grid_corner_xz(grid, gx + 1, gy)
			var p11 := _grid_corner_xz(grid, gx + 1, gy + 1)
			var p01 := _grid_corner_xz(grid, gx, gy + 1)

			if ter == "WATER" or ter == "MOAT" or ter == "BRIDGE":
				has_water = true
				var _is_solid_land := func(t_s: String) -> bool:
					return not (t_s in ["VOID", "WATER", "MOAT", "BRIDGE"])
				# Check cardinal VOID neighbors on each of the 4 corners so outer rim vertices never pull away from VOID cliffs
				var c_void: Array[bool] = [
					_tile_terrain(grid, gx - 1, gy) == "VOID" or _tile_terrain(grid, gx, gy - 1) == "VOID" or _tile_terrain(grid, gx - 1, gy - 1) == "VOID",
					_tile_terrain(grid, gx + 1, gy) == "VOID" or _tile_terrain(grid, gx, gy - 1) == "VOID" or _tile_terrain(grid, gx + 1, gy - 1) == "VOID",
					_tile_terrain(grid, gx + 1, gy) == "VOID" or _tile_terrain(grid, gx, gy + 1) == "VOID" or _tile_terrain(grid, gx + 1, gy + 1) == "VOID",
					_tile_terrain(grid, gx - 1, gy) == "VOID" or _tile_terrain(grid, gx, gy + 1) == "VOID" or _tile_terrain(grid, gx - 1, gy + 1) == "VOID",
				]
				var pad_w := -0.16 if _is_solid_land.call(_tile_terrain(grid, gx - 1, gy)) else 0.0
				var pad_e := 0.16 if _is_solid_land.call(_tile_terrain(grid, gx + 1, gy)) else 0.0
				var pad_n := -0.16 if _is_solid_land.call(_tile_terrain(grid, gx, gy - 1)) else 0.0
				var pad_s := 0.16 if _is_solid_land.call(_tile_terrain(grid, gx, gy + 1)) else 0.0
				var wp00 := p00 if c_void[0] else (p00 + Vector2(pad_w, pad_n))
				var wp10 := p10 if c_void[1] else (p10 + Vector2(pad_e, pad_n))
				var wp11 := p11 if c_void[2] else (p11 + Vector2(pad_e, pad_s))
				var wp01 := p01 if c_void[3] else (p01 + Vector2(pad_w, pad_s))
				var c_pts: Array[Vector2] = [p00, p10, p11, p01]
				var wp_pts: Array[Vector2] = [wp00, wp10, wp11, wp01]
				var water_poly: Array[Vector2] = []
				var water_fade: Array[float] = []
				for ei in range(4):
					var d_off: Vector2i = dir_offsets[ei]
					var nter := _tile_terrain(grid, gx + d_off.x, gy + d_off.y)
					var wa: Vector2 = wp_pts[ei]
					var wb: Vector2 = wp_pts[(ei + 1) % 4]
					if nter == "VOID":
						has_cliff = true
						var ca_w: Vector2 = c_pts[ei]
						var cb_w: Vector2 = c_pts[(ei + 1) % 4]
						var w_out := Vector2((cb_w - ca_w).y, -(cb_w - ca_w).x).normalized()
						var w_sub := _organic_edge_midpoints(ca_w, cb_w, w_out, false)
						_add_cliff_strip_continuous(cliff_st, island_lines, w_sub, WATER_Y, CLIFF_BOTTOM_Y, gx, gy, true, corner_graph)
						for pi in range(w_sub.size() - 1):
							water_poly.append(w_sub[pi])
							water_fade.append(1.0)
					elif _is_solid_land.call(nter):
						var w_dir := (wb - wa)
						var w_out2 := Vector2(w_dir.y, -w_dir.x).normalized() if w_dir.length_squared() > 0.0001 else Vector2.ZERO
						water_poly.append(wa)
						water_fade.append(1.0)
						water_poly.append(wa.lerp(wb, 0.5) + w_out2 * 0.14)
						water_fade.append(1.0)
					else:
						water_poly.append(wa)
						water_fade.append(1.0)
				_add_poly_top(water_st, water_poly, water_fade, WATER_Y, Color.WHITE, 0.0)
			else:
				var top_y := terrain_surface_y(grid, gx, gy)
				var is_cit := (ter == "CITADEL" or ter == "CITADEL_WALL")
				var tag_x := 1.0 if is_cit else (0.33 if ter == "CRACKED" else (0.66 if ter == "SWAMP" else 0.0))
				var base_corners: Array[Vector2] = [p00, p10, p11, p01]
				var low_e: Array[bool] = [
					_is_low_border(ter, top_y, grid, gx, gy - 1),
					_is_low_border(ter, top_y, grid, gx + 1, gy),
					_is_low_border(ter, top_y, grid, gx, gy + 1),
					_is_low_border(ter, top_y, grid, gx - 1, gy),
				]
				var n_y_e: Array[float] = [
					terrain_surface_y(grid, gx, gy - 1),
					terrain_surface_y(grid, gx + 1, gy),
					terrain_surface_y(grid, gx, gy + 1),
					terrain_surface_y(grid, gx - 1, gy),
				]
				var void_e: Array[bool] = [
					_tile_terrain(grid, gx, gy - 1) == "VOID",
					_tile_terrain(grid, gx + 1, gy) == "VOID",
					_tile_terrain(grid, gx, gy + 1) == "VOID",
					_tile_terrain(grid, gx - 1, gy) == "VOID",
				]
				var diag_void: Array[bool] = [
					_tile_terrain(grid, gx - 1, gy - 1) == "VOID",
					_tile_terrain(grid, gx + 1, gy - 1) == "VOID",
					_tile_terrain(grid, gx + 1, gy + 1) == "VOID",
					_tile_terrain(grid, gx - 1, gy + 1) == "VOID",
				]

				# Chamfer protruding outer corners ONLY where strictly VOID meets VOID (preserving flush river-mouth corners)
				var poly_raw: Array[Vector2] = []
				var seg_ny: Array[float] = []
				var seg_low: Array[bool] = []
				var seg_void: Array[bool] = []
				for ci in range(4):
					var prev_e := (ci + 3) % 4
					var next_e := ci
					var prev_pt: Vector2 = base_corners[(ci + 3) % 4]
					var cur_pt: Vector2 = base_corners[ci]
					var next_pt: Vector2 = base_corners[(ci + 1) % 4]
					var can_chamfer := (not is_cit) and void_e[prev_e] and void_e[next_e] and diag_void[ci]
					if can_chamfer:
						var ca := cur_pt.lerp(prev_pt, 0.36)
						var cb := cur_pt.lerp(next_pt, 0.36)
						poly_raw.append(ca)
						seg_low.append(true)
						seg_ny.append(minf(n_y_e[prev_e], n_y_e[next_e]))
						seg_void.append(n_y_e[prev_e] <= CLIFF_BOTTOM_Y + 0.05 or n_y_e[next_e] <= CLIFF_BOTTOM_Y + 0.05)
						poly_raw.append(cb)
						seg_low.append(low_e[next_e])
						seg_ny.append(n_y_e[next_e])
						seg_void.append(n_y_e[next_e] <= CLIFF_BOTTOM_Y + 0.05)
					else:
						poly_raw.append(cur_pt)
						seg_low.append(low_e[next_e])
						seg_ny.append(n_y_e[next_e])
						seg_void.append(n_y_e[next_e] <= CLIFF_BOTTOM_Y + 0.05)

				var poly_sub: Array[Vector2] = []
				var poly_fade: Array[float] = []
				var edge_sub_lists: Array = []
				for si in range(poly_raw.size()):
					var a_xz: Vector2 = poly_raw[si]
					var b_xz: Vector2 = poly_raw[(si + 1) % poly_raw.size()]
					var a_is_low: bool = seg_low[si] or seg_low[(si + poly_raw.size() - 1) % poly_raw.size()]
					if seg_low[si]:
						var seg_v := b_xz - a_xz
						var out_v := Vector2(seg_v.y, -seg_v.x).normalized() if seg_v.length_squared() > 0.0001 else Vector2.ZERO
						var sub_pts := _organic_edge_midpoints(a_xz, b_xz, out_v, is_cit)
						edge_sub_lists.append(sub_pts)
						for pi in range(sub_pts.size() - 1):
							poly_sub.append(sub_pts[pi])
							poly_fade.append(0.0)
					else:
						edge_sub_lists.append([])
						poly_sub.append(a_xz)
						poly_fade.append(0.0 if a_is_low else 1.0)

				_add_poly_top(top_st, poly_sub, poly_fade, top_y, _tile_top_color(ter, gx, gy), tag_x)
				for si in range(poly_raw.size()):
					if seg_low[si]:
						has_cliff = true
						var sub_e: Array[Vector2] = edge_sub_lists[si]
						_add_cliff_strip_continuous(cliff_st, island_lines, sub_e, top_y, seg_ny[si], gx, gy, seg_void[si], corner_graph)

			if ter == "BRIDGE":
				var _is_open_water := func(t_w: String) -> bool: return t_w == "WATER" or t_w == "MOAT"
				var w_ns := int(_is_open_water.call(_tile_terrain(grid, gx, gy - 1))) + int(_is_open_water.call(_tile_terrain(grid, gx, gy + 1)))
				var w_ew := int(_is_open_water.call(_tile_terrain(grid, gx - 1, gy))) + int(_is_open_water.call(_tile_terrain(grid, gx + 1, gy)))
				var span_ew := w_ns > w_ew
				if w_ns == w_ew:
					var land_ew := int(not _is_open_water.call(_tile_terrain(grid, gx - 1, gy))) + int(not _is_open_water.call(_tile_terrain(grid, gx + 1, gy)))
					var land_ns := int(not _is_open_water.call(_tile_terrain(grid, gx, gy - 1))) + int(not _is_open_water.call(_tile_terrain(grid, gx, gy + 1)))
					span_ew = land_ew >= land_ns
				var bridge_3d := Building3DProp.try_create_modular("citadel", "stone_bridge", Vector3(1.16, 0.44, 0.76), 0.006)
				if bridge_3d != null:
					bridge_3d.position = tile_center_3d(gx, gy, WATER_Y + 0.02)
					bridge_3d.rotation.y = 0.0 if span_ew else PI * 0.5
					root.add_child(bridge_3d)
					continue
				# Span smoothly across the recessed 1x1 channel from LAND_Y (0.0) up to CITADEL_Y (0.08) where attached
				var along := Vector3.RIGHT if span_ew else Vector3.BACK
				var across := Vector3.BACK if span_ew else Vector3.LEFT
				var dx_a := 1 if span_ew else 0
				var dy_a := 0 if span_ew else 1
				var start_y := maxf(0.0, terrain_surface_y(grid, gx - dx_a, gy - dy_a))
				var end_y := maxf(0.0, terrain_surface_y(grid, gx + dx_a, gy + dy_a))
				var bc := tile_center_3d(gx, gy, 0.0)
				var deck_col := Color("#f8f6ef")
				var rail_col := Color("#efede6")
				var skirt_col := Color("#dfd9cc")
				var half_len := 0.58
				var deck_hw := 0.34
				var rail_hw := 0.085
				var segs := 10
				for segment in range(segs):
					var t0 := float(segment) / float(segs)
					var t1 := float(segment + 1) / float(segs)
					var y0 := lerpf(start_y, end_y, t0) + sin(t0 * PI) * 0.22
					var y1 := lerpf(start_y, end_y, t1) + sin(t1 * PI) * 0.22
					var p0 := bc + along * ((t0 - 0.5) * 2.0 * half_len) + Vector3.UP * y0
					var p1 := bc + along * ((t1 - 0.5) * 2.0 * half_len) + Vector3.UP * y1
					_add_quad(bridge_st, p0 - across * deck_hw, p0 + across * deck_hw,
						p1 + across * deck_hw, p1 - across * deck_hw,
						Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.RIGHT, deck_col)
					# Solid arched stone bridge body dipping into the water with soffit underside
					var arch0 := WATER_Y - 0.04 + sin(t0 * PI) * (y0 - WATER_Y - 0.10)
					var arch1 := WATER_Y - 0.04 + sin(t1 * PI) * (y1 - WATER_Y - 0.10)
					var s0 := Vector3(p0.x, minf(y0 - 0.08, arch0), p0.z)
					var s1 := Vector3(p1.x, minf(y1 - 0.08, arch1), p1.z)
					var outer_hw := deck_hw + rail_hw
					_add_quad(bridge_st, p0 + across * outer_hw, s0 + across * outer_hw,
						s1 + across * outer_hw, p1 + across * outer_hw,
						Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.RIGHT, skirt_col)
					_add_quad(bridge_st, p1 - across * outer_hw, s1 - across * outer_hw,
						s0 - across * outer_hw, p0 - across * outer_hw,
						Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.RIGHT, skirt_col.darkened(0.08))
					_add_quad(bridge_st, s0 - across * outer_hw, s0 + across * outer_hw,
						s1 + across * outer_hw, s1 - across * outer_hw,
						Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.RIGHT, skirt_col.darkened(0.16))
					_add_edge_line(bridge_lines, s0 + across * outer_hw, s1 + across * outer_hw)
					_add_edge_line(bridge_lines, s0 - across * outer_hw, s1 - across * outer_hw)
					if segment == 0:
						_add_edge_line(bridge_lines, p0 + across * outer_hw, s0 + across * outer_hw)
						_add_edge_line(bridge_lines, p0 - across * outer_hw, s0 - across * outer_hw)
					elif segment == segs - 1:
						_add_edge_line(bridge_lines, p1 + across * outer_hw, s1 + across * outer_hw)
						_add_edge_line(bridge_lines, p1 - across * outer_hw, s1 - across * outer_hw)
					if segment in [2, 5, 8]:
						_add_edge_line(bridge_lines, p0 - across * deck_hw, p0 + across * deck_hw)
					for side_s in [-1.0, 1.0]:
						var fs := float(side_s)
						var rc0 := p0 + across * (fs * (deck_hw + rail_hw * 0.5))
						var rc1 := p1 + across * (fs * (deck_hw + rail_hw * 0.5))
						var rw := across * (rail_hw * 0.5)
						var rh := Vector3.UP * 0.15
						_add_quad(bridge_st, rc0 + rh - rw, rc0 + rh + rw, rc1 + rh + rw, rc1 + rh - rw,
							Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.RIGHT, rail_col)
						_add_quad(bridge_st, rc0 + rh + rw, rc0 + rw, rc1 + rw, rc1 + rh + rw,
							Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.RIGHT, rail_col.darkened(0.08))
						_add_quad(bridge_st, rc1 + rh - rw, rc1 - rw, rc0 - rw, rc0 + rh - rw,
							Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.RIGHT, rail_col.darkened(0.12))
						_add_edge_line(bridge_lines, rc0 + rh + rw, rc1 + rh + rw)
						_add_edge_line(bridge_lines, rc0 + rh - rw, rc1 + rh - rw)
						_add_edge_line(bridge_lines, p0 + across * (fs * deck_hw), p1 + across * (fs * deck_hw))
				for side_s in [-1.0, 1.0]:
					var fs := float(side_s)
					for end_s in [-1.0, 1.0]:
						var fe := float(end_s)
						var end_base_y := start_y if fe < 0.0 else end_y
						var post_p := bc + along * (fe * (half_len + 0.02)) + across * (fs * (deck_hw + rail_hw * 0.5)) + Vector3.UP * (end_base_y + 0.11)
						_add_box_with_ink(bridge_st, bridge_lines, post_p, Vector3(0.14, 0.24, 0.14), rail_col)
				has_bridge = true

	# Emit vertical ink lines ONLY on genuine sharp corners (angle > ~38 deg), eliminating 1-tile fence posts!
	for vkey in corner_graph.keys():
		var node_info: Dictionary = corner_graph[vkey]
		var in_list: Array = node_info["in"]
		var out_list: Array = node_info["out"]
		var is_corner := false
		if in_list.is_empty() or out_list.is_empty():
			is_corner = true
		else:
			for d_in: Vector2 in in_list:
				for d_out: Vector2 in out_list:
					if d_in.dot(d_out) < 0.78:
						is_corner = true
						break
		if is_corner:
			var pt2: Vector2 = node_info["pt"]
			var ty: float = float(node_info["top_y"])
			var by: float = _cliff_bot_y(pt2, float(node_info["bot_y"]), bool(node_info["outer"]))
			_add_edge_line(island_lines, Vector3(pt2.x, ty, pt2.y), Vector3(pt2.x, by, pt2.y))

	var terrain_mats: Array[ShaderMaterial] = []

	var gn_f := float(BattleEngine.GRID_N)
	var gh_f := BattleEngine.grid_half()
	var cmin_f := float(BattleEngine.CITADEL_MIN)
	var cmax_f := float(BattleEngine.CITADEL_MAX)

	var top_mat := ShaderMaterial.new()
	top_mat.shader = _make_island_top_shader()
	top_mat.set_shader_parameter("tile_state_tex", tile_state_tex)
	top_mat.set_shader_parameter("bloom_amount", battle.page_color_progress)
	top_mat.set_shader_parameter("grid_n", gn_f)
	top_mat.set_shader_parameter("grid_half", gh_f)
	top_mat.set_shader_parameter("cit_min", cmin_f)
	top_mat.set_shader_parameter("cit_max", cmax_f)
	terrain_mats.append(top_mat)
	var top_mi := MeshInstance3D.new()
	top_mi.mesh = top_st.commit()
	top_mi.material_override = top_mat
	top_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(top_mi)

	if has_cliff:
		var cliff_mat := ShaderMaterial.new()
		cliff_mat.shader = _make_cliff_hatch_shader()
		cliff_mat.set_shader_parameter("tile_state_tex", tile_state_tex)
		cliff_mat.set_shader_parameter("bloom_amount", battle.page_color_progress)
		cliff_mat.set_shader_parameter("grid_n", gn_f)
		cliff_mat.set_shader_parameter("grid_half", gh_f)
		cliff_mat.set_shader_parameter("cit_min", cmin_f)
		cliff_mat.set_shader_parameter("cit_max", cmax_f)
		terrain_mats.append(cliff_mat)
		var cliff_mi := MeshInstance3D.new()
		cliff_mi.mesh = cliff_st.commit()
		cliff_mi.material_override = cliff_mat
		cliff_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(cliff_mi)

	var water_mat := ShaderMaterial.new()
	water_mat.shader = _make_ink_water_shader()
	water_mat.set_shader_parameter("tile_state_tex", tile_state_tex)
	water_mat.set_shader_parameter("bloom_amount", battle.page_color_progress)
	water_mat.set_shader_parameter("zoom_level", 1.0)
	water_mat.set_shader_parameter("grid_n", gn_f)
	water_mat.set_shader_parameter("grid_half", gh_f)
	terrain_mats.append(water_mat)
	if has_water:
		var water_mi := MeshInstance3D.new()
		water_mi.mesh = water_st.commit()
		water_mi.material_override = water_mat
		water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(water_mi)

	_commit_ink_silhouette_lines(root, island_lines, Color("#181614"), 0.024)

	if has_bridge:
		var bmat := StandardMaterial3D.new()
		bmat.vertex_color_use_as_albedo = true
		bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var bmi := MeshInstance3D.new()
		bmi.mesh = bridge_st.commit()
		bmi.material_override = bmat
		root.add_child(bmi)
		_commit_ink_silhouette_lines(root, bridge_lines, Color("#181614"), 0.016)

	# Crisp hand-inked Props (trees with brown trunks + green leaves, tall grass thickets, boulders, columns)
	var prop_sh := _make_ink_prop_shader()
	var prop_mats: Dictionary = {}
	var _get_prop_mat := func(path: String, is_tg: bool, is_tf: bool = false) -> ShaderMaterial:
		var pkey := "%s|%s|%s" % [path, str(is_tg), str(is_tf)]
		if prop_mats.has(pkey):
			return prop_mats[pkey]
		var pm := ShaderMaterial.new()
		pm.shader = prop_sh
		pm.set_shader_parameter("art", _tex(path))
		pm.set_shader_parameter("tile_state_tex", tile_state_tex)
		pm.set_shader_parameter("bloom_amount", battle.page_color_progress)
		pm.set_shader_parameter("is_tall_grass", 1.0 if is_tg else 0.0)
		pm.set_shader_parameter("is_tuft", 1.0 if is_tf else 0.0)
		pm.set_shader_parameter("grid_n", gn_f)
		pm.set_shader_parameter("grid_half", gh_f)
		prop_mats[pkey] = pm
		terrain_mats.append(pm)
		return pm

	var forest_sprites: Dictionary = {}
	for gy in range(BattleEngine.GRID_N):
		for gx in range(BattleEngine.GRID_N):
			var ter := String(grid[gy][gx]["terrain"])
			var prop_path := ""
			var prop_px := 0.0052
			var is_tg := false
			var is_tf := false
			var off_xz := Vector2.ZERO
			var h := absi(gx * 17 + gy * 31 + (gx ^ gy) * 11)

			if ter == "FOREST":
				var choices := ["ink_prop_pine_1", "ink_prop_pine_2", "ink_prop_pine_3", "ink_prop_pine_4"]
				prop_path = "res://assets_zine/env/%s.png" % String(choices[h % choices.size()])
				prop_px = 0.0066
				off_xz = Vector2(float((h % 5) - 2) * 0.04, float(((h / 5) % 5) - 2) * 0.04)
			elif ter == "TALL_GRASS":
				prop_path = "res://assets_zine/env/ink_prop_tall_grass_%d.png" % ((h % 3) + 1)
				prop_px = 0.0052
				is_tg = true
			elif ter == "MOUNTAIN":
				prop_path = "res://assets_zine/env/ink_prop_boulder_%d.png" % ((h % 3) + 1)
				prop_px = 0.0058
			elif ter == "RUINS":
				prop_path = "res://assets_zine/env/ink_prop_pillar_%d.png" % ((h % 3) + 1)
				prop_px = 0.0064
			elif ter == "GRASS" and (h % 7) == 0:
				# Sparse delicate grass tufts matching Image 2 so meadow breathes cleanly
				prop_path = "res://assets_zine/env/ink_prop_tuft_%d.png" % (((h / 7) % 2) + 1)
				prop_px = 0.0038
				is_tf = true
				off_xz = Vector2(float((h % 7) - 3) * 0.05, float(((h / 7) % 7) - 3) * 0.05)

			if prop_path != "":
				var ptex := _tex(prop_path)
				if ptex != null:
					var sp := Sprite3D.new()
					sp.texture = ptex
					sp.pixel_size = prop_px
					sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
					sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
					sp.alpha_scissor_threshold = 0.38
					sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
					sp.shaded = false
					sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					sp.centered = true
					sp.offset = Vector2(0.0, 108.0) # Foot row 236 out of 256px
					var base_pos := tile_center_3d(gx, gy, LAND_Y)
					sp.position = base_pos + Vector3(clampf(off_xz.x, -0.25, 0.25), 0.0, clampf(off_xz.y, -0.25, 0.25))
					sp.material_override = _get_prop_mat.call(prop_path, is_tg, is_tf)
					root.add_child(sp)
					if ter == "FOREST":
						sp.set_meta("forest_cells", [Vector2i(gx, gy)])
						forest_sprites["%d,%d" % [gx, gy]] = sp

	return {
		"root": root,
		"water_mat": water_mat,
		"terrain_mats": terrain_mats,
		"forest_sprites": forest_sprites,
		"tile_state_img": tile_state_img,
		"tile_state_tex": tile_state_tex,
	}

static func _wall_idx_for_tile(gx: int, gy: int) -> int:
	var cmin := BattleEngine.CITADEL_MIN
	var cmax := BattleEngine.CITADEL_MAX
	if gy == cmin and gx >= cmin and gx < cmax: return 0
	if gx == cmax and gy >= cmin and gy < cmax: return 1
	if gy == cmax and gx > cmin and gx <= cmax: return 2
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

static func _make_citadel_3d_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_back;
uniform vec4 wall_tint : source_color = vec4(0.92, 0.45, 0.42, 1.0);
uniform float is_rainbow = 0.0;
uniform float shield_amt = 0.0;
uniform float highlight_amt = 0.0;

varying vec3 v_world_pos;
varying vec3 v_world_n;
varying float v_local_y;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec3 rainbow_band(float t) {
	vec3 c0 = vec3(0.93, 0.43, 0.42); // coral red
	vec3 c1 = vec3(0.96, 0.66, 0.34); // warm orange
	vec3 c2 = vec3(0.95, 0.87, 0.44); // sunny yellow
	vec3 c3 = vec3(0.55, 0.84, 0.56); // soft green
	vec3 c4 = vec3(0.45, 0.74, 0.93); // sky blue
	vec3 c5 = vec3(0.68, 0.54, 0.87); // pastel violet
	float s = clamp(t, 0.0, 1.0) * 5.0;
	if (s < 1.0) return mix(c0, c1, s);
	if (s < 2.0) return mix(c1, c2, s - 1.0);
	if (s < 3.0) return mix(c2, c3, s - 2.0);
	if (s < 4.0) return mix(c3, c4, s - 3.0);
	return mix(c4, c5, s - 4.0);
}

void vertex() {
	v_local_y = VERTEX.y;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(v_world_n);
	vec3 base_c = (is_rainbow > 0.5) ? rainbow_band(v_local_y / 1.66) : wall_tint.rgb;

	// Fixed world-space storybook sun direction (ZERO camera dependence!)
	vec3 sun_d = normalize(vec3(-0.55, 0.72, 0.42));
	float ndl = dot(n, sun_d);
	float shade = (n.y > 0.55) ? 1.08 : (ndl > 0.25 ? 1.00 : (ndl > -0.20 ? 0.87 : 0.74));

	// World-space triplanar brick courses & subtle wax colored-pencil grain
	vec2 muv = (abs(n.y) > 0.6) ? v_world_pos.xz : ((abs(n.x) > 0.6) ? vec2(v_world_pos.z, v_world_pos.y) : vec2(v_world_pos.x, v_world_pos.y));
	float row_y = muv.y * 7.5;
	float row_id = floor(row_y);
	float row_f = fract(row_y);
	float col_x = muv.x * 3.8 + mod(row_id, 2.0) * 0.5;
	float col_f = fract(col_x);
	float mortar = 0.0;
	if (abs(n.y) <= 0.6) {
		float h_line = 1.0 - smoothstep(0.035, 0.085, min(row_f, 1.0 - row_f));
		float v_line = 1.0 - smoothstep(0.030, 0.075, min(col_f, 1.0 - col_f));
		mortar = max(h_line, v_line * 0.85) * 0.42;
	}
	float block_var = (hash21(vec2(floor(col_x), row_id)) - 0.5) * 0.08;
	float grain = (hash21(floor(muv * 34.0)) - 0.5) * 0.05;

	vec3 col = clamp((base_c + block_var + grain) * shade, vec3(0.0), vec3(1.0));
	col = mix(col, vec3(0.16, 0.14, 0.12), mortar);

	if (shield_amt > 0.01) {
		col = mix(col, vec3(0.73, 0.90, 0.99), 0.28 * shield_amt);
	}
	if (highlight_amt > 0.01) {
		col = mix(col, vec3(1.0, 0.97, 0.86), 0.24 * highlight_amt);
	}
	ALBEDO = col;
}
"""
	return sh

static func _add_ink_box(st: SurfaceTool, lines: PackedVector3Array, center: Vector3, sz: Vector3, draw_edges: bool = true) -> void:
	var h := sz * 0.5
	var p000 := center + Vector3(-h.x, -h.y, -h.z)
	var p100 := center + Vector3( h.x, -h.y, -h.z)
	var p101 := center + Vector3( h.x, -h.y,  h.z)
	var p001 := center + Vector3(-h.x, -h.y,  h.z)
	var p010 := center + Vector3(-h.x,  h.y, -h.z)
	var p110 := center + Vector3( h.x,  h.y, -h.z)
	var p111 := center + Vector3( h.x,  h.y,  h.z)
	var p011 := center + Vector3(-h.x,  h.y,  h.z)

	var faces := [
		[p011, p111, p110, p010, Vector3.UP],
		[p000, p100, p101, p001, Vector3.DOWN],
		[p001, p101, p111, p011, Vector3.BACK],
		[p100, p000, p010, p110, Vector3.FORWARD],
		[p101, p100, p110, p111, Vector3.RIGHT],
		[p000, p001, p011, p010, Vector3.LEFT],
	]
	for f in faces:
		var a: Vector3 = f[0]
		var b: Vector3 = f[1]
		var c: Vector3 = f[2]
		var d: Vector3 = f[3]
		var n: Vector3 = f[4]
		# Godot 4 front-face winding is CLOCKWISE when viewed from outside (+n)
		st.set_normal(n)
		st.set_uv(Vector2(0.0, a.y))
		st.add_vertex(a)
		st.set_uv(Vector2(1.0, c.y))
		st.add_vertex(c)
		st.set_uv(Vector2(1.0, b.y))
		st.add_vertex(b)

		st.set_normal(n)
		st.set_uv(Vector2(0.0, a.y))
		st.add_vertex(a)
		st.set_uv(Vector2(0.0, d.y))
		st.add_vertex(d)
		st.set_uv(Vector2(1.0, c.y))
		st.add_vertex(c)

	if draw_edges:
		var edges := [
			p000, p100, p100, p101, p101, p001, p001, p000,
			p010, p110, p110, p111, p111, p011, p011, p010,
			p000, p010, p100, p110, p101, p111, p001, p011,
		]
		for ev: Vector3 in edges:
			lines.append(ev)

static func _attach_ink_mesh_pair(parent: Node3D, st: SurfaceTool, lines: PackedVector3Array, mat: Material, ink_mat: Material, cast_shadow: bool = true) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if lines.size() >= 2:
		var lm := ArrayMesh.new()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = lines
		lm.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
		var lmi := MeshInstance3D.new()
		lmi.mesh = lm
		lmi.material_override = ink_mat
		lmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(lmi)

static func _build_wall_unit_mesh(role: String, along_x: bool, outer_sign: float, mat: Material, ink_mat: Material, iron_mat: Material) -> Node3D:
	var node := Node3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lines := PackedVector3Array()

	if role == "bastion":
		# Chunky corner bastion with recessed center socket for integrated tower
		_add_ink_box(st, lines, Vector3(0.0, 0.36, 0.0), Vector3(0.98, 0.72, 0.98))
		_add_ink_box(st, lines, Vector3(0.0, 0.76, 0.0), Vector3(0.82, 0.08, 0.82))
		for mx in [-0.36, 0.0, 0.36]:
			for mz in [-0.41, 0.41]:
				_add_ink_box(st, lines, Vector3(mx, 0.80, mz), Vector3(0.20, 0.16, 0.14))
		for mz in [0.0]:
			for mx in [-0.41, 0.41]:
				_add_ink_box(st, lines, Vector3(mx, 0.80, mz), Vector3(0.14, 0.16, 0.22))
	elif role == "gate":
		# True open-arch cardinal gatehouse (0.48 x 0.48 real walk-through tunnel!)
		var pier_st := SurfaceTool.new()
		pier_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pier_lines := PackedVector3Array()
		if along_x:
			_add_ink_box(st, lines, Vector3(-0.37, 0.24, 0.0), Vector3(0.26, 0.48, 0.68))
			_add_ink_box(st, lines, Vector3( 0.37, 0.24, 0.0), Vector3(0.26, 0.48, 0.68))
			_add_ink_box(st, lines, Vector3(0.0, 0.60, 0.0), Vector3(1.00, 0.24, 0.72))
			_add_ink_box(st, lines, Vector3(0.0, 0.75, 0.0), Vector3(0.76, 0.06, 0.60))
			for mx in [-0.36, 0.0, 0.36]:
				_add_ink_box(st, lines, Vector3(mx, 0.79,  0.29), Vector3(0.18, 0.14, 0.13))
				_add_ink_box(st, lines, Vector3(mx, 0.79, -0.29), Vector3(0.18, 0.14, 0.13))
			# Portcullis iron teeth tucked at archway top
			for bx in [-0.16, -0.05, 0.05, 0.16]:
				_add_ink_box(pier_st, pier_lines, Vector3(bx, 0.43, 0.0), Vector3(0.035, 0.12, 0.06), false)
			_add_ink_box(pier_st, pier_lines, Vector3(0.0, 0.46, 0.0), Vector3(0.46, 0.04, 0.07), false)
		else:
			_add_ink_box(st, lines, Vector3(0.0, 0.24, -0.37), Vector3(0.68, 0.48, 0.26))
			_add_ink_box(st, lines, Vector3(0.0, 0.24,  0.37), Vector3(0.68, 0.48, 0.26))
			_add_ink_box(st, lines, Vector3(0.0, 0.60, 0.0), Vector3(0.72, 0.24, 1.00))
			_add_ink_box(st, lines, Vector3(0.0, 0.75, 0.0), Vector3(0.60, 0.06, 0.76))
			for mz in [-0.36, 0.0, 0.36]:
				_add_ink_box(st, lines, Vector3( 0.29, 0.79, mz), Vector3(0.13, 0.14, 0.18))
				_add_ink_box(st, lines, Vector3(-0.29, 0.79, mz), Vector3(0.13, 0.14, 0.18))
			for bz in [-0.16, -0.05, 0.05, 0.16]:
				_add_ink_box(pier_st, pier_lines, Vector3(0.0, 0.43, bz), Vector3(0.06, 0.12, 0.035), false)
			_add_ink_box(pier_st, pier_lines, Vector3(0.0, 0.46, 0.0), Vector3(0.07, 0.04, 0.46), false)
		_attach_ink_mesh_pair(node, pier_st, pier_lines, iron_mat, ink_mat, false)
	else:
		# Straight curtain wall flush with bastions & gatehouses
		if along_x:
			_add_ink_box(st, lines, Vector3(0.0, 0.33, 0.0), Vector3(1.00, 0.66, 0.56))
			for mx in [-0.32, 0.0, 0.32]:
				_add_ink_box(st, lines, Vector3(mx, 0.735, outer_sign * 0.21), Vector3(0.19, 0.15, 0.14))
		else:
			_add_ink_box(st, lines, Vector3(0.0, 0.33, 0.0), Vector3(0.56, 0.66, 1.00))
			for mz in [-0.32, 0.0, 0.32]:
				_add_ink_box(st, lines, Vector3(outer_sign * 0.21, 0.735, mz), Vector3(0.14, 0.15, 0.19))

	_attach_ink_mesh_pair(node, st, lines, mat, ink_mat, true)
	return node

static func _build_breach_rubble(mat: Material, ink_mat: Material) -> Node3D:
	var node := Node3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lines := PackedVector3Array()
	_add_ink_box(st, lines, Vector3(-0.24, 0.08, 0.10), Vector3(0.26, 0.16, 0.22))
	_add_ink_box(st, lines, Vector3( 0.20, 0.06, -0.14), Vector3(0.28, 0.12, 0.24))
	_add_ink_box(st, lines, Vector3( 0.02, 0.045, 0.20), Vector3(0.20, 0.09, 0.16))
	_add_ink_box(st, lines, Vector3(-0.08, 0.04, -0.22), Vector3(0.18, 0.08, 0.16))
	_attach_ink_mesh_pair(node, st, lines, mat, ink_mat, false)
	return node

static func _build_rainbow_keep_3d(keep_mat: Material, ink_mat: Material, dark_mat: Material) -> Node3D:
	var node := Node3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lines := PackedVector3Array()
	var dst := SurfaceTool.new()
	dst.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dlines := PackedVector3Array()

	# Tier 1 Base Hall (y: 0.0 -> 0.68) + 4 corner buttresses
	_add_ink_box(st, lines, Vector3(0.0, 0.34, 0.0), Vector3(0.94, 0.68, 0.94))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_add_ink_box(st, lines, Vector3(sx * 0.43, 0.30, sz * 0.43), Vector3(0.20, 0.60, 0.20))
	# Ground floor dark archway & arrow slits on all 4 sides
	_add_ink_box(dst, dlines, Vector3(0.0, 0.20,  0.475), Vector3(0.24, 0.36, 0.04), false)
	_add_ink_box(dst, dlines, Vector3(0.0, 0.20, -0.475), Vector3(0.24, 0.36, 0.04), false)
	_add_ink_box(dst, dlines, Vector3( 0.475, 0.30, 0.0), Vector3(0.04, 0.24, 0.12), false)
	_add_ink_box(dst, dlines, Vector3(-0.475, 0.30, 0.0), Vector3(0.04, 0.24, 0.12), false)

	# Tier 2 Mid Spire (y: 0.68 -> 1.30) + stone belt ledge
	_add_ink_box(st, lines, Vector3(0.0, 0.715, 0.0), Vector3(0.84, 0.07, 0.84))
	_add_ink_box(st, lines, Vector3(0.0, 1.02, 0.0), Vector3(0.74, 0.56, 0.74))
	for win_s in [-1.0, 1.0]:
		_add_ink_box(dst, dlines, Vector3(0.0, 1.02, win_s * 0.375), Vector3(0.12, 0.22, 0.04), false)
		_add_ink_box(dst, dlines, Vector3(win_s * 0.375, 1.02, 0.0), Vector3(0.04, 0.22, 0.12), false)

	# Tier 3 Flared Crown Belfry & Roof Deck (roof at y = 1.58)
	_add_ink_box(st, lines, Vector3(0.0, 1.44, 0.0), Vector3(0.88, 0.28, 0.88))
	for mx in [-0.33, 0.0, 0.33]:
		_add_ink_box(st, lines, Vector3(mx, 1.65,  0.38), Vector3(0.18, 0.14, 0.12))
		_add_ink_box(st, lines, Vector3(mx, 1.65, -0.38), Vector3(0.18, 0.14, 0.12))
	for mz in [0.0]:
		_add_ink_box(st, lines, Vector3( 0.38, 1.65, mz), Vector3(0.12, 0.14, 0.20))
		_add_ink_box(st, lines, Vector3(-0.38, 1.65, mz), Vector3(0.12, 0.14, 0.20))

	_attach_ink_mesh_pair(node, st, lines, keep_mat, ink_mat, true)
	_attach_ink_mesh_pair(node, dst, dlines, dark_mat, ink_mat, false)
	return node

static func build_citadel_node(battle: BattleEngine) -> Dictionary:
	var root := Node3D.new()
	root.name = "CitadelTrue3D"

	var wall_sh := _make_citadel_3d_shader()
	var ink_mat := StandardMaterial3D.new()
	ink_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink_mat.albedo_color = Color("#1e1b18")
	var dark_mat := StandardMaterial3D.new()
	dark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark_mat.albedo_color = Color("#2d2623")
	var pole_mat := StandardMaterial3D.new()
	pole_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pole_mat.albedo_color = Color("#8f6239")

	var wall_tile_entries: Array = []

	for gy in range(BattleEngine.CITADEL_MIN, BattleEngine.CITADEL_MAX + 1):
		for gx in range(BattleEngine.CITADEL_MIN, BattleEngine.CITADEL_MAX + 1):
			var on_ring := (gx == BattleEngine.CITADEL_MIN or gx == BattleEngine.CITADEL_MAX or gy == BattleEngine.CITADEL_MIN or gy == BattleEngine.CITADEL_MAX)
			if not on_ring:
				continue
			var w_idx := battle.get_wall_idx_at_grid(gx, gy)
			if w_idx < 0:
				w_idx = _wall_idx_for_tile(gx, gy)
			var w_col_id := "red"
			if w_idx >= 0 and w_idx < battle.walls.size():
				w_col_id = String(battle.walls[w_idx].get("color", "red"))
			var base_col := GameData.get_color_hex(w_col_id).lerp(Color.WHITE, 0.28)
			var mat := ShaderMaterial.new()
			mat.shader = wall_sh
			mat.set_shader_parameter("wall_tint", base_col)
			mat.set_shader_parameter("is_rainbow", 0.0)

			var key_xy := "%d,%d" % [gx, gy]
			var is_corner := BattleEngine.is_citadel_corner(gx, gy)
			var is_gate := battle.is_gate_tile(gx, gy)
			var role := "bastion" if is_corner else ("gate" if is_gate else "wall")
			var along_x := (gy == BattleEngine.CITADEL_MIN or gy == BattleEngine.CITADEL_MAX)
			var outer_sign := -1.0 if (along_x and gy == BattleEngine.CITADEL_MIN) or (not along_x and gx == BattleEngine.CITADEL_MIN) else 1.0
			var base_p := tile_center_3d(gx, gy, CITADEL_Y)

			var intact_prop: Building3DProp = null
			var breach_prop: Building3DProp = null
			var dmg65_prop: Building3DProp = null
			var dmg30_prop: Building3DProp = null
			var mod_id := "wall_corner_bastion" if is_corner else ("wall_gatehouse" if is_gate else "wall_straight")
			var mod_sz := Vector3(1.02, 0.92, 1.02) if is_corner else (Vector3(1.04, 0.94, 0.68) if is_gate else Vector3(1.04, 0.84, 0.56))
			var mod_yaw := 0.0 if along_x else PI * 0.5
			if role == "wall" and outer_sign < 0.0:
				mod_yaw += PI

			var intact_node: Node3D
			intact_prop = Building3DProp.try_create_modular("citadel", mod_id, mod_sz, 0.007)
			if intact_prop != null:
				intact_prop.position = base_p
				intact_prop.rotation.y = mod_yaw
				intact_prop.set_tint(base_col)
				intact_node = intact_prop
			else:
				intact_node = _build_wall_unit_mesh(role, along_x, outer_sign, mat, ink_mat, dark_mat)
				intact_node.position = base_p
			root.add_child(intact_node)

			# Optional future drop-in damaged .glb meshes (no-op if absent)
			dmg65_prop = Building3DProp.try_create_modular("citadel", "%s_dmg65" % mod_id, mod_sz, 0.007)
			if dmg65_prop != null:
				dmg65_prop.position = base_p
				dmg65_prop.rotation.y = mod_yaw
				dmg65_prop.set_tint(base_col)
				dmg65_prop.visible = false
				root.add_child(dmg65_prop)
			dmg30_prop = Building3DProp.try_create_modular("citadel", "%s_dmg30" % mod_id, mod_sz, 0.007)
			if dmg30_prop != null:
				dmg30_prop.position = base_p
				dmg30_prop.rotation.y = mod_yaw
				dmg30_prop.set_tint(base_col)
				dmg30_prop.visible = false
				root.add_child(dmg30_prop)

			var breach_node: Node3D
			breach_prop = Building3DProp.try_create_modular("citadel", "wall_breach", Vector3(1.02, 0.46, 0.94), 0.006)
			if breach_prop != null:
				breach_prop.position = base_p
				breach_prop.rotation.y = mod_yaw
				breach_prop.set_tint(base_col)
				breach_prop.visible = false
				breach_node = breach_prop
			else:
				breach_node = _build_breach_rubble(mat, ink_mat)
				breach_node.position = base_p
				breach_node.visible = false
			root.add_child(breach_node)

			# 3D Wooden Repair Scaffolding Cage (shown at FULL wall height while repair_in_progress!)
			var scaff_node := Node3D.new()
			scaff_node.name = "RepairScaffolding_%d_%d" % [gx, gy]
			scaff_node.position = base_p
			scaff_node.rotation.y = mod_yaw
			scaff_node.visible = false
			var sc_st := SurfaceTool.new()
			sc_st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var sc_lines := PackedVector3Array()
			var sx_half := 0.44
			var sz_half := 0.40 if is_corner else 0.36
			for px_s in [-sx_half, sx_half]:
				for pz_s in [-sz_half, sz_half]:
					_add_ink_box(sc_st, sc_lines, Vector3(px_s, 0.46, pz_s), Vector3(0.055, 0.92, 0.055))
			# Horizontal ledger beams & catwalk planks
			_add_ink_box(sc_st, sc_lines, Vector3(0.0, 0.44, sz_half), Vector3(sx_half * 2.0 + 0.06, 0.045, 0.09))
			_add_ink_box(sc_st, sc_lines, Vector3(0.0, 0.44, -sz_half), Vector3(sx_half * 2.0 + 0.06, 0.045, 0.09))
			_add_ink_box(sc_st, sc_lines, Vector3(0.0, 0.84, sz_half), Vector3(sx_half * 2.0 + 0.06, 0.04, 0.05))
			_add_ink_box(sc_st, sc_lines, Vector3(0.0, 0.84, -sz_half), Vector3(sx_half * 2.0 + 0.06, 0.04, 0.05))
			_attach_ink_mesh_pair(scaff_node, sc_st, sc_lines, pole_mat, ink_mat, false)
			root.add_child(scaff_node)

			# 3D Animated Iron Portcullis Bars for Cardinal Gatehouses
			var portcullis_node: Node3D = null
			if is_gate:
				portcullis_node = Node3D.new()
				portcullis_node.name = "Portcullis_%d_%d" % [gx, gy]
				portcullis_node.position = base_p
				portcullis_node.rotation.y = mod_yaw
				var pc_st := SurfaceTool.new()
				pc_st.begin(Mesh.PRIMITIVE_TRIANGLES)
				var pc_lines := PackedVector3Array()
				for bx_p in [-0.20, -0.10, 0.0, 0.10, 0.20]:
					_add_ink_box(pc_st, pc_lines, Vector3(bx_p, 0.27, 0.0), Vector3(0.042, 0.50, 0.065), true)
				_add_ink_box(pc_st, pc_lines, Vector3(0.0, 0.44, 0.0), Vector3(0.50, 0.055, 0.075), true)
				_add_ink_box(pc_st, pc_lines, Vector3(0.0, 0.18, 0.0), Vector3(0.50, 0.048, 0.070), true)
				# Extra outer-arch face frame so closed gate reads unmistakably from any zoom/angle
				_add_ink_box(pc_st, pc_lines, Vector3(0.0, 0.26, 0.26), Vector3(0.46, 0.042, 0.04), true)
				_add_ink_box(pc_st, pc_lines, Vector3(0.0, 0.26, -0.26), Vector3(0.46, 0.042, 0.04), true)
				for bx_o in [-0.15, 0.0, 0.15]:
					_add_ink_box(pc_st, pc_lines, Vector3(bx_o, 0.25, 0.26), Vector3(0.038, 0.46, 0.038), false)
					_add_ink_box(pc_st, pc_lines, Vector3(bx_o, 0.25, -0.26), Vector3(0.038, 0.46, 0.038), false)
				_attach_ink_mesh_pair(portcullis_node, pc_st, pc_lines, dark_mat, ink_mat, false)
				root.add_child(portcullis_node)

			wall_tile_entries.append({
				"gx": gx,
				"gy": gy,
				"key_xy": key_xy,
				"w_idx": w_idx,
				"is_slot": is_corner or is_gate,
				"is_gate": is_gate,
				"node": intact_node,
				"dmg65_node": dmg65_prop,
				"dmg30_node": dmg30_prop,
				"breach_node": breach_node,
				"scaff_node": scaff_node,
				"portcullis_node": portcullis_node,
				"prop": intact_prop,
				"dmg65_prop": dmg65_prop,
				"dmg30_prop": dmg30_prop,
				"breach_prop": breach_prop,
				"mat": mat,
				"base_col": base_col,
			})

	# True 3D Rainbow Central Keep at citadel center tile
	var c_keep := BattleEngine.citadel_center_tile()
	var keep_top_y := CITADEL_Y + 1.58
	var keep_3d := Building3DProp.try_create_modular("citadel", "citadel_keep", Vector3(0.96, 1.74, 0.96), 0.008)
	if keep_3d != null:
		keep_top_y = CITADEL_Y + 1.62
	else:
		keep_3d = Building3DProp.try_create("barracks", "citadel_keep", 1.15, 1.80, 0.008)
	if keep_3d != null:
		keep_3d.position = tile_center_3d(c_keep, c_keep, CITADEL_Y)
		root.add_child(keep_3d)
	else:
		var keep_mat := ShaderMaterial.new()
		keep_mat.shader = wall_sh
		keep_mat.set_shader_parameter("is_rainbow", 1.0)
		var k_node := _build_rainbow_keep_3d(keep_mat, ink_mat, dark_mat)
		k_node.position = tile_center_3d(c_keep, c_keep, CITADEL_Y)
		root.add_child(k_node)

	return {"root": root, "wall_tile_entries": wall_tile_entries, "keep_top_y": keep_top_y}
