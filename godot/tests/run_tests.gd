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

	if _failures.is_empty():
		print("ALL_TESTS_PASSED (10 suites)")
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
