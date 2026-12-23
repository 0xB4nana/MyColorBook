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
	_test_15_tab_battle_and_color_victory()
	_test_16_four_gates_and_wall_collision()
	_test_17_large_map_portcullis_and_damage()
	_test_18_beast_tide_traps_blueprints_and_recruit()

	if _failures.is_empty():
		print("ALL_TESTS_PASSED (18 suites)")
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
	_assert_true(int(ev["pigments_gained"].get("orange", 0)) >= 1, "Orange Swatch must pay +1 Orange ink when spun")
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
	run.pigments["red"] = 20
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
	var yel_before := int(run.pigments["yellow"])
	_assert_true(run.paint_tower_secondary("P1", "yellow"), "Logged secondary paint must succeed")
	_assert_true(int(run.pigments["yellow"]) == yel_before - 2, "Secondary paint must deduct 2 ink")
	run.battle.walls[0]["hp"] = 60.0
	var w0_c := String(run.battle.walls[0]["color"])
	_assert_true(run.get_wall_repair_cost(0) == 1, "Damaged wall repair cost must be 1")
	run.pigments[w0_c] = maxi(2, int(run.pigments.get(w0_c, 0)))
	_assert_true(run.repair_wall(0, w0_c), "Logged wall repair must succeed")
	run.battle.walls[3]["breached"] = true
	run.battle.walls[3]["hp"] = 0.0
	_assert_true(run.get_wall_repair_cost(3) == 2, "Breached wall repair cost must be 2")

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

	# Instant repair in PREP & TAX (non-COMBAT phases)
	be.walls[1]["hp"] = 50.0
	var c1 := String(be.walls[1]["color"])
	run.pigments[c1] = 4
	run.phase = "PREP"
	_assert_true(run.repair_wall(1, c1), "PREP repair must succeed")
	_assert_true(is_equal_approx(float(be.walls[1]["hp"]), float(be.walls[1]["max_hp"])), "PREP repair must restore 100% instantly")

	be.walls[2]["breached"] = true
	be.walls[2]["hp"] = 0.0
	var c2 := String(be.walls[2]["color"])
	run.pigments[c2] = 2
	run.phase = "TAX"
	_assert_true(run.repair_wall(2, c2), "TAX repair must succeed")
	_assert_true(not bool(be.walls[2]["repair_in_progress"]) and not bool(be.walls[2]["breached"]) and is_equal_approx(float(be.walls[2]["hp"]), float(be.walls[2]["max_hp"])), "TAX repair must heal breached wall instantly")
	run.phase = "PREP"

	# Timed Builder repair in COMBAT (0% -> >30% -> 100%) driven via run.step()
	run.start_wave()
	be.spawn_queue.clear()
	be.enemies.clear()
	be._spawn_enemy("e01_bug")
	be.enemies[0]["speed"] = 0.0
	be.enemies[0]["hp"] = 99999.0
	be.enemies[0]["max_hp"] = 99999.0
	be.enemies[0]["pos"] = be.tile_center_world(1, 1)
	be.walls[1]["hp"] = 40.0
	run.pigments[c1] = maxi(3, int(run.pigments.get(c1, 0)))
	_assert_true(run.repair_wall(1, c1), "COMBAT repair must dispatch Builder")
	_assert_true(bool(be.walls[1]["repair_in_progress"]), "COMBAT repair sets repair_in_progress=true")
	run.step(0.05)
	_assert_true(bool(be.walls[1]["repair_in_progress"]) and float(be.walls[1].get("repair_pct", 1.0)) < 1.0, "run.step(0.05) must NOT insta-complete combat repair on frame 1")
	var saw_partial := false
	for _step in range(40):
		run.step(0.25)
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

	# Idle builders hidden inside Citadel Keep until building/repairing
	var br := RunState.new(708)
	var bbe := br.battle
	_assert_true(Vector2(bbe.builders[0]["pos"]).distance_to(BattleEngine.CITADEL_POS) <= 1.0, "Idle builder must start inside Citadel Keep")

	# Archer moves toward distant target & fires arrows with attack_anim (pure TAB: recruit soldier first!)
	bbe.place_barracks("B1", "b02_archery", {"sky_blue": 3, "green": 1})
	bbe.recruit_soldier_from_barracks("b02_archery")
	bbe.setup_wave(2, {}, ["red"], [], 1)
	bbe.spawn_queue.clear()
	bbe.enemies.clear()
	bbe._spawn_enemy("e01_bug")
	bbe.enemies[0]["speed"] = 0.0
	bbe.enemies[0]["hp"] = 500.0
	bbe.enemies[0]["max_hp"] = 500.0
	var arch_start := Vector2(bbe.soldiers[0]["pos"])
	bbe.enemies[0]["pos"] = bbe.tile_center_world(14, 7)
	var arch_fired := false
	for _ai in range(45):
		bbe.step(0.1)
		if float(bbe.soldiers[0].get("attack_anim", 0.0)) > 0.0 or float(bbe.enemies[0]["hp"]) < 500.0:
			arch_fired = true
	_assert_true(Vector2(bbe.soldiers[0]["pos"]).distance_to(arch_start) > 10.0, "Archer must move toward distant enemy")
	_assert_true(arch_fired, "Archer must shoot arrows and damage enemy")

	# Enemies inside courtyard must destroy Barracks/Towers before damaging Citadel Keep
	var sr := RunState.new(709)
	var sbe := sr.battle
	sbe.place_barracks("B1", "b01_infantry", {"red": 3, "orange": 1})
	sbe.setup_wave(1, {}, ["red"], [], 1)
	sbe.spawn_queue.clear()
	sbe.enemies.clear()
	sbe.soldiers.clear()
	sbe.nami["ko"] = true
	sbe.nami["respawn_timer"] = 999.0
	sbe.ari["cd_timer"] = 999.0
	sbe._spawn_enemy("e05_hippo")
	sbe.enemies[0]["pos"] = Vector2(sbe.get_barracks_plot("B1")["pos"]) + Vector2(10.0, 0.0)
	sbe.enemies[0]["dmg"] = 100.0
	sbe.step(0.1)
	_assert_true(sbe.city_dmg_accum == 0 and float(sbe.get_barracks_plot("B1")["barracks"]["hp"]) < 150.0, "Enemy inside citadel must attack Barracks before damaging Keep")
	sbe.enemies[0]["cd_timer"] = 0.0
	sbe.step(0.1)
	_assert_true(Dictionary(sbe.get_barracks_plot("B1")["barracks"]).is_empty() and sbe.city_dmg_accum == 0, "Destroying last Barracks still prevents Keep damage on that hit")
	for _si in range(30):
		sbe.enemies[0]["cd_timer"] = 0.0
		sbe.step(0.1)
		if sbe.city_dmg_accum > 0:
			break
	_assert_true(sbe.city_dmg_accum > 0, "After all structures are destroyed, enemy may damage Citadel Keep")

	# Structure repair (instant PREP, timed COMBAT Builder, and Repair All)
	var rr := RunState.new(710)
	var rbe := rr.battle
	rbe.place_tower("P1", "t01_red", {"red": 3})
	rbe.place_barracks("B1", "b02_archery", {"sky_blue": 3, "green": 1})
	rr.pigments["red"] = 10
	rr.pigments["sky_blue"] = 10
	rr.pigments["yellow"] = 10
	rbe.get_tower_plot("P1")["tower"]["hp"] = 50.0
	var red_before := int(rr.pigments["red"])
	_assert_true(rr.repair_structure("P1"), "PREP tower repair must succeed")
	_assert_true(is_equal_approx(float(rbe.get_tower_plot("P1")["tower"]["hp"]), 140.0), "PREP tower repair must restore 100% HP instantly")
	_assert_true(int(rr.pigments["red"]) == red_before - 2, "PREP red tower repair must deduct 2 red ink")

	# Repair All (1 tower + 1 barracks + 1 wall)
	rbe.get_tower_plot("P1")["tower"]["hp"] = 60.0
	rbe.get_barracks_plot("B1")["barracks"]["hp"] = 40.0
	rbe.walls[1]["hp"] = 50.0
	_assert_true(rr.repair_all_damaged() == 3, "repair_all_damaged must repair tower, barracks, and wall in PREP")
	_assert_true(is_equal_approx(float(rbe.get_tower_plot("P1")["tower"]["hp"]), 140.0), "Repair All must heal tower")
	_assert_true(is_equal_approx(float(rbe.get_barracks_plot("B1")["barracks"]["hp"]), 150.0), "Repair All must heal barracks")
	_assert_true(is_equal_approx(float(rbe.walls[1]["hp"]), float(rbe.walls[1]["max_hp"])), "Repair All must heal wall")

	# Timed Barracks repair in COMBAT via Builder
	rr.start_wave()
	rbe.spawn_queue.clear()
	rbe.enemies.clear()
	rbe._spawn_enemy("e01_bug")
	rbe.enemies[0]["speed"] = 0.0
	rbe.enemies[0]["hp"] = 99999.0
	rbe.enemies[0]["max_hp"] = 99999.0
	rbe.enemies[0]["pos"] = rbe.tile_center_world(1, 1)
	rbe.get_barracks_plot("B1")["barracks"]["hp"] = 45.0
	_assert_true(rr.repair_structure("B1"), "COMBAT barracks repair must dispatch Builder")
	_assert_true(bool(rbe.get_barracks_plot("B1")["barracks"]["repair_in_progress"]), "COMBAT barracks repair must set repair_in_progress=true")
	var b_saw_partial := false
	for _bi in range(40):
		rr.step(0.25)
		var bd_chk: Dictionary = rbe.get_barracks_plot("B1")["barracks"]
		var brp := float(bd_chk.get("repair_pct", 1.0))
		if bool(bd_chk.get("repair_in_progress", false)) and brp > 0.05 and brp < 1.0:
			b_saw_partial = true
	_assert_true(b_saw_partial, "COMBAT barracks repair must progress gradually before completion")
	_assert_true(not bool(rbe.get_barracks_plot("B1")["barracks"]["repair_in_progress"]) and is_equal_approx(float(rbe.get_barracks_plot("B1")["barracks"]["hp"]), 150.0), "Builder must finish repairing barracks to 100% HP")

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
	_assert_true(GameData.calc_spin_cost(4) == 5, "Spin 5 cost must escalate to 5")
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

