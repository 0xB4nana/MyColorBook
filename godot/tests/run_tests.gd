extends SceneTree

var _failures: Array[String] = []

func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append("ASSERT FAILED: " + msg)
		push_error("ASSERT FAILED: " + msg)

func _init() -> void:
	_test_1_starter_deck_black_white_and_over_20()
	_test_2_painter_recipes_and_mixing_r11()
	_test_3_researcher_blueprint_unlock_and_r25()
	_test_4_builder_tiered_tower_symbols_and_pair_weights()
	_test_5_lbal_combos_and_telescope_r24()
	_test_6_tower_merge_engine_exhaustive()
	_test_7_barracks_star_up_and_skill_roll()
	_test_8_twelve_color_combat_effects()
	_test_9_breach_lock_ari_nami_theft_and_collector()
	_test_10_tax_debt_shop_and_wave30_victory()
	_test_11_color_economy_playtest_logger()
	_test_12_unified_build_plan_and_cycle2_researcher()
	_test_13_16_walls_tower_bonus_and_builders()
	_test_14_dev_feedback_collector()

	if _failures.is_empty():
		print("ALL_TESTS_PASSED (14 suites)")
		quit(0)
	else:
		print("TESTS_FAILED: %d" % _failures.size())
		for f in _failures:
			print(" - " + f)
		quit(1)

func _test_1_starter_deck_black_white_and_over_20() -> void:
	var run := RunState.new(101)
	_assert_true(run.deck.size() == 9, "Starter deck must have 9 cards (7 core + 2 Common Tower Symbols)")
	var tc := 0
	for c in run.deck:
		if String(c["id"]) == "sym_tower_c":
			tc += 1
	_assert_true(tc == 2, "Starter deck must have 2 generic sym_tower_c cards")
	_assert_true(int(run.pigments["black"]) == 4 and int(run.pigments["white"]) == 4, "Starter Black/White must be 4/4")

	# Verify S04 Black & S05 White pay +1 Black / +1 White
	var se := SlotEngine.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 22
	var g: Array = []
	g.resize(SlotEngine.GRID_SIZE)
	g[0] = SlotEngine.make_card(1, "s04_black")
	g[1] = SlotEngine.make_card(3, "s01_red")
	g[5] = SlotEngine.make_card(2, "s05_white")
	var ev := se.evaluate_grid(g, [g[0], g[1], g[2]], [], {"pigments": run.pigments, "unlocked_towers": run.unlocked_towers, "unlocked_barracks": run.unlocked_barracks, "discovered_colors": run.discovered_colors}, rng)
	_assert_true(int(ev["pigments_gained"].get("black", 0)) == 1, "S04 Black Swatch must pay +1 Black")
	_assert_true(int(ev["pigments_gained"].get("white", 0)) == 1, "S05 White Swatch must pay +1 White")
	_assert_true(float(ev["wave_buffs"]["black_shred"]) > 0.0, "S04 adjacent to Red must grant black_shred buff")
	_assert_true(float(ev["wave_buffs"]["wall_shield_pct"]) > 0.0, "S05 adjacent to Red must grant wall_shield_pct buff")

	# >20 deck draws exactly 20
	for i in range(18):
		run.deck.append(SlotEngine.make_card(500 + i, "s01_red"))
	var drawn := se.draw_grid(run.deck, [], {}, rng)
	var occ := 0
	for cell in drawn:
		if cell != null:
			occ += 1
	_assert_true(occ == 20, "Deck > 20 must draw exactly 20 cards")

func _test_2_painter_recipes_and_mixing_r11() -> void:
	var se := SlotEngine.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	var g: Array = []
	g.resize(SlotEngine.GRID_SIZE)
	g[0] = SlotEngine.make_card(1, "s09_brown")
	g[1] = SlotEngine.make_card(2, "s10_turquoise")
	g[2] = SlotEngine.make_card(3, "s11_magenta")
	g[6] = SlotEngine.make_card(4, "s13_painter")
	g[7] = SlotEngine.make_card(5, "s22_lamp")
	g[8] = SlotEngine.make_card(6, "s35_wand")

	var dropped_prism := false
	for _t in range(40):
		var ev := se.evaluate_grid(g, [], ["r03"], {"pigments": {"red": 2, "yellow": 2, "sky_blue": 2}}, rng)
		for rec in ev["recipes_dropped"]:
			if String(rec["out_color"]) == "prism":
				_assert_true(String(rec.get("fourth_color", "")) != "", "Prism recipe must fix a 4th Common/UnCommon color")
				dropped_prism = true
				break
		if dropped_prism:
			break
	_assert_true(dropped_prism, "Painter adjacent to Brown+Turquoise+Magenta should be able to drop Prism recipe")

	# Mixing & R11 50% refund on fail
	var run := RunState.new(44)
	run.relics.append("r11")
	run.pigments["orange"] = 2
	run.pigments["purple"] = 2
	run.recipes.append({"out_color": "magenta", "inputs": {"orange": 2, "purple": 2}, "out_qty": 2, "rate": 0.0, "tier": "R"})
	var mres := run.mix_recipe(0)
	_assert_true(bool(mres["ok"]) and not bool(mres["success"]), "0% test recipe should fail")
	_assert_true(int(run.pigments["orange"]) == 1 and int(run.pigments["purple"]) == 1, "R11 must refund 50% inputs on failed mix")
	_assert_true(is_equal_approx(run.mix_pity_bonus, 0.15), "R11 must grant +15% pity bonus on fail")

func _test_3_researcher_blueprint_unlock_and_r25() -> void:
	var run := RunState.new(55)
	run.discovered_colors["orange"] = true
	run.deck = [SlotEngine.make_card(1, "s38_researcher"), SlotEngine.make_card(2, "s39_blueprint")]
	run.relics.append("r25")
	run.relics.append("r24")
	run.pigments["black"] = 20
	run.pigments["white"] = 20
	# Use R24 Telescope so Researcher & Blueprint are guaranteed adjacent on both spins
	run.activate_telescope()
	run.do_spin()
	run.skip_symbol_draft()
	run.telescope_used_cycle = false
	run.activate_telescope()
	run.do_spin()
	_assert_true(bool(run.unlocked_towers.get("t06_orange", false)), "Researcher + Blueprint 3/3 must unlock T06 Orange when Orange discovered")
	_assert_true(run.bench.size() >= 1 and String(run.bench[0]["id"]) == "t06_orange", "R25 must place 1 free unlocked card into Bench")

