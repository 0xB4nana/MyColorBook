class_name Building3DProp
extends Node3D

const OUTLINE_COLOR := Color("#1e1b18")
const BASE_TINT := Color(0.94, 0.93, 0.91, 1.0)

static var _prop_shader: Shader = null

var model_id: String = ""
var category: String = ""
var _pivot: Node3D = null
var _mats: Array[ShaderMaterial] = []
var _last_tint: Color = Color(-1.0, -1.0, -1.0, 1.0)
var _last_damage: float = -1.0
var _base_scale: Vector3 = Vector3.ONE

static func _get_prop_shader() -> Shader:
	if _prop_shader != null:
		return _prop_shader
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_back;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform float has_tex = 0.0;
uniform vec4 tint_col : source_color = vec4(0.94, 0.93, 0.91, 1.0);
uniform float damage_amt : hint_range(0.0, 1.0) = 0.0;
uniform vec3 ink_col : source_color = vec3(0.118, 0.106, 0.094);

varying vec3 v_local_pos;
varying vec3 v_local_norm;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

vec3 hash33(vec3 p3) {
	p3 = fract(p3 * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yxz + 33.33);
	return fract((p3.xxy + p3.yxx) * p3.zyx);
}

// Fast 3D Voronoi edge distance for crisp object-space ink cracks that never slide on rotation
float voronoi_edge(vec3 x) {
	vec3 n = floor(x);
	vec3 f = fract(x);
	vec3 mg = vec3(0.0);
	vec3 mr = vec3(0.0);
	float md = 8.0;
	for (int k = -1; k <= 1; k++) {
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec3 g = vec3(float(i), float(j), float(k));
				vec3 o = hash33(n + g);
				vec3 r = g + o - f;
				float d = dot(r, r);
				if (d < md) {
					md = d;
					mr = r;
					mg = g;
				}
			}
		}
	}
	float edge_d = 8.0;
	for (int k = -1; k <= 1; k++) {
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec3 g = mg + vec3(float(i), float(j), float(k));
				vec3 o = hash33(n + g);
				vec3 r = g + o - f;
				if (dot(mr - r, mr - r) > 0.0001) {
					edge_d = min(edge_d, dot(0.5 * (mr + r), normalize(r - mr)));
				}
			}
		}
	}
	return edge_d;
}

void vertex() {
	v_local_pos = VERTEX;
	v_local_norm = NORMAL;
}