func _test_15_tab_battle_and_color_victory() -> void:
	# 1. Directional Swarm Warning schedule
	var run := RunState.new(901)
	var be := run.battle
	be.roll_upcoming_wave_dirs(1)
	_assert_true(be.upcoming_wave_dirs.size() == 1, "W1 must warn 1 direction")
	be.roll_upcoming_wave_dirs(9)
	_assert_true(be.upcoming_wave_dirs.size() == 1, "W9 must warn 1 direction")
	be.roll_upcoming_wave_dirs(10)
	_assert_true(be.upcoming_wave_dirs.size() == 2 and be.is_grand_tide_wave, "W10 Grand Beast Tide must warn 2 directions")
	be.roll_upcoming_wave_dirs(11)
	_assert_true(be.upcoming_wave_dirs.size() == 2, "W11 must warn 2 directions")
	be.roll_upcoming_wave_dirs(21)
	_assert_true(be.upcoming_wave_dirs.size() == 3, "W21 must warn 3 directions")
	be.roll_upcoming_wave_dirs(30)
	_assert_true(be.upcoming_wave_dirs.size() == 4, "W30 must warn all 4 directions")

	# 2. Exact Coat Color cost table
	_assert_true(GameData.calc_coat_color_cost("U", 1, "red") == 2 and GameData.calc_coat_color_cost("U", 2, "red") == 4 and GameData.calc_coat_color_cost("U", 3, "red") == 6, "U chromatic coat cost must be 2/4/6")
	_assert_true(GameData.calc_coat_color_cost("R", 1, "yellow") == 3 and GameData.calc_coat_color_cost("R", 2, "yellow") == 5 and GameData.calc_coat_color_cost("R", 3, "yellow") == 7, "R chromatic coat cost must be 3/5/7")
	_assert_true(GameData.calc_coat_color_cost("U", 1, "black") == 1 and GameData.calc_coat_color_cost("U", 2, "black") == 2 and GameData.calc_coat_color_cost("U", 3, "black") == 3, "U B/W coat cost must be 1/2/3")
	_assert_true(GameData.calc_coat_color_cost("R", 1, "white") == 2 and GameData.calc_coat_color_cost("R", 2, "white") == 3 and GameData.calc_coat_color_cost("R", 3, "white") == 4, "R B/W coat cost must be 2/3/4")
	_assert_true(GameData.calc_coat_color_cost("U", 1, "orange") == 1 and GameData.calc_coat_color_cost("U", 2, "orange") == 2 and GameData.calc_coat_color_cost("U", 3, "orange") == 2, "U uncommon coat cost must be 1/2/2")
	_assert_true(GameData.calc_coat_color_cost("R", 1, "green") == 1 and GameData.calc_coat_color_cost("R", 2, "green") == 2 and GameData.calc_coat_color_cost("R", 3, "green") == 3, "R uncommon coat cost must be 1/2/3")
	_assert_true(GameData.calc_coat_color_cost("U", 1, "brown") == 1 and GameData.calc_coat_color_cost("U", 2, "brown") == 1 and GameData.calc_coat_color_cost("R", 3, "magenta") == 2, "Rare coat cost must be 1/1/2")
	_assert_true(GameData.calc_coat_color_cost("R", 3, "prism") == 1, "Prism coat cost must always be 1")

	# 3. Target priority: Threat vs Nearest
	be.place_tower("P1", "t01_red", {"red": 3})
	be.setup_wave(1, {}, ["red"], [], 1)
	be.spawn_queue.clear()
	be.enemies.clear()
	be._spawn_enemy("e01_bug")
	be._spawn_enemy("e05_hippo")
	be.enemies[0]["pos"] = Vector2(be.get_tower_plot("P1")["pos"]) + Vector2(30.0, 0.0)
	be.enemies[1]["pos"] = Vector2(be.get_tower_plot("P1")["pos"]) + Vector2(120.0, 0.0)
	_assert_true(String(be._find_target_for_mode(Vector2(be.get_tower_plot("P1")["pos"]), 240.0, "nearest")["kind"]) == "e01_bug", "Nearest mode must pick closer bug")
	_assert_true(String(be._find_target_for_mode(Vector2(be.get_tower_plot("P1")["pos"]), 240.0, "threat")["kind"]) == "e05_hippo", "Threat mode must pick higher-threat hippo")
	_assert_true(be.toggle_target_mode("P1") == "threat", "toggle_target_mode must switch to threat")

	# 4. Rally flag colored-only rule
	be.place_barracks("B1", "b01_infantry", {"red": 3, "orange": 1})
	be.grid_tiles[1][7]["color_val"] = 0.0
	be.grid_tiles[1][7]["color_locked"] = false
	be.grid_tiles[1][7]["terrain"] = "GRASS"
	_assert_true(not be.set_barracks_rally("B1", BattleEngine.tile_center_world(7, 1)), "Rally flag must be rejected on colorless tile")
	_assert_true(be.set_barracks_rally("B1", BattleEngine.tile_center_world(6, 7)), "Rally flag must be allowed on colored citadel tile")
	_assert_true(be.set_nami_rally(BattleEngine.tile_center_world(8, 7)), "Nami rally flag must be allowed on colored citadel tile")

	# 5. Auto-Veterancy (1★ and 5★) — pure TAB: recruit soldier first!
	be.recruit_soldier_from_barracks("b01_infantry")
	be.setup_wave(2, {}, ["red"], [], 1)
	_assert_true(not be.soldiers.is_empty(), "Recruited soldier must persist into wave")
	var s0: Dictionary = be.soldiers[0]
	var base_dmg0 := float(s0["dmg"])
	be._award_soldier_kill(s0, 3)
	_assert_true(int(s0["vet_star"]) == 1 and float(s0["dmg"]) > base_dmg0 * 1.12, "3 kills must promote soldier to 1★ (+15% DMG)")
	be._award_soldier_kill(s0, 42)
	_assert_true(int(s0["vet_star"]) == 5 and bool(s0["vet_recolor_hit"]), "45 total kills must promote soldier to 5★ with recolor on hit")

	# 6. Color-loss conversion & Ink Spill Domino (U=2, R=3)
	var conv_run := RunState.new(902)
	var cbe := conv_run.battle
	cbe.place_barracks("B1", "b01_infantry", {"red": 3, "orange": 1})
	cbe.recruit_soldier_from_barracks("b01_infantry")
	cbe.setup_wave(1, {}, ["red"], [], 1)
	cbe.spawn_queue.clear()
	cbe.enemies.clear()
	var s_victim: Dictionary = cbe.soldiers[0]
	s_victim["pos"] = BattleEngine.tile_center_world(7, 10)
	s_victim["color_integrity"] = 0.0
	cbe._damage_ally(s_victim, 1.0)
	var found_cs := false
	for en in cbe.enemies:
		if String(en["kind"]) == "corrupted_soldier":
			found_cs = true
	_assert_true(found_cs, "Soldier at 0% color without lock/coat must convert to corrupted_soldier")

	# Ink Spill Domino on UnCommon barracks destruction -> +2 corrupted_soldier
	var cs_before := cbe.enemies.size()
	cbe._destroy_barracks_on_plot(cbe.get_barracks_plot("B1"))
	_assert_true(cbe.enemies.size() == cs_before + 2, "Destroying U Barracks must trigger Ink Spill Domino spawning 2 corrupted_soldier")

	# Coat Color immunity & cost deduction
	conv_run.pigments["red"] = 10
	cbe.place_barracks("B2", "b01_infantry", {"red": 3, "orange": 1})
	cbe.recruit_soldier_from_barracks("b01_infantry")
	cbe.setup_wave(1, {}, ["red"], [], 1)
	_assert_true(conv_run.coat_barracks("B2", "red"), "Coat barracks with Red ink must succeed")
	_assert_true(int(conv_run.pigments["red"]) == 6, "U Barracks with 2 units Red coat must deduct 4 ink")
	var s_coated: Dictionary = cbe.soldiers[0]
	s_coated["color_integrity"] = 100.0
	cbe._damage_ally(s_coated, 5.0)
	_assert_true(is_equal_approx(float(s_coated["color_integrity"]), 100.0), "Coated soldier must be immune to color loss")

	# 7. Outer Defenses: Trap & Barricade
	var tr_run := RunState.new(903)
	var tbe := tr_run.battle
	tr_run.pigments["red"] = 10
	tr_run.pigments["sky_blue"] = 10
	var tx := 6
	var ty := 3
	tbe.grid_tiles[ty][tx]["terrain"] = "GRASS"
	_assert_true(tr_run.buy_outer_trap(tx, ty, "red"), "Placing outer trap must succeed")
	_assert_true(int(tr_run.pigments["red"]) == 8 and tbe.outer_traps.size() == 1, "Trap must deduct 2 ink and appear")
	tbe.grid_tiles[ty][tx + 1]["terrain"] = "GRASS"
	_assert_true(tr_run.buy_outer_barricade(tx + 1, ty, "sky_blue"), "Placing outer barricade must succeed")
	_assert_true(int(tr_run.pigments["sky_blue"]) == 8 and tbe.outer_barricades.size() == 1, "Barricade must deduct 2 ink and appear")

	# 8. Tile Auto-Hardening (3 clean waves), Normal vs Hard adjacency, Coverage cost, & COLOR_100 Victory
	var hc_run := RunState.new(904)
	var hbe := hc_run.battle
	hc_run.pigments["red"] = 50
	hc_run.pigments["orange"] = 10
	hbe.grid_tiles[2][2]["terrain"] = "GRASS"
	hbe.grid_tiles[2][2]["color_val"] = 0.0
	hbe.grid_tiles[2][2]["color_locked"] = false
	for dy_c in [-1, 0, 1]:
		for dx_c in [-1, 0, 1]:
			var nx_c: int = 2 + int(dx_c)
			var ny_c: int = 2 + int(dy_c)
			if not (dx_c == 0 and dy_c == 0):
				hbe.grid_tiles[ny_c][nx_c]["color_val"] = 0.0
				hbe.grid_tiles[ny_c][nx_c]["color_locked"] = false
	_assert_true(hbe.get_hard_color_common_cost(2, 2, false) == 3, "Colorless tile Normal cost must be 3")
	_assert_true(hbe.get_hard_color_common_cost(2, 2, true) == 4, "Colorless tile Hard cost must be 4")
	_assert_true(hbe.can_hard_color_tile(2, 2, false), "Normal mode allows hard-coloring isolated plot")
	_assert_true(not hbe.can_hard_color_tile(2, 2, true), "Hard mode forbids hard-coloring isolated plot")
	hbe.grid_tiles[2][2]["color_val"] = 0.40
	_assert_true(hbe.get_hard_color_common_cost(2, 2, false) == 2, "Partially colored tile (>=0.25) cost must be 2")
	hbe.grid_tiles[2][2]["color_val"] = 0.90
	_assert_true(hbe.get_hard_color_common_cost(2, 2, false) == 1, "Mostly colored tile (>=0.70) cost must be 1")

	# 3 clean waves auto-hardening
	for _cw in range(3):
		hbe.grid_tiles[2][2]["drained_this_wave"] = false
		hbe.on_wave_cleared_tile_hardening()
	_assert_true(bool(hbe.grid_tiles[2][2]["color_locked"]), "Tile >=0.85 for 3 clean waves must auto-harden")
	hbe.drain_color_at_world(BattleEngine.tile_center_world(2, 2), 0.5, false)
	_assert_true(is_equal_approx(float(hbe.grid_tiles[2][2]["color_val"]), 1.0), "Normal drain must NOT affect color_locked tile")
	hbe.drain_color_at_world(BattleEngine.tile_center_world(2, 2), 0.5, true)
	_assert_true(not bool(hbe.grid_tiles[2][2]["color_locked"]), "Boss/special drain must strip color_locked")

	# COLOR_100 Instant Victory
	var vic_run := RunState.new(905)
	var vbe := vic_run.battle
	for gy_v in range(BattleEngine.GRID_N):
		for gx_v in range(BattleEngine.GRID_N):
			var vt: Dictionary = vbe.grid_tiles[gy_v][gx_v]
			if String(vt["terrain"]) != "VOID":
				vt["color_val"] = 1.0
	_assert_true(vic_run._check_color_victory(), "100% colored page must trigger COLOR_100 victory immediately")
	_assert_true(vic_run.phase == "VICTORY" and vic_run.victory_reason == "COLOR_100", "Victory reason must be COLOR_100")

	# 9. Healer moves toward and heals distant injured/fading ally + Trap trigger burst
	var h_run := RunState.new(906)
	var heal_be := h_run.battle
	heal_be.place_barracks("B1", "b04_sanctuary", {"turquoise": 1, "white": 1})
	heal_be.place_barracks("B2", "b01_infantry", {"red": 3, "orange": 1})
	heal_be.recruit_soldier_from_barracks("b04_sanctuary")
	heal_be.recruit_soldier_from_barracks("b01_infantry")
	heal_be.setup_wave(1, {}, ["red"], [], 1)
	heal_be.spawn_queue.clear()
	heal_be.enemies.clear()
	var healer_s: Dictionary = {}
	var inf_s: Dictionary = {}
	for su in heal_be.soldiers:
		if String(su["role"]) == "healer" and healer_s.is_empty():
			healer_s = su
		elif String(su["role"]) == "melee_guard" and inf_s.is_empty():
			inf_s = su
	_assert_true(not healer_s.is_empty() and not inf_s.is_empty(), "Sanctuary & Infantry soldiers must spawn")
	healer_s["pos"] = BattleEngine.tile_center_world(6, 7)
	healer_s["home_pos"] = BattleEngine.tile_center_world(6, 7)
	healer_s["cd_timer"] = 0.0
	inf_s["pos"] = BattleEngine.tile_center_world(12, 7)
	inf_s["home_pos"] = BattleEngine.tile_center_world(12, 7)
	inf_s["hp"] = 30.0
	inf_s["color_integrity"] = 40.0
	# Keep wave active with a distant stationary dummy enemy
	heal_be._spawn_enemy("e01_bug")
	heal_be.enemies[0]["pos"] = BattleEngine.tile_center_world(1, 1)
	heal_be.enemies[0]["speed"] = 0.0
	heal_be.enemies[0]["hp"] = 99999.0
	heal_be.enemies[0]["max_hp"] = 99999.0
	var inf_start_hp := float(inf_s["hp"])
	var heal_start_p := Vector2(healer_s["pos"])
	for _hi in range(45):
		heal_be.step(0.1)
	_assert_true(Vector2(healer_s["pos"]).distance_to(heal_start_p) > 20.0, "Healer must walk toward distant injured ally")
	_assert_true(float(inf_s["hp"]) > inf_start_hp and float(inf_s["color_integrity"]) > 40.0, "Healer must restore HP and color_integrity")

	# Red Trap trigger burst damage + slow + splash VFX
	heal_be.enemies.clear()
	heal_be.effects.clear()
	heal_be.grid_tiles[3][6]["terrain"] = "GRASS"
	_assert_true(heal_be.place_outer_trap(6, 3, "red"), "Placing red trap must succeed")
	heal_be._spawn_enemy("e01_bug")
	var te: Dictionary = heal_be.enemies[0]
	te["pos"] = BattleEngine.tile_center_world(6, 3)
	te["speed"] = 0.0
	var te_hp0 := float(te["hp"])
	heal_be._step_outer_traps(0.1)
	_assert_true(float(te["hp"]) < te_hp0 and float(te["armor_shred"]) >= 0.25, "Red spike trap must damage and shred armor on contact")
	var saw_splash := false
	for fx_t in heal_be.effects:
		if String(fx_t.get("kind", "")) == "splash":
			saw_splash = true
	_assert_true(saw_splash, "Trap trigger must emit splash VFX")