func _test_4_builder_tiered_tower_symbols_and_pair_weights() -> void:
	var w_cc := GameData.get_builder_pair_weights(["C", "C"], false)
	_assert_true(float(w_cc["C"]) == 100.0 and float(w_cc["U"]) == 0.0, "C+C pair must yield 100% Common")
	var w_uc := GameData.get_builder_pair_weights(["U", "C"], false)
	_assert_true(float(w_uc["U"]) == 25.0 and float(w_uc["C"]) == 75.0, "U+C pair must yield 75% C / 25% U")
	var w_rc := GameData.get_builder_pair_weights(["R", "C"], false)
	_assert_true(float(w_rc["R"]) == 12.0, "R+C pair must yield 12% Rare")
	var w_pc := GameData.get_builder_pair_weights(["RAINBOW", "C"], false)
	_assert_true(float(w_pc["RAINBOW"]) == 8.0, "Rainbow+C pair must yield 8% Rainbow")

	var se := SlotEngine.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 66
	var g: Array = []
	g.resize(SlotEngine.GRID_SIZE)
	g[0] = SlotEngine.make_card(1, "s37_builder")
	g[1] = SlotEngine.make_card(2, "sym_tower_c")
	var ev1 := se.evaluate_grid(g, [], [], {"unlocked_towers": {"t01_red": true, "t02_yellow": true, "t03_sky_blue": true, "t04_black": true, "t05_white": true}}, rng)
	_assert_true(ev1["builder_tower_drafts"].is_empty(), "Builder with only 1 adjacent Tower Symbol must NOT trigger without R26")

	g[5] = SlotEngine.make_card(3, "sym_tower_c")
	var ev2 := se.evaluate_grid(g, [], [], {"unlocked_towers": {"t01_red": true, "t02_yellow": true, "t03_sky_blue": true, "t04_black": true, "t05_white": true}}, rng)
	_assert_true(ev2["builder_tower_drafts"].size() == 1 and ev2["builder_tower_drafts"][0].size() == 3, "Builder with >=2 adjacent Tower Symbols must open 1-of-3 draft")
	_assert_true(ev2["builder_building_drafts"].size() == 1 and ev2["builder_building_drafts"][0].size() == 3, "Unified builder_building_drafts must contain 3 cards")

	# Mixed 50/50 Tower/Barracks when Barracks are unlocked
	var seen_tower_opt := false
	var seen_bar_opt := false
	for sd in range(100, 125):
		rng.seed = sd
		var mix_opts := SlotEngine.roll_builder_building_draft(["C", "U"], {"t01_red": true, "t02_yellow": true, "t06_orange": true}, {"b01_infantry": true, "b02_archery": true}, false, rng)
		for mo in mix_opts:
			var md: Dictionary = mo
			if String(md["kind"]) == "tower":
				seen_tower_opt = true
			elif String(md["kind"]) == "barracks":
				seen_bar_opt = true
	_assert_true(seen_tower_opt and seen_bar_opt, "Builder with unlocked Towers & Barracks must mix both 50/50 across drafts")

func _test_5_lbal_combos_and_telescope_r24() -> void:
	var se := SlotEngine.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var g: Array = []
	g.resize(SlotEngine.GRID_SIZE)
	# Seed + Bucket -> Flower, Goldfish + Bubble, Cat + Milk, S06 Orange x2 Red
	g[0] = SlotEngine.make_card(1, "s20_seed")
	g[1] = SlotEngine.make_card(2, "s24_bucket")
	g[2] = SlotEngine.make_card(3, "s01_red")
	g[3] = SlotEngine.make_card(4, "s06_orange")
	g[5] = SlotEngine.make_card(5, "s42_cat")
	g[6] = SlotEngine.make_card(6, "s31_milk")
	g[10] = SlotEngine.make_card(7, "s30_goldfish")
	g[11] = SlotEngine.make_card(8, "tok_bubble", {"color_tag": "red"})
	# Distant blank paper at 19 with R24 Telescope
	g[19] = SlotEngine.make_card(9, "s41_blank_paper")

	var ev := se.evaluate_grid(g, [], ["r24"], {"pigments": {"red": 0, "yellow": 0, "sky_blue": 0}, "telescope_active": true}, rng)
	_assert_true(String(g[0]["id"]) == "tok_flower", "Seed + Bucket must transform immediately into tok_flower")
	_assert_true(int(g[5]["permanent_bonus"]) == 1, "Cat drinking Milk must gain +1 permanent_bonus")
	_assert_true(ev["destroyed_uids"].has(6) and ev["destroyed_uids"].has(8), "Milk and Bubble must be consumed")
	_assert_true(int(ev["cell_outputs"][2]["mult"]) >= 2, "Orange Swatch must double adjacent Red Swatch")
	_assert_true(bool(ev["wave_buffs"]["thief_slow"]), "Goldfish eating Bubble must apply thief_slow wave buff")

	# Verify R24 Telescope allows corner-to-corner Painter recipe (0, 4, 19)
	var g2: Array = []
	g2.resize(SlotEngine.GRID_SIZE)
	g2[0] = SlotEngine.make_card(11, "s13_painter")
	g2[4] = SlotEngine.make_card(12, "s01_red")
	g2[19] = SlotEngine.make_card(13, "s02_yellow")
	var ev_no_t := se.evaluate_grid(g2, [], ["r24"], {"telescope_active": false}, rng)
	_assert_true(not bool(ev_no_t["painter_attempted"]), "Distant Painter must NOT see corner swatches without Telescope")
	var ev_t := se.evaluate_grid(g2, [], ["r24"], {"telescope_active": true}, rng)
	_assert_true(bool(ev_t["painter_attempted"]), "R24 Telescope must make all 20 grid cells adjacent")

