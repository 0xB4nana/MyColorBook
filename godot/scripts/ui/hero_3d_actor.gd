class_name Hero3DActor
extends Node3D

const CONFIG := {
	"ari": {
		"model": "res://assets_zine/models/Ari_rig_withanimation.glb",
		"weapon": "res://assets_zine/models/ari_wepon.glb",
		"scale": 0.85,
		"outline_grow": 0.0085,
		"weapon_pivot_pos": Vector3(0.02, 0.045, 0.02),
		"weapon_pivot_rot": Vector3(58.0, -28.0, -18.0),
		"weapon_pivot_scale": 0.58,
		"weapon_offset_y": -0.22,
		"weapon_tip_y": 0.92,
		"attack_speed": 4.2,
		"attack_hold": 0.72,
		"attack_seek": 0.25,
	},
	"nami": {
		"model": "res://assets_zine/models/nami_rig_withanimation.glb",
		"weapon": "res://assets_zine/models/nami_wepon.glb",
		"scale": 0.83,
		"outline_grow": 0.0085,
		"weapon_pivot_pos": Vector3(0.03, 0.04, 0.025),
		"weapon_pivot_rot": Vector3(95.0, -55.0, -22.0),
		"weapon_pivot_scale": 0.56,
		"weapon_offset_y": -0.10,
		"weapon_tip_y": 0.92,
		"attack_speed": 4.6,
		"attack_hold": 0.72,
		"attack_seek": 0.25,
	},
}

const OUTLINE_COLOR := Color("#1e1b18")
const BASE_TINT := Color(0.94, 0.93, 0.91, 1.0)
const HIT_TINT := Color(1.35, 0.55, 0.55, 1.0)
const SHIELD_TINT := Color(0.78, 0.95, 1.20, 1.0)
const KO_TINT := Color(0.72, 0.72, 0.76, 1.0)

var hero_kind: String = ""
var _model_root: Node3D = null
var _skeleton: Skeleton3D = null
var _anim_player: AnimationPlayer = null
var _weapon_pivot: Node3D = null
var _weapon_tip: Marker3D = null
var _mats: Array[StandardMaterial3D] = []
var _last_tint: Color = Color(-1.0, -1.0, -1.0, 1.0)

var _anim_idle: StringName = &""
var _anim_run: StringName = &""
var _anim_attack: StringName = &""
var _anim_fall: StringName = &""
var _current_anim: StringName = &""
var _prev_attack_anim: float = 0.0
var _attack_hold: float = 0.0
var _is_ko: bool = false
var _attack_speed: float = 4.2
var _attack_hold_dur: float = 0.72
var _attack_seek: float = 0.25

static func try_create(kind: String) -> Hero3DActor:
	if not CONFIG.has(kind):
		return null
	var cfg: Dictionary = CONFIG[kind]
	var model_path := String(cfg["model"])
	if not ResourceLoader.exists(model_path):
		return null
	var packed := load(model_path) as PackedScene
	if packed == null:
		return null
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return null
	var actor := Hero3DActor.new()
	actor.name = "Hero3D_%s" % kind
	actor.hero_kind = kind
	actor._attack_speed = float(cfg["attack_speed"])
	actor._attack_hold_dur = float(cfg["attack_hold"])
	actor._attack_seek = float(cfg["attack_seek"])
	actor._model_root = inst
	inst.scale = Vector3.ONE * float(cfg["scale"])
	actor.add_child(inst)
	actor._apply_storybook_toon(inst, float(cfg.get("outline_grow", 0.0085)), true, true)
	actor._skeleton = actor._find_node_of_type(inst, "Skeleton3D") as Skeleton3D
	actor._anim_player = actor._find_node_of_type(inst, "AnimationPlayer") as AnimationPlayer
	actor._attach_weapon(cfg)
	actor._setup_animations(kind)
	return actor

func _find_node_of_type(root: Node, target_type: String) -> Node:
	if root.is_class(target_type):
		return root
	for c in root.get_children():
		var found := _find_node_of_type(c, target_type)
		if found != null:
			return found
	return null

func _apply_storybook_toon(root: Node, outline_grow: float, cast_shadow: bool, track_mats: bool) -> void:
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.mesh != null:
			var scount := mi.mesh.get_surface_count()
			for si in range(scount):
				var src := mi.get_active_material(si)
				if src == null:
					src = mi.mesh.surface_get_material(si)
				var mat := StandardMaterial3D.new()
				if src is BaseMaterial3D:
					var bm := src as BaseMaterial3D
					mat.albedo_texture = bm.albedo_texture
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
				if track_mats:
					_mats.append(mat)
	for c in root.get_children():
		_apply_storybook_toon(c, outline_grow, cast_shadow, track_mats)