func _test_16_four_gates_and_wall_collision() -> void:
	var run := RunState.new(916)
	var be := run.battle

	# All 4 cardinal gates & moat bridges must exist and be walkable
	for g: Vector2i in [Vector2i(7, 5), Vector2i(9, 7), Vector2i(7, 9), Vector2i(5, 7)]:
		_assert_true(be.is_gate_tile(g.x, g.y), "Gate tile must be recognized: %s" % str(g))
		_assert_true(be.is_tile_walkable(g.x, g.y, false, false), "Gate tile must be walkable: %s" % str(g))
	for b: Vector2i in [Vector2i(7, 4), Vector2i(10, 7), Vector2i(7, 10), Vector2i(4, 7)]:
		_assert_true(String(be.grid_tiles[b.y][b.x]["terrain"]) == "BRIDGE", "Moat bridge must exist at %s" % str(b))

	# Intact non-gate walls must BLOCK friendly movement
	for w: Vector2i in [Vector2i(6, 5), Vector2i(5, 5), Vector2i(8, 9), Vector2i(9, 6)]:
		_assert_true(not be.is_tile_walkable(w.x, w.y, false, false), "Intact wall must block units: %s" % str(w))

	# Nami walking from outside (6, 10) into courtyard (6, 6) must NEVER step on an intact non-gate wall
	var pos := BattleEngine.tile_center_world(6, 10)
	var goal := BattleEngine.tile_center_world(6, 6)
	var entered_gate := false
	for _i in range(120):
		var nxt := be._move_ground_towards(pos, goal, 10.0, false, false)
		var gv := be.world_to_grid(nxt)
		var gx := clampi(int(floor(gv.x)), 0, BattleEngine.GRID_N - 1)
		var gy := clampi(int(floor(gv.y)), 0, BattleEngine.GRID_N - 1)
		if be.is_gate_tile(gx, gy):
			entered_gate = true
		if String(be.grid_tiles[gy][gx]["terrain"]) == "CITADEL_WALL":
			_assert_true(be.is_gate_tile(gx, gy), "Nami walked through intact non-gate wall at (%d,%d)" % [gx, gy])
		pos = nxt
		if pos.distance_to(goal) < 12.0:
			break
	_assert_true(entered_gate and pos.distance_to(goal) < 20.0, "Nami must route through a gate into the courtyard")

	# Breaching a solid wall makes it passable
	var wi := be.get_wall_idx_at_grid(6, 5)
	_assert_true(wi >= 0, "Wall index at (6,5) must exist")
	be.walls[wi]["breached"] = true
	_assert_true(be.is_tile_walkable(6, 5, false, false), "Breached wall must become walkable")