func _test_6_tower_merge_engine_exhaustive() -> void:
	var unlocked := {"t01_red": true, "t02_yellow": true, "t06_orange": true, "t07_green": true, "t08_purple": true, "t09_brown": true, "t10_turquoise": true, "t11_magenta": true, "t12_prism": true}
	var rng := RandomNumberGenerator.new()
	rng.seed = 88

	# 1. Official evolution Red + Yellow -> Orange
	var t_red := {"tower_id": "t01_red", "primary_color": "red", "star": 1, "secondary_color": "", "resonance_stacks": 0, "fusion_track": "NONE", "prism_catalyst": "", "invested_colors": {"red": 2}}
	var t_yel := {"tower_id": "t02_yellow", "primary_color": "yellow", "star": 1, "secondary_color": "", "resonance_stacks": 0, "fusion_track": "NONE", "prism_catalyst": "", "invested_colors": {"yellow": 2}}
	var m_evo := TowerMergeEngine.execute_merge(t_red, t_yel, unlocked, false, rng)
	_assert_true(String(m_evo["kind"]) == "EVOLVE" and String(m_evo["result"]["tower_id"]) == "t06_orange", "Red + Yellow must evolve into T06 Orange")

	# 2. UnCommon x Rare Resonance (Brown + Orange) and Dual-Color (Turquoise + Orange)
	var t_brown := {"tower_id": "t09_brown", "primary_color": "brown", "star": 1, "secondary_color": "", "resonance_stacks": 0, "fusion_track": "NONE", "prism_catalyst": "", "invested_colors": {"brown": 2, "black": 1}}
	var t_orange := {"tower_id": "t06_orange", "primary_color": "orange", "star": 1, "secondary_color": "", "resonance_stacks": 0, "fusion_track": "NONE", "prism_catalyst": "", "invested_colors": {"orange": 2, "red": 1}}
	var m_res := TowerMergeEngine.execute_merge(t_orange, t_brown, unlocked, true, rng)
	_assert_true(String(m_res["kind"]) == "RESONANCE" and int(m_res["result"]["resonance_stacks"]) == 1, "Brown + Orange must grant Resonance")
	_assert_true(String(m_res["refunded_color"]) != "", "R27 must refund 1 invested pigment on merge")

	# 3. 3 UnCommon -> Mini-Prism (T12b)
	var t_green := {"tower_id": "t07_green", "primary_color": "green", "star": 1, "secondary_color": "", "resonance_stacks": 0, "fusion_track": "NONE", "prism_catalyst": "", "invested_colors": {"green": 2}}
	var t_purp := {"tower_id": "t08_purple", "primary_color": "purple", "star": 1, "secondary_color": "", "resonance_stacks": 0, "fusion_track": "NONE", "prism_catalyst": "", "invested_colors": {"purple": 2}}
	var m_uc2 := TowerMergeEngine.execute_merge(t_green, t_orange, unlocked, false, rng)
	_assert_true(String(m_uc2["result"]["fusion_track"]) == "TRI_UNCOMMON_2_OF_3", "Orange + Green must enter TRI_UNCOMMON_2_OF_3")
	var m_uc3 := TowerMergeEngine.execute_merge(t_purp, m_uc2["result"], unlocked, false, rng)
	_assert_true(String(m_uc3["result"]["tower_id"]) == "t12b_mini_prism", "3 different UnCommons must form T12b Mini-Prism")

	# 4. (Rare + UnCommon) + Rare + Rare -> T12 Prism with pre-loaded catalyst
	var t_turq := {"tower_id": "t10_turquoise", "primary_color": "turquoise", "star": 1, "secondary_color": "", "resonance_stacks": 0, "fusion_track": "NONE", "prism_catalyst": "", "invested_colors": {"turquoise": 2}}
	var t_mag := {"tower_id": "t11_magenta", "primary_color": "magenta", "star": 1, "secondary_color": "", "resonance_stacks": 0, "fusion_track": "NONE", "prism_catalyst": "", "invested_colors": {"magenta": 2}}
	var step1: Dictionary = TowerMergeEngine.execute_merge(t_orange, t_turq, unlocked, false, rng)["result"]
	_assert_true(String(step1["prism_catalyst"]) == "orange", "Rare + UnCommon must store UnCommon as prism_catalyst")
	var step2: Dictionary = TowerMergeEngine.execute_merge(t_brown, step1, unlocked, false, rng)["result"]
	_assert_true(String(step2["fusion_track"]) == "DUAL_RARE_2_OF_3" and String(step2["prism_catalyst"]) == "orange", "2nd Rare must keep catalyst")
	var step3 := TowerMergeEngine.execute_merge(t_mag, step2, unlocked, false, rng)
	_assert_true(String(step3["result"]["tower_id"]) == "t12_prism" and int(step3["result"]["resonance_stacks"]) >= 1, "3rd Rare must complete T12 Prism with catalyst Resonance bonus")

func _test_7_barracks_star_up_and_skill_roll() -> void:
	var run := RunState.new(99)
	run.unlocked_barracks["b01_infantry"] = true
	run.pigments["red"] = 10
	run.pigments["orange"] = 10
	run.relics.append("r28")
	run.add_card_to_bench("barracks", "b01_infantry")
	_assert_true(run.deploy_bench_card(0, "B1"), "Should deploy B01 on B1")
	_assert_true(int(run.battle.get_barracks_plot("B1")["barracks"]["star"]) == 0, "Fresh barracks starts at 0 star")
	_assert_true(run.upgrade_barracks_with_pigments("B1"), "Upgrade 0->1")
	_assert_true(run.upgrade_barracks_with_pigments("B1"), "Upgrade 1->2")
	_assert_true(run.upgrade_barracks_with_pigments("B1"), "Upgrade 2->3")
	var bd: Dictionary = run.battle.get_barracks_plot("B1")["barracks"]
	_assert_true(int(bd["star"]) == 3 and bd["skills"].size() >= 2, "3★ Barracks must guarantee >=2 skills")

func _test_8_twelve_color_combat_effects() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 120
	var be := BattleEngine.new(rng)
	be.place_tower("P1", "t05_white", {"white": 2})
	be.place_tower("P2", "t10_turquoise", {"turquoise": 2, "green": 1})
	be.place_tower("P3", "t12_prism", {"prism": 1, "black": 1, "white": 1})
	be.setup_wave(3, {}, ["red", "yellow"], ["r21"], 1)
	# Step a bit and confirm enemies spawn & projectiles / zones execute cleanly
	for _i in range(30):
		be.step(0.1)
	_assert_true(be.wave_elapsed > 2.5, "Combat simulation should advance cleanly across all 12 color towers")

