extends SceneTree

# Run with godot --headless --path godot -s res://tests/popup_ui_test.gd
var failures := 0

func _initialize() -> void:
	_check_ui.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _check_ui() -> void:
	for point in [Vector3(7, 0, 7), Vector3(-7, 0, 6), Vector3(5, 0, -7), Vector3(0, 0, 0)]:
		_check(Diorama3DBuilder.logical_position(Diorama3DBuilder.visual_position(point)).distance_to(point) < 0.03,
			"Curved terrain cursor does not map back to its logical tile")
	var ui: MainUI = load("res://scenes/main.tscn").instantiate()
	root.add_child(ui)
	var run := RunState.new(504)
	run.relics.append("r14")
	ui.run = run
	ui._refresh_all()
	await process_frame
	await process_frame
	var view := ui._battlefield
	var board := ui._reel_board
	var battle := run.battle
	var rng_state := run.rng.state
	for rotation in range(4):
		view.set_camera_rotation_immediate(rotation)
		for zoom in [0.6, 1.0, 1.6]:
			view.cam_zoom = zoom
			view._update_camera_3d()
			for plot in battle.tower_plots + battle.barracks_plots:
				var y := 1.12 if plot.has("tower") else 0.06
				var pos := view._project(Diorama3DBuilder.world2d_to_3d(plot.pos, y))
				_check(view._hit_plot(pos) == plot.id, "Missed %s at zoom %s, rotation %s" % [plot.id, zoom, rotation])
	run.add_card_to_bench("barracks", "b01_infantry")
	view.drag_bench_idx = 0
	var barracks := battle.get_barracks_plot("B2")
	var socket := view._project(Diorama3DBuilder.world2d_to_3d(barracks.pos, 0.06))
	_check(view._hit_plot(socket) == "B2", "Barracks drop redirected onto a wall")
	view.drag_bench_idx = -1
	_check(run.rng.state == rng_state, "Camera changed RNG state")
	ui._on_spin_requested()
	var result := run.last_spin_result.duplicate(true)
	board._process(1.05)
	_check(not board.is_spinning and board.grid_cards == result.grid, "Reel results out of sync")
	_check(view.brush_colors == run.current_ari_colors and board.ari_samples == view.brush_colors, "Swatch mismatch")
	_check(run.last_spin_result == result and run.total_spins == 1, "Presentation changed the spin")
	run.skip_symbol_draft()
	run.start_wave()
	for kind in GameData.ENEMIES:
		battle._spawn_enemy(kind)
	battle.place_tower("P1", "t02_yellow", {})
	var tp := battle.get_tower_plot("P1")
	view._sync_dynamic_scene()
	var base: Vector3 = view._tower_nodes.P1.position
	var idle: Rect2 = view._ari_sprite.region_rect
	tp.recoil = 0.09
	battle.ari.attack_anim = 0.12
	battle.nami.attack_anim = 0.13
	battle._spawn_projectile(battle.ari.pos, battle.enemies[0].uid, 5, 450, "red", "", 0, {"tower_id": "ari"})
	view.set_camera_rotation_immediate(0)
	view._sync_dynamic_scene()
	var facing := view._ari_sprite.flip_h
	view.set_camera_rotation_immediate(2)
	var before := battle.enemies.duplicate(true)
	view._sync_dynamic_scene()
	_check(view._ari_sprite.flip_h != facing, "Ari should face the projected target when rotated")
	view.set_camera_rotation_immediate(3)
	view._sync_dynamic_scene()
	_check(view._tower_nodes.P1.position.is_equal_approx(base), "Tower base moved during recoil")
	_check(view._ari_sprite.region_rect != idle, "Ari did not switch to casting pose")
	_check(view._unit_sprites.nami.region_rect.position.y > 900, "Nami did not switch to action pose")
	_check(before == battle.enemies, "Animation wrote back to the simulation")
	_check(view._unit_sprites.size() >= battle.enemies.size() + 1, "Missing unit sprites")
	battle.enemies.clear()
	battle.place_tower("P2", "t05_white", {})
	battle._spawn_enemy("e02_frog")
	battle.enemies[0]["pos"] = battle.tile_center_world(2, 12)
	view._sync_dynamic_scene()
	var bow: ShaderMaterial = view._tower_nodes.P2.material_override
	var aim_south := float(bow.get_shader_parameter("aim_angle"))
	battle.enemies[0]["pos"] = battle.tile_center_world(12, 2)
	view._sync_dynamic_scene()
	_check(absf(wrapf(float(bow.get_shader_parameter("aim_angle")) - aim_south, -PI, PI)) > 0.25,
		"White bow did not turn toward its target")
	ui._pause_btn.pressed.emit()
	var frame: Rect2 = view._unit_sprites.nami.region_rect
	view._process(0.25)
	_check(view._unit_sprites.nami.region_rect == frame, "Pause changed the pose")
	ui._pause_btn.pressed.emit()
	battle.enemies.clear()
	view._sync_dynamic_scene()
	_check(view._unit_shadows.size() == view._unit_sprites.size(), "Stale unit shadows")
	ui.queue_free()
	await process_frame
	print("Popup UI failures: ", failures)
	quit(1 if failures else 0)