func _test_17_large_map_portcullis_and_damage() -> void:
	# 1. Verify Large 21x21 (7x7 Citadel) symmetry, plots, bridges, gates & wall collision
	var run_l := RunState.new(777, "large_21", "NORMAL")
	var be := run_l.battle
	_assert_true(BattleEngine.GRID_N == 21 and BattleEngine.CITADEL_MIN == 7 and BattleEngine.CITADEL_MAX == 13, "large_21 must configure 21x21 grid with 7x7 citadel (7..13)")
	_assert_true(be.walls.size() == 24, "large_21 citadel must have 24 individual wall tiles (got %d)" % be.walls.size())
	_assert_true(be.tower_plots.size() == 8, "large_21 citadel must keep 8 tower plots (4 corners + 4 gates)")
	_assert_true(be.barracks_plots.size() == 12, "large_21 citadel must provide 12 barracks plots (got %d)" % be.barracks_plots.size())
	for g_pt: Vector2i in [Vector2i(10, 7), Vector2i(13, 10), Vector2i(10, 13), Vector2i(7, 10)]:
		_assert_true(be.is_gate_tile(g_pt.x, g_pt.y), "Gate missing at (%d,%d)" % [g_pt.x, g_pt.y])
		_assert_true(be.is_tile_walkable(g_pt.x, g_pt.y, false, false), "Gate (%d,%d) must be walkable for friendlies" % [g_pt.x, g_pt.y])
	for mb_pt: Vector2i in [Vector2i(10, 6), Vector2i(14, 10), Vector2i(10, 14), Vector2i(6, 10)]:
		_assert_true(String(be.grid_tiles[mb_pt.y][mb_pt.x]["terrain"]) == "BRIDGE", "Moat bridge missing at (%d,%d)" % [mb_pt.x, mb_pt.y])
	_assert_true(not be.is_tile_walkable(8, 7, false, false), "Solid wall tile (8,7) must block friendly movement")

	# 2. Verify Auto-Portcullis: drops shut in Battle, opens when Nami nears gate, stays open when breached
	be.wave_active = true
	be.nami["ko"] = false
	be.nami["pos"] = BattleEngine.tile_center_world(10, 19)
	for _i in range(20):
		be._step_gates(0.1)
	_assert_true(float(be.gate_open_amount.get("10,13", 1.0)) < 0.15, "South Gate portcullis must close when wave active and no friendly nearby")
	_assert_true(float(be.gate_open_amount.get("10,7", 1.0)) < 0.15, "North Gate portcullis must close when wave active and no friendly nearby")
	be.nami["pos"] = BattleEngine.tile_center_world(10, 14)
	for _i in range(20):
		be._step_gates(0.1)
	_assert_true(float(be.gate_open_amount.get("10,13", 0.0)) > 0.85, "South Gate portcullis must open when Nami approaches")
	_assert_true(float(be.gate_open_amount.get("10,7", 1.0)) < 0.15, "Distant North Gate must remain closed while only South Gate has Nami")

	# 2b. Verify enemy threat lockdown & friendly detour pathfinding around besieged gate
	be.enemies.append({"uid": 99901, "hp": 50.0, "pos": BattleEngine.tile_center_world(10, 14)})
	_assert_true(be.is_gate_threatened(10, 13), "South Gate must be marked threatened when enemy is within 2.2 tiles")
	for _i in range(20):
		be._step_gates(0.1)
	_assert_true(float(be.gate_open_amount.get("10,13", 1.0)) < 0.15, "South Gate MUST stay locked shut while enemy is near even if Nami is right beside it")
	_assert_true(not be.is_tile_walkable(10, 13, false, false), "Threatened intact gate must block friendly entry")
	var detour_step := be._bfs_next_tile(Vector2i(10, 12), Vector2i(10, 15), false, false)
	_assert_true(detour_step != Vector2i(10, 13) and detour_step != Vector2i(10, 12), "BFS from inside South Gate must detour around locked gate (got %s)" % str(detour_step))
	be.enemies[0]["hp"] = 0.0
	_assert_true(not be.is_gate_threatened(10, 13), "Dead enemy must not threaten gate")
	_assert_true(be.is_tile_walkable(10, 13, false, false), "Gate must become walkable again once threat clears")
	for _i in range(20):
		be._step_gates(0.1)
	_assert_true(float(be.gate_open_amount.get("10,13", 0.0)) > 0.85, "South Gate must open again for Nami once enemy threat is cleared")
	be.enemies.clear()

	var n_wi := be.get_wall_idx_at_grid(10, 7)
	be.walls[n_wi]["breached"] = true
	be._step_gates(0.1)
	_assert_true(float(be.gate_open_amount.get("10,7", 0.0)) >= 0.99, "Breached gate must stay fully open")

	# 3. Verify 4-stage HP damage helper
	_assert_true(BattleEngine.damage_stage_for_ratio(1.0, false) == 0, "100% HP must be stage 0")
	_assert_true(BattleEngine.damage_stage_for_ratio(0.65, false) == 0, "65% HP must be stage 0")
	_assert_true(BattleEngine.damage_stage_for_ratio(0.50, false) == 1, "50% HP must be stage 1")
	_assert_true(BattleEngine.damage_stage_for_ratio(0.20, false) == 2, "20% HP must be stage 2")
	_assert_true(BattleEngine.damage_stage_for_ratio(0.0, true) == 3, "Breached wall must be stage 3")

	# 4. Verify switching back to classic_15 restores 15x15 cleanly
	var run_c := RunState.new(101, "classic_15", "NORMAL")
	_assert_true(BattleEngine.GRID_N == 15 and run_c.battle.walls.size() == 16 and run_c.battle.barracks_plots.size() == 6, "Switching back to classic_15 must restore 15x15, 16 walls, 6 barracks")