func _test_9_breach_lock_ari_nami_theft_and_collector() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 130
	var be := BattleEngine.new(rng)
	be.setup_wave(4, {}, ["orange"], [], 1)
	be.walls[2]["hp"] = 0.0
	be.walls[2]["breached"] = true
	be._spawn_enemy("e02_frog")
	be.enemies[0]["pos"] = be.walls[2]["pos"]
	_assert_true(be.is_wall_breach_locked(2), "Enemy inside breached wall radius must lock repair")
	_assert_true(not be.can_repair_wall(2), "Locked breach wall cannot be repaired")
	be.enemies[0]["pos"] = Vector2(50.0, 50.0)
	_assert_true(not be.is_wall_breach_locked(2), "Clearing enemies from breach unlocks repair")

	# Dropped pigment pickup by Collector
	be.dropped_pigments.append({"uid": 999, "color": "magenta", "pos": be.collector_house_pos + Vector2(10, 0), "claimed_by": -1})
	for _i in range(25):
		be.step(0.1)
	_assert_true(int(be.recovered_pigments_wave.get("magenta", 0)) == 1, "Collector must recover dropped Magenta pigment back to Collector House")

	# Immediate mid-wave Black/White ink credit + wave-end transition (zero freeze, zero double-count)
	var wr := RunState.new(131)
	var b0 := int(wr.pigments["black"])
	var w0 := int(wr.pigments["white"])
	wr.start_wave()
	wr.battle.spawn_queue.clear()
	wr.battle.enemies.clear()
	wr.battle._spawn_enemy("e01_bug")
	wr.battle._spawn_enemy("e02_frog")
	wr.battle.enemies[0]["bw_chance"] = 1.0
	wr.battle.enemies[0]["bw_qty"] = 1
	wr.battle._damage_enemy(wr.battle.enemies[0], 9999.0, true, "test")
	wr.step(0.05)
	_assert_true(wr.phase == "COMBAT", "Second enemy keeps combat active")
	var mid_gain := (int(wr.pigments["black"]) - b0) + (int(wr.pigments["white"]) - w0)
	_assert_true(mid_gain >= 1 and mid_gain == wr.battle.bw_earned_wave, "Killing enemy mid-wave must credit Black/White ink immediately")
	wr.battle.enemies.clear()
	wr.step(0.05)
	var end_gain := (int(wr.pigments["black"]) - b0) + (int(wr.pigments["white"]) - w0)
	_assert_true(wr.phase == "PREP" and wr.wave == 2, "Clearing all enemies must transition COMBAT -> PREP Wave 2 without freezing")
	_assert_true(end_gain == wr.battle.bw_earned_wave, "Total Black/White ink after wave clear must match bw_earned_wave without double-counting")

func _test_10_tax_debt_shop_and_wave30_victory() -> void:
	var run := RunState.new(140)
	run.wave = 5
	run.pigments["black"] = 0
	run.pigments["white"] = 0
	run.phase = "TAX"
	run.resolve_tax()
	_assert_true(run.debt_strikes == 1 and run.debt_black == 3 and run.debt_white == 3, "Unpaid W5 tax must record debt_strikes=1 and 3B/3W debt")
	_assert_true(run.phase == "TAX_SYMBOL_DRAFT" and not run.pending_symbol_draft.is_empty(), "Tax resolution must open 3-symbol draft first")
	run.pick_symbol_draft(String(run.pending_symbol_draft[0]))
	_assert_true(run.phase == "RELIC_DRAFT" and not run.pending_relic_draft.is_empty(), "Picking symbol after tax must advance to Relic/Item Draft")
	run.pick_relic("")
	_assert_true(run.phase == "SHOP" and not run.shop_offers.is_empty(), "Picking item after tax must open Shop")

	# 3rd strike triggers GAME_OVER
	run.phase = "TAX"
	run.debt_strikes = 2
	var r3 := run.resolve_tax()
	_assert_true(bool(r3.get("game_over", false)) and run.phase == "GAME_OVER", "3 consecutive debt strikes must cause GAME_OVER")

	# Wave 30 victory triggers page color bloom
	var win_run := RunState.new(141)
	win_run.wave = 30
	win_run.pigments["black"] = 30
	win_run.pigments["white"] = 30
	win_run.phase = "TAX"
	var wres := win_run.resolve_tax()
	_assert_true(bool(wres.get("victory", false)) and win_run.phase == "VICTORY", "Clearing Wave 30 tax must trigger VICTORY")
	_assert_true(win_run.battle.page_color_progress > 0.0, "Victory must start full-page color restoration bloom")
	win_run.step(3.0)
	_assert_true(is_equal_approx(win_run.battle.page_color_progress, 1.0), "Color restoration bloom must reach 1.0")

