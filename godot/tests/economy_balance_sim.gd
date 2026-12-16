extends SceneTree

# Headless Monte-Carlo Probability & Economy Balance Simulator for Spin of the City Lord (v2.9)
# Run: Godot_v4.7.2-stable_win64_console.exe --headless --path godot -s res://tests/economy_balance_sim.gd

func _init() -> void:
	print("=== SPIN OF THE CITY LORD — PROBABILITY & ECONOMY SIMULATOR (v2.9) ===")
	_run_rarity_probability_check()
	_run_monster_wave_gold_audit()
	_run_monte_carlo_economy(30)
	quit(0)

func _run_rarity_probability_check() -> void:
	print("\n[A] DRAFT RARITY PROBABILITY AUDIT (2,000 spins x 3 cards = 6,000 slots per phase)")
	var rng := RandomNumberGenerator.new()
	rng.seed = 202609
	var phases := [
		["Map 1 Early (S1-10)", 1, 4, []],
		["Map 1 Late (S11-25)", 1, 16, []],
		["Map 1 Late + Clover", 1, 16, ["four_leaf_clover"]],
		["Map 2 (S1-25)", 2, 10, []],
		["Map 3 (S1-25)", 3, 10, []],
	]
	for p in phases:
		var counts := {"C": 0, "U": 0, "R": 0, "VR": 0, "L": 0}
		var total := 0
		for _t in range(2000):
			var draft: Array[String] = SlotEngine.roll_post_spin_draft(int(p[1]), int(p[2]), p[3], rng)
			for sid in draft:
				var r := String(GameData.SYMBOLS[sid]["rarity"])
				counts[r] = int(counts.get(r, 0)) + 1
				total += 1
		var f := 100.0 / float(maxi(1, total))
		print(" - %-20s => C:%5.1f%%  U:%5.1f%%  R:%5.1f%%  VR:%5.1f%%  L:%5.1f%%" % [
			String(p[0]),
			float(counts["C"]) * f,
			float(counts["U"]) * f,
			float(counts["R"]) * f,
			float(counts["VR"]) * f,
			float(counts["L"]) * f,
		])

func _wave_combat_gold_for_stage(stage: int, map_idx: int = 1) -> Dictionary:
	var cfg: Dictionary = GameData.get_stage_config(stage, map_idx)
	var mob_count := 0
	var kill_gold := 0
	var groups: Array = cfg["groups"]
	for g in groups:
		var cnt := int(g["count"])
		var eid := String(g["id"])
		mob_count += cnt
		kill_gold += cnt * int(GameData.ENEMIES[eid]["gold"])
	return {"mobs": mob_count, "kill_gold": kill_gold, "clear_gold": int(cfg["clear_gold"])}

func _run_monster_wave_gold_audit() -> void:
	print("\n[B] 2x HORDE WAVE COUNT & EXACT COMBAT GOLD PER TAX CYCLE (Map 1, No Night/Tower Bonus)")
	for cyc in range(1, 6):
		var s0 := (cyc - 1) * 5 + 1
		var s1 := cyc * 5
		var mobs := 0
		var k_gold := 0
		var c_gold := 0
		for st in range(s0, s1 + 1):
			var wd := _wave_combat_gold_for_stage(st, 1)
			mobs += int(wd["mobs"])
			k_gold += int(wd["kill_gold"])
			c_gold += int(wd["clear_gold"])
		print(" - Cycle %d (S%02d-S%02d): Mobs=%4d  | KillGold=%3dG + ClearGold=%2dG = %3dG  | CurrentTax=%3dG" % [
			cyc, s0, s1, mobs, k_gold, c_gold, k_gold + c_gold, GameData.get_tax_due(cyc)
		])

func _pick_draft_by_strategy(draft: Array[String], strat: String, rng: RandomNumberGenerator) -> int:
	if draft.is_empty():
		return -1
	if strat == "baseline":
		return rng.randi_range(0, draft.size() - 1)
	var econ_prio := ["sunstone", "treasury", "blacksmith", "refinery", "merchant", "tax_collector", "miner", "quarry", "coin", "bronze_arrow", "workshop", "dove", "mana", "arcanist", "mine"]
	var td_prio := ["bp_dragon", "bp_frost", "bp_tax", "hero_scroll", "lumberjack", "miner", "forest", "quarry", "mana", "coin", "wall_mason", "war_drum", "merchant"]
	var table: Array = econ_prio if strat == "econ" else td_prio
	var best_i := 0
	var best_score := -999
	for i in range(draft.size()):
		var sid := draft[i]
		var idx := table.find(sid)
		var sc := (100 - idx) if idx >= 0 else 10
		if sid == "peasant":
			sc = 1
		if sc > best_score:
			best_score = sc
			best_i = i
	return best_i

