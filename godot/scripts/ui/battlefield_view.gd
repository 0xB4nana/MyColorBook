class_name BattlefieldView
extends Control

const RENDER_MODE := "3D_POPUP_DIORAMA"
const PaperMotion := preload("res://scripts/ui/paper_motion.gd")
const Hero3DActor := preload("res://scripts/ui/hero_3d_actor.gd")
const Building3DProp := preload("res://scripts/ui/building_3d_prop.gd")
const TowerMotion := preload("res://scripts/ui/tower_motion.gdshader")
const EnvironmentInk := preload("res://scripts/ui/environment_ink.gdshader")

signal plot_clicked(plot_id: String)
signal wall_clicked(seg_idx: int)
signal plot_drag_merged(src_plot_id: String, dst_plot_id: String)
signal bench_dropped_on_plot(bench_idx: int, plot_id: String)
signal blueprint_dropped_on_plot(kind: String, item_id: String, plot_id: String)
signal inspect_tooltip_show(info: Dictionary, global_pos: Vector2)
signal inspect_tooltip_hide()
signal tool_tile_clicked(tool_mode: String, gx: int, gy: int, wpos: Vector2)
signal rally_requested(target_id: String, wpos: Vector2)
signal nami_selected()

var run_state: RunState
var selected_plot_id: String = ""
var selected_wall_idx: int = 10
var selected_nami: bool = false
var active_tool_mode: String = "" # "", "rally", "rally_type", "trap_net", "trap_spike", "trap_oil", "trap", "barricade", "hard_color"
var active_tool_color: String = "red"
var rally_barracks_type: String = ""
var drag_bench_idx: int = -1
var drag_blueprint_kind: String = ""
var drag_blueprint_id: String = ""
var _dragging_plot_id: String = ""
var _hover_plot_id: String = ""
var _mouse_pos: Vector2 = Vector2.ZERO
var _rmb_held: bool = false
var _rmb_down_pos: Vector2 = Vector2.ZERO
var _rmb_down_ms: int = 0
var _rmb_tip_pending: bool = false
var _rmb_tip_info: Dictionary = {}
var _rmb_tip_gpos: Vector2 = Vector2.ZERO

var cam_center: Vector2 = BattleEngine.CITADEL_POS
var cam_zoom: float = 1.0
var keyboard_orbit_enabled: bool = true
const KEY_YAW_SPEED: float = 1.65
const KEY_PITCH_SPEED: float = 0.95
const MIN_CAM_PITCH: float = 0.40
const MAX_CAM_PITCH: float = 1.12
var _cam_yaw: float = PI * 0.25
var _cam_target_yaw: float = PI * 0.25
var _cam_pitch: float = 0.610 # 34.95 deg: exact asin(0.573) match to isometric wall tiles!
var _cam_rot_steps: int = 0
var _panning: bool = false
var _orbiting: bool = false
var _pan_last: Vector2 = Vector2.ZERO
var _anim_clock: float = 0.0

var _rot_btn_rect: Rect2 = Rect2()
var _zoom_in_rect: Rect2 = Rect2()
var _zoom_out_rect: Rect2 = Rect2()
var _reset_btn_rect: Rect2 = Rect2()

var _vp_container: SubViewportContainer
var _subvp: SubViewport
var _cam_pivot: Node3D
var _cam3d: Camera3D
var _world_root: Node3D
var _terrain_holder: Node3D
var _citadel_holder: Node3D
var _props_holder: Node3D
var _sockets_holder: Node3D
var _towers_holder: Node3D
var _barracks_holder: Node3D
var _units_holder: Node3D
var _vfx_holder: Node3D
var _hud_overlay: Control

var _map_sig: String = ""
var _water_mat: ShaderMaterial = null
var _terrain_mats: Array[ShaderMaterial] = []
var _tile_state_img: Image = null
var _tile_state_tex: ImageTexture = null
var _hover_tile: Vector2i = Vector2i(-1, -1)
var _wall_tile_entries: Array = []
var _keep_top_y: float = 2.05
var _forest_sprites: Dictionary = {}
var _tower_socket_nodes: Dictionary = {}
var _barracks_socket_nodes: Dictionary = {}
var _tower_nodes: Dictionary = {}
var _tower_aim: Dictionary = {}
var _barracks_nodes: Dictionary = {}
var _unit_sprites: Dictionary = {}
var _ari_sprite: Sprite3D = null
var _ari_3d: Hero3DActor = null
var _nami_3d: Hero3DActor = null
var _nami_shadow_3d: Sprite3D = null
var _last_delta: float = 0.016
var _brush_tip := Vector2.ZERO
var _ink_pulse := 0.0
var brush_colors: Array[String] = []
var _contact_tex: GradientTexture2D
var _unit_shadows: Dictionary = {}
var motion_paused := false
var _fire_pool: Array[Dictionary] = []
var _drop_pool: Array[MeshInstance3D] = []
var _zone_pool: Array[MeshInstance3D] = []
var _proj_pool: Array[MeshInstance3D] = []
var _fx_pool: Array[MeshInstance3D] = []
var _smoke_pool: Array[MeshInstance3D] = []
var _tex_cache: Dictionary = {}

class _HudOverlay2D extends Control:
	var owner_view: BattlefieldView
	func _draw() -> void:
		if owner_view != null:
			owner_view._draw_hud_overlay(self)

func _get_tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex_cache[path]

func _get_unit_tex(uname: String) -> Texture2D:
	var sp := "res://assets_zine/units/%s_sheet.png" % uname
	if ResourceLoader.exists(sp):
		return _get_tex(sp)
	return _get_tex("res://assets_zine/units/%s.png" % uname)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true

	_vp_container = SubViewportContainer.new()
	_vp_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vp_container.stretch = true
	_vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vp_container)

	_subvp = SubViewport.new()
	_subvp.transparent_bg = true
	_subvp.own_world_3d = true
	_subvp.msaa_3d = Viewport.MSAA_4X
	_subvp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp_container.add_child(_subvp)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#f6efe2")
	env.ambient_light_energy = 0.80
	var we := WorldEnvironment.new()
	we.environment = env
	_subvp.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, 34.0, 0.0)
	sun.light_color = Color("#fffaf0")
	sun.light_energy = 0.82
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.30
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_subvp.add_child(sun)

	_world_root = Node3D.new()
	_subvp.add_child(_world_root)

	_terrain_holder = Node3D.new()
	_citadel_holder = Node3D.new()
	_props_holder = Node3D.new()
	_sockets_holder = Node3D.new()
	_towers_holder = Node3D.new()
	_barracks_holder = Node3D.new()
	_units_holder = Node3D.new()
	_vfx_holder = Node3D.new()
	for ch in [_terrain_holder, _citadel_holder, _props_holder, _sockets_holder, _towers_holder, _barracks_holder, _units_holder, _vfx_holder]:
		_world_root.add_child(ch)

	_cam_pivot = Node3D.new()
	_subvp.add_child(_cam_pivot)
	_cam3d = Camera3D.new()
	_cam3d.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam3d.size = 13.6
	_cam3d.near = 0.5
	_cam3d.far = 140.0
	_cam_pivot.add_child(_cam3d)
	_update_camera_3d()

	_hud_overlay = _HudOverlay2D.new()
	_hud_overlay.owner_view = self
	_hud_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_overlay.z_index = 4
	add_child(_hud_overlay)

func _effective_zoom() -> float:
	var min_z := 0.42 if BattleEngine.GRID_N > 15 else 0.55
	return clampf(cam_zoom if cam_zoom > 0.0 else 1.0, min_z, 2.2)

func _update_camera_3d() -> void:
	if _cam_pivot == null or _cam3d == null:
		return
	var target := Diorama3DBuilder.world2d_to_3d(cam_center, 0.15)
	_cam_pivot.position = target
	var map_fit := 1.0 + (float(maxi(0, BattleEngine.GRID_N - 15)) / 15.0) * 0.72
	_cam3d.size = (maxf(13.6, 21.4 * size.y / maxf(size.x, 1.0)) * map_fit) / _effective_zoom()
	var dist := 38.0 * map_fit
	var cp := cos(_cam_pitch)
	var sp := sin(_cam_pitch)
	var offset := Vector3(sin(_cam_yaw) * cp, sp, cos(_cam_yaw) * cp) * dist
	_cam3d.position = offset
	_cam3d.look_at(target, Vector3.UP)

func rotate_camera_90(dir: int = 1) -> void:
	_cam_rot_steps = (_cam_rot_steps + dir) % 4
	_cam_target_yaw += float(dir) * PI * 0.5

func set_camera_rotation_immediate(steps: int) -> void:
	_cam_rot_steps = posmod(steps, 4)
	_cam_yaw = PI * 0.25 + float(_cam_rot_steps) * PI * 0.5
	_cam_target_yaw = _cam_yaw
	_update_camera_3d()

func _project(p3d: Vector3) -> Vector2:
	if _cam3d == null or _cam3d.is_position_behind(p3d):
		return Vector2(-9999.0, -9999.0)
	return _cam3d.unproject_position(p3d)

func world_to_screen(wpos: Vector2) -> Vector2:
	var y := 0.05
	if run_state != null:
		y = Diorama3DBuilder.surface_y_at_world2d(run_state.battle.grid_tiles, wpos)
	return _project(Diorama3DBuilder.world2d_to_3d(wpos, y))

func _process(delta: float) -> void:
	_last_delta = delta
	if not motion_paused:
		_anim_clock += delta
		_ink_pulse = maxf(0.0, _ink_pulse - delta)
	if _rmb_held and _rmb_tip_pending and not _panning and (Time.get_ticks_msec() - _rmb_down_ms) >= 220:
		_rmb_tip_pending = false
		if not _rmb_tip_info.is_empty():
			inspect_tooltip_show.emit(_rmb_tip_info, _rmb_tip_gpos)
	if keyboard_orbit_enabled and is_visible_in_tree():
		var focus_owner := get_viewport().gui_get_focus_owner()
		var typing := (focus_owner is LineEdit) or (focus_owner is TextEdit)
		if not typing:
			var yaw_in := (1.0 if Input.is_key_pressed(KEY_RIGHT) else 0.0) - (1.0 if Input.is_key_pressed(KEY_LEFT) else 0.0)
			var zoom_in := (1.0 if Input.is_key_pressed(KEY_UP) else 0.0) - (1.0 if Input.is_key_pressed(KEY_DOWN) else 0.0)
			if yaw_in != 0.0:
				_cam_target_yaw += yaw_in * KEY_YAW_SPEED * delta
			if zoom_in != 0.0:
				var min_z_k := 0.45 if BattleEngine.GRID_N > 15 else 0.60
				cam_zoom = clampf(_effective_zoom() + zoom_in * 1.25 * delta, min_z_k, 2.0)
	_cam_pitch = 0.610
	_cam_yaw = lerpf(_cam_yaw, _cam_target_yaw, minf(1.0, delta * 12.0))
	_update_camera_3d()
	if run_state != null:
		_ensure_map_built()
		_sync_dynamic_scene()
	if _hud_overlay != null:
		_hud_overlay.queue_redraw()

