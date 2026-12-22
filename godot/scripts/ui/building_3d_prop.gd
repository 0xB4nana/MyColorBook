class_name Building3DProp
extends Node3D

const OUTLINE_COLOR := Color("#1e1b18")
const BASE_TINT := Color(0.94, 0.93, 0.91, 1.0)

var model_id: String = ""
var category: String = ""
var _pivot: Node3D = null
var _mats: Array[StandardMaterial3D] = []
var _last_tint: Color = Color(-1.0, -1.0, -1.0, 1.0)
var _base_scale: Vector3 = Vector3.ONE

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
			for si in range(mi.mesh.get_surface_count()):
				var src := mi.get_active_material(si)
				if src == null:
					src = mi.mesh.surface_get_material(si)
				var mat := StandardMaterial3D.new()
				if src is BaseMaterial3D:
					mat.albedo_texture = (src as BaseMaterial3D).albedo_texture
					mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mat.albedo_color = BASE_TINT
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
		m.albedo_color = tint

func set_recoil(rec: float) -> void:
	if _pivot == null:
		return
	var r := clampf(rec, 0.0, 1.0)
	_pivot.scale = Vector3(_base_scale.x * (1.0 + 0.08 * r), _base_scale.y * (1.0 - 0.12 * r), _base_scale.z * (1.0 + 0.08 * r))

func set_aim_yaw(yaw: float) -> void:
	if _pivot != null:
		_pivot.rotation.y = yaw