func _run_monte_carlo_economy(num_runs: int) -> void:
	print("\n[C] %d-RUN MONTE-CARLO FULL MAP 1 SIMULATION (Cycles 1..5, Stage 1..25, 2x Horde)" % num_runs)
	var se := SlotEngine.new()
	var econ_items := ["golden_gear", "lord_seal", "double_ledger", "converter_furnace", "empty_insurance", "assembly_line", "citizen_academy", "mineral_magnet"]
	for strat in ["econ", "balanced", "baseline"]:
		print("\n  >> Strategy: %s" % strat.to_upper())
		var acc := {}
		for cyc in range(1, 6):
			acc[cyc] = {"spin_g": 0.0, "wave_g": 0.0, "spin_cost": 0.0, "wood": 0.0, "stone": 0.0, "mana": 0.0, "spec": 0.0, "tax": float(GameData.get_tax_due(cyc))}

		for r_i in range(num_runs):
			var run := RunState.new(7000 + r_i * 31)
			var spin_cnt_total := 0
			for cyc in range(1, 6):
				var cap := GameData.get_spin_cap(cyc, run.items)
				var cyc_spin_g := 0
				var cyc_cost := 0
				var cyc_w := 0
				var cyc_s := 0
				var cyc_m := 0
				var cyc_sp := 0
				var cyc_wave_g := 0
				for st_off in range(5):
					var st := (cyc - 1) * 5 + 1 + st_off
					var wd := _wave_combat_gold_for_stage(st, 1)
					var is_night := (GameData.get_time_of_day_for_stage(st) == "NIGHT")
					var kill_g := int(round(float(wd["kill_gold"]) * (1.20 if is_night else 1.0)))
					cyc_wave_g += kill_g + int(wd["clear_gold"])

				for sp_i in range(cap):
					var scost := run.get_spin_cost()
					cyc_cost += scost
					var res: Dictionary = se.spin(run.deck, run.items, [], {
						"next_uid": 5000 + r_i * 500 + spin_cnt_total,
						"tower_count": mini(14, cyc * 2),
						"is_last_spin_in_cycle": (sp_i == cap - 1),
						"total_spins": spin_cnt_total,
					}, run.rng)
					spin_cnt_total += 1
					cyc_spin_g += int(res["gold"])
					cyc_w += int(res["wood"])
					cyc_s += int(res["stone"])
					cyc_m += int(res["mana"])
					cyc_sp += res["spec_mats"].size()
					var draft: Array[String] = SlotEngine.roll_post_spin_draft(1, cyc * 5 - 2, run.items, run.rng)
					var pick_i := _pick_draft_by_strategy(draft, strat, run.rng)
					if pick_i >= 0:
						run.deck.append(SlotEngine.make_card(90000 + spin_cnt_total, draft[pick_i]))

				if strat == "econ" and run.items.size() < econ_items.size():
					run.items.append(econ_items[cyc - 1])
				elif strat == "balanced" and (cyc == 1 or cyc == 3):
					run.items.append(econ_items[cyc])

				var cdict: Dictionary = acc[cyc]
				cdict["spin_g"] += float(cyc_spin_g)
				cdict["wave_g"] += float(cyc_wave_g)
				cdict["spin_cost"] += float(cyc_cost)
				cdict["wood"] += float(cyc_w)
				cdict["stone"] += float(cyc_s)
				cdict["mana"] += float(cyc_m)
				cdict["spec"] += float(cyc_sp)

		for cyc in range(1, 6):
			var d: Dictionary = acc[cyc]
			var inv := 1.0 / float(num_runs)
			var sg: float = float(d["spin_g"]) * inv
			var wg: float = float(d["wave_g"]) * inv
			var sc: float = float(d["spin_cost"]) * inv
			var gross: float = sg + wg - sc
			var tax: float = float(d["tax"])
			var rec_tax := int(round((gross * (0.42 if cyc <= 2 else 0.52)) / 5.0) * 5.0)
			print("     C%d | Gamble:%5.1fG + 2xWave:%5.1fG - Spin:%4.1fG = Net:%5.1fG | Mats(W/S/M/Sp): %.0f/%.0f/%.0f/%.1f | CurTax:%3.0fG (Surplus:%+5.1fG) | RecTax~%3dG" % [
				cyc, sg, wg, sc, gross, float(d["wood"]) * inv, float(d["stone"]) * inv, float(d["mana"]) * inv, float(d["spec"]) * inv, tax, gross - tax, rec_tax
			])