func _test_11_color_economy_playtest_logger() -> void:
	var run := RunState.new(777)
	var log_path := run.start_logging("user://test_logs", "test_color")
	_assert_true(log_path != "" and run.logger.enabled, "PlaytestLogger must start session cleanly")

	# Spin + Symbol Draft + Build + Paint + Repair
	run.pigments["red"] = 10
	run.pigments["yellow"] = 10
	run.pigments["black"] = 20
	run.pigments["white"] = 20
	var sres := run.do_spin()
	_assert_true(bool(sres.get("ok", false)), "Logged spin must succeed")
	if not run.pending_symbol_draft.is_empty():
		run.pick_symbol_draft(String(run.pending_symbol_draft[0]))
	while not run.pending_builder_draft.is_empty():
		run.pick_builder_draft(0)
	run.add_card_to_bench("tower", "t01_red")
	_assert_true(run.deploy_bench_card(run.bench.size() - 1, "P1"), "Logged tower build must succeed")
	_assert_true(run.paint_tower_secondary("P1", "yellow"), "Logged secondary paint must succeed")
	run.battle.walls[0]["hp"] = 60.0
	var w0_c := String(run.battle.walls[0]["color"])
	run.pigments[w0_c] = maxi(2, int(run.pigments.get(w0_c, 0)))
	_assert_true(run.repair_wall(0, w0_c), "Logged wall repair must succeed")

	# Mix recipe if available, else inject one to test color_mix telemetry
	if run.recipes.is_empty():
		run.recipes.append({"out_color": "orange", "inputs": {"red": 2, "yellow": 2}, "out_qty": 2, "rate": 0.90, "tier": "U"})
	run.mix_recipe(0)

	# Combat wave 1..5 tax flow
	run.wave = 5
	run.start_wave()
	run.step(0.25)
	for e in run.battle.enemies:
		e["hp"] = 0.0
		run.battle._on_enemy_killed(e, "tower")
	run.battle.enemies.clear()
	run.battle.spawn_queue.clear()
	run.step(0.05)
	_assert_true(run.phase == "TAX", "Wave 5 clear should enter TAX phase")
	run.resolve_tax()
	if run.phase == "TAX_SYMBOL_DRAFT" and not run.pending_symbol_draft.is_empty():
		run.pick_symbol_draft(String(run.pending_symbol_draft[0]))
	if run.phase == "RELIC_DRAFT" and not run.pending_relic_draft.is_empty():
		run.pick_relic(String(run.pending_relic_draft[0]))
	if run.phase == "SHOP":
		run.buy_shop_offer(0)
		run.finish_shop()
	run.stop_logging("CLOSED")

	var f := FileAccess.open(log_path, FileAccess.READ)
	_assert_true(f != null, "Playtest log file must be readable after close")
	var seen := {}
	var schema_ok := true
	if f != null:
		while not f.eof_reached():
			var ln := f.get_line().strip_edges()
			if ln == "":
				continue
			var parsed = JSON.parse_string(ln)
			if parsed is Dictionary:
				var rec: Dictionary = parsed
				seen[String(rec.get("ev", ""))] = true
				if int(rec.get("schema", 0)) != 2:
					schema_ok = false
		f.close()
	_assert_true(schema_ok, "All logged events must emit schema=2")
	for req_ev in ["run_start", "spin", "draft_symbol", "build_action", "repair_wall", "color_mix", "wave_start", "wave_end", "tax", "draft_relic", "shop", "run_end"]:
		_assert_true(seen.has(req_ev), "Playtest JSONL must record '%s' event" % req_ev)

	# Cleanup temp test logs
	DirAccess.remove_absolute(log_path)
	var ptr_p := log_path.get_base_dir().path_join("latest_path.txt")
	if FileAccess.file_exists(ptr_p):
		DirAccess.remove_absolute(ptr_p)

func _test_12_unified_build_plan_and_cycle2_researcher() -> void:
	# 1. Cycle 1 shop finish auto-adds S38 Researcher to Deck
	var run := RunState.new(501)
	var s38_before := 0
	for c in run.deck:
		if String(c["id"]) == "s38_researcher":
			s38_before += 1
	run.wave = 5
	run.phase = "SHOP"
	run.finish_shop()
	var s38_after := 0
	for c in run.deck:
		if String(c["id"]) == "s38_researcher":
			s38_after += 1
	_assert_true(run.tax_cycle == 2 and s38_after == s38_before + 1, "Finishing Cycle 1 must automatically add 1 S38 Researcher to deck")

	# 2. Researcher adjacent to Build Plan: 0% without higher colors, triggers high-tier draft when higher colors discovered
	var se := SlotEngine.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 202
	var g: Array = []
	g.resize(SlotEngine.GRID_SIZE)
	g[0] = SlotEngine.make_card(1, "s38_researcher")
	g[1] = SlotEngine.make_card(2, "sym_tower_c")
	var ev_none := se.evaluate_grid(g, [], [], {"discovered_colors": {"red": true, "yellow": true, "sky_blue": true, "black": true, "white": true}}, rng)
	_assert_true(ev_none["researcher_building_drafts"].is_empty(), "Researcher + Build Plan must NOT roll higher-tier buildings before higher colors are discovered")

	g[5] = SlotEngine.make_card(3, "sym_tower_u")
	var disc_high := {"red": true, "yellow": true, "sky_blue": true, "black": true, "white": true, "orange": true, "green": true, "purple": true, "brown": true, "turquoise": true, "magenta": true}
	var got_rdraft: Array = []
	for sd in range(1, 30):
		rng.seed = sd
		var ev_hi := se.evaluate_grid(g, [], ["r25"], {"discovered_colors": disc_high}, rng)
		if not ev_hi["researcher_building_drafts"].is_empty():
			got_rdraft = ev_hi["researcher_building_drafts"][0]
			break
	_assert_true(not got_rdraft.is_empty(), "Researcher adjacent to Build Plan must roll higher-tier building draft once higher colors are discovered")
	run.pending_builder_draft = {"kind": "mixed", "source": "researcher", "options": got_rdraft}
	var first_opt: Dictionary = got_rdraft[0]
	var first_kind := String(first_opt["kind"])
	var first_id := String(first_opt["id"])
	_assert_true(run.pick_builder_draft(0), "Picking Researcher mixed draft option must succeed")
	if first_kind == "barracks":
		_assert_true(bool(run.unlocked_barracks.get(first_id, false)), "Picking Researcher barracks must unlock it")
	else:
		_assert_true(bool(run.unlocked_towers.get(first_id, false)), "Picking Researcher tower must unlock it")

	# 3. Lockbox s16_lockbox resets progress to 0 on 2nd spin (never hits +19)
	var lb_card := SlotEngine.make_card(10, "s16_lockbox")
	var glb: Array = []
	glb.resize(SlotEngine.GRID_SIZE)
	glb[0] = lb_card
	var e_lb1 := se.evaluate_grid(glb, [], [], {"pigments": {"red": 1, "yellow": 2, "sky_blue": 3}}, rng)
	_assert_true(int(lb_card["progress"]) == 1, "Lockbox 1st spin progress should be 1")
	var e_lb2 := se.evaluate_grid(glb, [], [], {"pigments": {"red": 1, "yellow": 2, "sky_blue": 3}}, rng)
	_assert_true(int(lb_card["progress"]) == 0 and int(e_lb2["pigments_gained"].get("red", 0)) == 1, "Lockbox 2nd spin must reset progress to 0 and grant +1 lowest ink")