func _attach_weapon(cfg: Dictionary) -> void:
	if _skeleton == null:
		return
	var weapon_path := String(cfg["weapon"])
	if not ResourceLoader.exists(weapon_path):
		return
	var bone_name := ""
	var exact_idx := _skeleton.find_bone("mixamorig:RightHand")
	if exact_idx >= 0:
		bone_name = "mixamorig:RightHand"
	else:
		for bi in range(_skeleton.get_bone_count()):
			var bn := _skeleton.get_bone_name(bi)
			if bn.contains("RightHand") and not (bn.contains("Index") or bn.contains("Middle") or bn.contains("Ring") or bn.contains("Pinky") or bn.contains("Thumb")):
				bone_name = bn
				break
	if bone_name == "":
		return
	var wpacked := load(weapon_path) as PackedScene
	if wpacked == null:
		return
	var wroot := wpacked.instantiate() as Node3D
	if wroot == null:
		return
	var ba := BoneAttachment3D.new()
	ba.name = "RightHandAttachment"
	ba.bone_name = bone_name
	_skeleton.add_child(ba)

	_weapon_pivot = Node3D.new()
	_weapon_pivot.name = "WeaponPivot"
	_weapon_pivot.position = cfg["weapon_pivot_pos"]
	_weapon_pivot.rotation_degrees = cfg["weapon_pivot_rot"]
	_weapon_pivot.scale = Vector3.ONE * float(cfg["weapon_pivot_scale"])
	ba.add_child(_weapon_pivot)

	wroot.position = Vector3(0.0, float(cfg["weapon_offset_y"]), 0.0)
	_weapon_pivot.add_child(wroot)
	_apply_storybook_toon(wroot, 0.006, false, false)

	_weapon_tip = Marker3D.new()
	_weapon_tip.name = "WeaponTip"
	_weapon_tip.position = Vector3(0.0, float(cfg["weapon_tip_y"]), 0.0)
	wroot.add_child(_weapon_tip)

func _setup_animations(kind: String) -> void:
	if _anim_player == null:
		return
	var orig_list := _anim_player.get_animation_list()
	if orig_list.is_empty():
		return
	var raw_idle := ""
	var raw_run := ""
	var raw_attack := ""
	var raw_fall := ""

	if kind == "ari":
		for an in orig_list:
			var low := String(an).to_lower()
			if raw_idle == "" and low.contains("cheerfully"):
				raw_idle = String(an)
			elif raw_attack == "" and (low.contains("swings") or low.contains("firmly") or low.contains("attack") or low.contains("cast")):
				raw_attack = String(an)
		if raw_idle == "":
			for an in orig_list:
				if String(an).to_lower().contains("idle"):
					raw_idle = String(an)
					break
	elif kind == "nami":
		for an in orig_list:
			var low := String(an).to_lower()
			if low.contains("ready battle"):
				raw_idle = String(an)
			elif low == "run":
				raw_run = String(an)
			elif raw_attack == "" and (low.contains("performs a fast") or low.contains("fast_ sna") or low.contains("fast, sna") or low.contains("attack") or low.contains("slash") or low.contains("swing")):
				raw_attack = String(an)
		if raw_idle == "":
			for an in orig_list:
				var low := String(an).to_lower()
				if low.contains("cheerfully") or low.contains("idle"):
					raw_idle = String(an)
					break
		if raw_run == "":
			for an in orig_list:
				var low := String(an).to_lower()
				if low.contains("run") or low.contains("walk"):
					raw_run = String(an)
					break

	if raw_idle == "":
		raw_idle = String(orig_list[0])
	for an in orig_list:
		var low_f := String(an).to_lower()
		if low_f == "fall" or low_f.contains("fall") or low_f.contains("death") or low_f.contains("ko"):
			raw_fall = String(an)
			break

	var new_lib := AnimationLibrary.new()
	if raw_idle != "":
		var a_idle := _duplicate_locked_anim(_anim_player.get_animation(raw_idle), Animation.LOOP_LINEAR)
		new_lib.add_animation(&"idle", a_idle)
		_anim_idle = &"idle"
	if raw_run != "":
		var a_run := _duplicate_locked_anim(_anim_player.get_animation(raw_run), Animation.LOOP_LINEAR)
		new_lib.add_animation(&"run", a_run)
		_anim_run = &"run"
	if raw_attack != "":
		var a_atk := _duplicate_locked_anim(_anim_player.get_animation(raw_attack), Animation.LOOP_NONE)
		new_lib.add_animation(&"attack", a_atk)
		_anim_attack = &"attack"
	if raw_fall != "":
		var a_fall := _duplicate_locked_anim(_anim_player.get_animation(raw_fall), Animation.LOOP_NONE, false)
		new_lib.add_animation(&"fall", a_fall)
		_anim_fall = &"fall"

	for lib_name in _anim_player.get_animation_library_list():
		_anim_player.remove_animation_library(lib_name)
	_anim_player.add_animation_library(&"", new_lib)
	if _anim_idle != &"":
		_anim_player.play(_anim_idle)
		_current_anim = _anim_idle

