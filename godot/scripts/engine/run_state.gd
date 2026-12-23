class_name RunState
extends RefCounted

const BASE_MAX_BENCH := 6

var rng: RandomNumberGenerator
var slot_engine: SlotEngine
var battle: BattleEngine
var logger: PlaytestLogger = PlaytestLogger.new()

var wave: int = 1
var tax_cycle: int = 1
var phase: String = "PREP" # PREP, COMBAT, TAX, TAX_SYMBOL_DRAFT, RELIC_DRAFT, SHOP, GAME_OVER, VICTORY
var difficulty: String = "NORMAL" # NORMAL or HARD
var map_preset: String = "classic_15" # classic_15 or large_21
var victory_reason: String = "" # WAVE_30 or COLOR_100
var status_log: String = "Ready! Spin the 4x5 board, mix colors, or click START WAVE."

var city_hp: int = 20
var max_city_hp: int = 20
var pigments: Dictionary = {}
var discovered_colors: Dictionary = {}
var unlocked_towers: Dictionary = {}
var unlocked_barracks: Dictionary = {}

var deck: Array = []
var relics: Array[String] = []
var recipes: Array = []
var bench: Array = []

var pending_symbol_draft: Array[String] = []
var pending_builder_draft: Dictionary = {} # {"kind": "tower"/"barracks", "options": Array[String]}
var _queued_builder_drafts: Array = []
var pending_relic_draft: Array[String] = []
var shop_offers: Array = []

var debt_black: int = 0
var debt_white: int = 0
var debt_strikes: int = 0

var spins_this_wave: int = 0
var total_spins: int = 0
var reroll_tokens: int = 1
var removal_tokens: int = 1
var free_build_vouchers: int = 0
var barracks_free_skill_rerolls: int = 0

var crayon_box_color: String = "red"
var pinned_uid: int = -1
var pending_swap_pair: Array = []
var telescope_armed: bool = false
var telescope_used_cycle: bool = false
var sorter_used_wave: bool = false
var r13_used_wave: bool = false
var die_bw_used_wave: bool = false
var mix_pity_bonus: float = 0.0

var draft_skips_since_drawer: int = 0
var draft_guarantee_uncommon: bool = false
var first_draft_of_cycle: bool = true
var pending_new_swatch_offers: Array[String] = []

var prev_grid_uids: Dictionary = {}
var last_spin_result: Dictionary = {}
var current_ari_colors: Array[String] = ["red"]
var current_wave_buffs: Dictionary = {}

var _next_card_uid: int = 1
var _next_bench_uid: int = 1
var seed_used: int = 0
var _run_end_logged: bool = false
var _wave_start_city_hp: int = 20
var _waves_cleared_count: int = 0
var _spins_before_wave: int = 0

func _init(seed_val: int = 0, preset_id: String = "classic_15", diff_mode: String = "NORMAL") -> void:
	rng = RandomNumberGenerator.new()
	if seed_val != 0:
		rng.seed = seed_val
	else:
		rng.randomize()
	seed_used = int(rng.seed)
	difficulty = diff_mode if diff_mode != "" else "NORMAL"
	map_preset = BattleEngine.configure_map_preset(preset_id)
	slot_engine = SlotEngine.new()
	battle = BattleEngine.new(rng, map_preset)
	_init_new_run()

func _log_meta() -> Dictionary:
	return {"wave": wave, "cycle": tax_cycle, "phase": phase}

func _pigments_nonzero() -> Dictionary:
	var out: Dictionary = {"black": int(pigments.get("black", 0)), "white": int(pigments.get("white", 0))}
	for k in pigments.keys():
		var v := int(pigments.get(k, 0))
		if v > 0:
			out[String(k)] = v
	return out

func _board_summary() -> Dictionary:
	var t_list: Array = []
	for tp in battle.tower_plots:
		var tw: Dictionary = tp["tower"]
		if not tw.is_empty():
			t_list.append({
				"plot": String(tp["id"]),
				"id": String(tw["tower_id"]),
				"star": int(tw.get("star", 1)),
				"sec": String(tw.get("secondary_color", "")),
			})
	var b_list: Array = []
	for bp in battle.barracks_plots:
		var bd: Dictionary = bp["barracks"]
		if not bd.is_empty():
			b_list.append({
				"plot": String(bp["id"]),
				"id": String(bd["barracks_id"]),
				"star": int(bd.get("star", 1)),
				"skills": Array(bd.get("skills", [])).duplicate(),
			})
	var w_hp: Array = []
	for w in battle.walls:
		w_hp.append({
			"name": String(w["name"]),
			"hp": snappedf(float(w["hp"]), 0.1),
			"max": snappedf(float(w["max_hp"]), 0.1),
			"breached": bool(w["breached"]),
		})
	return {"towers": t_list, "barracks": b_list, "walls": w_hp}

func start_logging(log_dir: String = "res://logs", prefix: String = "playtest") -> String:
	var path := logger.start_session(log_dir, prefix)
	if path == "":
		return ""
	_run_end_logged = false
	var deck_ids: Array[String] = []
	for card in deck:
		deck_ids.append(String(card["id"]))
	var disc: Array[String] = []
	for col in discovered_colors.keys():
		if bool(discovered_colors[col]):
			disc.append(String(col))
	logger.log_event("run_start", _log_meta(), {
		"seed": seed_used,
		"map_preset": map_preset,
		"difficulty": difficulty,
		"started_at": logger.session_started_at,
		"city_hp": city_hp,
		"max_city_hp": max_city_hp,
		"pigments": _pigments_nonzero(),
		"deck_size": deck.size(),
		"deck_ids": deck_ids,
		"relics": relics.duplicate(),
		"discovered_colors": disc,
	})
	return path

func stop_logging(outcome: String = "CLOSED") -> void:
	if logger.enabled and not _run_end_logged:
		_run_end_logged = true
		var disc: Array[String] = []
		for col in discovered_colors.keys():
			if bool(discovered_colors[col]):
				disc.append(String(col))
		logger.log_event("run_end", _log_meta(), {
			"outcome": outcome,
			"wave": wave,
			"cycle": tax_cycle,
			"waves_cleared": _waves_cleared_count,
			"total_spins": total_spins,
			"city_hp": city_hp,
			"max_city_hp": max_city_hp,
			"pigments": _pigments_nonzero(),
			"discovered_colors": disc,
			"relics": relics.duplicate(),
			"deck_size": deck.size(),
			"board": _board_summary(),
			"page_color_pct": int(round(battle.get_restored_color_ratio() * 100.0)),
		})
	logger.close_session()

func _init_new_run() -> void:
	pigments = GameData.STARTING_PIGMENTS.duplicate(true)
	discovered_colors.clear()
	for c in GameData.COMMON_COLORS:
		discovered_colors[c] = true
	unlocked_towers.clear()
	for tid in ["t01_red", "t02_yellow", "t03_sky_blue", "t04_black", "t05_white"]:
		unlocked_towers[tid] = true
	unlocked_barracks.clear()

	deck.clear()
	for sid in GameData.STARTER_DECK:
		deck.append(SlotEngine.make_card(_next_card_uid, sid))
		_next_card_uid += 1

	var preview_grid := slot_engine.draw_grid(deck, relics, {}, rng)
	_sync_prev_grid(preview_grid)
	last_spin_result = {
		"grid": preview_grid,
		"cell_outputs": [],
		"links": [],
		"pigments_gained": {},
		"recipes_dropped": [],
	}

func _sync_prev_grid(grid: Array) -> void:
	prev_grid_uids.clear()
	for idx in range(SlotEngine.GRID_SIZE):
		if grid[idx] != null:
			prev_grid_uids[idx] = int(grid[idx]["uid"])

func get_max_bench() -> int:
	return 8 if relics.has("r19") else BASE_MAX_BENCH

func get_spin_cost() -> int:
	return GameData.calc_spin_cost(spins_this_wave)

func get_tax_due() -> int:
	return GameData.get_tax_due(wave)

func can_spin() -> bool:
	if phase != "PREP":
		return false
	var c := get_spin_cost()
	return int(pigments.get("black", 0)) >= c and int(pigments.get("white", 0)) >= c