func _test_13_16_walls_tower_bonus_and_builders() -> void:
	var run := RunState.new(707)
	var be := run.battle
	_assert_true(be.walls.size() == 16, "Citadel must have 16 individual wall tiles")
	for w in be.walls:
		var wc := String(w["color"])
		_assert_true(wc == "red" or wc == "yellow" or wc == "sky_blue", "Each wall tile must roll a basic color (R/Y/B)")
	_assert_true(be.builders.size() == 1, "Game starts with 1 Castle Builder in Cycle 1")

	# Tower placement adds +25% HP & max_hp ONLY to its own wall tile (P1 -> wall 0)
	var p1_wi := be.get_wall_idx_for_plot("P1")
	var p2_wi := be.get_wall_idx_for_plot("P2")
	_assert_true(p1_wi == 0 and p2_wi == 4, "P1 maps to wall 0, P2 maps to wall 4")
	var p1_base_max := float(be.walls[p1_wi]["max_hp"])
	be.place_tower("P1", "t01_red", {"red": 2})
	be.place_tower("P2", "t02_yellow", {"yellow": 2})
	_assert_true(int(round(float(be.walls[p1_wi]["max_hp"]))) == int(round(p1_base_max * 1.25)), "Tower on wall tile must grant +25% max_hp")
	_assert_true(is_equal_approx(float(be.walls[p1_wi]["hp"]), float(be.walls[p1_wi]["max_hp"])), "Placing tower adds +25% current HP too")

	# Breaching wall 0 destroys ONLY P1 tower, keeping P2 tower intact
	be._damage_wall(be.walls[p1_wi], 9999.0)
	_assert_true(bool(be.walls[p1_wi]["breached"]) and be.get_tower_plot("P1")["tower"].is_empty(), "Breaching P1 wall must destroy P1 tower")
	_assert_true(not be.get_tower_plot("P2")["tower"].is_empty(), "Breaching P1 wall must leave P2 tower intact")

	# Instant repair in PREP
	be.walls[1]["hp"] = 50.0
	var c1 := String(be.walls[1]["color"])
	run.pigments[c1] = 3
	run.phase = "PREP"
	_assert_true(run.repair_wall(1, c1), "PREP repair must succeed")
	_assert_true(is_equal_approx(float(be.walls[1]["hp"]), float(be.walls[1]["max_hp"])), "PREP repair must restore 100% instantly")

	# Timed Builder repair in COMBAT (0% -> >30% -> 100%)
	run.start_wave()
	be.spawn_queue.clear()
	be.enemies.clear()
	be._spawn_enemy("e01_bug")
	be.enemies[0]["speed"] = 0.0
	be.enemies[0]["hp"] = 99999.0
	be.enemies[0]["max_hp"] = 99999.0
	be.enemies[0]["pos"] = be.tile_center_world(1, 1)
	be.walls[1]["hp"] = 40.0
	_assert_true(run.repair_wall(1, c1), "COMBAT repair must dispatch Builder")
	_assert_true(bool(be.walls[1]["repair_in_progress"]), "COMBAT repair sets repair_in_progress=true")
	var saw_partial := false
	for _step in range(40):
		be.step(0.25)
		var rp := float(be.walls[1].get("repair_pct", 1.0))
		if bool(be.walls[1].get("repair_in_progress", false)) and rp > 0.05 and rp < 1.0:
			saw_partial = true
	_assert_true(saw_partial, "COMBAT repair must progress gradually over time before reaching 100%")
	_assert_true(not bool(be.walls[1]["repair_in_progress"]) and is_equal_approx(float(be.walls[1]["hp"]), float(be.walls[1]["max_hp"])), "Builder must complete wall repair to 100% during COMBAT")

	# Cycle 1 -> Cycle 2 grants +1 Builder
	run.phase = "SHOP"
	run.finish_shop()
	_assert_true(run.tax_cycle == 2 and be.builders.size() == 2, "Advancing to Cycle 2 must add 1 Castle Builder (total 2)")

	# Inline iconize helper
	var bb := UITheme.iconize_bbcode("Adj. Red + Builder opens Paint Chest", 15)
	_assert_true(bb.contains("[img=15x15]res://assets_zine/symbols/s01_red.png[/img]"), "iconize_bbcode should replace color name with ink icon")
	_assert_true(bb.contains("[img=15x15]res://assets_zine/symbols/s37_builder.png[/img]"), "iconize_bbcode should replace symbol name with icon")
	_assert_true(not bb.contains("@@IC_"), "iconize_bbcode must resolve all tokens")

