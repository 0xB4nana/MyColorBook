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
	battle.dropped_pigments.clear()
	view._sync_dynamic_scene()
	_check(view._unit_shadows.size() == view._unit_sprites.size(), "Stale unit shadows")
	var col_key := "c_%d" % int(battle.collectors[0]["uid"])
	_check(not view._unit_sprites.has(col_key), "Idle collector should stay hidden when no pigments dropped")
	battle.dropped_pigments.append({"pos": battle.tile_center_world(6, 7), "color": "B"})
	view._sync_dynamic_scene()
	_check(view._unit_sprites.has(col_key), "Collector should appear when pigments are dropped")
	battle.dropped_pigments.clear()
	view._sync_dynamic_scene()
	_check(not view._unit_sprites.has(col_key), "Collector should hide again once pigments are cleared")

	# Lowest-HP wall display check across 16 walls (including damaged SW Gate 132.8/150 vs full 120 wall)
	battle.walls[0]["hp"] = 80.0
	battle.walls[3]["hp"] = 45.0
	_check(ui._get_active_wall_idx() == 3, "Wall HUD must select lowest-HP wall (3)")
	battle.walls[3]["hp"] = float(battle.walls[3]["max_hp"])
	_check(ui._get_active_wall_idx() == 0, "Wall HUD must switch to next lowest-HP wall (0)")
	battle.walls[0]["hp"] = float(battle.walls[0]["max_hp"])
	battle.walls[1]["hp"] = float(battle.walls[1]["max_hp"])
	view.selected_wall_idx = 1
	battle.walls[10]["hp"] = 132.8
	_check(ui._get_active_wall_idx() == 10, "Damaged SW Gate (132.8/150) must beat full Wall 1 (120/120)")
	battle.walls[10]["hp"] = float(battle.walls[10]["max_hp"])

	# Colors Recipe button blink alert check (in PREP phase)
	ui.run.phase = "PREP"
	battle.wave_active = false
	ui.left_tab = "item"
	ui._refresh_all()
	ui.run.pigments["red"] = 5
	ui.run.pigments["sky_blue"] = 5
	ui.run.recipes.append({"inputs": {"red": 2, "sky_blue": 2}, "out_color": "purple", "out_qty": 3, "rate": 1.0})
	ui._refresh_all()
	_check(ui._btn_recipes_glow.visible, "Colors Recipe glow should blink when a new recipe is added")
	ui._btn_recipes.pressed.emit()
	_check(ui.left_tab == "mix" and not ui._btn_recipes_glow.visible, "Opening Colors Recipe tab should clear blink alert")

	# Mixed Dictionary builder draft + mixing in Colors Recipe must NOT crash _compute_draft_sig
	ui.run.pending_builder_draft = {
		"kind": "mixed",
		"source": "builder",
		"options": [{"kind": "tower", "id": "t01_red"}, {"kind": "barracks", "id": "b01_infantry"}],
	}
	ui._refresh_all()
	_check(ui._draft_overlay.visible, "Mixed builder draft overlay must show without crash")
	ui.run.mix_recipe(0)
	ui._refresh_all()
	_check(ui._draft_overlay.visible and ui.run.recipes.is_empty(), "Mixing recipe during mixed draft must succeed cleanly")

	# Pick Symbol Deck peek button allows Deck dialog on top of Pick Symbol overlay
	ui.run.pending_builder_draft.clear()
	ui.run.pending_symbol_draft = ["sym_tower_c", "s15_key", "s39_blueprint"]
	ui._refresh_all()
	ui._deck_open = true
	ui._rebuild_deck_dialog()
	_check(ui._draft_overlay.visible and ui._deck_dialog.visible, "Deck dialog must open over Pick Symbol overlay")
	ui._deck_open = false
	ui._rebuild_deck_dialog()

	# Verify no Sxx/Bxx/Txx or (C)/(U)/(R) code tags remain in SYMBOLS/RELICS user-facing text
	for sid in GameData.SYMBOLS.keys():
		var s_nm := String(GameData.SYMBOLS[sid]["name"])
		var s_ds := String(GameData.SYMBOLS[sid]["desc"])
		for bad_tok in ["(S", "(C)", "(U)", "(R)", "S37", "S38", "S42", "B02", "B03", "T12"]:
			_check(not s_nm.contains(bad_tok) and not s_ds.contains(bad_tok), "Symbol %s text must not contain %s" % [sid, bad_tok])
	for rid in GameData.RELICS.keys():
		var r_ds := String(GameData.RELICS[rid]["desc"])
		for bad_tok in ["(S", "(C)", "(U)", "(R)", "S38", "S39"]:
			_check(not r_ds.contains(bad_tok), "Relic %s desc must not contain %s" % [rid, bad_tok])

	ui.queue_free()
	await process_frame
	print("Popup UI failures: ", failures)
	quit(1 if failures else 0)