func do_spin() -> Dictionary:
	if not can_spin():
		return {"ok": false, "reason": "Not enough Black & White ink or not in PREP phase."}
	var pig_before := _pigments_nonzero()
	var cost := get_spin_cost()
	pigments["black"] = int(pigments["black"]) - cost
	pigments["white"] = int(pigments["white"]) - cost
	spins_this_wave += 1
	total_spins += 1

	var ctx := {
		"prev_grid_uids": prev_grid_uids,
		"pinned_uid": pinned_uid,
		"swap_pair": pending_swap_pair,
		"telescope_active": telescope_armed,
		"crayon_box_color": crayon_box_color,
		"pigments": pigments,
		"unlocked_towers": unlocked_towers,
		"unlocked_barracks": unlocked_barracks,
		"discovered_colors": discovered_colors,
		"next_uid": _next_card_uid,
		"die_bw_used_wave": die_bw_used_wave,
		"painter_pity": false,
	}
	var res := slot_engine.spin(deck, relics, ctx, rng)
	pending_swap_pair.clear()
	if telescope_armed:
		telescope_armed = false
		telescope_used_cycle = true
	_next_card_uid = int(res.get("next_uid", _next_card_uid))
	if bool(res.get("die_bw_used", false)):
		die_bw_used_wave = true

	# Apply pigment gains
	var pg: Dictionary = res.get("pigments_gained", {})
	for k in pg.keys():
		pigments[k] = maxi(0, int(pigments.get(k, 0)) + int(pg[k]))

	# Remove destroyed cards & add newly spawned cards (e.g. bubbles)
	var d_uids: Array = res.get("destroyed_uids", [])
	if not d_uids.is_empty():
		var kept: Array = []
		for card in deck:
			if not d_uids.has(int(card["uid"])):
				kept.append(card)
		deck = kept
	for ac in res.get("added_cards", []):
		deck.append(ac)

	# Recipes
	for rec in res.get("recipes_dropped", []):
		recipes.append(rec)

	# Research unlocks (3/3)
	var r_unlocks := int(res.get("research_unlocks", 0))
	for _u in range(r_unlocks):
		_unlock_next_research_building()

	# Builder & Researcher building drafts (mixed 50/50 Tower/Barracks)
	var b_drafts: Array = res.get("builder_building_drafts", [])
	for bd in b_drafts:
		_queued_builder_drafts.append({"kind": "mixed", "source": "builder", "options": bd})
	var r_drafts: Array = res.get("researcher_building_drafts", [])
	for rd in r_drafts:
		_queued_builder_drafts.append({"kind": "mixed", "source": "researcher", "options": rd})
	_advance_builder_draft_queue()

	# Rerolls & R13
	reroll_tokens += int(res.get("rerolls_gained", 0))
	if bool(res.get("r13_trigger", false)) and not r13_used_wave:
		r13_used_wave = true
		reroll_tokens += 1
	if bool(res.get("guarantee_u", false)):
		draft_guarantee_uncommon = true

	# Wave buffs, Ari & wall mend
	var wb: Dictionary = res.get("wave_buffs", {})
	for k in wb.keys():
		if wb[k] is bool:
			current_wave_buffs[k] = bool(current_wave_buffs.get(k, false)) or bool(wb[k])
		elif wb[k] is int or wb[k] is float:
			current_wave_buffs[k] = maxf(float(current_wave_buffs.get(k, 0.0)), float(wb[k]))
	if float(wb.get("wall_heal_pct", 0.0)) > 0.0:
		battle.mend_weakest_wall(float(wb["wall_heal_pct"]))
	var ac_arr: Array = res.get("ari_colors", [])
	if not ac_arr.is_empty():
		current_ari_colors.clear()
		for ac_id in ac_arr:
			current_ari_colors.append(String(ac_id))

	_sync_prev_grid(res["grid"])
	last_spin_result = res

	# Roll symbol draft
	pending_symbol_draft = SlotEngine.roll_symbol_draft(self, rng)
	first_draft_of_cycle = false
	draft_guarantee_uncommon = false

	var rec_colors: Array[String] = []
	for rec in res.get("recipes_dropped", []):
		rec_colors.append(String(rec.get("out_color", "")))
	var tier_info := PlaytestLogger.classify_spin_tier(res)
	logger.log_event("spin", _log_meta(), {
		"spin_no": total_spins,
		"spin_in_wave": spins_this_wave,
		"cost_bw": cost,
		"pigments_before": pig_before,
		"pigments_gained": Dictionary(pg).duplicate(true),
		"pigments_after": _pigments_nonzero(),
		"links_count": Array(res.get("links", [])).size(),
		"recipes_dropped": rec_colors,
		"research_unlocks": r_unlocks,
		"builder_drafts_count": b_drafts.size() + r_drafts.size(),
		"rerolls_gained": int(res.get("rerolls_gained", 0)),
		"destroyed_count": d_uids.size(),
		"added_count": Array(res.get("added_cards", [])).size(),
		"ari_colors": current_ari_colors.duplicate(),
		"deck_size": deck.size(),
		"tier": String(tier_info["tier"]),
		"score": int(tier_info["score"]),
		"draft_offered": pending_symbol_draft.duplicate(),
	})

	status_log = "Spun (-%d Blk / -%d Wht). Pick a Symbol or interact on the battlefield!" % [cost, cost]
	return {"ok": true, "result": res}

func _advance_builder_draft_queue() -> void:
	if pending_builder_draft.is_empty() and not _queued_builder_drafts.is_empty():
		pending_builder_draft = _queued_builder_drafts.pop_front()

func _try_unlock_next_tower() -> String:
	for tid in ["t06_orange", "t07_green", "t08_purple", "t09_brown", "t10_turquoise", "t11_magenta", "t12_prism"]:
		if not bool(unlocked_towers.get(tid, false)):
			var col := String(GameData.TOWERS[tid]["color"])
			if bool(discovered_colors.get(col, false)):
				unlocked_towers[tid] = true
				var free_card := false
				if relics.has("r25"):
					free_card = add_card_to_bench("tower", tid)
				logger.log_event("research_unlock", _log_meta(), {"kind": "tower", "id": tid, "free_card_r25": free_card})
				status_log = "Research complete! Unlocked %s." % String(GameData.TOWERS[tid]["name"])
				return tid
	return ""

func _try_unlock_next_barracks() -> String:
	for bid in GameData.BARRACKS.keys():
		if not bool(unlocked_barracks.get(bid, false)):
			var ok := true
			for uc in GameData.BARRACKS[bid]["unlock_colors"]:
				if not bool(discovered_colors.get(String(uc), false)):
					ok = false
					break
			if ok:
				unlocked_barracks[bid] = true
				var free_card_b := false
				if relics.has("r25"):
					free_card_b = add_card_to_bench("barracks", bid)
				logger.log_event("research_unlock", _log_meta(), {"kind": "barracks", "id": bid, "free_card_r25": free_card_b})
				status_log = "Research complete! Unlocked %s." % String(GameData.BARRACKS[bid]["name"])
				return bid
	return ""

func _unlock_next_research_building() -> String:
	# Alternate between higher-tier Towers and Barracks when both have eligible colors discovered
	var high_t_cnt := maxi(0, unlocked_towers.size() - 5)
	var b_cnt := unlocked_barracks.size()
	if b_cnt < high_t_cnt:
		var first_b := _try_unlock_next_barracks()
		if first_b != "":
			return first_b
		return _try_unlock_next_tower()
	var first_t := _try_unlock_next_tower()
	if first_t != "":
		return first_t
	return _try_unlock_next_barracks()

func _consume_offered_new_swatches(offered: Array) -> void:
	for oid in offered:
		var osym: Dictionary = GameData.SYMBOLS.get(String(oid), {})
		if String(osym.get("group", "")) == "swatch":
			var ocol := String(osym.get("color", ""))
			if ocol != "":
				pending_new_swatch_offers.erase(ocol)

func pick_symbol_draft(sym_id: String) -> bool:
	if pending_symbol_draft.is_empty() or not pending_symbol_draft.has(sym_id):
		return false
	var offered := pending_symbol_draft.duplicate()
	var from_tax := (phase == "TAX_SYMBOL_DRAFT")
	deck.append(SlotEngine.make_card(_next_card_uid, sym_id))
	_next_card_uid += 1
	var sym: Dictionary = GameData.SYMBOLS.get(sym_id, {})
	_consume_offered_new_swatches(offered)
	pending_symbol_draft.clear()
	draft_skips_since_drawer = 0
	logger.log_event("draft_symbol", _log_meta(), {
		"action": "pick",
		"picked": sym_id,
		"offered": offered,
		"deck_size": deck.size(),
		"reroll_tokens": reroll_tokens,
		"from_tax": from_tax,
	})
	status_log = "Added %s to deck (%d cards)." % [String(sym.get("name", sym_id)), deck.size()]
	if phase == "TAX_SYMBOL_DRAFT":
		phase = "RELIC_DRAFT" if not pending_relic_draft.is_empty() else "SHOP"
		if phase == "SHOP":
			_build_shop_offers()
	return true

func skip_symbol_draft() -> void:
	if pending_symbol_draft.is_empty():
		return
	var offered := pending_symbol_draft.duplicate()
	var from_tax := (phase == "TAX_SYMBOL_DRAFT")
	_consume_offered_new_swatches(offered)
	pending_symbol_draft.clear()
	draft_skips_since_drawer += 1
	logger.log_event("draft_symbol", _log_meta(), {
		"action": "skip",
		"picked": "",
		"offered": offered,
		"deck_size": deck.size(),
		"reroll_tokens": reroll_tokens,
		"from_tax": from_tax,
	})
	status_log = "Skipped Symbol draft."
	if phase == "TAX_SYMBOL_DRAFT":
		phase = "RELIC_DRAFT" if not pending_relic_draft.is_empty() else "SHOP"
		if phase == "SHOP":
			_build_shop_offers()

func reroll_symbol_draft() -> bool:
	if pending_symbol_draft.is_empty() or reroll_tokens <= 0:
		return false
	var old_offered := pending_symbol_draft.duplicate()
	var from_tax := (phase == "TAX_SYMBOL_DRAFT")
	_consume_offered_new_swatches(old_offered)
	reroll_tokens -= 1
	pending_symbol_draft = SlotEngine.roll_symbol_draft(self, rng)
	logger.log_event("draft_symbol", _log_meta(), {
		"action": "reroll",
		"picked": "",
		"old_offered": old_offered,
		"offered": pending_symbol_draft.duplicate(),
		"deck_size": deck.size(),
		"reroll_tokens": reroll_tokens,
		"from_tax": from_tax,
	})
	status_log = "Rerolled Symbol draft!"
	return true