func _duplicate_locked_anim(src: Animation, loop_mode: Animation.LoopMode, lock_hips_xz: bool = true) -> Animation:
	var dup := src.duplicate(true) as Animation
	dup.loop_mode = loop_mode
	if not lock_hips_xz:
		return dup
	for ti in range(dup.get_track_count()):
		if dup.track_get_type(ti) != Animation.TYPE_POSITION_3D:
			continue
		var path_str := String(dup.track_get_path(ti))
		if not path_str.contains("Hips"):
			continue
		var kcount := dup.track_get_key_count(ti)
		if kcount <= 1:
			continue
		var base_pos: Vector3 = dup.track_get_key_value(ti, 0)
		for ki in range(1, kcount):
			var p: Vector3 = dup.track_get_key_value(ti, ki)
			dup.track_set_key_value(ti, ki, Vector3(base_pos.x, p.y, base_pos.z))
	return dup

func set_weapon_grip(pivot_pos: Vector3, pivot_rot_deg: Vector3, pivot_scale: float, offset_y: float) -> void:
	if _weapon_pivot == null:
		return
	_weapon_pivot.position = pivot_pos
	_weapon_pivot.rotation_degrees = pivot_rot_deg
	_weapon_pivot.scale = Vector3.ONE * pivot_scale
	if _weapon_pivot.get_child_count() > 0:
		var wroot := _weapon_pivot.get_child(0) as Node3D
		if wroot != null:
			wroot.position = Vector3(0.0, offset_y, 0.0)

func get_weapon_tip_world() -> Vector3:
	if _weapon_tip != null and _weapon_tip.is_inside_tree():
		return _weapon_tip.global_position
	return global_position + Vector3(0.0, 0.85, 0.0)

func set_tint(tint: Color) -> void:
	if tint.is_equal_approx(_last_tint):
		return
	_last_tint = tint
	for m in _mats:
		m.albedo_color = tint

func face_direction(dir3d: Vector3, delta: float, instant: bool = false) -> void:
	var flat := Vector2(dir3d.x, dir3d.z)
	if flat.length_squared() < 0.0001:
		return
	var target_yaw := atan2(flat.x, flat.y)
	if instant:
		rotation.y = target_yaw
	else:
		rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 14.0))

func sync_state(delta: float, moving: bool, attack_anim: float, hit_flash: float, paused: bool, shield_active: bool = false, is_ko: bool = false) -> void:
	if _anim_player == null:
		return
	if paused:
		_anim_player.active = false
		return
	_anim_player.active = true

	if is_ko:
		if not _is_ko:
			_is_ko = true
			_attack_hold = 0.0
			_prev_attack_anim = 0.0
			if _anim_fall != &"":
				_anim_player.speed_scale = 1.6
				_anim_player.play(_anim_fall, 0.08)
				_current_anim = _anim_fall
		set_tint(KO_TINT)
		return
	elif _is_ko:
		_is_ko = false
		_current_anim = &""

	var atk_edge := (attack_anim > _prev_attack_anim + 0.04) or (attack_anim > 0.0 and _prev_attack_anim <= 0.0)
	_prev_attack_anim = attack_anim
	if atk_edge and _anim_attack != &"":
		_attack_hold = _attack_hold_dur
		_anim_player.speed_scale = _attack_speed
		_anim_player.play(_anim_attack, 0.08)
		var atk_res := _anim_player.get_animation(_anim_attack)
		if atk_res != null and atk_res.length > 2.0:
			_anim_player.seek(_attack_seek, true)
		_current_anim = _anim_attack

	if _attack_hold > 0.0:
		_attack_hold = maxf(0.0, _attack_hold - delta)
	elif moving and _anim_run != &"":
		if _current_anim != _anim_run:
			_anim_player.speed_scale = 1.45
			_anim_player.play(_anim_run, 0.12)
			_current_anim = _anim_run
	elif _anim_idle != &"":
		if _current_anim != _anim_idle:
			_anim_player.speed_scale = 1.0
			_anim_player.play(_anim_idle, 0.18)
			_current_anim = _anim_idle

	if hit_flash > 0.0:
		set_tint(HIT_TINT)
	elif shield_active:
		set_tint(SHIELD_TINT)
	else:
		set_tint(BASE_TINT)