void fragment() {
	vec3 tex_c = (has_tex > 0.5) ? texture(albedo_tex, UV).rgb : vec3(1.0);
	vec3 col = tex_c * tint_col.rgb;

	if (damage_amt > 0.01) {
		// Slight weathered soot/chip darkening proportional to damage
		float chip_n = hash31(floor(v_local_pos * 18.0));
		float soot = damage_amt * (0.24 + 0.14 * smoothstep(0.35, 0.85, chip_n));
		col = mix(col, col * vec3(0.58, 0.54, 0.50), clamp(soot, 0.0, 0.52));

		// Primary coarse ink cracks + secondary fine branching cracks when heavily damaged
		vec3 p = v_local_pos * 4.2;
		float e1 = voronoi_edge(p);
		float width1 = mix(0.032, 0.072, damage_amt);
		float mask1 = 1.0 - smoothstep(width1 * 0.45, width1, e1);
		// Gate crack density slightly with macro noise so undamaged areas stay readable
		float cluster = smoothstep(mix(0.42, 0.08, damage_amt), mix(0.75, 0.38, damage_amt), hash31(floor(p * 0.8 + vec3(2.3))));
		float crack = mask1 * (0.65 + 0.35 * cluster);

		if (damage_amt > 0.6) {
			float e2 = voronoi_edge(v_local_pos * 8.6 + vec3(4.1, 1.7, 2.9));
			float width2 = 0.052 * (damage_amt - 0.35);
			float mask2 = 1.0 - smoothstep(width2 * 0.45, width2, e2);
			crack = max(crack, mask2 * 0.82);
		}

		// Slight pale chip rim next to deep cracks on heavy damage
		float rim = (1.0 - smoothstep(width1, width1 + 0.035, e1)) * (1.0 - mask1) * damage_amt * 0.25;
		col = mix(col, vec3(0.86, 0.82, 0.74), rim);
		col = mix(col, ink_col, clamp(crack, 0.0, 0.94));
	}

	ALBEDO = col;
}
"""
	_prop_shader = sh
	return sh

static func try_create(cat: String, id: String, target_footprint: float, target_height: float, outline_grow: float = 0.008) -> Building3DProp:
	var path := "res://assets_zine/models/%s/%s.glb" % [cat, id]
	if not ResourceLoader.exists(path):
		return null
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return null

	var prop := Building3DProp.new()
	prop.name = "Building3D_%s_%s" % [cat, id]
	prop.category = cat
	prop.model_id = id

	prop._pivot = Node3D.new()
	prop._pivot.name = "Pivot"
	prop.add_child(prop._pivot)
	prop._pivot.add_child(inst)

	var aabb := _compute_combined_aabb(inst, Transform3D.IDENTITY)
	if aabb.size.y > 0.001:
		var horiz := maxf(aabb.size.x, aabb.size.z)
		var sx := target_footprint / maxf(horiz, 0.001)
		var sy := target_height / aabb.size.y
		var uni := minf(sx, sy)
		inst.scale = Vector3.ONE * uni
		inst.position = Vector3(
			-(aabb.position.x + aabb.size.x * 0.5) * uni,
			-aabb.position.y * uni,
			-(aabb.position.z + aabb.size.z * 0.5) * uni
		)
	prop._base_scale = prop._pivot.scale
	prop._apply_storybook_unshaded(inst, outline_grow)
	return prop

static func try_create_modular(cat: String, id: String, target_size: Vector3, outline_grow: float = 0.007) -> Building3DProp:
	var path := "res://assets_zine/models/%s/%s.glb" % [cat, id]
	if not ResourceLoader.exists(path):
		return null
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return null

	var prop := Building3DProp.new()
	prop.name = "Modular3D_%s_%s" % [cat, id]
	prop.category = cat
	prop.model_id = id

	prop._pivot = Node3D.new()
	prop._pivot.name = "Pivot"
	prop.add_child(prop._pivot)
	prop._pivot.add_child(inst)

	var aabb := _compute_combined_aabb(inst, Transform3D.IDENTITY)
	if aabb.size.x > 0.001 and aabb.size.y > 0.001 and aabb.size.z > 0.001:
		var sx := target_size.x / aabb.size.x
		var sy := target_size.y / aabb.size.y
		var sz := target_size.z / aabb.size.z
		inst.scale = Vector3(sx, sy, sz)
		inst.position = Vector3(
			-(aabb.position.x + aabb.size.x * 0.5) * sx,
			-aabb.position.y * sy,
			-(aabb.position.z + aabb.size.z * 0.5) * sz
		)
	prop._base_scale = prop._pivot.scale
	prop._apply_storybook_unshaded(inst, outline_grow)
	return prop

static func _compute_combined_aabb(node: Node, parent_xf: Transform3D) -> AABB:
	var local_xf := parent_xf
	if node is Node3D:
		local_xf = parent_xf * (node as Node3D).transform
	var has_box := false
	var combined := AABB()
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			var mb := local_xf * mi.mesh.get_aabb()
			combined = mb
			has_box = true
	for c in node.get_children():
		var cb := _compute_combined_aabb(c, local_xf)
		if cb.size != Vector3.ZERO:
			if has_box:
				combined = combined.merge(cb)
			else:
				combined = cb
				has_box = true
	return combined if has_box else AABB()

func _apply_storybook_unshaded(node: Node, outline_grow: float) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if mi.mesh != null:
			var sh := _get_prop_shader()
			for si in range(mi.mesh.get_surface_count()):
				var src := mi.get_active_material(si)
				if src == null:
					src = mi.mesh.surface_get_material(si)
				var mat := ShaderMaterial.new()
				mat.shader = sh
				if src is BaseMaterial3D and (src as BaseMaterial3D).albedo_texture != null:
					mat.set_shader_parameter("albedo_tex", (src as BaseMaterial3D).albedo_texture)
					mat.set_shader_parameter("has_tex", 1.0)
				else:
					mat.set_shader_parameter("has_tex", 0.0)
				mat.set_shader_parameter("tint_col", BASE_TINT)
				mat.set_shader_parameter("damage_amt", 0.0)
				mat.set_shader_parameter("ink_col", OUTLINE_COLOR)

				var outline := StandardMaterial3D.new()
				outline.cull_mode = BaseMaterial3D.CULL_FRONT
				outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				outline.albedo_color = OUTLINE_COLOR
				outline.grow = true
				outline.grow_amount = outline_grow
				mat.next_pass = outline
				mi.set_surface_override_material(si, mat)
				_mats.append(mat)
	for c in node.get_children():
		_apply_storybook_unshaded(c, outline_grow)

func set_tint(tint: Color) -> void:
	if tint.is_equal_approx(_last_tint):
		return
	_last_tint = tint
	for m in _mats:
		m.set_shader_parameter("tint_col", tint)

func set_damage(amount: float) -> void:
	var a := clampf(amount, 0.0, 1.0)
	if absf(a - _last_damage) < 0.005:
		return
	_last_damage = a
	for m in _mats:
		m.set_shader_parameter("damage_amt", a)

func set_recoil(rec: float) -> void:
	if _pivot == null:
		return
	var r := clampf(rec, 0.0, 1.0)
	_pivot.scale = Vector3(_base_scale.x * (1.0 + 0.08 * r), _base_scale.y * (1.0 - 0.12 * r), _base_scale.z * (1.0 + 0.08 * r))

func set_aim_yaw(yaw: float) -> void:
	if _pivot != null:
		_pivot.rotation.y = yaw