func pick_builder_draft(option_idx: int) -> bool:
	if pending_builder_draft.is_empty():
		return false
	var opts: Array = pending_builder_draft.get("options", [])
	if option_idx < 0 or option_idx >= opts.size():
		return false
	var opt_val = opts[option_idx]
	var kind := String(pending_builder_draft.get("kind", "tower"))
	var item_id := ""
	if opt_val is Dictionary:
		var od: Dictionary = opt_val
		kind = String(od.get("kind", "tower"))
		item_id = String(od.get("id", ""))
	else:
		item_id = String(opt_val)
	if item_id == "":
		return false
	var was_locked := false
	if kind == "barracks":
		was_locked = not bool(unlocked_barracks.get(item_id, false))
		unlocked_barracks[item_id] = true
	else:
		was_locked = not bool(unlocked_towers.get(item_id, false))
		unlocked_towers[item_id] = true

	var bonus_col := ""
	if was_locked:
		var nm := String(GameData.BARRACKS[item_id]["name"]) if (kind == "barracks" and GameData.BARRACKS.has(item_id)) else (String(GameData.TOWERS[item_id]["name"]) if GameData.TOWERS.has(item_id) else item_id)
		var tab_nm := "Nhà" if kind == "barracks" else "Tower"
		status_log = "Unlocked blueprint: %s! Build it anytime from Tab %s." % [nm, tab_nm]
	else:
		# Already unlocked -> reward +2 discovered colored pigments + 1 Free Build Discount Voucher
		var col_pool: Array[String] = []
		for ck in discovered_colors.keys():
			var c_s := String(ck)
			if bool(discovered_colors[ck]) and GameData.is_colored_pigment(c_s):
				col_pool.append(c_s)
		if col_pool.is_empty():
			col_pool = ["red", "yellow", "sky_blue"]
		bonus_col = col_pool[rng.randi_range(0, col_pool.size() - 1)]
		pigments[bonus_col] = int(pigments.get(bonus_col, 0)) + 2
		free_build_vouchers += 1
		status_log = "Blueprint already unlocked! +2 %s & +1 Build Discount Voucher." % GameData.get_color_name(bonus_col)

	var offered_str: Array[String] = []
	for o in opts:
		if o is Dictionary:
			var o_dict: Dictionary = o
			offered_str.append("%s:%s" % [String(o_dict.get("kind", "")), String(o_dict.get("id", ""))])
		else:
			offered_str.append(String(o))
	logger.log_event("draft_builder", _log_meta(), {
		"source": String(pending_builder_draft.get("source", "builder")),
		"kind": kind,
		"picked": item_id,
		"unlocked_new": was_locked,
		"bonus_color": bonus_col,
		"free_build_vouchers": free_build_vouchers,
		"offered": offered_str,
	})
	pending_builder_draft.clear()
	_advance_builder_draft_queue()
	return true

func _blueprint_effective_cost(raw_cost: Dictionary) -> Dictionary:
	var out := raw_cost.duplicate(true)
	if free_build_vouchers > 0 and not out.is_empty():
		var first_k := String(out.keys()[0])
		if int(out[first_k]) > 1:
			out[first_k] = int(out[first_k]) - 1
	return out

func deploy_blueprint(kind: String, item_id: String, plot_id: String) -> bool:
	if phase != "PREP":
		status_log = "Chỉ xây dựng công trình trong pha Chuẩn bị (PREP)."
		return false
	if kind == "tower":
		if not bool(unlocked_towers.get(item_id, false)):
			status_log = "Bản vẽ Trụ chưa mở khóa."
			return false
		var tdef: Dictionary = GameData.TOWERS.get(item_id, {})
		if tdef.is_empty():
			return false
		var cost := _blueprint_effective_cost(tdef.get("cost", {}))
		var used_voucher := (free_build_vouchers > 0 and cost != Dictionary(tdef.get("cost", {})))
		if not can_pay_cost(cost):
			status_log = "Không đủ màu để xây %s." % String(tdef.get("name", item_id))
			return false
		var tp := battle.get_tower_plot(plot_id)
		if tp.is_empty():
			return false
		if Dictionary(tp["tower"]).is_empty():
			_pay_cost(cost)
			if used_voucher:
				free_build_vouchers = maxi(0, free_build_vouchers - 1)
			battle.place_tower(plot_id, item_id, cost)
			logger.log_event("build_action", _log_meta(), {"action": "deploy_blueprint_tower", "plot_id": plot_id, "id": item_id, "cost": cost, "voucher": used_voucher, "pigments_after": _pigments_nonzero()})
			status_log = "Đã xây %s tại %s." % [String(tdef["name"]), plot_id]
			return true
		else:
			var source_tower := {
				"tower_id": item_id,
				"primary_color": String(tdef["color"]),
				"star": 1,
				"secondary_color": "",
				"resonance_stacks": 0,
				"fusion_track": "NONE",
				"prism_catalyst": "",
				"invested_colors": cost.duplicate(true),
			}
			var mres := TowerMergeEngine.execute_merge(source_tower, tp["tower"], unlocked_towers, relics.has("r27"), rng)
			if not bool(mres.get("valid", false)):
				status_log = String(mres.get("reason", "Không thể merge trụ."))
				return false
			_pay_cost(cost)
			if used_voucher:
				free_build_vouchers = maxi(0, free_build_vouchers - 1)
			tp["tower"] = mres["result"]
			if String(mres["result"]["tower_id"]) == "t12_prism" and not bool(discovered_colors.get("prism", false)):
				discovered_colors["prism"] = true
				unlocked_towers["t12_prism"] = true
			var ref_col := String(mres.get("refunded_color", ""))
			if ref_col != "":
				pigments[ref_col] = int(pigments.get(ref_col, 0)) + 1
			logger.log_event("build_action", _log_meta(), {"action": "merge_blueprint_tower", "plot_id": plot_id, "id": item_id, "cost": cost, "voucher": used_voucher, "pigments_after": _pigments_nonzero()})
			status_log = "Merge thành công: %s!" % String(mres.get("title", tdef["name"]))
			return true
	elif kind == "barracks":
		if not bool(unlocked_barracks.get(item_id, false)):
			status_log = "Bản vẽ Nhà lính chưa mở khóa."
			return false
		var bdef: Dictionary = GameData.BARRACKS.get(item_id, {})
		if bdef.is_empty():
			return false
		var cost := _blueprint_effective_cost(bdef.get("cost", {}))
		var used_voucher := (free_build_vouchers > 0 and cost != Dictionary(bdef.get("cost", {})))
		if not can_pay_cost(cost):
			status_log = "Không đủ màu để xây %s." % String(bdef.get("name", item_id))
			return false
		var bp := battle.get_barracks_plot(plot_id)
		if bp.is_empty():
			return false
		if Dictionary(bp["barracks"]).is_empty():
			_pay_cost(cost)
			if used_voucher:
				free_build_vouchers = maxi(0, free_build_vouchers - 1)
			battle.place_barracks(plot_id, item_id, cost)
			logger.log_event("build_action", _log_meta(), {"action": "deploy_blueprint_barracks", "plot_id": plot_id, "id": item_id, "cost": cost, "voucher": used_voucher, "pigments_after": _pigments_nonzero()})
			status_log = "Đã xây %s tại %s (+%d Cap lính). Qua Tab Lính để mua quân!" % [String(bdef["name"]), plot_id, int(bdef.get("pop_cap_base", 4))]
			return true
		else:
			var bd: Dictionary = bp["barracks"]
			if String(bd.get("barracks_id", "")) != item_id or int(bd.get("star", 0)) >= 3:
				status_log = "Chọn ô trống hoặc nhà cùng loại chưa đạt tối đa 3★."
				return false
			_pay_cost(cost)
			if used_voucher:
				free_build_vouchers = maxi(0, free_build_vouchers - 1)
			_apply_barracks_star_up(bd, cost)
			var st_next := int(bd.get("star", 1))
			logger.log_event("build_action", _log_meta(), {"action": "upgrade_blueprint_barracks", "plot_id": plot_id, "id": item_id, "star": st_next, "cost": cost, "pigments_after": _pigments_nonzero()})
			status_log = "Nâng cấp %s lên %d★ (+1 Cap lính)!" % [String(bdef["name"]), st_next]
			return true
	return false

func recruit_soldier(barracks_id: String) -> bool:
	if phase != "PREP" and phase != "COMBAT":
		return false
	var bdef: Dictionary = GameData.BARRACKS.get(barracks_id, {})
	if bdef.is_empty():
		return false
	var cap := battle.get_barracks_type_cap(barracks_id)
	var cur := battle.get_barracks_type_count(barracks_id)
	if cap <= 0:
		status_log = "Hãy xây %s trước để mua lính!" % String(bdef.get("name", barracks_id))
		return false
	if cur >= cap:
		status_log = "Đã đạt giới hạn quân %d/%d cho %s." % [cur, cap, String(bdef.get("name", barracks_id))]
		return false
	var rcost: Dictionary = bdef.get("recruit_cost", {})
	for col in rcost.keys():
		if not GameData.is_colored_pigment(String(col)):
			return false
	if not can_pay_cost(rcost):
		status_log = "Không đủ màu để chiêu mộ %s." % String(bdef.get("name", barracks_id))
		return false
	var spawned := battle.recruit_soldier_from_barracks(barracks_id)
	if spawned.is_empty():
		return false
	_pay_cost(rcost)
	logger.log_event("recruit_soldier", _log_meta(), {
		"barracks_id": barracks_id,
		"cost": rcost,
		"alive_after": battle.get_barracks_type_count(barracks_id),
		"cap": cap,
		"pigments_after": _pigments_nonzero(),
	})
	status_log = "Chiêu mộ +1 %s (%d/%d)." % [String(bdef.get("name", barracks_id)), battle.get_barracks_type_count(barracks_id), cap]
	return true