func _test_18_beast_tide_traps_blueprints_and_recruit() -> void:
	# 1. Grand Beast Tide (waves 5, 10, 15, 20, 25, 30) surge count & boss
	var r := RunState.new(1234, "classic_15", "NORMAL")
	var be := r.battle
	_assert_true(BattleEngine.is_grand_beast_tide(5) and BattleEngine.is_grand_beast_tide(10) and BattleEngine.is_grand_beast_tide(30), "Waves 5/10/30 must be Grand Beast Tide")
	_assert_true(not BattleEngine.is_grand_beast_tide(4) and not BattleEngine.is_grand_beast_tide(7), "Non-cycle finale waves must not be Grand Beast Tide")
	be.spawn_queue.clear()
	be._build_wave_spawns(4)
	var w4_cnt := be.spawn_queue.size()
	be.spawn_queue.clear()
	be._build_wave_spawns(5)
	var w5_cnt := be.spawn_queue.size()
	var w5_has_boss := false
	for sq in be.spawn_queue:
		if String(sq["kind"]) == "mini_boss":
			w5_has_boss = true
	_assert_true(w5_cnt > w4_cnt and w5_has_boss, "Wave 5 Grand Beast Tide must spawn more beasts (%d vs %d) and include mini_boss" % [w5_cnt, w4_cnt])

	# 2. 4 Specialized Traps: reject B/W, Net grounds flyers, Spike shreds armor, Oil ignites, Replace-only!
	r.pigments["black"] = 10
	r.pigments["white"] = 10
	r.pigments["yellow"] = 10
	r.pigments["red"] = 10
	r.pigments["orange"] = 10
	_assert_true(not r.place_outer_defense(7, 12, "trap_net", "black"), "Traps must forbid Black pigment")
	_assert_true(not r.place_outer_defense(7, 12, "trap_net", "white"), "Traps must forbid White pigment")
	_assert_true(r.place_outer_defense(7, 12, "trap_net", "yellow"), "Net Trap must place with Yellow pigment")
	var net_pos := BattleEngine.tile_center_world(7, 12)
	be.enemies.clear()
	be._spawn_enemy("e03_bird")
	be.enemies[0]["pos"] = net_pos
	be._step_outer_traps(0.1)
	_assert_true(float(be.enemies[0].get("root_timer", 0.0)) > 1.0 and float(be.enemies[0].get("grounded_timer", 0.0)) > 1.0, "Net Trap must root and ground flying enemies!")
	# Replace-only on same tile
	_assert_true(r.place_outer_defense(7, 12, "trap_spike", "red"), "Replacing occupied tile with Spike Trap must succeed")
	var replaced_ok := false
	for tr in be.outer_traps:
		if int(tr["gx"]) == 7 and int(tr["gy"]) == 12 and String(tr.get("kind", "")) == "trap_spike":
			replaced_ok = true
	_assert_true(replaced_ok, "Tile (7,12) must now hold trap_spike after replacement")

	# 3. Oil Trap ignites when >=3 ground beasts step on it
	_assert_true(r.place_outer_defense(8, 12, "trap_oil", "orange"), "Oil Trap must place with Orange pigment")
	var oil_pos := BattleEngine.tile_center_world(8, 12)
	be.enemies.clear()
	for _ei in range(3):
		be._spawn_enemy("e01_bug")
		be.enemies[be.enemies.size() - 1]["pos"] = oil_pos
	be._step_outer_traps(0.1)
	_assert_true(be.burning_tiles.has("8,12"), "Oil Trap must ignite tile when >=3 enemies step on it")

	# 4. Pure TAB Soldier Recruitment (0 free, paid in colored ink, capped, survivors persist, dead stay dead)
	var rec_r := RunState.new(555, "classic_15", "NORMAL")
	var rbe := rec_r.battle
	rbe.place_barracks("B1", "b01_infantry", {"red": 3, "orange": 1})
	rbe.setup_wave(1, {}, ["red"], [], 1)
	_assert_true(rbe.soldiers.is_empty(), "Pure TAB rule: building barracks must spawn 0 free soldiers")
	_assert_true(rbe.get_barracks_type_cap("b01_infantry") == 4, "Base b01 barracks must grant Pop Cap 4")
	rec_r.pigments["red"] = 5
	for _ri in range(4):
		_assert_true(rec_r.recruit_soldier("b01_infantry"), "Recruiting soldier with Red ink must succeed up to Cap 4")
	_assert_true(not rec_r.recruit_soldier("b01_infantry"), "Must block recruiting past Pop Cap 4/4")
	_assert_true(int(rec_r.pigments["red"]) == 1, "Recruiting 4 b01 soldiers must deduct 4 Red ink")
	# Kill 1 soldier -> wave 2 must keep 3 alive (no free respawn)
	rbe.soldiers[0]["hp"] = 0.0
	rbe.setup_wave(2, {}, ["red"], [], 1)
	_assert_true(rbe.soldiers.size() == 3, "Wave 2 must keep 3 alive veterans and NOT auto-respawn the dead soldier")

	# 5. Blueprint Unlock Progression & Fallback Voucher
	var bp_r := RunState.new(666, "classic_15", "NORMAL")
	_assert_true(bp_r.unlocked_towers.size() == 5 and bp_r.unlocked_barracks.is_empty(), "Wave 1 must start with 5 Common Towers unlocked and 0 Barracks unlocked")
	bp_r.pigments["red"] = 6
	_assert_true(bp_r.deploy_blueprint("tower", "t01_red", "P1"), "deploy_blueprint must build unlocked t01_red without a bench card")
	bp_r.pending_builder_draft = {"kind": "mixed", "source": "builder", "options": [{"kind": "barracks", "id": "b01_infantry"}]}
	_assert_true(bp_r.pick_builder_draft(0) and bool(bp_r.unlocked_barracks.get("b01_infantry", false)), "Picking locked builder draft must permanently unlock blueprint")
	var v_before := bp_r.free_build_vouchers
	bp_r.pending_builder_draft = {"kind": "mixed", "source": "builder", "options": [{"kind": "barracks", "id": "b01_infantry"}]}
	_assert_true(bp_r.pick_builder_draft(0) and bp_r.free_build_vouchers == v_before + 1, "Picking already-unlocked blueprint must award a Build Discount Voucher + bonus ink")
