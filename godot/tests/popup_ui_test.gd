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
	ui.selected_bench_idx = 0
	ui._refresh_all()
	_check(ui._bench_zoom_card != null and ui._bench_zoom_card.visible, "Selecting bench card must show zoomed card preview")
	_check(ui._wr_rep_btn != null and ui._wr_rep_btn.custom_minimum_size.x <= 130.0, "Wall repair button must be compact (<= 130px wide)")
	var esc_bench := InputEventKey.new()
	esc_bench.pressed = true
	esc_bench.keycode = KEY_ESCAPE
	ui._unhandled_input(esc_bench)
	_check(ui.selected_bench_idx == -1 and not ui._bench_zoom_card.visible, "Escape must deselect bench card and hide zoomed preview")
	# Selecting a bench card must clear any active tactical toolbar mode so plot clicks deploy cleanly
	view.active_tool_mode = "hard_color"
	ui._rebuild_bench()
	var first_bench_btn: Button = null
	for ch_b in ui._bench_flow.get_children():
		if ch_b is Button:
			first_bench_btn = ch_b as Button
			break
	_check(first_bench_btn != null, "Bench card button must exist")
	if first_bench_btn != null:
		first_bench_btn.pressed.emit()
		_check(view.active_tool_mode == "" and ui.selected_blueprint_kind == "tower" and ui.selected_blueprint_id != "", "Selecting blueprint card must clear active_tool_mode and select tower blueprint")
		ui._unhandled_input(esc_bench)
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
	if view._ari_3d != null and view._nami_3d != null:
		_check(view._ari_3d._weapon_tip != null, "Ari 3D weapon tip missing")
		_check(view._nami_3d._weapon_tip != null, "Nami 3D weapon tip missing")
		_check(view._ari_3d._anim_player != null and view._ari_3d._anim_player.has_animation(&"attack"), "Ari 3D attack anim missing")
		_check(view._nami_3d._anim_player != null and view._nami_3d._anim_player.has_animation(&"run"), "Nami 3D run anim missing")
		_check(view._nami_3d._anim_player != null and view._nami_3d._anim_player.has_animation(&"attack"), "Nami 3D attack anim missing")
		_check(view._nami_3d._anim_player != null and view._nami_3d._anim_player.has_animation(&"fall"), "Nami 3D fall anim missing")
		tp.recoil = 0.09
		battle.ari.attack_anim = 0.12
		battle.nami.attack_anim = 0.13
		battle._spawn_projectile(battle.ari.pos, battle.enemies[0].uid, 5, 450, "red", "", 0, {"tower_id": "ari"})
		view.set_camera_rotation_immediate(0)
		var before := battle.enemies.duplicate(true)
		view._sync_dynamic_scene()
		view.set_camera_rotation_immediate(2)
		view._sync_dynamic_scene()
		view.set_camera_rotation_immediate(3)
		view._sync_dynamic_scene()
		_check(view._tower_nodes.P1.position.is_equal_approx(base), "Tower base moved during recoil")
		_check(view._ari_3d._current_anim == &"attack", "Ari 3D did not switch to attack animation")
		_check(view._nami_3d._current_anim == &"attack", "Nami 3D did not switch to attack animation")
		battle.nami["ko"] = true
		view._sync_dynamic_scene()
		_check(view._nami_3d.visible and view._nami_3d._current_anim == &"fall", "Nami 3D should remain visible and play fall when KO")
		battle.nami["ko"] = false
		view._sync_dynamic_scene()
		_check(view._nami_3d._current_anim != &"fall", "Nami 3D did not recover from fall on respawn")
		_check(before == battle.enemies, "Animation wrote back to the simulation")
		_check(view._unit_sprites.size() >= battle.enemies.size(), "Missing enemy sprites")
	else:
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
	if view._nami_3d != null:
		var anim_pos := view._nami_3d._anim_player.current_animation_position
		view._process(0.25)
		_check(not view._nami_3d._anim_player.active, "Pause did not freeze Nami 3D AnimationPlayer")
		_check(is_equal_approx(view._nami_3d._anim_player.current_animation_position, anim_pos), "Pause changed Nami 3D pose")
	else:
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

	# Overlay anchor_right must leave CYCLE 1/6 bookmark badge unclipped
	_check(ui._draft_overlay.anchor_right <= 0.40, "Draft overlay must not clip CYCLE bookmark badge")
	_check(ui._deck_dialog.anchor_right <= 0.40, "Deck dialog must not clip CYCLE bookmark badge")

	# Escape closes Deck dialog
	ui._deck_open = true
	ui._rebuild_deck_dialog()
	_check(ui._deck_dialog.visible, "Deck dialog should open before Escape test")
	var esc_ev := InputEventKey.new()
	esc_ev.pressed = true
	esc_ev.keycode = KEY_ESCAPE
	ui._unhandled_input(esc_ev)
	_check(not ui._deck_open and not ui._deck_dialog.visible, "Escape key must close Deck dialog")

	# Dev Feedback modal open -> save redacted report -> Escape close restores pause state
	_check(ui._dev_feedback_btn != null, "Dev feedback BUG button must exist in debug build")
	ui.paused = false
	ui._open_feedback_modal()
	_check(ui._feedback_modal.visible and ui.paused, "Feedback modal must open and pause simulation")
	ui._fb_title_edit.text = "UI Test Feedback"
	ui._fb_expected_edit.text = "Works cleanly"
	ui._fb_notes_edit.text = "qa@example.com sk-testsecret1234567890 C:\\Users\\UiUser\\x.log 192.168.1.79"
	var fb_res := ui._submit_feedback_report("user://test_ui_bug_reports")
	_check(bool(fb_res.get("ok", false)), "Feedback report bundle save must succeed")
	var md_txt := FileAccess.get_file_as_string(String(fb_res["markdown_path"]))
	for secret in ["qa@example.com", "sk-testsecret1234567890", "UiUser", "192.168.1.79"]:
		_check(not md_txt.contains(secret), "Saved UI feedback report must redact %s" % secret)
	_check(not md_txt.contains("]]"), "Saved UI feedback report must not contain ]] double-redaction artifact")
	var fb_dir := String(fb_res["dir"])
	for fn in ["bug_report.md", "bug_report.json", "screenshot.png"]:
		var fp := fb_dir.path_join(fn)
		if FileAccess.file_exists(fp):
			DirAccess.remove_absolute(fp)
	DirAccess.remove_absolute(fb_dir)
	var fb_base_abs := ProjectSettings.globalize_path("user://test_ui_bug_reports")
	if DirAccess.dir_exists_absolute(fb_base_abs):
		DirAccess.remove_absolute(fb_base_abs)
	ui._unhandled_input(esc_ev)
	_check(not ui._feedback_modal.visible and not ui.paused, "Escape key must close Feedback modal and restore pause state")

	# Unaffordable vs affordable SHOP offers
	ui.run.pending_symbol_draft.clear()
	ui.run.pending_builder_draft.clear()
	ui.run.pending_relic_draft.clear()
	ui.run.phase = "SHOP"
	ui.run.pigments["black"] = 3
	ui.run.pigments["white"] = 3
	ui.run.shop_offers = [
		{"kind": "removal", "cost_black": 2, "cost_white": 2, "bought": false},
		{"kind": "removal", "cost_black": 9, "cost_white": 9, "bought": false},
	]
	ui._refresh_all()
	var shop_btns: Array[Button] = []
	for ch in ui._draft_body.get_children():
		if ch is Button and (ch as Button).text == "":
			shop_btns.append(ch as Button)
	_check(shop_btns.size() == 2, "Shop must render 2 offer buttons")
	if shop_btns.size() == 2:
		_check(not shop_btns[0].disabled, "Affordable shop offer must be enabled")
		_check(shop_btns[1].disabled, "Unaffordable shop offer must be disabled")

	# In-battlefield Start/Repair dock & 4-Tab Full-Width Bench Dock check
	_check(ui._battle_action_dock != null and ui._battle_action_dock.get_parent() == ui._battlefield, "Start/Repair action dock must live inside _battlefield")
	_check(ui._wave_cta_btn.get_parent() == ui._battle_action_dock and ui._wall_repair_box.get_parent() == ui._battle_action_dock, "Start Wave and Repair box must be inside _battle_action_dock")
	_check(ui._bench_tab_btns.size() == 4, "Bench must have 4 tabs (Tower, Nhà, Builder, Lính)")
	(ui._bench_tab_btns["builder"] as Button).emit_signal("pressed")
	_check(ui.bench_tab == "builder" and ui._bench_flow.find_child("BuilderTool_trap_net", true, false) != null, "Builder tab must show trap_net tool")
	_check(ui._bench_flow.find_child("BuilderTool_trap_oil", true, false) != null, "Builder tab must show trap_oil tool")
	ui.run.battle.place_barracks("B1", "b01_infantry", {"red": 3, "orange": 1})
	ui.run.pigments["red"] = 5
	(ui._bench_tab_btns["army"] as Button).emit_signal("pressed")
	_check(ui.bench_tab == "army" and ui._bench_flow.find_child("RecruitBtn_b01_infantry", true, false) != null, "Army tab must show Recruit button for built barracks")
	_check(ui._bench_flow.find_child("RallyTypeBtn_b01_infantry", true, false) != null, "Army tab must show Rally button for built barracks")
	(ui._bench_tab_btns["tower"] as Button).emit_signal("pressed")
	_check(ui.bench_tab == "tower", "Switching back to Tower tab must succeed")

	# Pre-game Configuration Overlay check (open -> pick large_21 -> Start Game -> restore classic_15)
	ui._open_config_overlay(false)
	_check(ui._config_overlay != null and ui._config_overlay.visible, "Pre-game config overlay must become visible")
	_check(ui._cfg_map_btns.has("large_21") and ui._cfg_map_btns.has("classic_15"), "Config overlay must show classic_15 and large_21 buttons")
	(ui._cfg_map_btns["large_21"] as Button).emit_signal("pressed")
	_check(ui._cfg_map == "large_21", "Clicking large_21 must select large_21 preset")
	ui._start_configured_run("large_21", "NORMAL", 888)
	_check(not ui._config_overlay.visible and ui.run.map_preset == "large_21" and BattleEngine.GRID_N == 21 and ui.run.battle.walls.size() == 24, "Starting configured large_21 run must close overlay and load 21x21 map with 24 walls")
	ui._restart_run(504, "res://logs", false, "classic_15", "NORMAL")
	_check(ui.run.map_preset == "classic_15" and BattleEngine.GRID_N == 15 and ui.run.battle.walls.size() == 16, "Switching back to classic_15 must restore 15x15 map cleanly")

	# GAME_OVER and VICTORY overlays + _restart_run()
	ui.run.phase = "GAME_OVER"
	ui._refresh_all()
	_check(ui._draft_overlay.visible, "GAME_OVER must display end-of-run overlay")
	ui.run.phase = "VICTORY"
	ui._refresh_all()
	_check(ui._draft_overlay.visible, "VICTORY must display end-of-run overlay")
	ui._restart_run(504)
	_check(ui.run.wave == 1 and ui.run.phase == "PREP" and not ui._draft_overlay.visible, "_restart_run must reset to Wave 1 PREP")

	# Always-visible Replay HUD button & PlaytestLogger lifecycle (start -> defeat closes -> replay starts new log -> mid-run replay closes with RESTARTED)
	_check(ui._replay_btn != null and ui._replay_btn.visible, "HUD Replay button must exist and be visible")
	var test_log_dir := "user://test_replay_logs"
	var log_a := ui.run.start_logging(test_log_dir, "playtest")
	_check(ui.run.logger.enabled and log_a != "" and FileAccess.file_exists(log_a), "Starting playgame log must create active JSONL file")
	ui.run.phase = "COMBAT"
	ui.run.city_hp = 1
	ui.run.battle.city_dmg_accum = 1
	ui.run.step(0.01)
	_check(ui.run.phase == "GAME_OVER" and not ui.run.logger.enabled, "Defeat must close playtest logger automatically")
	var txt_a := FileAccess.get_file_as_string(log_a)
	_check(txt_a.contains("run_start") and txt_a.contains("GAME_OVER_HP"), "Defeat log must contain run_start and GAME_OVER_HP")
	ui._restart_run(0, test_log_dir, true)
	var log_b := ui.run.logger.file_path
	_check(ui.run.phase == "PREP" and ui.run.wave == 1 and ui.run.logger.enabled, "Replay after defeat must reset run and start a new active log")
	_check(log_b != log_a and FileAccess.file_exists(log_b), "Replay log must be a distinct new file")
	_check(FileAccess.get_file_as_string(log_b).contains("run_start"), "Replay log must start with run_start")
	ui._restart_run(0, test_log_dir, true)
	var log_c := ui.run.logger.file_path
	_check(log_c != log_b and ui.run.logger.enabled, "Mid-run Replay must rotate to a third distinct log file")
	_check(FileAccess.get_file_as_string(log_b).contains("RESTARTED"), "Interrupted run log must record RESTARTED outcome")
	_check(FileAccess.get_file_as_string(log_c).contains("run_start"), "New mid-run Replay log must contain run_start")
	ui.run.stop_logging("TEST_DONE")
	var log_dir_abs := ProjectSettings.globalize_path(test_log_dir)
	for fn in [log_a, log_b, log_c, log_dir_abs.path_join("latest_path.txt")]:
		if FileAccess.file_exists(fn):
			DirAccess.remove_absolute(fn)
	if DirAccess.dir_exists_absolute(log_dir_abs):
		DirAccess.remove_absolute(log_dir_abs)

	ui.queue_free()
	await process_frame
	print("Popup UI failures: ", failures)
	quit(1 if failures else 0)