func place_outer_defense(gx: int, gy: int, tool_kind: String, color_id: String) -> bool:
	if phase != "PREP" and phase != "COMBAT":
		return false
	if not GameData.is_colored_pigment(color_id):
		status_log = "Chỉ dùng màu sắc (không dùng Đen/Trắng) để đặt bẫy & rào chắn."
		return false
	var resolved := "trap_spike" if tool_kind == "trap" else tool_kind
	var tmeta: Dictionary = GameData.OUTER_TOOLS.get(resolved, {})
	if tmeta.is_empty():
		return false
	var cost_q := int(tmeta.get("cost_qty", 2))
	if int(pigments.get(color_id, 0)) < cost_q:
		status_log = "Cần %d %s để đặt %s." % [cost_q, GameData.get_color_name(color_id), String(tmeta["name"])]
		return false
	if not battle.can_place_outer_defense(gx, gy, resolved):
		status_log = "Không thể đặt %s ở ô đó (địa hình không hợp lệ hoặc đã đạt giới hạn)." % String(tmeta["name"])
		return false
	var ok := false
	if resolved == "barricade":
		ok = battle.place_outer_barricade(gx, gy, color_id)
	else:
		ok = battle.place_outer_trap(gx, gy, color_id, resolved)
	if not ok:
		return false
	pigments[color_id] = int(pigments[color_id]) - cost_q
	logger.log_event("outer_defense", _log_meta(), {"kind": resolved, "gx": gx, "gy": gy, "color": color_id, "cost": cost_q})
	status_log = "Đặt %s bằng màu %s (-%d)." % [String(tmeta["name"]), GameData.get_color_name(color_id), cost_q]
	return true

func add_card_to_bench(kind: String, item_id: String) -> bool:
	if bench.size() >= get_max_bench():
		status_log = "Bench is full (%d/%d)! Recycle or merge first." % [bench.size(), get_max_bench()]
		return false
	bench.append({
		"uid": _next_bench_uid,
		"kind": kind,
		"id": item_id,
		"waves_waiting": 0,
	})
	_next_bench_uid += 1
	return true

func recycle_bench_card(bench_idx: int, give_black: bool = true) -> bool:
	if phase != "PREP" or bench_idx < 0 or bench_idx >= bench.size():
		return false
	var removed_card: Dictionary = bench[bench_idx]
	bench.remove_at(bench_idx)
	var col := "black" if give_black else "white"
	pigments[col] = int(pigments.get(col, 0)) + 1
	logger.log_event("bench_recycle", _log_meta(), {
		"kind": String(removed_card["kind"]),
		"id": String(removed_card["id"]),
		"gain_color": col,
		"gain_qty": 1,
		"bench_size": bench.size(),
		"pigments_after": _pigments_nonzero(),
	})
	status_log = "Recycled card for +1 %s." % GameData.get_color_name(col)
	return true

func remove_deck_card(uid: int) -> bool:
	if phase != "PREP" or removal_tokens <= 0 or deck.size() <= 1:
		return false
	for i in range(deck.size()):
		if int(deck[i]["uid"]) == uid:
			var sid := String(deck[i]["id"])
			var nm := String(GameData.SYMBOLS.get(sid, {}).get("name", ""))
			deck.remove_at(i)
			removal_tokens -= 1
			logger.log_event("deck_remove", _log_meta(), {
				"sym_id": sid,
				"deck_size": deck.size(),
				"removal_tokens": removal_tokens,
			})
			status_log = "Removed %s from deck." % nm
			return true
	return false

func toggle_pin_relic(uid: int) -> bool:
	if not relics.has("r09") or phase != "PREP":
		return false
	pinned_uid = -1 if pinned_uid == uid else uid
	logger.log_event("relic_action", _log_meta(), {"relic_id": "r09", "pinned_uid": pinned_uid})
	return true

func activate_telescope() -> bool:
	if not relics.has("r24") or telescope_used_cycle or phase != "PREP":
		return false
	telescope_armed = not telescope_armed
	logger.log_event("relic_action", _log_meta(), {"relic_id": "r24", "armed": telescope_armed})
	return true

func swap_grid_cells_r10(idx_a: int, idx_b: int) -> bool:
	if not relics.has("r10") or phase != "PREP":
		return false
	if idx_a < 0 or idx_a >= SlotEngine.GRID_SIZE or idx_b < 0 or idx_b >= SlotEngine.GRID_SIZE or idx_a == idx_b:
		return false
	pending_swap_pair = [idx_a, idx_b]
	logger.log_event("relic_action", _log_meta(), {"relic_id": "r10", "cell_a": idx_a, "cell_b": idx_b})
	status_log = "Swap Ruler: Swapped cell %d <-> %d for next spin." % [idx_a + 1, idx_b + 1]
	return true

func can_mix_recipe(recipe_idx: int) -> bool:
	if phase != "PREP" or recipe_idx < 0 or recipe_idx >= recipes.size():
		return false
	var rec: Dictionary = recipes[recipe_idx]
	var inputs: Dictionary = rec.get("inputs", {})
	for col in inputs.keys():
		if int(pigments.get(col, 0)) < int(inputs[col]):
			return false
	return true

func mix_recipe(recipe_idx: int) -> Dictionary:
	if not can_mix_recipe(recipe_idx):
		return {"ok": false, "reason": "Insufficient pigments or not in PREP phase."}
	var pig_before := _pigments_nonzero()
	var rec: Dictionary = recipes[recipe_idx]
	var inputs: Dictionary = Dictionary(rec["inputs"]).duplicate(true)
	for col in inputs.keys():
		pigments[col] = int(pigments.get(col, 0)) - int(inputs[col])
	recipes.remove_at(recipe_idx)

	var eff_rate := minf(0.95, float(rec["rate"]) + mix_pity_bonus)
	var success := rng.randf() <= eff_rate
	var out_col := String(rec["out_color"])
	var tier := String(rec.get("tier", ""))
	if success:
		mix_pity_bonus = 0.0
		var qty := int(rec["out_qty"])
		pigments[out_col] = int(pigments.get(out_col, 0)) + qty
		var new_disc := false
		if not bool(discovered_colors.get(out_col, false)):
			discovered_colors[out_col] = true
			pending_new_swatch_offers.append(out_col)
			new_disc = true
		logger.log_event("color_mix", _log_meta(), {
			"out_color": out_col,
			"tier": tier,
			"inputs": inputs,
			"eff_rate": snappedf(eff_rate, 0.01),
			"success": true,
			"out_qty": qty,
			"new_discovery": new_disc,
			"r11_refund": {},
			"pigments_before": pig_before,
			"pigments_after": _pigments_nonzero(),
		})
		status_log = "Mixed +%d %s ink!" % [qty, GameData.get_color_name(out_col)]
		return {"ok": true, "success": true, "color": out_col, "qty": qty}
	else:
		var refund_map: Dictionary = {}
		if relics.has("r11"):
			for col in inputs.keys():
				var ret := int(inputs[col]) / 2
				if ret > 0:
					pigments[col] = int(pigments.get(col, 0)) + ret
					refund_map[String(col)] = ret
			mix_pity_bonus = 0.15
		logger.log_event("color_mix", _log_meta(), {
			"out_color": out_col,
			"tier": tier,
			"inputs": inputs,
			"eff_rate": snappedf(eff_rate, 0.01),
			"success": false,
			"out_qty": 0,
			"new_discovery": false,
			"r11_refund": refund_map,
			"pigments_before": pig_before,
			"pigments_after": _pigments_nonzero(),
		})
		status_log = "Color mix failed!" + (" (Rough Palette refunded 50%% & +15%% pity)" if relics.has("r11") else "")
		return {"ok": true, "success": false}

func _effective_build_cost(base_cost: Dictionary, waves_waiting: int) -> Dictionary:
	var cost := base_cost.duplicate(true)
	if relics.has("r19") and waves_waiting >= 1:
		for col in GameData.COMMON_COLORS:
			if int(cost.get(col, 0)) > 0:
				cost[col] = int(cost[col]) - 1
				if int(cost[col]) <= 0:
					cost.erase(col)
				break
	return cost

func can_pay_cost(cost: Dictionary) -> bool:
	for col in cost.keys():
		if int(pigments.get(col, 0)) < int(cost[col]):
			return false
	return true

func _pay_cost(cost: Dictionary) -> void:
	for col in cost.keys():
		pigments[col] = int(pigments.get(col, 0)) - int(cost[col])

func deploy_bench_card(bench_idx: int, plot_id: String) -> bool:
	if phase != "PREP" or bench_idx < 0 or bench_idx >= bench.size():
		return false
	var card: Dictionary = bench[bench_idx]
	var kind := String(card["kind"])
	var item_id := String(card["id"])
	var wait := int(card.get("waves_waiting", 0))

	if kind == "tower":
		var tdef: Dictionary = GameData.TOWERS.get(item_id, {})
		var cost := _effective_build_cost(tdef.get("cost", {}), wait)
		if not can_pay_cost(cost):
			status_log = "Not enough ink to build %s." % String(tdef.get("name", item_id))
			return false
		if not battle.can_place_tower_on(plot_id):
			return false
		_pay_cost(cost)
		battle.place_tower(plot_id, item_id, cost)
		bench.remove_at(bench_idx)
		logger.log_event("build_action", _log_meta(), {
			"action": "build_tower",
			"plot_id": plot_id,
			"id": item_id,
			"cost": cost,
			"pigments_after": _pigments_nonzero(),
		})
		status_log = "Built %s on %s." % [String(tdef["name"]), plot_id]
		return true
	elif kind == "barracks":
		var bdef: Dictionary = GameData.BARRACKS.get(item_id, {})
		var cost := _effective_build_cost(bdef.get("cost", {}), wait)
		if not can_pay_cost(cost):
			status_log = "Not enough ink to build %s." % String(bdef.get("name", item_id))
			return false
		if not battle.can_place_barracks_on(plot_id):
			return false
		_pay_cost(cost)
		battle.place_barracks(plot_id, item_id, cost)
		bench.remove_at(bench_idx)
		logger.log_event("build_action", _log_meta(), {
			"action": "build_barracks",
			"plot_id": plot_id,
			"id": item_id,
			"cost": cost,
			"pigments_after": _pigments_nonzero(),
		})
		status_log = "Built %s on %s." % [String(bdef["name"]), plot_id]
		return true
	return false

