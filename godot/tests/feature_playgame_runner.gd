extends SceneTree

# Headless multi-wave playtester for Ari & Nami: Storybook Color Defense.
# Plays realistic runs through RunState with real PlaytestLogger JSONL telemetry
# so economy and game balance can be audited.
# Run: godot --headless --path godot -s res://tests/feature_playgame_runner.gd -- --seeds=504,707,909 --max-waves=15 --strategies=balanced,spin_heavy,builder_focus

const SYMBOL_PRIORITY := ["s37_builder", "s38_researcher", "s13_painter", "sym_tower_c", "s04_black", "s05_white", "s39_blueprint", "s24_bucket", "s14_palette"]

var seeds: Array[int] = [504, 707, 909]
var max_waves: int = 15
var strategies: Array[String] = ["balanced", "spin_heavy", "builder_focus"]

func _init() -> void:
	_parse_args()
	print("=== ARI & NAMI: STORYBOOK COLOR DEFENSE — HEADLESS PLAYGAME RUNNER ===")
	print("Seeds: %s | MaxWaves: %d | Strategies: %s" % [str(seeds), max_waves, str(strategies)])
	for i in range(seeds.size()):
		var seed_val: int = int(seeds[i])
		var strategy := str(strategies[i % strategies.size()])
		_run_single(seed_val, strategy)
	quit(0)

func _parse_args() -> void:
	for arg in OS.get_cmdline_user_args():
		var a := str(arg)
		if a.begins_with("--seeds="):
			var parsed: Array[int] = []
			for p in a.substr(8).split(","):
				var ps := str(p).strip_edges()
				if ps.is_valid_int():
					parsed.append(ps.to_int())
			if not parsed.is_empty():
				seeds = parsed
		elif a.begins_with("--max-waves="):
			var v := a.substr(12).strip_edges()
			if v.is_valid_int():
				max_waves = clampi(v.to_int(), 1, 30)
		elif a.begins_with("--strategies="):
			var parsed_s: Array[String] = []
			for p in a.substr(13).split(","):
				var ps := str(p).strip_edges()
				if ps != "":
					parsed_s.append(ps)
			if not parsed_s.is_empty():
				strategies = parsed_s

func _resolve_symbol_draft(run: RunState) -> void:
	if run.pending_symbol_draft.is_empty():
		return
	var best := ""
	for p in SYMBOL_PRIORITY:
		if run.pending_symbol_draft.has(p):
			best = p
			break
	if best == "":
		if run.deck.size() >= 18:
			run.skip_symbol_draft()
			return
		best = str(run.pending_symbol_draft[0])
	run.pick_symbol_draft(best)

func _max_spins_for(strategy: String) -> int:
	if strategy == "spin_heavy":
		return 4
	if strategy == "builder_focus":
		return 2
	return 3

func _deploy_bench(run: RunState) -> void:
	var deploy_guard := 0
	while deploy_guard < 12 and not run.bench.is_empty():
		deploy_guard += 1
		var progress := false
		for bi in range(run.bench.size()):
			if bi >= run.bench.size():
				break
			var card: Dictionary = run.bench[bi]
			var kind := str(card.get("kind", ""))
			var placed := false
			if kind == "tower":
				for tp in run.battle.tower_plots:
					var pid := str(tp["id"])
					if run.battle.can_place_tower_on(pid):
						if run.deploy_bench_card(bi, pid):
							placed = true
							progress = true
							break
				if not placed:
					var item_id := str(card.get("id", ""))
					var tdef: Dictionary = GameData.TOWERS.get(item_id, {})
					var wait := int(card.get("waves_waiting", 0))
					var eff_cost := run._effective_build_cost(tdef.get("cost", {}), wait)
					if run.can_pay_cost(eff_cost):
						var src_tw := {
							"tower_id": item_id,
							"primary_color": str(tdef.get("color", "")),
							"star": 1,
							"secondary_color": "",
							"resonance_stacks": 0,
							"fusion_track": "NONE",
							"prism_catalyst": "",
							"invested_colors": eff_cost.duplicate(true),
						}
						var best_plot := ""
						var best_prio := 0
						var bench_full := run.bench.size() >= run.get_max_bench()
						for tp in run.battle.tower_plots:
							var tw: Dictionary = tp["tower"]
							if tw.is_empty():
								continue
							var pv := TowerMergeEngine.preview_merge(src_tw, tw, run.unlocked_towers)
							if not bool(pv.get("valid", false)):
								continue
							var mk := str(pv.get("kind", ""))
							var prio := 0
							if mk == "STAR_UP":
								prio = 3
							elif mk == "EVOLVE" or mk == "MINI_PRISM" or mk == "PRISM":
								prio = 2
							elif bench_full:
								prio = 1
							if prio > best_prio:
								best_prio = prio
								best_plot = str(tp["id"])
						if best_plot != "" and run.merge_bench_onto_plot(bi, best_plot):
							placed = true
							progress = true
			elif kind == "barracks":
				for bp in run.battle.barracks_plots:
					var bpid := str(bp["id"])
					if run.battle.can_place_barracks_on(bpid):
						if run.deploy_bench_card(bi, bpid):
							placed = true
							progress = true
							break
				if not placed:
					for bp in run.battle.barracks_plots:
						var mbpid := str(bp["id"])
						var bd: Dictionary = bp["barracks"]
						if not bd.is_empty() and run.merge_bench_onto_plot(bi, mbpid):
							placed = true
							progress = true
							break
			if placed:
				break
		if not progress:
			if run.bench.size() >= run.get_max_bench():
				var give_blk := int(run.pigments.get("black", 0)) <= int(run.pigments.get("white", 0))
				if run.recycle_bench_card(0, give_blk):
					continue
			break