func _test_14_dev_feedback_collector() -> void:
	var fc := DevFeedbackCollector.new()
	# Ring buffers + non-String Variant metadata safety
	for i in range(DevFeedbackCollector.MAX_ACTIONS + 15):
		fc.record_action("click", "btn_%d" % i, {"idx": i}, {"wave": 1, "cycle": 1, "phase": 99 if i == 0 else "PREP"})
	_assert_true(fc.recent_actions.size() == DevFeedbackCollector.MAX_ACTIONS, "recent_actions must be capped at MAX_ACTIONS")
	_assert_true(String(fc.recent_actions[0]["target"]) == "btn_15", "recent_actions must keep newest entries")

	for j in range(DevFeedbackCollector.MAX_LOGS + 20):
		fc.record_log("INFO", "msg_%d" % j, "test")
	_assert_true(fc.console_logs.size() == DevFeedbackCollector.MAX_LOGS, "console_logs must be capped at MAX_LOGS")
	_assert_true(String(fc.console_logs[0]["message"]) == "msg_20", "console_logs must keep newest entries")

	# Redaction tests (basic + JSON-quoted + single-quoted + quoted spaces + prefixed + mixed slash + Basic/gho/xoxb/AKIA)
	var sample := "email=qa.user@example.com key=sk-testsecret1234567890 gh=ghp_abcdefghij123456 go=gho_abcdefghij123456 g=AIzaSyExampleKey12345 x=xoxb-1234567890-abc a=AKIAIOSFODNN7EXAMPLE auth: Bearer mytoken.jwt.sig bauth: Basic dXNlcjpwYXNz password=SuperSecret! win=C:\\Users\\Alice\\file.log mix=C:\\Users/AliceMix/file.txt nix=/home/bob/game.log ip=192.168.1.79:8080 version=4.8.0.1"
	var red := DevFeedbackCollector.redact_text(sample, ["CUSTOM_SECRET_XYZ"])
	_assert_true(not red.contains("qa.user@example.com") and red.contains("[REDACTED_EMAIL]"), "Must redact email")
	_assert_true(not red.contains("sk-testsecret1234567890") and red.contains("[REDACTED_API_KEY]"), "Must redact sk- API key")
	_assert_true(not red.contains("ghp_abcdefghij123456"), "Must redact ghp_ API key")
	_assert_true(not red.contains("gho_abcdefghij123456"), "Must redact gho_ API key")
	_assert_true(not red.contains("AIzaSyExampleKey12345"), "Must redact AIza API key")
	_assert_true(not red.contains("xoxb-1234567890-abc"), "Must redact xoxb- token")
	_assert_true(not red.contains("AKIAIOSFODNN7EXAMPLE"), "Must redact AKIA key")
	_assert_true(not red.contains("mytoken.jwt.sig") and red.contains("[REDACTED_TOKEN]"), "Must redact Bearer token")
	_assert_true(not red.contains("dXNlcjpwYXNz"), "Must redact Basic token")
	_assert_true(not red.contains("SuperSecret!"), "Must redact password key-value")
	_assert_true(not red.contains("Alice") and red.contains("[REDACTED_USER]"), "Must redact Windows user path")
	_assert_true(not red.contains("AliceMix"), "Must redact mixed-slash Windows user path")
	_assert_true(not red.contains("bob"), "Must redact Unix user path")
	_assert_true(not red.contains("192.168.1.79") and red.contains("[REDACTED_IP]"), "Must redact IPv4:port")
	_assert_true(red.contains("version=4.8.0.1"), "Must NOT over-redact version strings as IPv4")
	_assert_true(not DevFeedbackCollector.redact_text("leak=CUSTOM_SECRET_XYZ", ["CUSTOM_SECRET_XYZ"]).contains("CUSTOM_SECRET_XYZ"), "Must redact extra_secrets")

	var edge_txt := '{"password": "JsonSecret99", "token": "JsonTok99", "api_key": "JsonKey99"} \'secret\': \'SingleQuotedSecret\' password="my secret phrase with spaces" client_secret=ClientSecVal db_password=DbPassVal my_token=MyTokVal api_key=sk-testsecret1234567890'
	var edge_red := DevFeedbackCollector.redact_text(edge_txt)
	for leaked in ["JsonSecret99", "JsonTok99", "JsonKey99", "SingleQuotedSecret", "my secret phrase with spaces", "ClientSecVal", "DbPassVal", "MyTokVal", "sk-testsecret1234567890"]:
		_assert_true(not edge_red.contains(leaked), "Edge-case secret leaked: %s (in: %s)" % [leaked, edge_red])
	_assert_true(not edge_red.contains("]]"), "Double-redaction must not produce ]] artifacts: %s" % edge_red)
	_assert_true(not DevFeedbackCollector.redact_text(edge_red).contains("]]"), "Idempotent redact_text must not produce ]] artifacts")

	var nested: Dictionary = DevFeedbackCollector.redact_variant({
		"safe": "hello",
		"api_key": "raw-secret-key",
		"api-key": "hyphen-secret",
		"private-key": "priv-hyphen",
		"sn": &"sn_leak@example.com",
		"psa": PackedStringArray(["psa_leak@example.com", "C:\\Users\\PsaUser\\a.txt"]),
		123: "intkey_leak@example.com",
		"list": [{"email": "a@b.com", "note": "C:\\Users\\Charlie\\x.png"}],
	})
	_assert_true(String(nested["safe"]) == "hello", "Safe dict values must remain intact")
	_assert_true(String(nested["api_key"]) == "[REDACTED_SECRET]", "Sensitive dict key values must be redacted")
	_assert_true(String(nested["api-key"]) == "[REDACTED_SECRET]", "Hyphenated api-key must be redacted")
	_assert_true(String(nested["private-key"]) == "[REDACTED_SECRET]", "Hyphenated private-key must be redacted")
	_assert_true(not str(nested["sn"]).contains("sn_leak@example.com"), "StringName must be redacted")
	_assert_true(not str(nested["psa"][0]).contains("psa_leak@example.com") and not str(nested["psa"][1]).contains("PsaUser"), "PackedStringArray must be redacted")
	_assert_true(not str(nested[123]).contains("intkey_leak@example.com"), "Non-String dict keys must not crash and values must be redacted")
	_assert_true(String(nested["list"][0]["email"]) == "[REDACTED_SECRET]", "Nested sensitive dict key must be redacted")
	_assert_true(not String(nested["list"][0]["note"]).contains("Charlie"), "Nested string path must be redacted")

	# read_engine_log_tail trailing newline & zero lines check
	var tmp_log := "user://test_godot_tail.log"
	var lf := FileAccess.open(tmp_log, FileAccess.WRITE)
	lf.store_string("line1\nline2\nline3\n")
	lf.close()
	var tail_2 := fc.read_engine_log_tail(2, tmp_log)
	_assert_true(tail_2.size() == 2 and tail_2[0] == "line2" and tail_2[1] == "line3", "read_engine_log_tail must skip trailing empty line")
	var tail_0 := fc.read_engine_log_tail(0, tmp_log)
	_assert_true(tail_0.is_empty(), "read_engine_log_tail(0) must return empty array")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_log))

	# State capture (including counter preservation + bad ari/nami pos guard) & repro steps
	var run := RunState.new(504)
	run.reroll_tokens = 3
	run.removal_tokens = 2
	run.battle.nami = {"pos": "bad"}
	fc.clear()
	fc.record_action("spin", "lever", {"cost": 1}, {"wave": run.wave, "cycle": run.tax_cycle, "phase": run.phase})
	fc.record_log("INFO", "Test log for user@example.com with sk-1234567890abcdef", "ui")
	var snap := DevFeedbackCollector.capture_app_state(run, {"left_tab": "item", "deck_open": false})
	_assert_true(int(snap["run"]["seed"]) == 504, "State snapshot must capture seed")
	_assert_true(String(snap["run"]["phase"]) == "PREP", "State snapshot must capture phase")
	_assert_true(typeof(snap["run"]["reroll_tokens"]) == TYPE_INT and int(snap["run"]["reroll_tokens"]) == 3, "reroll_tokens must NOT be redacted")
	_assert_true(typeof(snap["run"]["removal_tokens"]) == TYPE_INT and int(snap["run"]["removal_tokens"]) == 2, "removal_tokens must NOT be redacted")
	_assert_true(snap["battle"].has("board") and snap["ui"]["left_tab"] == "item", "State snapshot must capture battle board and ui meta")

	var steps := fc.generate_repro_steps(snap)
	_assert_true(steps.size() == 3 and steps[0].contains("504") and steps[1].contains("spin"), "Repro steps must include seed, actions, and final state")

	# Non-String feedback values safety
	var bad_fb_payload := fc.build_report_payload({"title": 42, "category": null, "notes": "ok"}, snap, "")
	_assert_true(str(bad_fb_payload["feedback"]["title"]) == "42", "Non-String feedback fields must not crash")

	# Bundle save (with screenshot) & on-disk redaction + no double-redaction artifacts
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color.CORNFLOWER_BLUE)
	var test_base := "user://test_bug_reports"
	var res := fc.save_report_bundle(test_base, {
		"title": "Crash for qa@example.com",
		"category": "Bug",
		"severity": "High",
		"expected": "No crash",
		"notes": "password=mysecret123 token=tok123 api_key=sk-testsecret1234567890 path C:\\Users\\Tester\\doc.txt ip 192.168.1.79",
	}, snap, img)
	_assert_true(bool(res.get("ok", false)), "save_report_bundle must succeed")
	_assert_true(FileAccess.file_exists(String(res["markdown_path"])), "bug_report.md must exist")
	_assert_true(FileAccess.file_exists(String(res["json_path"])), "bug_report.json must exist")
	_assert_true(FileAccess.file_exists(String(res["screenshot_path"])), "screenshot.png must exist")
	var md_disk := FileAccess.get_file_as_string(String(res["markdown_path"]))
	var json_disk := FileAccess.get_file_as_string(String(res["json_path"]))
	for raw_secret in ["qa@example.com", "mysecret123", "tok123", "sk-testsecret1234567890", "Tester", "192.168.1.79", "sk-1234567890abcdef", "user@example.com"]:
		_assert_true(not md_disk.contains(raw_secret), "Markdown on disk must not contain raw secret: %s" % raw_secret)
		_assert_true(not json_disk.contains(raw_secret), "JSON on disk must not contain raw secret: %s" % raw_secret)
	_assert_true(not md_disk.contains("]]"), "Markdown on disk must not contain double-redaction ]] artifacts")
	_assert_true(not md_disk.contains("\"reroll_tokens\": \"[REDACTED"), "Markdown must preserve reroll_tokens integer")

	# Bundle save without screenshot
	var res_no_shot := fc.save_report_bundle(test_base, {"title": "No Shot", "category": "Bug", "severity": "Low", "expected": "", "notes": ""}, snap, null)
	_assert_true(bool(res_no_shot.get("ok", false)) and String(res_no_shot["screenshot_path"]) == "", "save_report_bundle(null) must succeed without screenshot")

	# Cleanup temporary test directories
	for bundle in [res, res_no_shot]:
		var dir_path := String(bundle["dir"])
		for fname in ["bug_report.md", "bug_report.json", "screenshot.png"]:
			var fp := dir_path.path_join(fname)
			if FileAccess.file_exists(fp):
				DirAccess.remove_absolute(fp)
		DirAccess.remove_absolute(dir_path)
	var base_abs := ProjectSettings.globalize_path(test_base)
	if DirAccess.dir_exists_absolute(base_abs):
		DirAccess.remove_absolute(base_abs)

	# Regression: smoothed spin cost curve, tightened tax schedule, and one-shot new swatch draft offer
	_assert_true(GameData.calc_spin_cost(0) == 1, "Spin 1 cost must remain 1")
	_assert_true(GameData.calc_spin_cost(1) == 1, "Spin 2 cost must be smoothed to 1")
	_assert_true(GameData.calc_spin_cost(2) == 2, "Spin 3 cost must be 2")
	_assert_true(GameData.calc_spin_cost(3) == 3, "Spin 4 cost must be 3")
	_assert_true(GameData.get_tax_due(5) == 3, "W5 tax must remain 3")
	_assert_true(GameData.get_tax_due(10) == 7, "W10 tax must be 7")
	_assert_true(GameData.get_tax_due(15) == 12, "W15 tax must be 12")
	_assert_true(GameData.get_tax_due(30) == 28, "W30 tax must be 28")

	var sw_run := RunState.new(504)
	sw_run.pending_new_swatch_offers = ["purple"]
	sw_run.pending_symbol_draft = SlotEngine.roll_symbol_draft(sw_run, sw_run.rng)
	_assert_true(sw_run.pending_symbol_draft.has("s08_purple"), "Newly discovered purple swatch must be offered in draft")
	sw_run.skip_symbol_draft()
	_assert_true(not sw_run.pending_new_swatch_offers.has("purple"), "Skipping draft must consume pending_new_swatch_offers")

	var rr_run := RunState.new(504)
	rr_run.reroll_tokens = 1
	rr_run.pending_new_swatch_offers = ["purple"]
	rr_run.pending_symbol_draft = SlotEngine.roll_symbol_draft(rr_run, rr_run.rng)
	_assert_true(rr_run.pending_symbol_draft.has("s08_purple"), "Newly discovered purple swatch must be offered before reroll")
	_assert_true(rr_run.reroll_symbol_draft(), "Reroll must succeed with reroll_tokens=1")
	_assert_true(not rr_run.pending_new_swatch_offers.has("purple"), "Rerolling draft must consume pending_new_swatch_offers before rolling new options")