func merge_bench_onto_plot(bench_idx: int, plot_id: String) -> bool:
	if phase != "PREP" or bench_idx < 0 or bench_idx >= bench.size():
		return false
	var card: Dictionary = bench[bench_idx]
	var kind := String(card["kind"])
	var item_id := String(card["id"])
	var wait := int(card.get("waves_waiting", 0))

	if kind == "tower":
		var target_plot := battle.get_tower_plot(plot_id)
		if target_plot.is_empty() or target_plot["tower"].is_empty():
			return false
		var tdef: Dictionary = GameData.TOWERS.get(item_id, {})
		var cost := _effective_build_cost(tdef.get("cost", {}), wait)
		if not can_pay_cost(cost):
			status_log = "Not enough ink to build & merge %s." % String(tdef["name"])
			return false
		var source_tower := {
			"tower_id": item_id,
			"primary_color": String(tdef["color"]),
			"star": 1,
			"secondary_color": "",
			"resonance_stacks": 0,
			"fusion_track": "NONE",
			"prism_catalyst": "",
			"invested_colors": cost.duplicate(true),
		}
		var mres := TowerMergeEngine.execute_merge(source_tower, target_plot["tower"], unlocked_towers, relics.has("r27"), rng)
		if not bool(mres.get("valid", false)):
			status_log = String(mres.get("reason", "Cannot merge towers."))
			return false
		_pay_cost(cost)
		target_plot["tower"] = mres["result"]
		if String(mres["result"]["tower_id"]) == "t12_prism" and not bool(discovered_colors.get("prism", false)):
			discovered_colors["prism"] = true
			unlocked_towers["t12_prism"] = true
		var ref_col := String(mres.get("refunded_color", ""))
		if ref_col != "":
			pigments[ref_col] = int(pigments.get(ref_col, 0)) + 1
		bench.remove_at(bench_idx)
		var res_tw: Dictionary = target_plot["tower"]
		logger.log_event("build_action", _log_meta(), {
			"action": "merge_bench_tower",
			"plot_id": plot_id,
			"id": item_id,
			"result_id": String(res_tw.get("tower_id", "")),
			"result_star": int(res_tw.get("star", 1)),
			"merge_title": String(mres.get("title", "")),
			"cost": cost,
			"refund_color": ref_col,
			"pigments_after": _pigments_nonzero(),
		})
		status_log = "Merged: %s" % String(mres["title"])
		return true

	elif kind == "barracks":
		var bplot := battle.get_barracks_plot(plot_id)
		if bplot.is_empty() or bplot["barracks"].is_empty():
			return false
		var b_data: Dictionary = bplot["barracks"]
		if String(b_data["barracks_id"]) != item_id or int(b_data["star"]) >= 3:
			return false
		var bdef: Dictionary = GameData.BARRACKS[item_id]
		var cost := _effective_build_cost(bdef["cost"], wait)
		if not can_pay_cost(cost):
			return false
		_pay_cost(cost)
		_apply_barracks_star_up(b_data, cost)
		bench.remove_at(bench_idx)
		logger.log_event("build_action", _log_meta(), {
			"action": "merge_bench_barracks",
			"plot_id": plot_id,
			"id": item_id,
			"result_id": item_id,
			"result_star": int(b_data.get("star", 1)),
			"cost": cost,
			"pigments_after": _pigments_nonzero(),
		})
		return true
	return false

func merge_plot_onto_plot(src_plot_id: String, dst_plot_id: String) -> bool:
	if phase != "PREP" or src_plot_id == dst_plot_id:
		return false
	var sp := battle.get_tower_plot(src_plot_id)
	var dp := battle.get_tower_plot(dst_plot_id)
	if sp.is_empty() or dp.is_empty() or sp["tower"].is_empty() or dp["tower"].is_empty():
		return false
	var mres := TowerMergeEngine.execute_merge(sp["tower"], dp["tower"], unlocked_towers, relics.has("r27"), rng)
	if not bool(mres.get("valid", false)):
		status_log = String(mres.get("reason", "Cannot merge these 2 towers."))
		return false
	var src_tw_id := String(sp["tower"].get("tower_id", ""))
	dp["tower"] = mres["result"]
	sp["tower"] = {}
	battle.sync_wall_tower_bonus(src_plot_id)
	if String(mres["result"]["tower_id"]) == "t12_prism" and not bool(discovered_colors.get("prism", false)):
		discovered_colors["prism"] = true
		unlocked_towers["t12_prism"] = true
	var ref_col := String(mres.get("refunded_color", ""))
	if ref_col != "":
		pigments[ref_col] = int(pigments.get(ref_col, 0)) + 1
	var dst_tw: Dictionary = dp["tower"]
	logger.log_event("build_action", _log_meta(), {
		"action": "merge_board_towers",
		"src_plot_id": src_plot_id,
		"plot_id": dst_plot_id,
		"id": src_tw_id,
		"result_id": String(dst_tw.get("tower_id", "")),
		"result_star": int(dst_tw.get("star", 1)),
		"merge_title": String(mres.get("title", "")),
		"cost": {},
		"refund_color": ref_col,
		"pigments_after": _pigments_nonzero(),
	})
	status_log = "Merged on board: %s" % String(mres["title"])
	return true

func paint_tower_secondary(plot_id: String, color_id: String) -> bool:
	if phase != "PREP" or int(pigments.get(color_id, 0)) < 2:
		return false
	var tp := battle.get_tower_plot(plot_id)
	if tp.is_empty() or tp["tower"].is_empty():
		return false
	pigments[color_id] = int(pigments[color_id]) - 2
	var tw: Dictionary = tp["tower"]
	tw["secondary_color"] = color_id
	var inv: Dictionary = tw.get("invested_colors", {})
	inv[color_id] = int(inv.get(color_id, 0)) + 2
	tw["invested_colors"] = inv
	logger.log_event("build_action", _log_meta(), {
		"action": "paint_secondary",
		"plot_id": plot_id,
		"id": String(tw["tower_id"]),
		"secondary_color": color_id,
		"cost": {color_id: 2},
		"pigments_after": _pigments_nonzero(),
	})
	status_log = "Painted %s secondary onto %s (-2 %s)." % [GameData.get_color_name(color_id), String(GameData.TOWERS[tw["tower_id"]]["name"]), GameData.get_color_name(color_id)]
	return true

func upgrade_barracks_with_pigments(plot_id: String) -> bool:
	if phase != "PREP":
		return false
	var bp := battle.get_barracks_plot(plot_id)
	if bp.is_empty() or bp["barracks"].is_empty():
		return false
	var b_data: Dictionary = bp["barracks"]
	var cur_star := int(b_data["star"])
	if cur_star >= 3:
		return false
	var bdef: Dictionary = GameData.BARRACKS[b_data["barracks_id"]]
	var mult := 1.0 if cur_star == 0 else (1.5 if cur_star == 1 else 2.0)
	var cost := {}
	for k in bdef["cost"].keys():
		cost[k] = int(ceil(float(bdef["cost"][k]) * mult))
	if not can_pay_cost(cost):
		status_log = "Not enough ink to upgrade Barracks."
		return false
	_pay_cost(cost)
	_apply_barracks_star_up(b_data, cost)
	logger.log_event("build_action", _log_meta(), {
		"action": "upgrade_barracks",
		"plot_id": plot_id,
		"id": String(b_data["barracks_id"]),
		"result_id": String(b_data["barracks_id"]),
		"result_star": int(b_data["star"]),
		"cost": cost,
		"pigments_after": _pigments_nonzero(),
	})
	return true

func _apply_barracks_star_up(b_data: Dictionary, added_cost: Dictionary) -> void:
	var next_star := mini(3, int(b_data["star"]) + 1)
	b_data["star"] = next_star
	var inv: Dictionary = b_data.get("invested_colors", {})
	for k in added_cost.keys():
		inv[k] = int(inv.get(k, 0)) + int(added_cost[k])
	b_data["invested_colors"] = inv
	var skills: Array = b_data.get("skills", [])
	var r28_bonus := 0.20 if relics.has("r28") else 0.0
	var bdef: Dictionary = GameData.BARRACKS[b_data["barracks_id"]]
	var pool: Array = bdef["skills"]

	var chance := 0.75 if next_star == 1 else (0.65 if next_star == 2 else 0.55)
	chance = minf(0.98, chance + r28_bonus)
	if rng.randf() <= chance and skills.size() < 3:
		_grant_random_barracks_skill(skills, pool)
	# Guarantees at ★2 (>=1 skill) and ★3 (>=2 skills)
	while next_star >= 2 and skills.size() < 1:
		_grant_random_barracks_skill(skills, pool)
	while next_star >= 3 and skills.size() < 2:
		_grant_random_barracks_skill(skills, pool)
	b_data["skills"] = skills
	status_log = "%s upgraded to ★%d (%d Skills)!" % [String(bdef["name"]), next_star, skills.size()]

func _grant_random_barracks_skill(skills: Array, pool: Array) -> void:
	var avail: Array = []
	for s in pool:
		if not skills.has(s["id"]):
			avail.append(s["id"])
	if not avail.is_empty():
		skills.append(String(avail[rng.randi_range(0, avail.size() - 1)]))