func _paint_secondary(run: RunState) -> void:
	for tp in run.battle.tower_plots:
		var tw: Dictionary = tp["tower"]
		if tw.is_empty():
			continue
		if str(tw.get("secondary_color", "")) != "":
			continue
		for cid in GameData.COLOR_ORDER:
			var cs := str(cid)
			if cs == "black" or cs == "white":
				continue
			if int(run.pigments.get(cs, 0)) >= 2:
				run.paint_tower_secondary(str(tp["id"]), cs)
				break

func _repair_damaged_walls(run: RunState) -> void:
	for wi in range(run.battle.walls.size()):
		var w: Dictionary = run.battle.walls[wi]
		if float(w["hp"]) < float(w["max_hp"]) - 1.0 and run.battle.can_repair_wall(wi):
			run.repair_wall(wi, str(w.get("color", "white")))

func _run_single(seed_val: int, strategy: String) -> void:
	var run := RunState.new(seed_val)
	var log_path := run.start_logging("res://logs", "playtest")
	var outcome := "PLAYGAME_CAP"

	var loop_iter := 0
	while loop_iter < 400 and run.wave <= max_waves and run.phase != "GAME_OVER" and run.phase != "VICTORY":
		loop_iter += 1
		if run.phase == "PREP":
			var max_spins := _max_spins_for(strategy)
			var reserve := 0
			if (run.wave % 5 == 0 or run.wave % 5 == 4) and strategy != "spin_heavy":
				reserve = run.get_tax_due()
			for _s in range(max_spins):
				var cost := run.get_spin_cost()
				var can := run.can_spin()
				if can and reserve > 0:
					can = int(run.pigments.get("black", 0)) - cost >= reserve and int(run.pigments.get("white", 0)) - cost >= reserve
				if not can and run.spins_this_wave == 0 and run.can_spin():
					can = true
				if not can:
					break
				run.do_spin()
				var bd_guard := 0
				while not run.pending_builder_draft.is_empty() and bd_guard < 10:
					bd_guard += 1
					run.pick_builder_draft(0)
				_resolve_symbol_draft(run)
			var mix_guard := 0
			while mix_guard < 10:
				mix_guard += 1
				var found := -1
				for i in range(run.recipes.size()):
					if run.can_mix_recipe(i):
						found = i
						break
				if found < 0:
					break
				run.mix_recipe(found)
			_deploy_bench(run)
			_paint_secondary(run)
			_repair_damaged_walls(run)
			run.start_wave()
		elif run.phase == "COMBAT":
			var ticks := 0
			while ticks < 1800 and run.phase == "COMBAT":
				run.step(0.1)
				ticks += 1
				if ticks % 20 == 0:
					for wi in range(run.battle.walls.size()):
						var w: Dictionary = run.battle.walls[wi]
						if float(w["hp"]) < float(w["max_hp"]) * 0.55 and run.battle.can_repair_wall(wi):
							run.repair_wall(wi, str(w.get("color", "white")))
			if ticks >= 1800 and run.phase == "COMBAT":
				print("WARNING: seed %d strategy %s combat timed out on wave %d" % [seed_val, strategy, run.wave])
				outcome = "COMBAT_TIMEOUT"
				break
		elif run.phase == "TAX":
			run.resolve_tax()
		elif run.phase == "TAX_SYMBOL_DRAFT":
			if run.pending_symbol_draft.is_empty():
				run.skip_symbol_draft()
			else:
				_resolve_symbol_draft(run)
		elif run.phase == "RELIC_DRAFT":
			if not run.pending_relic_draft.is_empty():
				run.pick_relic(str(run.pending_relic_draft[0]))
			else:
				run.pick_relic("")
		elif run.phase == "SHOP":
			for oi in range(run.shop_offers.size()):
				var off: Dictionary = run.shop_offers[oi]
				if not bool(off.get("bought", false)) \
						and int(run.pigments.get("black", 0)) - int(off["cost_black"]) >= 2 \
						and int(run.pigments.get("white", 0)) - int(off["cost_white"]) >= 2:
					run.buy_shop_offer(oi)
			run.finish_shop()
		else:
			break

	if run.phase == "GAME_OVER" or run.phase == "VICTORY":
		outcome = run.phase
	else:
		run.stop_logging(outcome)

	var page_color_pct := int(round(run.battle.get_restored_color_ratio() * 100.0))
	var summary := {
		"seed": seed_val,
		"strategy": strategy,
		"outcome": outcome,
		"wave": run.wave,
		"tax_cycle": run.tax_cycle,
		"city_hp": run.city_hp,
		"max_city_hp": run.max_city_hp,
		"total_spins": run.total_spins,
		"deck_size": run.deck.size(),
		"relics_count": run.relics.size(),
		"page_color_pct": page_color_pct,
		"black": int(run.pigments.get("black", 0)),
		"white": int(run.pigments.get("white", 0)),
		"debt_strikes": run.debt_strikes,
		"log_path": log_path,
	}
	print("PLAYGAME_LOG: " + log_path)
	print("PLAYGAME_SUMMARY: " + JSON.stringify(summary))