func _clear_children(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()

func _make_billboard_sprite(tex: Texture2D, px_sz: float, cast_shadow: bool = true) -> Sprite3D:
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.pixel_size = px_sz
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.alpha_scissor_threshold = 0.40
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.shaded = false
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sp.centered = true
	return sp

func _apply_environment_ink(sp: Sprite3D) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = EnvironmentInk
	mat.set_shader_parameter("art", sp.texture)
	sp.material_override = mat
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _environment_clusters(grid: Array, terrain: String) -> Dictionary:
	var seen := {}
	var clusters := {}
	for row in grid:
		for tile in row:
			var start := Vector2i(tile.gx, tile.gy)
			if String(tile.terrain) != terrain or seen.has(start):
				continue
			var cells: Array[Vector2i] = [start]
			seen[start] = true
			var index := 0
			while index < cells.size():
				var cell := cells[index]
				index += 1
				for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var next: Vector2i = cell + step
					if next.x < 0 or next.y < 0 or next.x >= grid.size() or next.y >= grid.size() or seen.has(next):
						continue
					if String(grid[next.y][next.x].terrain) == terrain:
						seen[next] = true
						cells.append(next)
			var center := Vector2.ZERO
			for cell in cells:
				center += Vector2(cell)
			center /= float(cells.size())
			clusters[start] = {"center": center, "cells": cells}
	return clusters

func _plant_environment(sp: Sprite3D, foot: Vector3) -> void:
	# Derive the foot from the visible silhouette, excluding transparent padding.
	var image := sp.texture.get_image()
	var bottom := image.get_height() - 1
	while bottom > 0:
		var count := 0
		for x in range(image.get_width()):
			if image.get_pixel(x, bottom).a > 0.6:
				count += 1
		if count > image.get_width() / 12:
			break
		bottom -= 1
	sp.offset.y = float(bottom) - float(image.get_height()) * 0.5 - 2.0
	sp.position = foot + Vector3.UP * 0.006

func pulse_brush() -> void:
	_ink_pulse = 0.58

# All standees share a single soft wash at ground level, even during a jump.
func _contact(parent: Node3D, foot: Vector3, width: float) -> Sprite3D:
	if _contact_tex == null:
		_contact_tex = GradientTexture2D.new()
		_contact_tex.fill = GradientTexture2D.FILL_RADIAL
		_contact_tex.fill_from = Vector2(0.5, 0.5)
		_contact_tex.fill_to = Vector2(1.0, 0.5)
		_contact_tex.gradient = Gradient.new()
		_contact_tex.gradient.colors = PackedColorArray([Color("#4d281780"), Color("#4d281700")])
	var shade := Sprite3D.new()
	shade.texture = _contact_tex
	shade.pixel_size = width / 64.0
	shade.axis = Vector3.AXIS_Y
	shade.position = foot + Vector3(0.09, 0.025, 0.02)
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(shade)
	return shade

func _ensure_map_built() -> void:
	var battle := run_state.battle
	var max_g := maxi(0, BattleEngine.GRID_N - 1)
	var mid_g := BattleEngine.citadel_center_tile()
	var sig := "%d|%d|%d|%s|%s|%s" % [
		battle.get_instance_id(),
		BattleEngine.GRID_N,
		battle.walls.size(),
		String(battle.grid_tiles[0][mini(2, max_g)]["terrain"]),
		String(battle.grid_tiles[mid_g][mini(2, max_g)]["terrain"]),
		String(battle.grid_tiles[maxi(0, max_g - 2)][mid_g]["terrain"]),
	]
	if sig == _map_sig:
		return
	_map_sig = sig

	_clear_children(_terrain_holder)
	_clear_children(_citadel_holder)
	_clear_children(_props_holder)
	_clear_children(_sockets_holder)
	_clear_children(_towers_holder)
	_clear_children(_barracks_holder)
	_clear_children(_units_holder)
	_forest_sprites.clear()
	_tile_state_img = null
	_tile_state_tex = null
	_hover_tile = Vector2i(-1, -1)
	_tower_socket_nodes.clear()
	_barracks_socket_nodes.clear()
	_tower_nodes.clear()
	_tower_aim.clear()
	_barracks_nodes.clear()
	_unit_sprites.clear()
	_ari_sprite = null
	_ari_3d = null
	_nami_3d = null
	_nami_shadow_3d = null
	_unit_shadows.clear()
	_smoke_pool.clear()

	var tinfo := Diorama3DBuilder.build_terrain_node(battle)
	_terrain_holder.add_child(tinfo["root"])
	_water_mat = tinfo["water_mat"]
	_terrain_mats = tinfo["terrain_mats"]
	_forest_sprites = tinfo.get("forest_sprites", {})
	_tile_state_img = tinfo.get("tile_state_img", null)
	_tile_state_tex = tinfo.get("tile_state_tex", null)
	Diorama3DBuilder.sync_tile_state_texture(battle, _tile_state_img, _tile_state_tex)

	var cinfo := Diorama3DBuilder.build_citadel_node(battle)
	_citadel_holder.add_child(cinfo["root"])
	_wall_tile_entries = cinfo["wall_tile_entries"]
	_keep_top_y = float(cinfo.get("keep_top_y", 2.05))

	var ch_3d := Building3DProp.try_create("barracks", "collector_house", 0.86, 0.88, 0.008)
	if ch_3d != null:
		ch_3d.position = Diorama3DBuilder.world2d_to_3d(battle.collector_house_pos, Diorama3DBuilder.CITADEL_Y)
		_props_holder.add_child(ch_3d)
	else:
		var chtex := _get_tex("res://assets_zine/barracks/collector_house.png")
		if chtex != null:
			var ch_sp := _make_billboard_sprite(chtex, 0.0105)
			ch_sp.position = Diorama3DBuilder.world2d_to_3d(battle.collector_house_pos, Diorama3DBuilder.CITADEL_Y + float(chtex.get_height()) * 0.0105 * 0.42)
			_props_holder.add_child(ch_sp)

	# Courtyard Stone Socket Decals (Bastions already have painted stone parapet floors)
	var bsock_tex := _get_tex("res://assets_zine/env/plot_socket_barracks.png")
	for bp in battle.barracks_plots:
		var bid := String(bp["id"])
		var sp := Sprite3D.new()
		sp.texture = bsock_tex
		sp.pixel_size = 0.0052
		sp.axis = Vector3.AXIS_Y
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.alpha_scissor_threshold = 0.25
		sp.position = Diorama3DBuilder.world2d_to_3d(bp["pos"], Diorama3DBuilder.CITADEL_Y + 0.012)
		_sockets_holder.add_child(sp)
		_barracks_socket_nodes[bid] = sp

	_ari_3d = Hero3DActor.try_create("ari")
	if _ari_3d != null:
		_units_holder.add_child(_ari_3d)
	else:
		_ari_sprite = _make_billboard_sprite(PaperMotion.SISTERS, 0.0047)
		_ari_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		_ari_sprite.no_depth_test = true
		_ari_sprite.render_priority = 2
		_units_holder.add_child(_ari_sprite)

	_nami_3d = Hero3DActor.try_create("nami")
	if _nami_3d != null:
		_nami_3d.visible = false
		_units_holder.add_child(_nami_3d)
		_nami_shadow_3d = _contact(_units_holder, Vector3.ZERO, 0.98)
		_nami_shadow_3d.visible = false

func _apply_sheet_or_single(sp: Sprite3D, tex: Texture2D, frame_idx: int, facing_x: float) -> void:
	sp.texture = tex
	if tex.get_width() >= tex.get_height() * 3:
		var fw := float(tex.get_width()) * 0.25
		var fh := float(tex.get_height())
		sp.region_enabled = true
		sp.region_rect = Rect2(float(clampi(frame_idx, 0, 3)) * fw, 0.0, fw, fh)
	else:
		sp.region_enabled = false
	sp.flip_h = (facing_x < 0.0)

func _face_cast(sp: Sprite3D, actor: Dictionary) -> void:
	if actor.attack_anim <= 0.0:
		return
	# Face the projected destination. If the projectile already landed, retain
	# the last direction instead of flipping back to the world's X axis.
	for i in range(run_state.battle.projectiles.size() - 1, -1, -1):
		var shot: Dictionary = run_state.battle.projectiles[i]
		if shot.origin == actor.pos:
			sp.flip_h = world_to_screen(shot.last_pos).x < world_to_screen(shot.origin).x
			return
	for effect in run_state.battle.effects:
		if effect.kind == "slash" and effect.get("p0") == actor.pos:
			sp.flip_h = world_to_screen(effect.pos).x < world_to_screen(actor.pos).x
			return

func _white_tower_aim(tp: Dictionary, battle: BattleEngine) -> float:
	var origin := Vector2(tp["pos"])
	var target := Vector2.ZERO
	for i in range(battle.projectiles.size() - 1, -1, -1):
		var shot: Dictionary = battle.projectiles[i]
		if Vector2(shot["origin"]).distance_squared_to(origin) < 0.01 and shot.get("soldier", null) == null:
			target = Vector2(shot["last_pos"])
			break
	if target == Vector2.ZERO:
		var nearest := INF
		for enemy in battle.enemies:
			if float(enemy["hp"]) <= 0.0:
				continue
			var distance := origin.distance_squared_to(Vector2(enemy["pos"]))
			if distance < nearest:
				nearest = distance
				target = Vector2(enemy["pos"])
	if target == Vector2.ZERO:
		return float(_tower_aim.get(String(tp["id"]), 0.0))
	var from_screen := _project(Diorama3DBuilder.world2d_to_3d(origin, 1.5))
	var to_screen := _project(Diorama3DBuilder.world2d_to_3d(target, 0.1))
	var direction := to_screen - from_screen
	if direction.length_squared() < 1.0:
		return float(_tower_aim.get(String(tp["id"]), 0.0))
	# The painted bow points toward the upper right at rest.
	var angle := wrapf(direction.angle() + PI * 0.25, -PI, PI)
	_tower_aim[String(tp["id"])] = angle
	return angle

func _sync_dynamic_scene() -> void:
	var battle := run_state.battle
	var bloom := battle.page_color_progress
	var cur_zoom := _effective_zoom()
	if battle.tile_color_dirty or battle.wave_active or not battle.burning_tiles.is_empty() or battle._victory_blooming:
		Diorama3DBuilder.sync_tile_state_texture(battle, _tile_state_img, _tile_state_tex)
		battle.tile_color_dirty = false
	if _water_mat != null:
		_water_mat.set_shader_parameter("bloom_amount", bloom)
		_water_mat.set_shader_parameter("zoom_level", cur_zoom)
	for tm: ShaderMaterial in _terrain_mats:
		tm.set_shader_parameter("zoom_level", cur_zoom)
		tm.set_shader_parameter("bloom_amount", bloom)

	# True 3D Castle Walls, 4 Cardinal Gates (Auto-Portcullis) & 4-Stage HP Damage + Scaffolding
	var smoke_pts: Array[Vector3] = []
	for wentry in _wall_tile_entries:
		var wi := int(wentry["w_idx"])
		if wi < 0 or wi >= battle.walls.size():
			continue
		var wdict: Dictionary = battle.walls[wi]
		var breached := bool(wdict["breached"])
		var in_prog := bool(wdict.get("repair_in_progress", false))
		var rpct := float(wdict.get("repair_pct", 1.0))
		var w_hp := float(wdict.get("hp", 0.0))
		var w_max := maxf(1.0, float(wdict.get("max_hp", 1.0)))
		var hp_ratio := clampf(w_hp / w_max, 0.0, 1.0)
		var stage := BattleEngine.damage_stage_for_ratio(hp_ratio, breached)
		var show_breach := breached and (not in_prog or rpct < 0.30)

		var w_node: Node3D = wentry.get("node")
		var d65_node: Node3D = wentry.get("dmg65_node")
		var d30_node: Node3D = wentry.get("dmg30_node")
		var b_node: Node3D = wentry.get("breach_node")
		var sc_node: Node3D = wentry.get("scaff_node")

		var has_d65 := (d65_node != null)
		var has_d30 := (d30_node != null)
		var use_d65 := (not show_breach) and stage == 1 and has_d65
		var use_d30 := (not show_breach) and stage == 2 and has_d30
		if w_node != null:
			w_node.visible = (not show_breach) and (not use_d65) and (not use_d30)
			w_node.scale = Vector3.ONE
		if d65_node != null:
			d65_node.visible = use_d65
			d65_node.scale = Vector3.ONE
		if d30_node != null:
			d30_node.visible = use_d30
			d30_node.scale = Vector3.ONE
		if b_node != null:
			b_node.visible = show_breach
		if sc_node != null:
			sc_node.visible = in_prog

		# Animate 3D Auto-Portcullis on all 4 cardinal gatehouses
		if bool(wentry.get("is_gate", false)):
			var pc_node: Node3D = wentry.get("portcullis_node")
			if pc_node != null:
				if breached:
					pc_node.visible = false
				else:
					pc_node.visible = true
					var gkey := String(wentry.get("key_xy", ""))
					var open_amt := clampf(float(battle.gate_open_amount.get(gkey, 1.0)), 0.0, 1.0)
					pc_node.position.y = Diorama3DBuilder.CITADEL_Y + lerpf(0.0, 0.40, open_amt)
					pc_node.scale.y = lerpf(1.0, 0.22, open_amt)

		var wmat: ShaderMaterial = wentry.get("mat")
		if wmat != null:
			wmat.set_shader_parameter("shield_amt", 1.0 if float(wdict.get("shield_hp", 0.0)) > 0.0 else 0.0)
			wmat.set_shader_parameter("highlight_amt", 1.0 if wi == selected_wall_idx else 0.0)
		var base_col: Color = wentry.get("base_col", Color.WHITE)
		var tint_col := base_col
		var dmg_amt := 0.0
		if stage == 1:
			dmg_amt = 0.52
			tint_col = tint_col.darkened(0.09)
		elif stage >= 2:
			dmg_amt = 1.0
			tint_col = tint_col.darkened(0.20)
		if float(wdict.get("shield_hp", 0.0)) > 0.0:
			tint_col = tint_col.lerp(Color("#bae6fd"), 0.28)
		if in_prog:
			tint_col = tint_col.lerp(Color("#fde68a"), 0.14)
		if wi == selected_wall_idx:
			tint_col = tint_col.lerp(Color("#fff7dc"), 0.24)
		for pkey: String in ["prop", "dmg65_prop", "dmg30_prop", "breach_prop"]:
			var p3 := wentry.get(pkey) as Building3DProp
			if p3 != null:
				p3.set_tint(tint_col)
				p3.set_damage(0.0 if (pkey == "dmg65_prop" or pkey == "dmg30_prop" or pkey == "breach_prop") else dmg_amt)
		if stage == 2 and not show_breach:
			var wp_gx := int(wentry.get("gx", 0))
			var wp_gy := int(wentry.get("gy", 0))
			smoke_pts.append(Diorama3DBuilder.tile_center_3d(wp_gx, wp_gy, Diorama3DBuilder.CITADEL_Y + 0.90))

	var show_sockets := _placement_kind() == "barracks"

	# Tower Plots (integrated into 3D corner bastion & gatehouse collars + drop-in .glb support!)
	for tp in battle.tower_plots:
		var pid := String(tp["id"])
		var tw: Dictionary = tp["tower"]
		var is_sel := (pid == selected_plot_id or pid == _hover_plot_id)
		var is_corner_p := pid in ["P1", "P2", "P3", "P4"]
		var seat_y := Diorama3DBuilder.CITADEL_Y + (0.82 if is_corner_p else 0.80)
		var tnode: Node3D = _tower_nodes.get(pid)
		if tw.is_empty():
			if tnode != null:
				tnode.visible = false
		else:
			var tid := String(tw["tower_id"])
			var tex_id := "t12_prism" if tid == "t12b_mini_prism" else tid
			var star := int(tw.get("star", 1))
			var rec := clampf(float(tp.get("recoil", 0.0)) / 0.18, 0.0, 1.0)
			var sc := 1.0 + 0.08 * float(star - 1)
			if tnode == null or (tnode is Building3DProp and (tnode as Building3DProp).model_id != tex_id):
				if tnode != null:
					tnode.queue_free()
				var t3d := Building3DProp.try_create("towers", tex_id, 0.76, 0.92, 0.008)
				if t3d != null:
					_towers_holder.add_child(t3d)
					_tower_nodes[pid] = t3d
					tnode = t3d
				else:
					var ttex_new := _get_tex("res://assets_zine/towers/%s.png" % tex_id)
					if ttex_new != null:
						var tsp_new := _make_billboard_sprite(ttex_new, 0.0102)
						_towers_holder.add_child(tsp_new)
						_tower_nodes[pid] = tsp_new
						tnode = tsp_new
			if tnode is Building3DProp:
				var b3 := tnode as Building3DProp
				b3.visible = true
				b3.position = Diorama3DBuilder.world2d_to_3d(tp["pos"], seat_y)
				b3.scale = Vector3.ONE * sc
				b3.set_recoil(rec)
				var t_hp_r := clampf(float(tw.get("hp", 100.0)) / maxf(1.0, float(tw.get("max_hp", 100.0))), 0.0, 1.0)
				var t_st := BattleEngine.damage_stage_for_ratio(t_hp_r, false)
				var t_dmg := 0.0 if t_st == 0 else (0.52 if t_st == 1 else 1.0)
				b3.set_damage(t_dmg)
				var t_tint := Color("#fde68a") if tid == "t12b_mini_prism" else (Color(1.16, 1.12, 0.96) if is_sel else Building3DProp.BASE_TINT)
				if t_st == 1:
					t_tint = t_tint.darkened(0.08)
				elif t_st >= 2:
					t_tint = t_tint.darkened(0.18)
					smoke_pts.append(b3.position + Vector3(0.0, 0.85 * sc, 0.0))
				b3.set_tint(t_tint)
				if tid == "t05_white":
					b3.set_aim_yaw(-_white_tower_aim(tp, battle))
			elif tnode is Sprite3D:
				var tsp := tnode as Sprite3D
				var ttex := _get_tex("res://assets_zine/towers/%s.png" % tex_id)
				if ttex != null:
					if tsp.texture != ttex or tsp.material_override == null:
						tsp.texture = ttex
						var mat := ShaderMaterial.new()
						mat.shader = TowerMotion
						mat.set_shader_parameter("art", ttex)
						mat.set_shader_parameter("kind", int(tex_id.substr(1, 2)))
						mat.set_shader_parameter("pigment", GameData.get_color_hex(tw["primary_color"]))
						tsp.material_override = mat
					tsp.visible = true
					(tsp.material_override as ShaderMaterial).set_shader_parameter("recoil", rec)
					if tid == "t05_white":
						var aim := _white_tower_aim(tp, battle)
						(tsp.material_override as ShaderMaterial).set_shader_parameter("aim_angle", aim)
					tsp.scale = Vector3.ONE * sc
					tsp.modulate = Color("#fde68a") if tid == "t12b_mini_prism" else (Color(1.2, 1.15, 0.95) if is_sel else Color.WHITE)
					var base_p := Diorama3DBuilder.world2d_to_3d(tp["pos"], seat_y)
					tsp.position = base_p + Vector3(0.0, float(ttex.get_height()) * 0.0102 * sc * 0.40, 0.0)

	# Barracks Plots (drop-in .glb support + clean 2D fallback)
	for bp in battle.barracks_plots:
		var bid := String(bp["id"])
		var bd: Dictionary = bp["barracks"]
		var is_sel_b := (bid == selected_plot_id or bid == _hover_plot_id)
		var bsock: Sprite3D = _barracks_socket_nodes.get(bid)
		if bsock != null:
			bsock.visible = bd.is_empty()
			bsock.modulate = Color("#fde047") if is_sel_b else (Color.WHITE if show_sockets else Color(1, 1, 1, 0.88))
		var bnode: Node3D = _barracks_nodes.get(bid)
		if bd.is_empty():
			if bnode != null:
				bnode.visible = false
		else:
			var btid := String(bd["barracks_id"])
			if bnode == null or (bnode is Building3DProp and (bnode as Building3DProp).model_id != btid):
				if bnode != null:
					bnode.queue_free()
				var b3d := Building3DProp.try_create("barracks", btid, 0.86, 0.85, 0.008)
				if b3d != null:
					_barracks_holder.add_child(b3d)
					_barracks_nodes[bid] = b3d
					bnode = b3d
				else:
					var btex_new := _get_tex("res://assets_zine/barracks/%s.png" % btid)
					if btex_new != null:
						var bsp_new := _make_billboard_sprite(btex_new, 0.0112)
						_barracks_holder.add_child(bsp_new)
						_barracks_nodes[bid] = bsp_new
						bnode = bsp_new
			if bnode is Building3DProp:
				var bp3 := bnode as Building3DProp
				bp3.visible = true
				bp3.position = Diorama3DBuilder.world2d_to_3d(bp["pos"], Diorama3DBuilder.CITADEL_Y)
				var b_hp_r := clampf(float(bd.get("hp", 100.0)) / maxf(1.0, float(bd.get("max_hp", 100.0))), 0.0, 1.0)
				var b_st := BattleEngine.damage_stage_for_ratio(b_hp_r, false)
				bp3.set_damage(0.0 if b_st == 0 else (0.52 if b_st == 1 else 1.0))
				var b_tint := Color(1.16, 1.12, 0.96) if is_sel_b else Building3DProp.BASE_TINT
				if bool(bd.get("repair_in_progress", false)):
					b_tint = b_tint.lerp(Color("#fde68a"), 0.16)
				if b_st == 1:
					b_tint = b_tint.darkened(0.09)
				elif b_st >= 2:
					b_tint = b_tint.darkened(0.20)
					smoke_pts.append(bp3.position + Vector3(0.0, 0.78, 0.0))
				bp3.set_tint(b_tint)
			elif bnode is Sprite3D:
				var bsp := bnode as Sprite3D
				var btex := _get_tex("res://assets_zine/barracks/%s.png" % btid)
				if btex != null:
					bsp.texture = btex
					bsp.visible = true
					bsp.modulate = Color(1.18, 1.15, 0.96) if is_sel_b else Color.WHITE
					bsp.position = Diorama3DBuilder.world2d_to_3d(bp["pos"], Diorama3DBuilder.CITADEL_Y + float(btex.get_height()) * 0.0112 * 0.44)

	# Forest silhouette subtle zoom breathing (burning tint & color restoration come from tile_state_tex shader)
	for fkey in _forest_sprites.keys():
		var fsp: Sprite3D = _forest_sprites[fkey]
		var detail := smoothstep(0.60, 1.18, cur_zoom)
		var scale_factor := lerpf(0.95, 1.0, detail)
		fsp.scale = Vector3.ONE * scale_factor
		fsp.modulate = Color.WHITE

	var fi_idx := 0
	for bkey in battle.burning_tiles.keys():
		var parts := String(bkey).split(",")
		if parts.size() != 2:
			continue
		var gx := int(parts[0])
		var gy := int(parts[1])
		var sy := Diorama3DBuilder.terrain_surface_y(battle.grid_tiles, gx, gy)
		var fpos := Diorama3DBuilder.tile_center_3d(gx, gy, sy + 0.25)
		if fi_idx >= _fire_pool.size():
			var fm := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.02
			cone.bottom_radius = 0.16
			cone.height = 0.42
			fm.mesh = cone
			var fmat := StandardMaterial3D.new()
			fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			fmat.albedo_color = Color("#fb923c")
			fm.material_override = fmat
			var fl := OmniLight3D.new()
			fl.light_color = Color("#fb923c")
			fl.light_energy = 1.4
			fl.omni_range = 2.6
			fm.add_child(fl)
			_vfx_holder.add_child(fm)
			_fire_pool.append({"mesh": fm, "light": fl})
		var fentry: Dictionary = _fire_pool[fi_idx]
		var fmesh: MeshInstance3D = fentry["mesh"]
		var flgt: OmniLight3D = fentry["light"]
		var flicker := 1.0 + 0.22 * sin(_anim_clock * 14.0 + float(gx * 3 + gy))
		fmesh.visible = true
		fmesh.position = fpos
		fmesh.scale = Vector3(1.0, flicker, 1.0)
		flgt.light_energy = 1.2 * flicker
		fi_idx += 1
	for hi in range(fi_idx, _fire_pool.size()):
		_fire_pool[hi]["mesh"].visible = false

	# Pooled lightweight 3D rising ink-smoke puffs for heavily damaged (<30% HP) walls & buildings
	var sm_idx := 0
	for s_base: Vector3 in smoke_pts:
		for p_i in range(2):
			if sm_idx >= _smoke_pool.size():
				var smi := MeshInstance3D.new()
				var sph := SphereMesh.new()
				sph.radius = 0.14
				sph.height = 0.24
				sph.radial_segments = 8
				sph.rings = 4
				smi.mesh = sph
				var smat := StandardMaterial3D.new()
				smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				smat.albedo_color = Color(0.22, 0.20, 0.19, 0.42)
				smi.material_override = smat
				smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_vfx_holder.add_child(smi)
				_smoke_pool.append(smi)
			var puff: MeshInstance3D = _smoke_pool[sm_idx]
			var phase := fmod(_anim_clock * 0.75 + float(sm_idx) * 0.37 + float(p_i) * 0.5, 1.0)
			puff.visible = true
			puff.position = s_base + Vector3(sin(_anim_clock * 1.8 + float(sm_idx)) * 0.10, phase * 0.78, cos(_anim_clock * 1.4 + float(sm_idx)) * 0.08)
			var sc_sm := 0.55 + phase * 0.95
			puff.scale = Vector3.ONE * sc_sm
			(puff.material_override as StandardMaterial3D).albedo_color.a = (1.0 - phase) * 0.46
			sm_idx += 1
	for hi_s in range(sm_idx, _smoke_pool.size()):
		_smoke_pool[hi_s].visible = false

	# Keep Ari's feet on the true 3D Rainbow Keep roof deck.
	var c_keep_v := BattleEngine.citadel_center_tile()
	if _ari_3d != null:
		_ari_3d.position = Diorama3DBuilder.tile_center_3d(c_keep_v, c_keep_v, _keep_top_y + 0.01)
		var ari_dir := Vector3(sin(_cam_yaw), 0.0, cos(_cam_yaw))
		if float(battle.ari.get("attack_anim", 0.0)) > 0.0:
			for i in range(battle.projectiles.size() - 1, -1, -1):
				var shot: Dictionary = battle.projectiles[i]
				if shot.origin == battle.ari.pos:
					ari_dir = Diorama3DBuilder.world2d_to_3d(shot.last_pos, 0.0) - _ari_3d.position
					break
		_ari_3d.face_direction(ari_dir, _last_delta)
		_ari_3d.sync_state(_last_delta, false, float(battle.ari.get("attack_anim", 0.0)), 0.0, motion_paused, false)
	elif _ari_sprite != null:
		_face_cast(_ari_sprite, battle.ari)
		_brush_tip = PaperMotion.ari(_ari_sprite, battle.ari, _anim_clock)
		_ari_sprite.position = Diorama3DBuilder.tile_center_3d(c_keep_v, c_keep_v, _keep_top_y - 0.24) + _cam3d.global_basis.z * 0.45

	# Nami 3D actor (when GLB is present)
	if _nami_3d != null:
		var n_ground := Diorama3DBuilder.surface_y_at_world2d(battle.grid_tiles, battle.nami["pos"])
		var n_foot := Diorama3DBuilder.world2d_to_3d(battle.nami["pos"], n_ground)
		if bool(battle.nami["ko"]):
			if _nami_3d.position == Vector3.ZERO:
				_nami_3d.position = n_foot + Vector3.UP * 0.02
			_nami_3d.visible = true
			if _nami_shadow_3d != null:
				_nami_shadow_3d.visible = true
				_nami_shadow_3d.position = _nami_3d.position + Vector3(0.08, 0.04, 0.02)
			_nami_3d.sync_state(_last_delta, false, 0.0, 0.0, motion_paused, false, true)
		else:
			var n_was_hidden := not _nami_3d.visible or _nami_3d.position == Vector3.ZERO
			var n_travel := Vector2(n_foot.x - _nami_3d.position.x, n_foot.z - _nami_3d.position.z)
			var n_moving := (not n_was_hidden) and (n_travel.length_squared() > 0.00001)
			if motion_paused and not n_was_hidden:
				_nami_3d.sync_state(_last_delta, false, float(battle.nami.get("attack_anim", 0.0)), float(battle.nami.get("hit_flash", 0.0)), true, float(battle.nami.get("shield_hp", 0.0)) > 0.0, false)
			else:
				_nami_3d.visible = true
				_nami_3d.position = n_foot + Vector3.UP * 0.02
				if _nami_shadow_3d != null:
					_nami_shadow_3d.visible = true
					_nami_shadow_3d.position = n_foot + Vector3(0.08, 0.06, 0.02)
				var n_atk := float(battle.nami.get("attack_anim", 0.0))
				var n_dir := Vector3.ZERO
				var n_instant := false
				if n_atk > 0.0:
					for eff in battle.effects:
						if eff.kind == "slash" and eff.get("p0") == battle.nami.pos:
							n_dir = Diorama3DBuilder.world2d_to_3d(eff.pos, n_ground) - n_foot
							break
				if n_dir == Vector3.ZERO and n_moving:
					n_dir = Vector3(n_travel.x, 0.0, n_travel.y)
				elif n_dir == Vector3.ZERO and n_was_hidden:
					n_dir = Vector3(sin(_cam_yaw), 0.0, cos(_cam_yaw))
					n_instant = true
				if n_dir != Vector3.ZERO:
					_nami_3d.face_direction(n_dir, _last_delta, n_instant)
				_nami_3d.sync_state(_last_delta, n_moving, n_atk, float(battle.nami.get("hit_flash", 0.0)), motion_paused, float(battle.nami.get("shield_hp", 0.0)) > 0.0, false)

	# Units & Enemies Pool
	var active_keys: Dictionary = {}
	var unit_entries: Array = []
	if _nami_3d == null and not bool(battle.nami["ko"]):
		unit_entries.append(["nami", "nami", battle.nami])
	for s in battle.soldiers:
		if float(s["hp"]) > 0.0:
			var bid_s := String(s.get("barracks_id", "b01_infantry"))
			unit_entries.append(["s_%d" % int(s["uid"]), "unit_" + bid_s.substr(0, 3), s])
	for col_u in battle.collectors:
		var col_active := (not battle.dropped_pigments.is_empty()) or (String(col_u.get("carrying", "")) != "") or (Vector2(col_u["pos"]).distance_to(battle.collector_house_pos) > 18.0)
		if col_active:
			unit_entries.append(["c_%d" % int(col_u["uid"]), "unit_collector", col_u])
	for bld_u in battle.builders:
		var bld_active := (int(bld_u.get("target_wall_idx", -1)) >= 0) or (String(bld_u.get("target_struct_id", "")) != "") or bool(bld_u.get("working", false)) or (float(bld_u.get("build_timer", 0.0)) > 0.0) or (Vector2(bld_u["pos"]).distance_to(battle.CITADEL_POS) > 10.0)
		if bld_active:
			unit_entries.append(["b_%d" % int(bld_u["uid"]), "unit_builder", bld_u])
	for e in battle.enemies:
		if float(e["hp"]) > 0.0:
			var kind := String(e["kind"])
			var ekind := "boss_ink_tyrant" if kind == "mini_boss" else ("unit_b01" if kind == "corrupted_soldier" else kind)
			unit_entries.append(["e_%d" % int(e["uid"]), ekind, e])

	for ue in unit_entries:
		var ukey := String(ue[0])
		var tname := String(ue[1])
		var obj: Dictionary = ue[2]
		active_keys[ukey] = true
		var paper := PaperMotion.FRAMES.has(tname)
		var sp: Sprite3D = _unit_sprites.get(ukey)
		if sp == null:
			var tex: Texture2D = PaperMotion.FRAMES[tname][0] if paper else _get_unit_tex(tname)
			if tex == null:
				continue
			sp = _make_billboard_sprite(tex, 0.0105)
			# Keep combat silhouettes above the paper scenery. Depth sorting among
			# actors still follows their distance to the camera.
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
			sp.no_depth_test = true
			sp.render_priority = 1
			_units_holder.add_child(sp)
			_unit_sprites[ukey] = sp
			_unit_shadows[ukey] = _contact(_units_holder, Vector3.ZERO, 1.25 if tname == "boss_ink_tyrant" else 0.92)
		if motion_paused and sp.visible and sp.position != Vector3.ZERO:
			continue
		var ground := Diorama3DBuilder.surface_y_at_world2d(battle.grid_tiles, obj.pos)
		var foot := Diorama3DBuilder.world2d_to_3d(obj.pos, ground)
		var shade: Sprite3D = _unit_shadows[ukey]
		shade.visible = true
		shade.position = foot + Vector3(0.10, 0.075, 0.025)
		var travel := Vector2(foot.x - sp.position.x, foot.z - sp.position.z)
		var moving := sp.position != Vector3.ZERO and travel.length_squared() > 0.000001
		sp.visible = true
		if paper:
			if moving:
				sp.flip_h = travel.dot(Vector2(cos(_cam_yaw), -sin(_cam_yaw))) < 0.0
			elif sp.position == Vector3.ZERO:
				sp.flip_h = _project(foot).x > _project(Vector3.ZERO).x
			if tname == "nami":
				_face_cast(sp, obj)
			var lift := PaperMotion.actor(sp, tname, obj, moving, battle.wave_elapsed)
			sp.position = foot + Vector3.UP * (lift + 0.05)
		else:
			var phase := float(obj.get("walk_phase", 0.0))
			var frame := 3 if float(obj.get("attack_anim", 0.0)) > 0.03 else (1 if sin(phase) >= 0.0 else 2)
			_apply_sheet_or_single(sp, sp.texture, frame if moving or frame == 3 else 0, float(obj.get("facing_x", 1.0)))
			var hop := absf(sin(phase)) * 0.11 if moving else 0.0
			sp.position = foot + Vector3.UP * (sp.texture.get_height() * sp.pixel_size * 0.44 + hop)
		if float(obj.get("hit_flash", 0.0)) > 0.0:
			sp.modulate = Color(1.42, 0.72, 0.72)
		elif String(obj.get("kind", "")) == "corrupted_soldier":
			sp.modulate = Color(0.20, 0.16, 0.24)
		elif ukey.begins_with("s_"):
			var ci := clampf(float(obj.get("color_integrity", 100.0)) / 100.0, 0.0, 1.0)
			var coat_s := String(obj.get("coat_color", ""))
			if coat_s != "":
				sp.modulate = Color.WHITE.lerp(GameData.get_color_hex(coat_s), 0.28)
			elif ci < 0.99:
				sp.modulate = Color(0.42, 0.42, 0.44).lerp(Color.WHITE, ci)
			else:
				sp.modulate = Color.WHITE
		else:
			sp.modulate = Color.WHITE

	for k in _unit_sprites.keys():
		if not active_keys.has(k):
			_unit_sprites[k].queue_free()
			_unit_shadows[k].queue_free()
			_unit_sprites.erase(k)
			_unit_shadows.erase(k)

	# Dropped pigments 3D spheres
	var di := 0
	for dp in battle.dropped_pigments:
		if di >= _drop_pool.size():
			var dm := MeshInstance3D.new()
			var sph := SphereMesh.new()
			sph.radius = 0.10
			sph.height = 0.20
			dm.mesh = sph
			var dmat := StandardMaterial3D.new()
			dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			dm.material_override = dmat
			_vfx_holder.add_child(dm)
			_drop_pool.append(dm)
		var dmi: MeshInstance3D = _drop_pool[di]
		var dy := Diorama3DBuilder.surface_y_at_world2d(battle.grid_tiles, dp["pos"])
		dmi.visible = true
		dmi.position = Diorama3DBuilder.world2d_to_3d(dp["pos"], dy + 0.12 + sin(_anim_clock * 4.0 + float(di)) * 0.03)
		(dmi.material_override as StandardMaterial3D).albedo_color = GameData.get_color_hex(String(dp["color"]))
		di += 1
	for hi in range(di, _drop_pool.size()):
		_drop_pool[hi].visible = false

	# 3D AoE Zones
	var zi := 0
	for z in battle.zones:
		if zi >= _zone_pool.size():
			var zm := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 1.0
			cyl.bottom_radius = 1.0
			cyl.height = 0.03
			zm.mesh = cyl
			var zmat := StandardMaterial3D.new()
			zmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			zmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			zm.material_override = zmat
			zm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_vfx_holder.add_child(zm)
			_zone_pool.append(zm)
		var zmi: MeshInstance3D = _zone_pool[zi]
		var zy := Diorama3DBuilder.surface_y_at_world2d(battle.grid_tiles, z["pos"])
		var r3d := float(z["radius"]) / 56.0
		zmi.visible = true
		zmi.position = Diorama3DBuilder.world2d_to_3d(z["pos"], zy + 0.03)
		zmi.scale = Vector3(r3d, 1.0, r3d)
		var zc: Color = z["color"]
		zc.a = 0.28
		(zmi.material_override as StandardMaterial3D).albedo_color = zc
		zi += 1
	for hi in range(zi, _zone_pool.size()):
		_zone_pool[hi].visible = false

	# 3D Parabolic Paint Projectiles
	var pi := 0
	for p in battle.projectiles:
		if pi >= _proj_pool.size():
			var pm := MeshInstance3D.new()
			var sph := SphereMesh.new()
			sph.radius = 0.095
			sph.height = 0.19
			pm.mesh = sph
			var pmat := StandardMaterial3D.new()
			pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			pm.material_override = pmat
			_vfx_holder.add_child(pm)
			_proj_pool.append(pm)
		var pmi: MeshInstance3D = _proj_pool[pi]
		var orig: Vector2 = p.get("origin", p["pos"])
		var cur: Vector2 = p["pos"]
		var tot := maxf(16.0, float(p.get("total_dist", 60.0)))
		var frac := clampf(orig.distance_to(cur) / tot, 0.0, 1.0)
		var sl := float(p.get("start_lift", -70.0))
		var start_y := 1.45 if sl < -95.0 else (1.05 if sl < -45.0 else 0.35)
		var arc_y := lerpf(start_y, 0.25, frac) + sin(frac * PI) * (float(p.get("arc_h", 24.0)) * 0.025)
		pmi.visible = true
		pmi.position = Diorama3DBuilder.world2d_to_3d(cur, arc_y)
		(pmi.material_override as StandardMaterial3D).albedo_color = GameData.get_color_hex(String(p["primary"]))
		pi += 1
	for hi in range(pi, _proj_pool.size()):
		_proj_pool[hi].visible = false

	# 3D Ring / Splash / Poof Effects
	var ei := 0
	for fx in battle.effects:
		var k := String(fx["kind"])
		if k != "ring" and k != "splash" and k != "poof":
			continue
		if ei >= _fx_pool.size():
			var em := MeshInstance3D.new()
			var sph := SphereMesh.new()
			sph.radius = 0.20
			sph.height = 0.40
			em.mesh = sph
			var emat := StandardMaterial3D.new()
			emat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			em.material_override = emat
			em.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_vfx_holder.add_child(em)
			_fx_pool.append(em)
		var emi: MeshInstance3D = _fx_pool[ei]
		var max_t := maxf(0.01, float(fx.get("max_timer", 0.25)))
		var ratio := clampf(float(fx["timer"]) / max_t, 0.0, 1.0)
		var prog := 1.0 - ratio
		var fc: Color = fx.get("color", Color.WHITE)
		fc.a = ratio * 0.55
		var fy := Diorama3DBuilder.surface_y_at_world2d(battle.grid_tiles, fx["pos"])
		var sc_fx := (0.6 + prog * 1.4) * (float(fx.get("radius", 18.0)) / 18.0)
		emi.visible = true
		emi.position = Diorama3DBuilder.world2d_to_3d(fx["pos"], fy + 0.25 + (prog * 0.45 if k == "poof" else 0.0))
		emi.scale = Vector3(sc_fx, sc_fx * (0.3 if k == "ring" else 0.8), sc_fx)
		(emi.material_override as StandardMaterial3D).albedo_color = fc
		ei += 1
	for hi in range(ei, _fx_pool.size()):
		_fx_pool[hi].visible = false

func _draw_brush(cv: CanvasItem, pixels: float) -> void:
	if (_ari_3d == null and _ari_sprite == null) or brush_colors.is_empty():
		return
	var tip: Vector2
	var base_origin: Vector2
	var direction: float = 1.0
	if _ari_3d != null:
		tip = _project(_ari_3d.get_weapon_tip_world())
		base_origin = _project(_ari_3d.global_position + Vector3(0.0, 0.65, 0.0))
		direction = -1.0 if (tip.x < base_origin.x) else 1.0
	else:
		tip = _project(_ari_sprite.position) + _brush_tip * pixels
		base_origin = _project(_ari_sprite.position) - Vector2(0, pixels * 0.56)
		direction = -1.0 if _ari_sprite.flip_h else 1.0
	var charge := maxf(0.0, sin(PI * _ink_pulse / 0.58))
	var radius := maxf(2.0, pixels * 0.092) * (1.0 + 0.65 * charge)
	for i in range(mini(2, brush_colors.size())):
		var tone := GameData.get_color_hex(brush_colors[i])
		var center := tip + Vector2(i * radius * 1.45, i * radius * 0.66)
		cv.draw_circle(center, radius + 0.8, UITheme.COL_INK, true, -1, true)
		cv.draw_circle(center, radius, tone, true, -1, true)
		cv.draw_circle(center - Vector2.ONE * radius * 0.28, radius * 0.32, Color.WHITE)
		if charge > 0.0:
			cv.draw_arc(center, radius * (1.5 + 1.5 * charge), 0, TAU, 24, Color(tone, charge), 1.6, true)
	var cast := float(run_state.battle.ari.attack_anim) / 0.28
	if cast > 0.0 and cast < 0.78:
		var points := PackedVector2Array()
		for j in range(9):
			var angle := lerpf(-1.45, 0.58, (1.0 - cast / 0.78) * j / 8.0)
			points.append(base_origin + Vector2(cos(angle) * direction, sin(angle)) * pixels * 0.78)
		cv.draw_polyline(points, Color(GameData.get_color_hex(brush_colors[0]), minf(1.0, cast * 2.5)), 2.5, true)

func _draw_tower_accent(cv: CanvasItem, tp: Dictionary, pixels: float) -> void:
	var recoil := float(tp.get("recoil", 0.0)) / 0.18
	if recoil <= 0.0:
		return
	var raw_node: Variant = _tower_nodes.get(tp.id)
	if not (raw_node is Sprite3D):
		return
	var node: Sprite3D = raw_node as Sprite3D
	if node == null:
		return
	var origin := _project(node.position)
	var h := node.texture.get_height() * node.pixel_size * node.scale.y * pixels
	var color := Color(GameData.get_color_hex(tp.tower.primary_color), sqrt(recoil))
	var progress := 1.0 - recoil
	match tp.tower.tower_id:
		"t05_white":
			var direction := Vector2.from_angle(float(_tower_aim.get(String(tp["id"]), 0.0)) - PI * 0.25)
			var muzzle := origin + Vector2(0.0, -h * 0.35)
			var tip := muzzle + direction * h * (0.28 + progress * 0.24)
			cv.draw_line(muzzle, tip, Color("#fff8e6"), 2.4 * recoil, true)
			cv.draw_line(tip, tip - direction.rotated(0.4) * h * 0.08, Color("#604839"), 1.5, true)
			cv.draw_line(tip, tip - direction.rotated(-0.4) * h * 0.08, Color("#604839"), 1.5, true)
		"t02_yellow":
			for side in [-1, 1]:
				var angle := 0.0 if side == 1 else PI
				cv.draw_arc(origin, h * (0.23 + progress * 0.27), angle - 0.55, angle + 0.55, 10, color, 2.0, true)
		"t03_sky_blue", "t04_black":
			for i in range(-1, 2):
				var drop := origin + Vector2(i * 0.21 * progress, -0.39 - (0.25 - abs(i) * 0.07) * sin(progress * PI)) * h
				cv.draw_circle(drop, h * 0.061 * recoil + 0.6, color, true, -1, true)
		"t12_prism", "t12b_mini_prism":
			for i in range(5):
				var dir := Vector2.from_angle(TAU * i / 5.0 + progress * 0.4)
				var start := origin + h * (0.20 + 0.24 * progress) * dir
				cv.draw_line(start, start + dir * h * 0.13, Color.from_hsv(i / 5.0, 0.76, 1.0, recoil), 2.0, true)

func _draw_hud_overlay(cv: CanvasItem) -> void:
	if run_state == null:
		return
	var battle := run_state.battle
	var font: Font = UITheme.get_body_font()
	var z := _effective_zoom()

	var pixels := size.y / _cam3d.size
	_draw_brush(cv, pixels)

	# Subtle hover highlight on ground tile
	if _hover_tile.x >= 0 and _hover_tile.y >= 0 and not _panning and _dragging_plot_id == "":
		var hy := Diorama3DBuilder.terrain_surface_y(battle.grid_tiles, _hover_tile.x, _hover_tile.y) + 0.02
		var gh_v := BattleEngine.grid_half()
		var hx0 := float(_hover_tile.x) - gh_v
		var hz0 := float(_hover_tile.y) - gh_v
		var pts := PackedVector2Array([
			_project(Diorama3DBuilder.visual_position(Vector3(hx0, hy, hz0))),
			_project(Diorama3DBuilder.visual_position(Vector3(hx0 + 1.0, hy, hz0))),
			_project(Diorama3DBuilder.visual_position(Vector3(hx0 + 1.0, hy, hz0 + 1.0))),
			_project(Diorama3DBuilder.visual_position(Vector3(hx0, hy, hz0 + 1.0))),
		])
		if pts[0].x >= 0.0 and pts[1].x >= 0.0 and pts[2].x >= 0.0 and pts[3].x >= 0.0:
			var h_fill := Color(0.98, 0.90, 0.58, 0.18)
			var h_line := Color(0.22, 0.16, 0.11, 0.45)
			var is_outer_tool := active_tool_mode in ["trap", "trap_net", "trap_spike", "trap_oil", "barricade"]
			if is_outer_tool:
				var ok_def := battle.can_place_outer_defense(_hover_tile.x, _hover_tile.y, active_tool_mode)
				h_fill = Color(0.13, 0.77, 0.37, 0.32) if ok_def else Color(0.94, 0.27, 0.27, 0.32)
				h_line = Color("#16a34a") if ok_def else Color("#dc2626")
			elif active_tool_mode == "hard_color":
				var ok_hc := battle.can_hard_color_tile(_hover_tile.x, _hover_tile.y, run_state.difficulty == "HARD")
				h_fill = Color(0.05, 0.65, 0.91, 0.32) if ok_hc else Color(0.94, 0.27, 0.27, 0.32)
				h_line = Color("#0284c7") if ok_hc else Color("#dc2626")
			elif active_tool_mode == "rally" or active_tool_mode == "rally_type":
				var ok_r := battle.is_tile_colored_for_rally(_hover_tile.x, _hover_tile.y) and battle.is_tile_walkable(_hover_tile.x, _hover_tile.y, false)
				h_fill = Color(0.13, 0.77, 0.37, 0.30) if ok_r else Color(0.94, 0.27, 0.27, 0.30)
				h_line = Color("#16a34a") if ok_r else Color("#dc2626")
			cv.draw_colored_polygon(pts, h_fill)
			pts.append(pts[0])
			cv.draw_polyline(pts, h_line, 2.0 if active_tool_mode != "" else 1.6, true)
			# Ghost preview for 4 outer tools (shows REPLACE badge when tile already has trap/barricade)
			if is_outer_tool:
				var g_ctr := _project(Diorama3DBuilder.tile_center_3d(_hover_tile.x, _hover_tile.y, hy + 0.08))
				var ok_g := battle.can_place_outer_defense(_hover_tile.x, _hover_tile.y, active_tool_mode)
				if g_ctr.x >= 0.0:
					if ok_g:
						var has_existing := false
						for tr_e in battle.outer_traps:
							if int(tr_e["gx"]) == _hover_tile.x and int(tr_e["gy"]) == _hover_tile.y:
								has_existing = true
								break
						if not has_existing:
							for bar_e in battle.outer_barricades:
								if int(bar_e["gx"]) == _hover_tile.x and int(bar_e["gy"]) == _hover_tile.y:
									has_existing = true
									break
						var gcol := GameData.get_color_hex(active_tool_color)
						gcol.a = 0.72
						if active_tool_mode == "trap_net":
							var nr := 11.0 * z
							for gi in [-0.6, 0.0, 0.6]:
								cv.draw_line(g_ctr + Vector2(-nr, nr * gi), g_ctr + Vector2(nr, nr * gi), gcol, 1.8)
								cv.draw_line(g_ctr + Vector2(nr * gi, -nr), g_ctr + Vector2(nr * gi, nr), gcol, 1.8)
						elif active_tool_mode == "trap_oil":
							cv.draw_circle(g_ctr, 10.0 * z, Color(0.18, 0.14, 0.10, 0.55))
							cv.draw_arc(g_ctr, 10.0 * z, 0.0, TAU, 14, gcol, 2.0)
						elif active_tool_mode == "barricade":
							for px_off in [-8.0, 0.0, 8.0]:
								cv.draw_rect(Rect2(g_ctr + Vector2(px_off * z - 2.5 * z, -11.0 * z), Vector2(5.0 * z, 15.0 * z)), gcol, true)
							cv.draw_rect(Rect2(g_ctr + Vector2(-10.0 * z, -5.0 * z), Vector2(20.0 * z, 4.0 * z)), gcol, true)
						else:
							var gs := 10.0 * z
							for sp_dir in [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]:
								var perp := Vector2(-sp_dir.y, sp_dir.x) * (3.0 * z)
								var tri_g := PackedVector2Array([g_ctr + sp_dir * gs, g_ctr + perp, g_ctr - perp])
								cv.draw_colored_polygon(tri_g, gcol)
						if has_existing:
							Fortress25DRenderer._draw_tag_pill(cv, font, g_ctr + Vector2(0, -18.0 * z), "REPLACE", Color("#d97706"), 8)
					else:
						var xs := 7.0 * z
						cv.draw_line(g_ctr + Vector2(-xs, -xs), g_ctr + Vector2(xs, xs), Color("#dc2626"), 2.4)
						cv.draw_line(g_ctr + Vector2(xs, -xs), g_ctr + Vector2(-xs, xs), Color("#dc2626"), 2.4)

	# Outer Defenses: Distinct Art for Net Trap, Spike Trap, Oil/Fire Trap & Barricades
	for tr in battle.outer_traps:
		var t_sc := _project(Diorama3DBuilder.world2d_to_3d(tr["pos"], Diorama3DBuilder.surface_y_at_world2d(battle.grid_tiles, tr["pos"]) + 0.08))
		if t_sc.x >= 0.0:
			var tcol := GameData.get_color_hex(String(tr.get("color", "red")))
			var tkind := String(tr.get("kind", "trap_spike"))
			var t_fl := clampf(float(tr.get("flash", 0.0)) / 0.35, 0.0, 1.0)
			if tkind == "trap_net":
				var nr := (12.0 + t_fl * 3.0) * z
				var net_pts := PackedVector2Array([t_sc + Vector2(0, -nr * 0.7), t_sc + Vector2(nr, 0), t_sc + Vector2(0, nr * 0.7), t_sc + Vector2(-nr, 0)])
				cv.draw_colored_polygon(net_pts, Color(tcol.r, tcol.g, tcol.b, 0.22 + t_fl * 0.28))
				for ni in [-0.5, 0.0, 0.5]:
					cv.draw_line(t_sc + Vector2(-nr * (1.0 - absf(ni)), nr * 0.7 * ni), t_sc + Vector2(nr * (1.0 - absf(ni)), nr * 0.7 * ni), tcol.darkened(0.20), 1.6)
					cv.draw_line(t_sc + Vector2(nr * ni, -nr * 0.7 * (1.0 - absf(ni))), t_sc + Vector2(nr * ni, nr * 0.7 * (1.0 - absf(ni))), tcol.darkened(0.20), 1.6)
				for stk in net_pts:
					cv.draw_circle(stk, 2.8 * z, Color("#8f6239"))
					cv.draw_arc(stk, 2.8 * z, 0.0, TAU, 8, UITheme.COL_INK, 1.2)
			elif tkind == "trap_oil":
				var orad := (12.0 + t_fl * 4.0) * z
				cv.draw_circle(t_sc, orad * 0.85, Color(0.16, 0.12, 0.09, 0.86))
				cv.draw_arc(t_sc, orad * 0.85, 0.0, TAU, 16, Color("#f97316") if t_fl > 0.15 else tcol, 2.0)
				var bub := Vector2(sin(_anim_clock * 3.0 + float(tr["uid"])) * 4.0 * z, cos(_anim_clock * 2.5 + float(tr["uid"])) * 2.5 * z)
				cv.draw_circle(t_sc + bub, 2.2 * z, Color("#fb923c"))
				cv.draw_circle(t_sc - bub * 0.8, 1.6 * z, Color("#fde047"))
			else:
				var rs := (10.0 + t_fl * 4.0) * z
				var plate_pts := PackedVector2Array([t_sc + Vector2(0, -rs * 0.65), t_sc + Vector2(rs * 0.95, 0), t_sc + Vector2(0, rs * 0.65), t_sc + Vector2(-rs * 0.95, 0)])
				cv.draw_colored_polygon(plate_pts, Color("#292524") if t_fl < 0.2 else tcol.lightened(0.4))
				plate_pts.append(plate_pts[0])
				cv.draw_polyline(plate_pts, UITheme.COL_INK, 1.5, true)
				for sp_dir in [Vector2(-0.55, -0.7), Vector2(0.55, -0.7), Vector2(-0.55, 0.45), Vector2(0.55, 0.45)]:
					var base_p := t_sc + Vector2(sp_dir.x * rs * 0.7, sp_dir.y * rs * 0.35)
					var tip_p := base_p + Vector2(0.0, -(7.5 + t_fl * 4.0) * z)
					var tri_s := PackedVector2Array([tip_p, base_p + Vector2(-3.0 * z, 2.0 * z), base_p + Vector2(3.0 * z, 2.0 * z)])
					cv.draw_colored_polygon(tri_s, tcol.lightened(t_fl * 0.45))
					tri_s.append(tri_s[0])
					cv.draw_polyline(tri_s, UITheme.COL_INK, 1.1, true)
			var th_r := clampf(float(tr["hp"]) / maxf(1.0, float(tr["max_hp"])), 0.0, 1.0)
			if th_r < 0.99:
				cv.draw_rect(Rect2(t_sc + Vector2(-10.0 * z, -16.0 * z), Vector2(20.0 * z, 3.0)), Color("#1c1917"), true)
				cv.draw_rect(Rect2(t_sc + Vector2(-10.0 * z, -16.0 * z), Vector2(20.0 * z * th_r, 3.0)), tcol, true)
	for bar in battle.outer_barricades:
		var b_sc := _project(Diorama3DBuilder.world2d_to_3d(bar["pos"], Diorama3DBuilder.surface_y_at_world2d(battle.grid_tiles, bar["pos"]) + 0.14))
		if b_sc.x >= 0.0:
			var bcol := GameData.get_color_hex(String(bar.get("color", "sky_blue")))
			var b_fl := clampf(float(bar.get("hit_flash", 0.0)) / 0.18, 0.0, 1.0)
			var fill_c := bcol.darkened(0.08).lerp(Color.WHITE, b_fl * 0.65)
			# Drop shadow
			cv.draw_rect(Rect2(b_sc + Vector2(-10.0 * z, 2.0 * z), Vector2(22.0 * z, 5.0 * z)), Color(0.08, 0.06, 0.05, 0.30), true)
			# 3 vertical palisade posts
			for px_off in [-8.0, 0.0, 8.0]:
				var post_r := Rect2(b_sc + Vector2(px_off * z - 3.0 * z, -12.0 * z), Vector2(6.0 * z, 16.0 * z))
				cv.draw_rect(post_r, fill_c, true)
				cv.draw_rect(post_r, UITheme.COL_INK, false, 1.4)
			# Horizontal crossbeam
			var beam_r := Rect2(b_sc + Vector2(-11.0 * z, -6.0 * z), Vector2(22.0 * z, 4.5 * z))
			cv.draw_rect(beam_r, fill_c.darkened(0.15), true)
			cv.draw_rect(beam_r, UITheme.COL_INK, false, 1.4)
			var bh_r := clampf(float(bar["hp"]) / maxf(1.0, float(bar["max_hp"])), 0.0, 1.0)
			if bh_r < 0.99:
				cv.draw_rect(Rect2(b_sc + Vector2(-11.0 * z, -17.0 * z), Vector2(22.0 * z, 3.0)), Color("#1c1917"), true)
				cv.draw_rect(Rect2(b_sc + Vector2(-11.0 * z, -17.0 * z), Vector2(22.0 * z * bh_r, 3.0)), Color("#facc15"), true)

	# Active Tool Mode instructional pill banner
	if active_tool_mode != "":
		var cname := GameData.get_color_name(active_tool_color)
		var b_msg := ""
		var b_col := Color("#1e293b")
		if active_tool_mode == "trap":
			var eff_s := "18 DPS + 30% Slow" if active_tool_color == "red" else ("60% Slow + 8 DPS" if active_tool_color == "sky_blue" else "12 DPS + 20% Shred + Fire")
			b_msg = "TRAP (%s -2): %s · Click green tile (ESC cancel)" % [cname, eff_s]
			b_col = Color("#b45309")
		elif active_tool_mode == "barricade":
			b_msg = "WALL (%s -3): 180 HP Blocks Ground · Click green tile (ESC cancel)" % cname
			b_col = Color("#0369a1")
		elif active_tool_mode == "hard_color":
			b_msg = "COLOR TILE (%s): Lock plot vs normal drain · Click tile (ESC cancel)" % cname
			b_col = Color("#be185d")
		elif active_tool_mode == "rally":
			b_msg = "RALLY FLAG: Click a colored ground tile (ESC cancel)"
			b_col = Color("#15803d")
		if b_msg != "":
			var bmw := font.get_string_size(b_msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 16.0
			var br_ban := Rect2(10.0, 76.0, bmw, 22.0)
			cv.draw_rect(Rect2(br_ban.position + Vector2(1.5, 2.0), br_ban.size), UITheme.COL_SHADOW, true)
			cv.draw_rect(br_ban, b_col, true)
			cv.draw_rect(br_ban, UITheme.COL_INK, false, 1.6)
			cv.draw_string(font, br_ban.position + Vector2(8.0, 14.5), b_msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#fffef9"))

	# Directional Swarm Warnings during PREP
	if run_state.phase == "PREP" and not battle.upcoming_wave_dirs.is_empty():
		var pulse_a := 0.55 + 0.45 * sin(_anim_clock * 5.0)
		var c_w := BattleEngine.citadel_center_tile()
		var max_e := BattleEngine.GRID_N - 1
		var dir_tiles := {"N": Vector2i(c_w, 0), "S": Vector2i(c_w, max_e), "W": Vector2i(0, c_w), "E": Vector2i(max_e, c_w)}
		for d_str in battle.upcoming_wave_dirs:
			var dt: Vector2i = dir_tiles.get(String(d_str), Vector2i(c_w, 0))
			var ds := _project(Diorama3DBuilder.tile_center_3d(dt.x, dt.y, 0.55))
			var cs := _project(Diorama3DBuilder.tile_center_3d(c_w, c_w, 0.55))
			if ds.x >= 0.0 and cs.x >= 0.0:
				var ind := (cs - ds).normalized()
				var tip := ds + ind * (14.0 * z)
				var perp := Vector2(-ind.y, ind.x) * (8.0 * z)
				var tri := PackedVector2Array([tip, ds - ind * (6.0 * z) + perp, ds - ind * (6.0 * z) - perp])
				cv.draw_colored_polygon(tri, Color(0.88, 0.11, 0.28, pulse_a))
				tri.append(tri[0])
				cv.draw_polyline(tri, Color(1, 1, 1, pulse_a), 1.6, true)
				Fortress25DRenderer._draw_tag_pill(cv, font, ds + Vector2(0, -14.0 * z), "W%d %s" % [run_state.wave, String(d_str)], Color("#be123c"), 8)
		if run_state.wave >= 30:
			Fortress25DRenderer._draw_tag_pill(cv, font, Vector2(size.x * 0.5, 58.0), "ALL SIDES — FINAL BEAST TIDE!", Color("#be123c"), 10)
		elif battle.is_grand_tide_wave:
			Fortress25DRenderer._draw_tag_pill(cv, font, Vector2(size.x * 0.5, 58.0), "GRAND BEAST TIDE!", Color("#be123c"), 10)

	# Rally Flags & Guard Radius Rings
	if battle.nami_rally_custom or selected_nami:
		var nrp := battle.nami_rally_pos if battle.nami_rally_custom else Vector2(battle.nami["home_pos"])
		var nsc := _project(Diorama3DBuilder.world2d_to_3d(nrp, Diorama3DBuilder.surface_y_at_world2d(battle.grid_tiles, nrp) + 0.10))
		if nsc.x >= 0.0:
			if selected_nami:
				cv.draw_arc(nsc, 58.0 * z, 0.0, TAU, 24, Color(0.96, 0.25, 0.37, 0.65), 2.0)
			cv.draw_line(nsc, nsc + Vector2(0, -20.0 * z), UITheme.COL_INK, 2.2)
			cv.draw_colored_polygon(PackedVector2Array([nsc + Vector2(0, -20.0 * z), nsc + Vector2(12.0 * z, -15.0 * z), nsc + Vector2(0, -10.0 * z)]), Color("#f43f5e"))
	for bp_r in battle.barracks_plots:
		if Dictionary(bp_r["barracks"]).is_empty():
			continue
		var rpid := String(bp_r["id"])
		var show_rf := bool(bp_r.get("rally_custom", false)) or (selected_plot_id == rpid)
		if show_rf:
			var rpos := Vector2(bp_r["rally_pos"]) if bool(bp_r.get("rally_custom", false)) else Vector2(bp_r["pos"])
			var rsc := _project(Diorama3DBuilder.world2d_to_3d(rpos, Diorama3DBuilder.surface_y_at_world2d(battle.grid_tiles, rpos) + 0.10))
			if rsc.x >= 0.0:
				if selected_plot_id == rpid:
					cv.draw_arc(rsc, 58.0 * z, 0.0, TAU, 24, Color(0.13, 0.77, 0.37, 0.60), 2.0)
				if bool(bp_r.get("rally_custom", false)):
					cv.draw_line(rsc, rsc + Vector2(0, -20.0 * z), UITheme.COL_INK, 2.2)
					cv.draw_colored_polygon(PackedVector2Array([rsc + Vector2(0, -20.0 * z), rsc + Vector2(12.0 * z, -15.0 * z), rsc + Vector2(0, -10.0 * z)]), Color("#22c55e"))

	# Soldier Veterancy Stars & Color Integrity thin bar
	for s_hud in battle.soldiers:
		if float(s_hud["hp"]) <= 0.0:
			continue
		var ssp: Sprite3D = _unit_sprites.get("s_%d" % int(s_hud["uid"]))
		if ssp == null:
			continue
		var sh_top := _project(ssp.position) + Vector2(0.0, -22.0 * z)
		if sh_top.x < 0.0:
			continue
		var vstar := int(s_hud.get("vet_star", 0))
		if vstar > 0:
			var st_txt := "★".repeat(vstar)
			var stw := font.get_string_size(st_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			cv.draw_string(font, sh_top + Vector2(-stw * 0.5, 0.0), st_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#facc15"))
		var sci := float(s_hud.get("color_integrity", 100.0))
		if sci < 95.0:
			var ciw := 18.0 * z
			cv.draw_rect(Rect2(sh_top + Vector2(-ciw * 0.5, 2.0), Vector2(ciw, 2.5)), Color("#1c1917"), true)
			cv.draw_rect(Rect2(sh_top + Vector2(-ciw * 0.5, 2.0), Vector2(ciw * clampf(sci / 100.0, 0.0, 1.0), 2.5)), Color("#38bdf8").lerp(Color("#6b7280"), 1.0 - sci / 100.0), true)

	# Wall Breach / Active Builder Repair Progress Indicators (wall HP bars removed per user request)
	for wi in range(battle.walls.size()):
		var w: Dictionary = battle.walls[wi]
		var breached := bool(w["breached"])
		var in_prog := bool(w.get("repair_in_progress", false))
		var rpct := float(w.get("repair_pct", 1.0))
		var m_sc := _project(Diorama3DBuilder.tile_center_3d(int(w["gx"]), int(w["gy"]), 1.15))
		if m_sc.x < 0.0:
			continue
		if in_prog:
			var pct_s := "%d%%" % int(round(rpct * 100.0))
			Fortress25DRenderer._draw_tag_pill(cv, font, m_sc + Vector2(0.0, -9.0), pct_s, Color("#d97706"), 8)
			var rbw := 28.0 * z
			cv.draw_rect(Rect2(m_sc - Vector2(rbw * 0.5, 2.0), Vector2(rbw, 4.0)), Color("#1c1917"), true)
			cv.draw_rect(Rect2(m_sc - Vector2(rbw * 0.5, 2.0), Vector2(rbw * clampf(rpct, 0.0, 1.0), 4.0)), Color("#facc15"), true)
		elif breached:
			var btxt := "LOCKED!" if battle.is_wall_breach_locked(wi) else "BREACH!"
			var bcol := Color("#e11d48") if battle.is_wall_breach_locked(wi) else Color("#f97316")
			Fortress25DRenderer._draw_tag_pill(cv, font, m_sc, btxt, bcol, 8)

	# Tower Plot badges & highlights
	var placement := _placement_kind()
	for tp in battle.tower_plots:
		var pid := String(tp["id"])
		var tw: Dictionary = tp["tower"]
		var is_sel := (pid == selected_plot_id or pid == _hover_plot_id)
		var sc := _project(Diorama3DBuilder.world2d_to_3d(tp["pos"], 1.12))
		if sc.x < 0.0:
			continue
		if tw.is_empty():
			if (is_sel and placement.is_empty()) or placement == "tower":
				cv.draw_arc(sc, 14.0 * z, 0.0, TAU, 16, Color("#eab308") if is_sel else UITheme.COL_INK, 2.0)
				Fortress25DRenderer._draw_tag_pill(cv, font, sc + Vector2(0, -14.0), pid, UITheme.COL_INK, 8)
		else:
			_draw_tower_accent(cv, tp, pixels)
			var star := int(tw.get("star", 1))
			var extra := ""
			if int(tw.get("resonance_stacks", 0)) > 0:
				extra += " R%d" % int(tw["resonance_stacks"])
			if star > 1 or extra != "" or is_sel:
				var top_sc := _project(Diorama3DBuilder.world2d_to_3d(tp["pos"], 2.05))
				Fortress25DRenderer._draw_stars_badge(cv, font, top_sc, star, extra, 9)
			var t_hp := float(tw.get("hp", 140.0))
			var t_max := maxf(1.0, float(tw.get("max_hp", 140.0)))
			if bool(tw.get("repair_in_progress", false)):
				var t_rpct := float(tw.get("repair_pct", 0.0))
				var tr_sc := _project(Diorama3DBuilder.world2d_to_3d(tp["pos"], 1.92))
				if tr_sc.x >= 0.0:
					Fortress25DRenderer._draw_tag_pill(cv, font, tr_sc + Vector2(0.0, -9.0), "%d%%" % int(round(t_rpct * 100.0)), Color("#d97706"), 8)
					var tbw_r := 26.0 * z
					cv.draw_rect(Rect2(tr_sc - Vector2(tbw_r * 0.5, 2.0), Vector2(tbw_r, 3.5)), Color("#1c1917"), true)
					cv.draw_rect(Rect2(tr_sc - Vector2(tbw_r * 0.5, 2.0), Vector2(tbw_r * clampf(t_rpct, 0.0, 1.0), 3.5)), Color("#facc15"), true)
			elif t_hp < t_max - 0.5:
				var th_sc := _project(Diorama3DBuilder.world2d_to_3d(tp["pos"], 1.92))
				if th_sc.x >= 0.0:
					var tbw := 24.0 * z
					cv.draw_rect(Rect2(th_sc - Vector2(tbw * 0.5, 2.0), Vector2(tbw, 3.5)), Color("#1c1917"), true)
					cv.draw_rect(Rect2(th_sc - Vector2(tbw * 0.5, 2.0), Vector2(tbw * clampf(t_hp / t_max, 0.0, 1.0), 3.5)), Color("#f97316"), true)
			var can_show_merge := (placement == "tower" or (_dragging_plot_id != "" and _dragging_plot_id != pid)) and run_state.phase == "PREP"
			if can_show_merge:
				var prev_b := drag_bench_idx
				var prev_drag := _dragging_plot_id
				var merge_src := {}
				if prev_drag != "" and prev_drag != pid:
					var sp_m := battle.get_tower_plot(prev_drag)
					if not sp_m.is_empty() and not sp_m["tower"].is_empty():
						merge_src = sp_m["tower"]
				elif prev_b >= 0 and prev_b < run_state.bench.size():
					var bcard: Dictionary = run_state.bench[prev_b]
					if String(bcard["kind"]) == "tower":
						var btdef: Dictionary = GameData.TOWERS.get(String(bcard["id"]), {})
						merge_src = {"tower_id": bcard["id"], "primary_color": btdef.get("color", "red"), "star": 1, "secondary_color": "", "resonance_stacks": 0, "fusion_track": "NONE", "prism_catalyst": ""}
				if not merge_src.is_empty():
					var mp := TowerMergeEngine.preview_merge(merge_src, tw, run_state.unlocked_towers)
					if bool(mp.get("valid", false)):
						var mcol := Color("#22c55e") if pid == _hover_plot_id else Color("#f59e0b")
						cv.draw_arc(sc, 20.0 * z, 0.0, TAU, 18, mcol, 2.8)
						Fortress25DRenderer._draw_tag_pill(cv, font, sc + Vector2(0.0, 14.0), "MERGE", mcol.darkened(0.25), 8)

	for bp in battle.barracks_plots:
		var bid := String(bp["id"])
		var bd: Dictionary = bp["barracks"]
		var is_sel := (bid == selected_plot_id or bid == _hover_plot_id)
		var sc := _project(Diorama3DBuilder.world2d_to_3d(bp["pos"], 0.06))
		if sc.x < 0.0:
			continue
		if bd.is_empty():
			if (is_sel and placement.is_empty()) or placement == "barracks":
				cv.draw_arc(sc, 13.0 * z, 0.0, TAU, 14, Color("#eab308") if is_sel else UITheme.COL_INK, 1.8)
				Fortress25DRenderer._draw_tag_pill(cv, font, sc + Vector2(0, -14.0), bid, UITheme.COL_INK, 8)
		else:
			if int(bd.get("star", 0)) >= 1 or is_sel:
				Fortress25DRenderer._draw_stars_badge(cv, font, sc + Vector2(0, -34.0 * z), int(bd["star"]), "", 8)
			var b_hp := float(bd.get("hp", 150.0))
			var b_max := maxf(1.0, float(bd.get("max_hp", 150.0)))
			if bool(bd.get("repair_in_progress", false)):
				var b_rpct := float(bd.get("repair_pct", 0.0))
				var br_sc := sc + Vector2(0.0, -28.0 * z)
				Fortress25DRenderer._draw_tag_pill(cv, font, br_sc + Vector2(0.0, -9.0), "%d%%" % int(round(b_rpct * 100.0)), Color("#d97706"), 8)
				var bbw_r := 26.0 * z
				cv.draw_rect(Rect2(br_sc - Vector2(bbw_r * 0.5, 2.0), Vector2(bbw_r, 3.5)), Color("#1c1917"), true)
				cv.draw_rect(Rect2(br_sc - Vector2(bbw_r * 0.5, 2.0), Vector2(bbw_r * clampf(b_rpct, 0.0, 1.0), 3.5)), Color("#facc15"), true)
			elif b_hp < b_max - 0.5:
				var bh_sc := sc + Vector2(0.0, -28.0 * z)
				var bbw := 24.0 * z
				cv.draw_rect(Rect2(bh_sc - Vector2(bbw * 0.5, 2.0), Vector2(bbw, 3.5)), Color("#1c1917"), true)
				cv.draw_rect(Rect2(bh_sc - Vector2(bbw * 0.5, 2.0), Vector2(bbw * clampf(b_hp / b_max, 0.0, 1.0), 3.5)), Color("#f97316"), true)
			if placement == "barracks" and run_state.phase == "PREP" and drag_bench_idx >= 0 and drag_bench_idx < run_state.bench.size():
				var bc: Dictionary = run_state.bench[drag_bench_idx]
				if String(bc["id"]) == String(bd.get("barracks_id", "")) and int(bd.get("star", 0)) < 3:
					var bcol := Color("#22c55e") if bid == _hover_plot_id else Color("#f59e0b")
					cv.draw_arc(sc, 16.0 * z, 0.0, TAU, 16, bcol, 2.5)
					Fortress25DRenderer._draw_tag_pill(cv, font, sc + Vector2(0.0, 12.0), "★UP", bcol.darkened(0.25), 8)

	# Enemy HP bars + freeze ring + stolen color orb
	for e in battle.enemies:
		if float(e["hp"]) <= 0.0:
			continue
		var gy_s := Diorama3DBuilder.surface_y_at_world2d(battle.grid_tiles, e["pos"])
		var fly_y := 0.55 if bool(e.get("flying", false)) else 0.0
		var ep := _project(Diorama3DBuilder.world2d_to_3d(e["pos"], gy_s + fly_y))
		var actor: Sprite3D = _unit_sprites.get("e_%d" % int(e.uid))
		if actor != null:
			ep = _project(actor.position) + Vector2.UP * pixels * (actor.offset.y + actor.region_rect.size.y * 0.46) * actor.pixel_size
		if ep.x < 0.0:
			continue
		var ehp := float(e["hp"])
		var emhp := maxf(1.0, float(e["max_hp"]))
		if ehp < emhp - 0.5:
			var ebw := 24.0 * z
			cv.draw_rect(Rect2(ep - Vector2(ebw * 0.5, 4.0), Vector2(ebw, 3.5)), Color("#1c1917"), true)
			cv.draw_rect(Rect2(ep - Vector2(ebw * 0.5, 4.0), Vector2(ebw * clampf(ehp / emhp, 0.0, 1.0), 3.5)), Color("#ef4444"), true)
		if String(e.get("stolen_color", "")) != "":
			var oc := GameData.get_color_hex(String(e["stolen_color"]))
			cv.draw_circle(ep + Vector2(12, -2), 5.5, oc)
			cv.draw_arc(ep + Vector2(12, -2), 5.5, 0.0, TAU, 10, UITheme.COL_INK, 1.5)
		if float(e.get("freeze_timer", 0.0)) > 0.0:
			cv.draw_arc(ep + Vector2(0, pixels * 0.55), 14.0 * z, 0.0, TAU, 12, Color("#0d9488"), 2.0)
		if float(e.get("root_timer", 0.0)) > 0.0 or float(e.get("grounded_timer", 0.0)) > 0.0:
			cv.draw_arc(ep + Vector2(0, pixels * 0.45), 13.0 * z, 0.0, TAU, 10, Color("#fde047"), 2.0)

	# Airborne beams, slashes & floating damage/ink numbers
	for fx in battle.effects:
		var k := String(fx["kind"])
		var max_t := maxf(0.01, float(fx.get("max_timer", 0.25)))
		var ratio := clampf(float(fx["timer"]) / max_t, 0.0, 1.0)
		var prog := 1.0 - ratio
		var fc: Color = fx.get("color", Color.WHITE)
		if k == "beam":
			var p0 := _project(Diorama3DBuilder.world2d_to_3d(fx["p0"], 0.75))
			var p1 := _project(Diorama3DBuilder.world2d_to_3d(fx["p1"], 0.45))
			if p0.x >= 0.0 and p1.x >= 0.0:
				cv.draw_line(p0, p1, Color(fc.r, fc.g, fc.b, ratio), 3.0 * z)
		elif k == "slash":
			var sp_s := _project(Diorama3DBuilder.world2d_to_3d(fx["pos"], 0.40))
			var p0_s := _project(Diorama3DBuilder.world2d_to_3d(fx.get("p0", fx["pos"]), 0.40))
			if sp_s.x >= 0.0:
				var ang := (sp_s - p0_s).angle()
				cv.draw_arc(sp_s, 16.0 * z, ang - 1.1, ang + 1.1, 12, Color(fc.r, fc.g, fc.b, ratio), 3.6 * z)
		elif k == "ink_drop":
			var idp := _project(Diorama3DBuilder.world2d_to_3d(fx["pos"], 0.45 + prog * 0.75))
			if idp.x >= 0.0:
				var dtype := String(fx.get("drop_type", "black"))
				var q_txt := "+%d" % int(fx.get("qty", 1))
				if dtype == "black" or dtype == "both":
					cv.draw_circle(idp + Vector2(-6, 0), 5.0, Color(0.10, 0.09, 0.08, ratio))
				if dtype == "white" or dtype == "both":
					var wc := idp + (Vector2(5, 0) if dtype == "both" else Vector2(-6, 0))
					cv.draw_circle(wc, 5.0, Color(0.99, 0.98, 0.94, ratio))
					cv.draw_arc(wc, 5.0, 0.0, TAU, 10, Color(0.08, 0.06, 0.05, ratio), 1.4)
				cv.draw_string(font, idp + Vector2(10, 4), q_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.12, 0.10, 0.08, ratio))
		elif k == "dmg_num":
			var dn := _project(Diorama3DBuilder.world2d_to_3d(fx["pos"], 0.55 + prog * 0.85))
			if dn.x >= 0.0:
				var txt := String(fx.get("text", ""))
				cv.draw_string(font, dn + Vector2(1, 1), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.08, 0.06, 0.05, ratio))
				cv.draw_string(font, dn, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(fc.r, fc.g, fc.b, ratio))

	# Dragging merge line & tooltip
	if _dragging_plot_id != "":
		var src_tp := battle.get_tower_plot(_dragging_plot_id)
		if not src_tp.is_empty():
			var sp := _project(Diorama3DBuilder.world2d_to_3d(src_tp["pos"], 1.35))
			if sp.x >= 0.0:
				cv.draw_line(sp, _mouse_pos, Color("#eab308"), 3.0)

	var active_preview := _get_merge_preview_for(_hover_plot_id) if _hover_plot_id != "" else {}
	if not active_preview.is_empty():
		var tip_pos := _mouse_pos + Vector2(14, -48)
		tip_pos.x = clampf(tip_pos.x, 8.0, maxf(8.0, size.x - 240.0))
		tip_pos.y = clampf(tip_pos.y, 8.0, maxf(8.0, size.y - 68.0))
		var tip_r := Rect2(tip_pos, Vector2(230, 56))
		cv.draw_rect(Rect2(tip_r.position + Vector2(2, 3), tip_r.size), UITheme.COL_SHADOW, true)
		cv.draw_rect(tip_r, UITheme.COL_CARD, true)
		cv.draw_rect(tip_r, Color("#16a34a") if bool(active_preview.get("valid", false)) else Color("#e11d48"), false, 2.2)
		cv.draw_string(font, tip_pos + Vector2(8, 18), String(active_preview.get("title", active_preview.get("reason", ""))), HORIZONTAL_ALIGNMENT_LEFT, 214, 11, UITheme.COL_INK)
		cv.draw_string(font, tip_pos + Vector2(8, 36), String(active_preview.get("desc", "")), HORIZONTAL_ALIGNMENT_LEFT, 214, 9, UITheme.COL_INK_SOFT)

	# Corner 3D Diorama Camera Controls
	_rot_btn_rect = Rect2(size.x - 150, 14, 44, 26)
	_zoom_out_rect = Rect2(size.x - 102, 14, 26, 26)
	_zoom_in_rect = Rect2(size.x - 72, 14, 26, 26)
	_reset_btn_rect = Rect2(size.x - 42, 14, 30, 26)
	for btn_info in [[_rot_btn_rect, "90°"], [_zoom_out_rect, "-"], [_zoom_in_rect, "+"], [_reset_btn_rect, "0"]]:
		var r: Rect2 = btn_info[0]
		cv.draw_rect(Rect2(r.position + Vector2(1.5, 2.0), r.size), UITheme.COL_SHADOW, true)
		cv.draw_rect(r, UITheme.COL_CARD, true)
		cv.draw_rect(r, UITheme.COL_INK, false, 1.8)
		var label := String(btn_info[1])
		var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		cv.draw_string(font, r.get_center() + Vector2(-tw * 0.5, 4), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UITheme.COL_INK)

	# Compact Page Color Restoration pill below camera controls
	var color_ratio := battle.get_restored_color_ratio()
	var lock_ratio := battle.get_hard_colored_ratio()
	var pill_r := Rect2(size.x - 166, 46, 154, 22)
	cv.draw_rect(Rect2(pill_r.position + Vector2(1.5, 2.0), pill_r.size), UITheme.COL_SHADOW, true)
	cv.draw_rect(pill_r, UITheme.COL_CARD, true)
	cv.draw_rect(pill_r, UITheme.COL_INK, false, 1.6)
	var bar_w := clampf(color_ratio, 0.0, 1.0) * (pill_r.size.x - 6.0)
	if bar_w > 0.5:
		var bar_r := Rect2(pill_r.position.x + 3.0, pill_r.position.y + pill_r.size.y - 5.0, bar_w, 3.0)
		cv.draw_rect(bar_r, Color("#65a30d").lerp(Color("#0ea5e9"), color_ratio), true)
	var lbar_w := clampf(lock_ratio, 0.0, 1.0) * (pill_r.size.x - 6.0)
	if lbar_w > 0.5:
		var lbar_r := Rect2(pill_r.position.x + 3.0, pill_r.position.y + pill_r.size.y - 5.0, lbar_w, 3.0)
		cv.draw_rect(lbar_r, Color("#facc15"), true)
	var pct_txt := "Color: %d%% (Lock %d%%)" % [int(round(color_ratio * 100.0)), int(round(lock_ratio * 100.0))]
	var ptw := font.get_string_size(pct_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	cv.draw_string(font, Vector2(pill_r.get_center().x - ptw * 0.5, pill_r.position.y + 13.5), pct_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UITheme.COL_INK)

func _placement_kind() -> String:
	if drag_blueprint_kind != "":
		return drag_blueprint_kind
	if drag_bench_idx >= 0 and drag_bench_idx < run_state.bench.size():
		return run_state.bench[drag_bench_idx].kind
	return "tower" if not _dragging_plot_id.is_empty() else ""

func _hit_plot(spos: Vector2) -> String:
	if run_state == null or _cam3d == null:
		return ""
	# Projected wall and courtyard sockets overlap at oblique angles. Pick the
	# closest visible anchor instead of letting the first tower consume the hit.
	var placement := _placement_kind()
	var closest := ""
	var distance := maxf(22.0, 25.0 * _effective_zoom()) if placement != "" else (22.0 * _effective_zoom())
	if placement != "barracks":
		for tp in run_state.battle.tower_plots:
			var base := _project(Diorama3DBuilder.world2d_to_3d(tp.pos, 1.12))
			var d := base.distance_to(spos)
			if placement != "" and tp.tower.is_empty():
				d = minf(d, (base + Vector2(0.0, -12.0)).distance_to(spos))
			if not tp.tower.is_empty():
				var top := _project(Diorama3DBuilder.world2d_to_3d(tp.pos, 1.55))
				d = minf(d, top.distance_to(spos))
			if d < distance:
				distance = d
				closest = tp.id
	if placement != "tower":
		for bp in run_state.battle.barracks_plots:
			var base := _project(Diorama3DBuilder.world2d_to_3d(bp.pos, 0.06))
			var d := base.distance_to(spos)
			if placement != "" and bp.barracks.is_empty():
				d = minf(d, (base + Vector2(0.0, -12.0)).distance_to(spos))
			if d < distance:
				distance = d
				closest = bp.id
	return closest

func _wall_idx_for_tile(gx: int, gy: int) -> int:
	if gy == 5 and gx >= 5 and gx < 9: return 0
	if gx == 9 and gy >= 5 and gy < 9: return 1
	if gy == 9 and gx > 5 and gx <= 9: return 2
	return 3

func _hit_wall(spos: Vector2) -> int:
	if run_state == null or _cam3d == null:
		return -1
	var z := _effective_zoom()
	var best_wi := -1
	var best_d := 24.0 * z
	for wi in range(run_state.battle.walls.size()):
		var w: Dictionary = run_state.battle.walls[wi]
		var wc := _project(Diorama3DBuilder.tile_center_3d(int(w["gx"]), int(w["gy"]), 0.45))
		if wc.x >= 0.0:
			var d := wc.distance_to(spos)
			if d <= best_d:
				best_d = d
				best_wi = wi
	return best_wi

func _build_inspect_info(spos: Vector2) -> Dictionary:
	if run_state == null or _cam3d == null:
		return {}
	var z := _effective_zoom()
	var pid := _hit_plot(spos)
	if pid != "":
		var tp := run_state.battle.get_tower_plot(pid)
		if not tp.is_empty():
			var tw: Dictionary = tp["tower"]
			if tw.is_empty():
				return {"icon": "res://assets_zine/env/plot_socket_tower.png", "title": "Tower Bastion %s (%s)" % [pid, String(tp.get("layer", "L3"))], "meta": "Empty Wall Socket", "desc": "Drag or click a Tower card from Bench to deploy here."}
			var tid := String(tw["tower_id"])
			var tdef: Dictionary = GameData.TOWERS.get(tid, {})
			var tid_tex := "t12_prism" if tid == "t12b_mini_prism" else tid
			var sec_s := " + %s" % GameData.get_color_name(String(tw["secondary_color"])) if String(tw.get("secondary_color", "")) != "" else ""
			return {
				"icon": "res://assets_zine/towers/%s.png" % tid_tex,
				"title": "%s ★%d" % [String(tdef.get("name", tid)), int(tw.get("star", 1))],
				"meta": "%s%s · DMG %d · CD %.2fs" % [GameData.get_color_name(String(tw["primary_color"])), sec_s, int(tdef.get("dmg", 0)), float(tdef.get("cd", 1.0))],
				"desc": String(tdef.get("desc", "")),
				"rarity": String(tdef.get("tier", "C")),
			}
		var bp := run_state.battle.get_barracks_plot(pid)
		if not bp.is_empty():
			var bd: Dictionary = bp["barracks"]
			if bd.is_empty():
				return {"icon": "res://assets_zine/env/plot_socket_barracks.png", "title": "Courtyard Plot %s" % pid, "meta": "Empty Barracks Socket", "desc": "Deploy any Barracks card from Bench here."}
			var bid := String(bd["barracks_id"])
			var bdef: Dictionary = GameData.BARRACKS.get(bid, {})
			return {
				"icon": "res://assets_zine/barracks/%s.png" % bid,
				"title": "%s ★%d" % [String(bdef.get("name", bid)), int(bd.get("star", 0))],
				"meta": "Units: %d · Skills: %d" % [int(bdef.get("unit_counts", [1])[clampi(int(bd.get("star", 0)), 0, 3)]), bd.get("skills", []).size()],
				"desc": String(bdef.get("role", "")),
				"rarity": String(bdef.get("tier", "C")),
			}

	for e in run_state.battle.enemies:
		if float(e["hp"]) <= 0.0:
			continue
		var fly_y := 0.55 if bool(e.get("flying", false)) else 0.0
		var ep := _project(Diorama3DBuilder.world2d_to_3d(e["pos"], 0.35 + fly_y))
		var actor: Sprite3D = _unit_sprites.get("e_%d" % int(e.uid))
		if actor != null:
			ep = _project(actor.position) + Vector2.UP * actor.offset.y * actor.pixel_size * size.y / _cam3d.size
		if ep.x >= 0.0 and ep.distance_to(spos) <= 26.0 * z:
			var kind := String(e["kind"])
			var edef: Dictionary = GameData.ENEMIES.get(kind, {})
			var ekind := "boss_ink_tyrant" if kind == "mini_boss" else kind
			return {
				"icon": "res://assets_zine/units/%s.png" % ekind,
				"title": String(edef.get("name", kind)),
				"meta": "HP %d/%d · Armor %d%% · DMG %d" % [int(e["hp"]), int(e["max_hp"]), int(round(float(e["armor"]) * 100.0)), int(e["dmg"])],
				"desc": String(edef.get("desc", "")),
			}

	var wi := _hit_wall(spos)
	if wi >= 0 and wi < run_state.battle.walls.size():
		var w: Dictionary = run_state.battle.walls[wi]
		return {
			"icon": "res://assets_zine/env/wall_tile_sw_gate.png" if wi == 2 else "res://assets_zine/env/wall_tile_ne.png",
			"title": String(w["name"]),
			"meta": "HP %d/%d · Shield %d" % [int(w["hp"]), int(w["max_hp"]), int(w.get("shield_hp", 0.0))],
			"desc": "Blocks ground enemies. Repair with White ink when no enemy stands inside breach radius.",
		}

	for tr in run_state.battle.outer_traps:
		var t_sc := _project(Diorama3DBuilder.world2d_to_3d(tr["pos"], Diorama3DBuilder.surface_y_at_world2d(run_state.battle.grid_tiles, tr["pos"]) + 0.08))
		if t_sc.x >= 0.0 and t_sc.distance_to(spos) <= 22.0 * z:
			var tc_id := String(tr.get("color", "red"))
			var td := "18 DPS + 30% Slow" if tc_id == "red" else ("60% Slow + 8 DPS" if tc_id == "sky_blue" else "12 DPS + 20% Shred + Ignites grass/forest")
			return {
				"icon": "",
				"title": "%s Ink Spikes Trap" % GameData.get_color_name(tc_id),
				"meta": "HP %d/%d · Outer Trap" % [int(ceil(float(tr["hp"]))), int(tr["max_hp"])],
				"desc": "%s. Wears down 9 HP/s per enemy; does not harm allies." % td,
			}

	for bar in run_state.battle.outer_barricades:
		var b_sc := _project(Diorama3DBuilder.world2d_to_3d(bar["pos"], Diorama3DBuilder.surface_y_at_world2d(run_state.battle.grid_tiles, bar["pos"]) + 0.14))
		if b_sc.x >= 0.0 and b_sc.distance_to(spos) <= 22.0 * z:
			var bc_id := String(bar.get("color", "sky_blue"))
			return {
				"icon": "",
				"title": "%s Choke Barricade" % GameData.get_color_name(bc_id),
				"meta": "HP %d/%d · Outer Wall" % [int(ceil(float(bar["hp"]))), int(bar["max_hp"])],
				"desc": "Blocks ground enemies until smashed. Allied soldiers and Nami walk right through.",
			}

	var gt := _pick_ground_tile(spos)
	if gt.x >= 0:
		var tile: Dictionary = run_state.battle.grid_tiles[gt.y][gt.x]
		var ter := String(tile["terrain"])
		var tinfo: Dictionary = BattleEngine.TERRAIN_INFO.get(ter, {})
		var meta_parts: Array[String] = ["Walkable" if bool(tinfo.get("walkable", true)) else "Blocked (Ground)"]
		if ter == "CITADEL" or ter == "CITADEL_WALL":
			meta_parts.append("Ari & Nami Citadel")
		else:
			var col_v := float(tile.get("color_val", 0.0))
			if col_v >= 0.05:
				meta_parts.append("Color Restored (%d%%)" % int(round(col_v * 100.0)))
			else:
				meta_parts.append("Colorless Sketch")
		var tkey := "%d,%d" % [gt.x, gt.y]
		if run_state.battle.burning_tiles.has(tkey):
			meta_parts.append("Burning!")
		elif bool(tile.get("burned_clear", false)):
			meta_parts.append("Burned Clear")
		return {
			"icon": "",
			"title": "%s (%d, %d)" % [String(tinfo.get("name", ter)), gt.x, gt.y],
			"meta": " · ".join(meta_parts),
			"desc": String(tinfo.get("desc", "")),
		}
	return {}

func _pick_ground_tile(spos: Vector2) -> Vector2i:
	if run_state == null or _cam3d == null:
		return Vector2i(-1, -1)
	var ray_o := _cam3d.project_ray_origin(spos)
	var ray_d := _cam3d.project_ray_normal(spos)
	if absf(ray_d.y) > 0.001:
		var t_hit := -ray_o.y / ray_d.y
		if t_hit > 0.0:
			var hit := Diorama3DBuilder.logical_position(ray_o + ray_d * t_hit)
			var gh_p := BattleEngine.grid_half()
			var gx := int(floor(hit.x + gh_p))
			var gy := int(floor(hit.z + gh_p))
			if gx >= 0 and gx < BattleEngine.GRID_N and gy >= 0 and gy < BattleEngine.GRID_N:
				if String(run_state.battle.grid_tiles[gy][gx]["terrain"]) != "VOID":
					return Vector2i(gx, gy)
	return Vector2i(-1, -1)

func _get_merge_preview_for(plot_id: String) -> Dictionary:
	if run_state == null or plot_id == "":
		return {}
	var dst_tp := run_state.battle.get_tower_plot(plot_id)
	if dst_tp.is_empty() or dst_tp["tower"].is_empty():
		return {}
	if _dragging_plot_id != "" and _dragging_plot_id != plot_id:
		var src_tp := run_state.battle.get_tower_plot(_dragging_plot_id)
		if not src_tp.is_empty() and not src_tp["tower"].is_empty():
			return TowerMergeEngine.preview_merge(src_tp["tower"], dst_tp["tower"], run_state.unlocked_towers)
	if drag_blueprint_kind == "tower" and drag_blueprint_id != "":
		var btdef: Dictionary = GameData.TOWERS.get(drag_blueprint_id, {})
		if not btdef.is_empty():
			var bsrc := {"tower_id": drag_blueprint_id, "primary_color": btdef.get("color", "red"), "star": 1, "secondary_color": "", "resonance_stacks": 0, "fusion_track": "NONE", "prism_catalyst": ""}
			return TowerMergeEngine.preview_merge(bsrc, dst_tp["tower"], run_state.unlocked_towers)
	if drag_bench_idx >= 0 and drag_bench_idx < run_state.bench.size():
		var card: Dictionary = run_state.bench[drag_bench_idx]
		if String(card["kind"]) == "tower":
			var tdef: Dictionary = GameData.TOWERS.get(String(card["id"]), {})
			var src_tw := {"tower_id": card["id"], "primary_color": tdef.get("color", "red"), "star": 1, "secondary_color": "", "resonance_stacks": 0, "fusion_track": "NONE", "prism_catalyst": ""}
			return TowerMergeEngine.preview_merge(src_tw, dst_tp["tower"], run_state.unlocked_towers)
	return {}

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse_pos = event.position
		if _rmb_held and not _panning and event.position.distance_to(_rmb_down_pos) > 8.0:
			_panning = true
			_rmb_tip_pending = false
			_pan_last = event.position
			inspect_tooltip_hide.emit()
		if _orbiting:
			var d_orb: Vector2 = event.position - _pan_last
			_cam_target_yaw -= d_orb.x * 0.009
			_cam_yaw = _cam_target_yaw
			_pan_last = event.position
		elif _panning:
			var delta_p: Vector2 = (event.position - _pan_last) / _effective_zoom()
			var right_2d := Vector2(cos(_cam_yaw), -sin(_cam_yaw))
			cam_center -= right_2d * (delta_p.x * 1.15)
			_pan_last = event.position
		_hover_plot_id = _hit_plot(event.position)
		_hover_tile = Vector2i(-1, -1) if _panning else _pick_ground_tile(event.position)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			cam_zoom = clampf(_effective_zoom() * 1.10, 0.60, 2.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			cam_zoom = clampf(_effective_zoom() * 0.90, 0.60, 2.0)
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			_orbiting = event.pressed
			_pan_last = event.position
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed:
				_rmb_held = true
				_rmb_down_pos = event.position
				_rmb_down_ms = Time.get_ticks_msec()
				_panning = false
				var info := _build_inspect_info(event.position)
				var has_rally_sel := selected_nami or (selected_plot_id != "" and run_state != null and not run_state.battle.get_barracks_plot(selected_plot_id).is_empty() and not Dictionary(run_state.battle.get_barracks_plot(selected_plot_id)["barracks"]).is_empty())
				if has_rally_sel:
					_rmb_tip_pending = true
					_rmb_tip_info = info
					_rmb_tip_gpos = get_global_mouse_position()
				else:
					_rmb_tip_pending = false
					if not info.is_empty():
						inspect_tooltip_show.emit(info, get_global_mouse_position())
			else:
				var elapsed_ms := Time.get_ticks_msec() - _rmb_down_ms
				var drag_d: float = Vector2(event.position).distance_to(_rmb_down_pos)
				_rmb_held = false
				_rmb_tip_pending = false
				if elapsed_ms < 220 and drag_d < 8.0 and not _panning and run_state != null:
					var gt_r := _pick_ground_tile(event.position)
					if gt_r.x >= 0:
						var wpos_r := BattleEngine.tile_center_world(gt_r.x, gt_r.y)
						if selected_nami:
							rally_requested.emit("nami", wpos_r)
						elif selected_plot_id != "":
							var bp_chk := run_state.battle.get_barracks_plot(selected_plot_id)
							if not bp_chk.is_empty() and not Dictionary(bp_chk["barracks"]).is_empty():
								rally_requested.emit(selected_plot_id, wpos_r)
				_panning = false
				inspect_tooltip_hide.emit()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if _rot_btn_rect.has_point(event.position):
					rotate_camera_90(1)
					return
				if _zoom_in_rect.has_point(event.position):
					cam_zoom = clampf(_effective_zoom() * 1.15, 0.60, 2.0)
					return
				if _zoom_out_rect.has_point(event.position):
					cam_zoom = clampf(_effective_zoom() * 0.85, 0.60, 2.0)
					return
				if _reset_btn_rect.has_point(event.position):
					cam_center = BattleEngine.CITADEL_POS
					cam_zoom = 1.0
					_cam_pitch = 0.610
					set_camera_rotation_immediate(0)
					return
				if drag_blueprint_kind != "" and drag_blueprint_id != "":
					var pid_bp := _hit_plot(event.position)
					if pid_bp != "":
						blueprint_dropped_on_plot.emit(drag_blueprint_kind, drag_blueprint_id, pid_bp)
						return
				if drag_bench_idx >= 0:
					var pid_b := _hit_plot(event.position)
					if pid_b != "":
						bench_dropped_on_plot.emit(drag_bench_idx, pid_b)
						return
				if active_tool_mode != "":
					var gt_t := _pick_ground_tile(event.position)
					if gt_t.x >= 0:
						var wpos_t := BattleEngine.tile_center_world(gt_t.x, gt_t.y)
						if active_tool_mode == "rally_type" and rally_barracks_type != "":
							rally_requested.emit("type:" + rally_barracks_type, wpos_t)
						elif active_tool_mode == "rally":
							var target_id := "nami" if selected_nami else selected_plot_id
							if target_id != "":
								rally_requested.emit(target_id, wpos_t)
						else:
							tool_tile_clicked.emit(active_tool_mode, gt_t.x, gt_t.y, wpos_t)
					return
				var pid := _hit_plot(event.position)
				if pid != "":
					if drag_bench_idx >= 0:
						bench_dropped_on_plot.emit(drag_bench_idx, pid)
						return
					var tp := run_state.battle.get_tower_plot(pid)
					if not tp.is_empty() and not tp["tower"].is_empty() and run_state.phase == "PREP":
						_dragging_plot_id = pid
					selected_nami = false
					selected_plot_id = pid
					plot_clicked.emit(pid)
					return
				# Check clicking Nami or a Barracks soldier directly
				if run_state != null and not bool(run_state.battle.nami.get("ko", false)):
					var n_sc := Vector2(-9999.0, -9999.0)
					if _nami_3d != null and _nami_3d.visible:
						n_sc = _project(_nami_3d.position + Vector3(0.0, 0.55, 0.0))
					else:
						var n_sp: Sprite3D = _unit_sprites.get("nami")
						if n_sp != null:
							n_sc = _project(n_sp.position)
					if n_sc.x >= 0.0 and n_sc.distance_to(event.position) <= 24.0 * _effective_zoom():
						selected_nami = true
						selected_plot_id = ""
						nami_selected.emit()
						return
				if run_state != null:
					for s_c in run_state.battle.soldiers:
						if float(s_c["hp"]) <= 0.0:
							continue
						var s_sp: Sprite3D = _unit_sprites.get("s_%d" % int(s_c["uid"]))
						if s_sp != null:
							var s_sc := _project(s_sp.position)
							if s_sc.x >= 0.0 and s_sc.distance_to(event.position) <= 20.0 * _effective_zoom():
								selected_nami = false
								selected_plot_id = String(s_c["plot_id"])
								plot_clicked.emit(selected_plot_id)
								return
				var wi := _hit_wall(event.position)
				if wi >= 0:
					selected_wall_idx = wi
					wall_clicked.emit(wi)
					return
				if selected_plot_id != "" or selected_nami:
					selected_plot_id = ""
					selected_nami = false
					plot_clicked.emit("")
			else:
				if _dragging_plot_id != "":
					var dst := _hit_plot(event.position)
					if dst != "" and dst != _dragging_plot_id:
						plot_drag_merged.emit(_dragging_plot_id, dst)
					_dragging_plot_id = ""