func reroll_barracks_skill(plot_id: String) -> bool:
	if phase != "PREP":
		return false
	var bp := battle.get_barracks_plot(plot_id)
	if bp.is_empty() or bp["barracks"].is_empty():
		return false
	var b_data: Dictionary = bp["barracks"]
	if int(b_data["star"]) < 1:
		return false
	var used_free := false
	var reroll_cost: Dictionary = {}
	if barracks_free_skill_rerolls > 0:
		barracks_free_skill_rerolls -= 1
		used_free = true
	elif int(pigments.get("black", 0)) >= 1 and int(pigments.get("white", 0)) >= 1:
		pigments["black"] = int(pigments["black"]) - 1
		pigments["white"] = int(pigments["white"]) - 1
		reroll_cost = {"black": 1, "white": 1}
	else:
		return false
	var bdef: Dictionary = GameData.BARRACKS[b_data["barracks_id"]]
	var skills: Array = b_data["skills"]
	if skills.size() < int(b_data["star"]):
		_grant_random_barracks_skill(skills, bdef["skills"])
	elif not skills.is_empty():
		var idx := rng.randi_range(0, skills.size() - 1)
		skills.remove_at(idx)
		_grant_random_barracks_skill(skills, bdef["skills"])
	b_data["skills"] = skills
	logger.log_event("build_action", _log_meta(), {
		"action": "reroll_barracks_skill",
		"plot_id": plot_id,
		"id": String(b_data["barracks_id"]),
		"used_free": used_free,
		"cost": reroll_cost,
		"skills": skills.duplicate(),
		"pigments_after": _pigments_nonzero(),
	})
	return true

func get_wall_repair_cost(seg_idx: int) -> int:
	if seg_idx >= 0 and seg_idx < battle.walls.size() and bool(battle.walls[seg_idx].get("breached", false)):
		return 2
	return 1

func repair_wall(seg_idx: int, pigment_id: String = "") -> bool:
	if pigment_id == "" and seg_idx >= 0 and seg_idx < battle.walls.size():
		pigment_id = String(battle.walls[seg_idx].get("color", "white"))
	var rep_cost := get_wall_repair_cost(seg_idx)
	if int(pigments.get(pigment_id, 0)) < rep_cost:
		return false
	if not battle.can_repair_wall(seg_idx):
		status_log = "Wall is Breach-Locked, already repairing, or at full HP!"
		return false
	var w_ref: Dictionary = battle.walls[seg_idx]
	var hp_before := snappedf(float(w_ref["hp"]), 0.1)
	var was_breached := bool(w_ref["breached"])
	pigments[pigment_id] = int(pigments[pigment_id]) - rep_cost
	var mode_str := "instant_prep"
	if phase != "COMBAT":
		battle.repair_wall_instant(seg_idx)
		status_log = "Repaired %s to 100%% (-%d %s)." % [String(w_ref["name"]), rep_cost, GameData.get_color_name(pigment_id)]
	else:
		battle.start_wall_repair_combat(seg_idx)
		mode_str = "builder_combat"
		status_log = "Builders dispatched to repair %s (-%d %s)!" % [String(w_ref["name"]), rep_cost, GameData.get_color_name(pigment_id)]
	logger.log_event("repair_wall", _log_meta(), {
		"wall_idx": seg_idx,
		"wall_name": String(w_ref["name"]),
		"pigment_id": pigment_id,
		"cost": rep_cost,
		"mode": mode_str,
		"hp_before": hp_before,
		"hp_after": snappedf(float(w_ref["hp"]), 0.1),
		"was_breached": was_breached,
		"pigments_after": _pigments_nonzero(),
	})
	return true

func _structure_repair_color(raw_color: String) -> String:
	var c := raw_color
	for _i in range(4):
		if GameData.COMMON_COLORS.has(c):
			return c
		var cdef: Dictionary = GameData.COLORS.get(c, {})
		var parents: Array = cdef.get("parents", [])
		if parents.is_empty():
			return "red"
		c = String(parents[0])
	return "red"

func get_structure_repair_cost(plot_id: String) -> Dictionary:
	var sd := battle.get_structure_data(plot_id)
	if sd.is_empty():
		return {"color": "red", "qty": 2}
	var data: Dictionary = sd["data"]
	var col := "red"
	if String(sd["kind"]) == "tower":
		col = _structure_repair_color(String(data.get("primary_color", "red")))
	else:
		var bid := String(data.get("barracks_id", ""))
		var bdef: Dictionary = GameData.BARRACKS.get(bid, {})
		var cost_keys: Array = Dictionary(bdef.get("cost", {})).keys()
		var picked := ""
		for ck in cost_keys:
			if GameData.COMMON_COLORS.has(String(ck)):
				picked = String(ck)
				break
		if picked == "" and not cost_keys.is_empty():
			picked = _structure_repair_color(String(cost_keys[0]))
		col = picked if picked != "" else "red"
	var qty := 1 if (col == "black" or col == "white") else 2
	return {"color": col, "qty": qty}

func repair_structure(plot_id: String) -> bool:
	if not battle.can_repair_structure(plot_id):
		status_log = "Structure is already repairing or at full HP!"
		return false
	var sd := battle.get_structure_data(plot_id)
	var data: Dictionary = sd["data"]
	var cost_info := get_structure_repair_cost(plot_id)
	var col := String(cost_info["color"])
	var qty := int(cost_info["qty"])
	if int(pigments.get(col, 0)) < qty:
		status_log = "Need %d %s Ink to repair." % [qty, GameData.get_color_name(col)]
		return false
	var hp_before := snappedf(float(data.get("hp", 0.0)), 0.1)
	pigments[col] = int(pigments[col]) - qty
	var mode_str := "instant_prep"
	var sname := plot_id
	if String(sd["kind"]) == "tower":
		sname = String(GameData.TOWERS.get(String(data.get("tower_id", "")), {}).get("name", plot_id))
	else:
		sname = String(GameData.BARRACKS.get(String(data.get("barracks_id", "")), {}).get("name", plot_id))
	if phase != "COMBAT":
		battle.repair_structure_instant(plot_id)
		status_log = "Repaired %s to 100%% (-%d %s)." % [sname, qty, GameData.get_color_name(col)]
	else:
		battle.start_structure_repair_combat(plot_id)
		mode_str = "builder_combat"
		status_log = "Builders dispatched to repair %s (-%d %s)!" % [sname, qty, GameData.get_color_name(col)]
	logger.log_event("repair_structure", _log_meta(), {
		"plot_id": plot_id,
		"kind": String(sd["kind"]),
		"name": sname,
		"pigment_id": col,
		"cost": qty,
		"mode": mode_str,
		"hp_before": hp_before,
		"hp_after": snappedf(float(data.get("hp", 0.0)), 0.1),
		"pigments_after": _pigments_nonzero(),
	})
	return true

func get_repair_all_summary() -> Dictionary:
	var sim_pig := pigments.duplicate(true)
	var total_damaged := 0
	var affordable_count := 0
	var costs := {}
	var struct_ids: Array[String] = []
	for tp in battle.tower_plots:
		var tid := String(tp["id"])
		if battle.can_repair_structure(tid):
			struct_ids.append(tid)
	for bp in battle.barracks_plots:
		var bid := String(bp["id"])
		if battle.can_repair_structure(bid):
			struct_ids.append(bid)
	for pid in struct_ids:
		total_damaged += 1
		var ci := get_structure_repair_cost(pid)
		var c_id := String(ci["color"])
		var q := int(ci["qty"])
		costs[c_id] = int(costs.get(c_id, 0)) + q
		if int(sim_pig.get(c_id, 0)) >= q:
			sim_pig[c_id] = int(sim_pig[c_id]) - q
			affordable_count += 1
	var wall_idxs: Array[int] = []
	for wi in range(battle.walls.size()):
		if battle.can_repair_wall(wi):
			wall_idxs.append(wi)
	wall_idxs.sort_custom(func(a: int, b: int) -> bool:
		return float(battle.walls[a]["hp"]) < float(battle.walls[b]["hp"])
	)
	for wi in wall_idxs:
		total_damaged += 1
		var w_col := String(battle.walls[wi].get("color", "red"))
		var w_q := get_wall_repair_cost(wi)
		costs[w_col] = int(costs.get(w_col, 0)) + w_q
		if int(sim_pig.get(w_col, 0)) >= w_q:
			sim_pig[w_col] = int(sim_pig[w_col]) - w_q
			affordable_count += 1
	return {"total_damaged": total_damaged, "affordable_count": affordable_count, "costs": costs}

func repair_all_damaged() -> int:
	if phase == "COMBAT":
		return 0
	var repaired := 0
	var struct_ids: Array[String] = []
	for tp in battle.tower_plots:
		var tid := String(tp["id"])
		if battle.can_repair_structure(tid):
			struct_ids.append(tid)
	for bp in battle.barracks_plots:
		var bid := String(bp["id"])
		if battle.can_repair_structure(bid):
			struct_ids.append(bid)
	for pid in struct_ids:
		if repair_structure(pid):
			repaired += 1
	var wall_idxs: Array[int] = []
	for wi in range(battle.walls.size()):
		if battle.can_repair_wall(wi):
			wall_idxs.append(wi)
	wall_idxs.sort_custom(func(a: int, b: int) -> bool:
		return float(battle.walls[a]["hp"]) < float(battle.walls[b]["hp"])
	)
	for wi in wall_idxs:
		if repair_wall(wi):
			repaired += 1
	if repaired > 0:
		status_log = "Repaired %d damaged walls & structures." % repaired
	return repaired

func coat_barracks(plot_id: String, color_id: String) -> bool:
	if phase != "PREP" and phase != "COMBAT":
		return false
	var bp := battle.get_barracks_plot(plot_id)
	if bp.is_empty() or Dictionary(bp["barracks"]).is_empty():
		return false
	var bd: Dictionary = bp["barracks"]
	var bid := String(bd.get("barracks_id", ""))
	var bdef: Dictionary = GameData.BARRACKS.get(bid, {})
	var btier := String(bdef.get("tier", "U"))
	var unit_cnt := battle.get_barracks_unit_count(plot_id)
	var cost := GameData.calc_coat_color_cost(btier, unit_cnt, color_id)
	if int(pigments.get(color_id, 0)) < cost:
		status_log = "Need %d %s Ink to coat %s." % [cost, GameData.get_color_name(color_id), String(bdef.get("name", plot_id))]
		return false
	pigments[color_id] = int(pigments[color_id]) - cost
	battle.apply_barracks_coat(plot_id, color_id)
	logger.log_event("coat_barracks", _log_meta(), {
		"plot_id": plot_id,
		"barracks_id": bid,
		"color": color_id,
		"unit_count": unit_cnt,
		"cost": cost,
		"pigments_after": _pigments_nonzero(),
	})
	status_log = "Coated %s squad with %s (-%d)!" % [String(bdef.get("name", plot_id)), GameData.get_color_name(color_id), cost]
	return true

func buy_outer_trap(gx: int, gy: int, color_id: String, trap_kind: String = "trap_spike") -> bool:
	if not GameData.is_colored_pigment(color_id):
		color_id = "red"
	return place_outer_defense(gx, gy, trap_kind, color_id)

func buy_outer_barricade(gx: int, gy: int, color_id: String) -> bool:
	if not GameData.is_colored_pigment(color_id):
		color_id = "sky_blue"
	return place_outer_defense(gx, gy, "barricade", color_id)

func hard_color_plot(gx: int, gy: int, ink_color: String = "") -> bool:
	if phase != "PREP" and phase != "COMBAT":
		return false
	var hard := (difficulty == "HARD")
	if not battle.can_hard_color_tile(gx, gy, hard):
		status_log = "Cannot hard-color this tile (%s)." % ("must be adjacent to colored tile" if hard else "already locked or invalid")
		return false
	var use_col := ink_color
	var cost := 0
	if use_col == "":
		cost = battle.get_hard_color_common_cost(gx, gy, hard)
		var best_c := ""
		var best_q := -1
		for cc in GameData.CHROMATIC_COMMON:
			var q := int(pigments.get(cc, 0))
			if q >= cost and q > best_q:
				best_q = q
				best_c = cc
		if best_c == "":
			status_log = "Need %d basic R/Y/B ink to hard-color this plot." % cost
			return false
		use_col = best_c
	elif GameData.COMMON_COLORS.has(use_col):
		cost = battle.get_hard_color_common_cost(gx, gy, hard)
	elif GameData.UNCOMMON_COLORS.has(use_col):
		cost = 2
	elif GameData.RARE_COLORS.has(use_col):
		cost = 2
	elif use_col == "prism":
		cost = 1
	else:
		return false
	if int(pigments.get(use_col, 0)) < cost:
		status_log = "Need %d %s Ink to hard-color." % [cost, GameData.get_color_name(use_col)]
		return false
	var tiles := battle.get_hard_color_brush_tiles(gx, gy, use_col)
	if tiles.is_empty():
		return false
	pigments[use_col] = int(pigments[use_col]) - cost
	var applied := battle.apply_hard_color_tiles(tiles, use_col)
	logger.log_event("hard_color", _log_meta(), {"gx": gx, "gy": gy, "color": use_col, "cost": cost, "tiles": applied, "difficulty": difficulty})
	status_log = "Hard-colored %d plot(s) with %s (-%d)!" % [applied, GameData.get_color_name(use_col), cost]
	_check_color_victory()
	return true

func _check_color_victory() -> bool:
	if phase == "VICTORY" or phase == "GAME_OVER":
		return false
	if battle.get_restored_color_ratio() >= 0.995:
		phase = "VICTORY"
		victory_reason = "COLOR_100"
		battle.trigger_victory_color_bloom()
		logger.log_event("victory", _log_meta(), {
			"reason": "COLOR_100",
			"page_color_pct": int(round(battle.get_restored_color_ratio() * 100.0)),
			"hard_colored_pct": int(round(battle.get_hard_colored_ratio() * 100.0)),
		})
		stop_logging("VICTORY_COLOR")
		status_log = "VICTORY! You restored 100% color to the entire storybook page!"
		return true
	return false

func start_wave() -> bool:
	if phase != "PREP":
		return false
	pending_symbol_draft.clear()
	pending_builder_draft.clear()
	_queued_builder_drafts.clear()
	pinned_uid = -1
	pending_swap_pair.clear()
	telescope_armed = false
	_wave_start_city_hp = city_hp
	_spins_before_wave = spins_this_wave
	phase = "COMBAT"
	battle.setup_wave(wave, current_wave_buffs, current_ari_colors, relics, tax_cycle)
	logger.log_event("wave_start", _log_meta(), {
		"spins_in_prep": _spins_before_wave,
		"city_hp": city_hp,
		"pigments": _pigments_nonzero(),
		"deck_size": deck.size(),
		"bench_size": bench.size(),
		"ari_colors": current_ari_colors.duplicate(),
		"wave_buffs": current_wave_buffs.duplicate(true),
		"board": _board_summary(),
	})
	status_log = "Wave %d/30 started! Ari & Nami hold the citadel." % wave
	return true

func _drain_battle_ink_credits() -> void:
	if battle.black_pending_credit > 0:
		pigments["black"] = int(pigments.get("black", 0)) + battle.black_pending_credit
		battle.black_pending_credit = 0
	if battle.white_pending_credit > 0:
		pigments["white"] = int(pigments.get("white", 0)) + battle.white_pending_credit
		battle.white_pending_credit = 0

func step(delta: float) -> void:
	if phase == "VICTORY":
		battle.step_victory_bloom(delta)
		return
	if phase != "COMBAT":
		battle.step_ambient_vfx(delta)
		return
	battle.step(delta)
	_drain_battle_ink_credits()
	if battle.city_dmg_accum > 0:
		city_hp = maxi(0, city_hp - battle.city_dmg_accum)
		battle.city_dmg_accum = 0
	if city_hp <= 0:
		phase = "GAME_OVER"
		var def_w := battle.get_wave_telemetry()
		def_w["result"] = "DEFEAT"
		def_w["spins_in_prep"] = _spins_before_wave
		def_w["city_hp_before"] = _wave_start_city_hp
		def_w["city_hp_after"] = 0
		def_w["city_hp_lost"] = maxi(0, _wave_start_city_hp)
		def_w["black_earned"] = int(battle.black_earned_wave)
		def_w["white_earned"] = int(battle.white_earned_wave)
		def_w["recovered_pigments"] = Dictionary(battle.recovered_pigments_wave).duplicate(true)
		def_w["pigments_after"] = _pigments_nonzero()
		logger.log_event("wave_end", _log_meta(), def_w)
		stop_logging("GAME_OVER_HP")
		status_log = "The Citadel fell on Wave %d!" % wave
		return
	if battle.is_wave_done():
		_on_wave_cleared()
	else:
		_check_color_victory()

func _on_wave_cleared() -> void:
	# Flush any remaining pending Black/White + recovered pigments (already credited live on kill)
	battle.complete_pending_repairs()
	battle.on_wave_cleared_tile_hardening()
	battle.clear_all_barracks_coats()
	_drain_battle_ink_credits()
	_waves_cleared_count += 1
	var b_add := int(battle.black_earned_wave)
	var w_add := int(battle.white_earned_wave)
	for col in battle.recovered_pigments_wave.keys():
		pigments[col] = int(pigments.get(col, 0)) + int(battle.recovered_pigments_wave[col])
	for card in bench:
		card["waves_waiting"] = int(card.get("waves_waiting", 0)) + 1

	var clr_w := battle.get_wave_telemetry()
	clr_w["result"] = "CLEAR"
	clr_w["spins_in_prep"] = _spins_before_wave
	clr_w["city_hp_before"] = _wave_start_city_hp
	clr_w["city_hp_after"] = city_hp
	clr_w["city_hp_lost"] = maxi(0, _wave_start_city_hp - city_hp)
	clr_w["black_earned"] = b_add
	clr_w["white_earned"] = w_add
	clr_w["recovered_pigments"] = Dictionary(battle.recovered_pigments_wave).duplicate(true)
	clr_w["pigments_after"] = _pigments_nonzero()
	logger.log_event("wave_end", {"wave": wave, "cycle": tax_cycle, "phase": "COMBAT"}, clr_w)

	current_wave_buffs.clear()
	r13_used_wave = false
	die_bw_used_wave = false
	sorter_used_wave = false
	spins_this_wave = 0

	battle.roll_upcoming_wave_dirs(wave + 1)
	if _check_color_victory():
		return
	if wave % 5 == 0:
		phase = "TAX"
		status_log = "Wave %d cleared! Time to pay Black & White Tax." % wave
	else:
		wave += 1
		phase = "PREP"
		status_log = "Wave %d cleared (+%d Blk, +%d Wht)! Prepare for Wave %d." % [wave - 1, b_add, w_add, wave]

func resolve_tax() -> Dictionary:
	if phase != "TAX":
		return {"ok": false}
	var due := get_tax_due()
	var need_b := due + debt_black
	var need_w := due + debt_white
	var paid_b := mini(int(pigments.get("black", 0)), need_b)
	var paid_w := mini(int(pigments.get("white", 0)), need_w)
	pigments["black"] = int(pigments.get("black", 0)) - paid_b
	pigments["white"] = int(pigments.get("white", 0)) - paid_w

	var rem_b := need_b - paid_b
	var rem_w := need_w - paid_w
	var paid_full := (rem_b == 0 and rem_w == 0)
	if paid_full:
		debt_black = 0
		debt_white = 0
		debt_strikes = 0
		if relics.has("r01"):
			removal_tokens += 1
	else:
		debt_black = rem_b
		debt_white = rem_w
		debt_strikes += 1
		if debt_strikes >= 3:
			phase = "GAME_OVER"
			logger.log_event("tax", _log_meta(), {
				"due_each": due,
				"need_black": need_b,
				"need_white": need_w,
				"paid_black": paid_b,
				"paid_white": paid_w,
				"debt_black": debt_black,
				"debt_white": debt_white,
				"debt_strikes": debt_strikes,
				"paid_full": false,
				"pigments_after": _pigments_nonzero(),
				"outcome": "GAME_OVER_DEBT",
			})
			stop_logging("GAME_OVER_DEBT")
			status_log = "Defaulted on 3 consecutive tax cycles — Defeat!"
			return {"ok": true, "game_over": true}

	if wave >= 30:
		phase = "VICTORY"
		victory_reason = "WAVE_30"
		battle.trigger_victory_color_bloom()
		logger.log_event("tax", _log_meta(), {
			"due_each": due,
			"need_black": need_b,
			"need_white": need_w,
			"paid_black": paid_b,
			"paid_white": paid_w,
			"debt_black": debt_black,
			"debt_white": debt_white,
			"debt_strikes": debt_strikes,
			"paid_full": paid_full,
			"pigments_after": _pigments_nonzero(),
			"outcome": "VICTORY",
		})
		stop_logging("VICTORY")
		status_log = "VICTORY! The Ink Tyrant is defeated and full color returns to the page!"
		return {"ok": true, "victory": true}

	logger.log_event("tax", _log_meta(), {
		"due_each": due,
		"need_black": need_b,
		"need_white": need_w,
		"paid_black": paid_b,
		"paid_white": paid_w,
		"debt_black": debt_black,
		"debt_white": debt_white,
		"debt_strikes": debt_strikes,
		"paid_full": paid_full,
		"pigments_after": _pigments_nonzero(),
		"outcome": "PAID" if paid_full else "DEBT",
	})

	# Prepare 3-Step Tax Flow: Tax Paid -> Pick 1/3 Symbol -> Choose 1/3 Relic Item -> Shop
	pending_symbol_draft = SlotEngine.roll_symbol_draft(self, rng)

	var avail: Array[String] = []
	for rid in GameData.RELICS.keys():
		if not relics.has(rid):
			avail.append(rid)
	for i in range(avail.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := avail[i]
		avail[i] = avail[j]
		avail[j] = tmp
	pending_relic_draft.clear()
	for i in range(mini(3, avail.size())):
		pending_relic_draft.append(avail[i])

	if not pending_symbol_draft.is_empty():
		phase = "TAX_SYMBOL_DRAFT"
	elif not pending_relic_draft.is_empty():
		phase = "RELIC_DRAFT"
	else:
		phase = "SHOP"
		_build_shop_offers()
	return {"ok": true, "debt_strikes": debt_strikes}

func pick_relic(relic_id: String) -> bool:
	if phase != "RELIC_DRAFT":
		return false
	var offered := pending_relic_draft.duplicate()
	var picked_id := ""
	if relic_id != "" and pending_relic_draft.has(relic_id) and not relics.has(relic_id):
		relics.append(relic_id)
		picked_id = relic_id
	logger.log_event("draft_relic", _log_meta(), {
		"action": "pick" if picked_id != "" else "skip",
		"picked": picked_id,
		"offered": offered,
		"relics_count": relics.size(),
	})
	pending_relic_draft.clear()
	_build_shop_offers()
	phase = "SHOP"
	return true

func _build_shop_offers() -> void:
	shop_offers.clear()
	# 1. Eligible Color Recipe
	var eligible_recipes: Array[String] = []
	for rk in GameData.RECIPES.keys():
		var rec: Dictionary = GameData.RECIPES[rk]
		var ok := true
		for inp in rec["inputs"].keys():
			if not bool(discovered_colors.get(String(inp), false)):
				ok = false
				break
		if ok:
			eligible_recipes.append(rk)
	if not eligible_recipes.is_empty():
		var rk := String(eligible_recipes[rng.randi_range(0, eligible_recipes.size() - 1)])
		var rd: Dictionary = GameData.RECIPES[rk]
		var rec_data := {"out_color": rk, "inputs": rd["inputs"].duplicate(true), "out_qty": int(rd["out_qty"]), "rate": float(rd["rate"]), "tier": String(rd["tier"])}
		if bool(rd.get("random_4th", false)):
			var c4 := String(GameData.ALL_CU_COLORS[rng.randi_range(0, GameData.ALL_CU_COLORS.size() - 1)])
			rec_data["fourth_color"] = c4
			rec_data["inputs"][c4] = int(rec_data["inputs"].get(c4, 0)) + 1
		var cost_bw := 2 if rd["tier"] == "U" else (3 if rd["tier"] == "R" else 4)
		shop_offers.append({"kind": "recipe", "recipe": rec_data, "cost_black": cost_bw, "cost_white": cost_bw, "bought": false})

	# 2. 1-2 Limited Tower / Barracks cards
	var t_pool := []
	for tid in unlocked_towers.keys():
		if bool(unlocked_towers[tid]) and bool(GameData.TOWERS[tid].get("draftable", true)):
			t_pool.append(tid)
	if not t_pool.is_empty():
		var pick_t := String(t_pool[rng.randi_range(0, t_pool.size() - 1)])
		shop_offers.append({"kind": "tower_card", "id": pick_t, "cost_black": 2, "cost_white": 2, "bought": false})
	var b_pool := []
	for bid in unlocked_barracks.keys():
		if bool(unlocked_barracks[bid]):
			b_pool.append(bid)
	if not b_pool.is_empty():
		var pick_b := String(b_pool[rng.randi_range(0, b_pool.size() - 1)])
		shop_offers.append({"kind": "barracks_card", "id": pick_b, "cost_black": 3, "cost_white": 3, "bought": false})

	# 3. Symbol Removal service
	shop_offers.append({"kind": "removal_token", "cost_black": 2, "cost_white": 2, "bought": false})

	# 4. R18 Backup Pattern Cabinet: bespoke recipe order
	if relics.has("r18") and not eligible_recipes.is_empty():
		var rk2 := String(eligible_recipes[0])
		var rd2: Dictionary = GameData.RECIPES[rk2]
		shop_offers.append({"kind": "recipe", "recipe": {"out_color": rk2, "inputs": rd2["inputs"].duplicate(true), "out_qty": int(rd2["out_qty"]), "rate": float(rd2["rate"]), "tier": String(rd2["tier"])}, "cost_black": 2, "cost_white": 2, "bought": false, "r18": true})

func buy_shop_offer(offer_idx: int) -> bool:
	if phase != "SHOP" or offer_idx < 0 or offer_idx >= shop_offers.size():
		return false
	var off: Dictionary = shop_offers[offer_idx]
	if bool(off.get("bought", false)):
		return false
	var cb := int(off.get("cost_black", 0))
	var cw := int(off.get("cost_white", 0))
	if int(pigments.get("black", 0)) < cb or int(pigments.get("white", 0)) < cw:
		return false
	var kind := String(off["kind"])
	if (kind == "tower_card" or kind == "barracks_card") and bench.size() >= get_max_bench():
		return false
	pigments["black"] = int(pigments["black"]) - cb
	pigments["white"] = int(pigments["white"]) - cw
	off["bought"] = true
	if kind == "recipe":
		recipes.append(off["recipe"])
	elif kind == "tower_card":
		add_card_to_bench("tower", String(off["id"]))
	elif kind == "barracks_card":
		add_card_to_bench("barracks", String(off["id"]))
	elif kind == "removal_token":
		removal_tokens += 1
	logger.log_event("shop", _log_meta(), {
		"action": "buy",
		"kind": kind,
		"id": String(off.get("id", "")),
		"out_color": String(off.get("recipe", {}).get("out_color", "")),
		"cost_black": cb,
		"cost_white": cw,
		"pigments_after": _pigments_nonzero(),
	})
	return true

func finish_shop() -> void:
	if phase != "SHOP":
		return
	wave += 1
	tax_cycle += 1
	first_draft_of_cycle = true
	telescope_used_cycle = false
	var auto_added := ""
	if tax_cycle == 2:
		deck.append(SlotEngine.make_card(_next_card_uid, "s38_researcher"))
		_next_card_uid += 1
		auto_added = "s38_researcher"
	if relics.has("r28"):
		barracks_free_skill_rerolls = maxi(1, barracks_free_skill_rerolls)
	battle.level_up_nami(tax_cycle)
	battle.sync_builders_for_cycle(tax_cycle)
	phase = "PREP"
	logger.log_event("shop", _log_meta(), {
		"action": "finish",
		"next_wave": wave,
		"next_cycle": tax_cycle,
		"auto_added_symbol": auto_added,
		"deck_size": deck.size(),
		"pigments_after": _pigments_nonzero(),
	})
	status_log = "Entered Cycle %d (Wave %d)! Nami grew stronger." % [tax_cycle, wave]
	if auto_added != "":
		status_log += " +1 Researcher added to Deck!"
