class_name SlotEngine
extends RefCounted

const GRID_COLS := 5
const GRID_ROWS := 4
const GRID_SIZE := 20

const DIRS_8 := [
	Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
	Vector2i(-1, 0),                    Vector2i(1, 0),
	Vector2i(-1, 1),  Vector2i(0, 1),  Vector2i(1, 1),
]

static func make_card(uid: int, sym_id: String, extra: Dictionary = {}) -> Dictionary:
	var sym: Dictionary = GameData.SYMBOLS.get(sym_id, {})
	var card := {
		"uid": uid,
		"id": sym_id,
		"timer": int(sym.get("timer", -1)),
		"progress": 0,
		"permanent_bonus": 0,
		"color_tag": String(extra.get("color_tag", "")),
		"uses_left": int(sym.get("uses", -1)),
	}
	return card

static func _neighbors_of(idx: int, telescope_active: bool = false) -> Array[int]:
	var out: Array[int] = []
	if telescope_active:
		for i in range(GRID_SIZE):
			if i != idx:
				out.append(i)
		return out
	var x := idx % GRID_COLS
	var y := idx / GRID_COLS
	for d in DIRS_8:
		var nx: int = x + int(d.x)
		var ny: int = y + int(d.y)
		if nx >= 0 and nx < GRID_COLS and ny >= 0 and ny < GRID_ROWS:
			out.append(ny * GRID_COLS + nx)
	return out

static func _find_card_idx_by_uid(deck: Array, uid: int) -> int:
	for i in range(deck.size()):
		if int(deck[i]["uid"]) == uid:
			return i
	return -1

static func _least_chromatic_color(pigments: Dictionary) -> String:
	var best_col := "red"
	var best_val := 999999
	for col in GameData.CHROMATIC_COMMON:
		var v := int(pigments.get(col, 0))
		if v < best_val:
			best_val = v
			best_col = col
	return best_col

static func _cell_swatch_color(card: Dictionary, crayon_box_color: String) -> String:
	if card.is_empty():
		return ""
	var sid := String(card["id"])
	var sym: Dictionary = GameData.SYMBOLS.get(sid, {})
	if String(sym.get("group", "")) == "swatch":
		return String(sym.get("color", ""))
	if sid == "s21_crayon_box":
		return crayon_box_color if crayon_box_color != "" else "red"
	if sid == "tok_flower":
		var ct := String(card.get("color_tag", "red"))
		return ct if ct != "" else "red"
	return ""

static func _pick_weighted_tier(weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for t in GameData.RARITY_ORDER:
		total += float(weights.get(t, 0.0))
	if total <= 0.0:
		return "C"
	var roll := rng.randf() * total
	var acc := 0.0
	for t in GameData.RARITY_ORDER:
		acc += float(weights.get(t, 0.0))
		if roll <= acc:
			return t
	return "C"

static func roll_builder_tower_draft(adj_tiers: Array, unlocked_towers: Dictionary, has_r26: bool, rng: RandomNumberGenerator) -> Array[String]:
	var weights := GameData.get_builder_pair_weights(adj_tiers, has_r26)
	var target_count := 4 if (has_r26 and adj_tiers.size() >= 2) else 3
	# Build per-tier unlocked pools, redistributing empty tier weights
	var pools := {}
	var active_weights := {}
	for t in GameData.RARITY_ORDER:
		var p := GameData.get_unlocked_towers_of_tier(unlocked_towers, t)
		pools[t] = p
		active_weights[t] = float(weights.get(t, 0.0)) if not p.is_empty() else 0.0

	var out: Array[String] = []
	var guard := 0
	while out.size() < target_count and guard < 80:
		guard += 1
		var tier := _pick_weighted_tier(active_weights, rng)
		var pool: Array = pools.get(tier, [])
		if pool.is_empty():
			pool = pools["C"]
		if pool.is_empty():
			break
		var cand: String = pool[rng.randi_range(0, pool.size() - 1)]
		if not out.has(cand):
			out.append(cand)
	# Allow duplicates only if fewer than target_count unique unlocked towers exist in eligible tiers
	while out.size() < target_count and not pools["C"].is_empty():
		var cpool: Array = pools["C"]
		out.append(String(cpool[rng.randi_range(0, cpool.size() - 1)]))
	return out

static func roll_builder_barracks_draft(adj_tiers: Array, unlocked_barracks: Dictionary, has_r26: bool, rng: RandomNumberGenerator) -> Array[String]:
	var weights := GameData.get_builder_pair_weights(adj_tiers, has_r26)
	var u_pool := GameData.get_unlocked_barracks_of_tier(unlocked_barracks, "U")
	var r_pool := GameData.get_unlocked_barracks_of_tier(unlocked_barracks, "R")
	var all_pool: Array[String] = []
	for b in u_pool:
		all_pool.append(b)
	for b in r_pool:
		all_pool.append(b)
	if all_pool.is_empty():
		return []

	var target_count := mini(all_pool.size(), 4 if (has_r26 and adj_tiers.size() >= 2) else 3)
	var out: Array[String] = []
	var w_u := float(weights.get("C", 0.0)) + float(weights.get("U", 0.0)) if not u_pool.is_empty() else 0.0
	var w_r := float(weights.get("R", 0.0)) + float(weights.get("RAINBOW", 0.0)) if not r_pool.is_empty() else 0.0
	var guard := 0
	while out.size() < target_count and guard < 50:
		guard += 1
		var pick_r := (w_u + w_r > 0.0) and (rng.randf() * (w_u + w_r) > w_u) and not r_pool.is_empty()
		var pool := r_pool if pick_r or u_pool.is_empty() else u_pool
		var cand: String = pool[rng.randi_range(0, pool.size() - 1)]
		if not out.has(cand):
			out.append(cand)
	return out

static func roll_builder_building_draft(adj_tiers: Array, unlocked_towers: Dictionary, unlocked_barracks: Dictionary, has_r26: bool, rng: RandomNumberGenerator) -> Array:
	var weights := GameData.get_builder_pair_weights(adj_tiers, has_r26)
	var target_count := 4 if (has_r26 and adj_tiers.size() >= 2) else 3
	var t_pools := {}
	var t_weights := {}
	var b_pools := {}
	var b_weights := {}
	for t in GameData.RARITY_ORDER:
		var tp := GameData.get_unlocked_towers_of_tier(unlocked_towers, t)
		t_pools[t] = tp
		t_weights[t] = float(weights.get(t, 0.0)) if not tp.is_empty() else 0.0
		var bp := GameData.get_unlocked_barracks_of_tier(unlocked_barracks, t)
		b_pools[t] = bp
		b_weights[t] = float(weights.get(t, 0.0)) if not bp.is_empty() else 0.0

	var out: Array = []
	var picked_keys := {}
	var guard := 0
	while out.size() < target_count and guard < 120:
		guard += 1
		var rem_t: Array = []
		var rem_b: Array = []
		for t in GameData.RARITY_ORDER:
			for tid in t_pools[t]:
				if not picked_keys.has("tower:" + String(tid)):
					rem_t.append(tid)
			for bid in b_pools[t]:
				if not picked_keys.has("barracks:" + String(bid)):
					rem_b.append(bid)
		if rem_t.is_empty() and rem_b.is_empty():
			break
		var pick_tower := (rng.randf() < 0.5) if (not rem_t.is_empty() and not rem_b.is_empty()) else (not rem_t.is_empty())
		var kind := "tower" if pick_tower else "barracks"
		var k_pools := t_pools if pick_tower else b_pools
		var k_w := t_weights if pick_tower else b_weights
		var tier := _pick_weighted_tier(k_w, rng)
		var pool: Array = []
		for cid in k_pools.get(tier, []):
			if not picked_keys.has(kind + ":" + String(cid)):
				pool.append(cid)
		if pool.is_empty():
			pool = rem_t if pick_tower else rem_b
		if pool.is_empty():
			continue
		var cand := String(pool[rng.randi_range(0, pool.size() - 1)])
		picked_keys[kind + ":" + cand] = true
		out.append({"kind": kind, "id": cand})
	return out

static func roll_researcher_building_draft(adj_tiers: Array, discovered_colors: Dictionary, has_r25: bool, rng: RandomNumberGenerator) -> Dictionary:
	var t_cands: Array = []
	for tid in GameData.TOWERS.keys():
		var tdef: Dictionary = GameData.TOWERS[tid]
		if not bool(tdef.get("draftable", true)) or String(tdef.get("tier", "C")) == "C":
			continue
		var reqs := GameData.get_building_color_reqs("tower", String(tid))
		var ok := not reqs.is_empty()
		for c in reqs:
			if not bool(discovered_colors.get(c, false)):
				ok = false
				break
		if ok:
			var t_str := String(tdef.get("tier", "U"))
			var tm := 1.7 if t_str == "RAINBOW" else (1.35 if t_str == "R" else 1.0)
			t_cands.append({"kind": "tower", "id": String(tid), "weight": (1.0 + 0.5 * float(reqs.size())) * tm})

	var b_cands: Array = []
	for bid in GameData.BARRACKS.keys():
		var bdef: Dictionary = GameData.BARRACKS[bid]
		if String(bdef.get("tier", "U")) == "C":
			continue
		var reqs_b := GameData.get_building_color_reqs("barracks", String(bid))
		var ok_b := not reqs_b.is_empty()
		for c in reqs_b:
			if not bool(discovered_colors.get(c, false)):
				ok_b = false
				break
		if ok_b:
			var bt_str := String(bdef.get("tier", "U"))
			var btm := 1.35 if bt_str == "R" else 1.0
			b_cands.append({"kind": "barracks", "id": String(bid), "weight": (1.0 + 0.5 * float(reqs_b.size())) * btm})

	if t_cands.is_empty() and b_cands.is_empty():
		return {"triggered": false, "chance": 0.0, "options": []}

	var disc_high := 0
	for hc in ["orange", "green", "purple", "brown", "turquoise", "magenta", "prism"]:
		if bool(discovered_colors.get(hc, false)):
			disc_high += 1
	var tier_bonus := 0.0
	for ts in adj_tiers:
		var t_s := String(ts)
		if t_s == "RAINBOW":
			tier_bonus = maxf(tier_bonus, 0.35)
		elif t_s == "R":
			tier_bonus = maxf(tier_bonus, 0.25)
		elif t_s == "U":
			tier_bonus = maxf(tier_bonus, 0.15)
	var chance := clampf(0.25 + 0.12 * float(disc_high) + 0.15 * float(maxi(0, adj_tiers.size() - 1)) + tier_bonus + (0.15 if has_r25 else 0.0), 0.0, 0.90)
	if rng.randf() > chance:
		return {"triggered": false, "chance": chance, "options": []}

	var opts: Array = []
	var picked := {}
	var guard := 0
	while opts.size() < 3 and guard < 60:
		guard += 1
		var rem_t: Array = []
		for tc in t_cands:
			if not picked.has("tower:" + String(tc["id"])):
				rem_t.append(tc)
		var rem_b: Array = []
		for bc in b_cands:
			if not picked.has("barracks:" + String(bc["id"])):
				rem_b.append(bc)
		if rem_t.is_empty() and rem_b.is_empty():
			break
		var pick_t := (rng.randf() < 0.5) if (not rem_t.is_empty() and not rem_b.is_empty()) else (not rem_t.is_empty())
		var pool := rem_t if pick_t else rem_b
		var wsum := 0.0
		for item in pool:
			wsum += float(item["weight"])
		var roll := rng.randf() * maxf(0.001, wsum)
		var acc := 0.0
		var chosen: Dictionary = pool[0]
		for item in pool:
			acc += float(item["weight"])
			if roll <= acc:
				chosen = item
				break
		var k_id := String(chosen["kind"]) + ":" + String(chosen["id"])
		picked[k_id] = true
		opts.append({"kind": String(chosen["kind"]), "id": String(chosen["id"])})
	return {"triggered": true, "chance": chance, "options": opts}

static func roll_symbol_draft(run_state: Variant, rng: RandomNumberGenerator) -> Array[String]:
	var cycle_idx := mini(3, maxi(0, int(run_state.tax_cycle) - 1))
	var base_w: Dictionary = GameData.DRAFT_WEIGHTS_BY_CYCLE[cycle_idx].duplicate(true)
	var want_four: bool = int(run_state.draft_skips_since_drawer) >= 3 and bool(run_state.relics.has("r06"))
	var guarantee_u: bool = bool(run_state.draft_guarantee_uncommon) or want_four
	var target_size := 4 if want_four else 3

	var by_r := {"C": [], "U": [], "R": [], "RAINBOW": []}
	for sid in GameData.SYMBOLS.keys():
		var sym: Dictionary = GameData.SYMBOLS[sid]
		if not bool(sym.get("draftable", true)):
			continue
		var grp := String(sym.get("group", ""))
		if grp == "swatch":
			var cid := String(sym.get("color", ""))
			if not bool(run_state.discovered_colors.get(cid, false)):
				continue
		elif grp == "tower_sym":
			var t := String(sym.get("tier", "C"))
			if t != "C" and GameData.get_unlocked_towers_of_tier(run_state.unlocked_towers, t).is_empty() and GameData.get_unlocked_barracks_of_tier(run_state.unlocked_barracks, t).is_empty():
				continue
		elif grp == "barracks_sym":
			var bt := String(sym.get("tier", "U"))
			if GameData.get_unlocked_barracks_of_tier(run_state.unlocked_barracks, bt).is_empty():
				continue
		var r := String(sym.get("rarity", "C"))
		if by_r.has(r):
			by_r[r].append(sid)

	var chosen: Array[String] = []
	# Priority 1: Pending newly discovered swatch
	if not run_state.pending_new_swatch_offers.is_empty():
		var col_id := String(run_state.pending_new_swatch_offers[0])
		for sid in GameData.SYMBOLS.keys():
			if String(GameData.SYMBOLS[sid].get("group", "")) == "swatch" and String(GameData.SYMBOLS[sid].get("color", "")) == col_id:
				chosen.append(sid)
				break

	# Priority 2: R08 Swatch Case first spin of cycle guarantees Painter or Researcher if <2
	if bool(run_state.first_draft_of_cycle) and run_state.relics.has("r08") and chosen.size() < target_size:
		var p_cnt := 0
		var r_cnt := 0
		for c in run_state.deck:
			if String(c["id"]) == "s13_painter":
				p_cnt += 1
			elif String(c["id"]) == "s38_researcher":
				r_cnt += 1
		if p_cnt < 2 and not chosen.has("s13_painter"):
			chosen.append("s13_painter")
		elif r_cnt < 2 and not chosen.has("s38_researcher"):
			chosen.append("s38_researcher")

	if guarantee_u and chosen.size() < target_size:
		var upool := []
		for u_id in by_r["U"]:
			if not chosen.has(u_id):
				upool.append(u_id)
		for r_id in by_r["R"]:
			if not chosen.has(r_id):
				upool.append(r_id)
		if not upool.is_empty():
			chosen.append(String(upool[rng.randi_range(0, upool.size() - 1)]))

	var guard := 0
	while chosen.size() < target_size and guard < 80:
		guard += 1
		var r := _pick_weighted_tier(base_w, rng)
		var pool: Array = by_r.get(r, [])
		if pool.is_empty():
			pool = by_r["C"]
		var cand := String(pool[rng.randi_range(0, pool.size() - 1)])
		if not chosen.has(cand):
			chosen.append(cand)
	return chosen

func draw_grid(deck: Array, relics: Array, context: Dictionary, rng: RandomNumberGenerator) -> Array:
	var prev_grid_uids: Dictionary = context.get("prev_grid_uids", {})
	var pinned_uid := int(context.get("pinned_uid", -1))
	var grid: Array = []
	grid.resize(GRID_SIZE)
	for i in range(GRID_SIZE):
		grid[i] = null

	var used_uids := {}
	# R09 Paper Pin
	if pinned_uid > 0 and relics.has("r09"):
		for idx in prev_grid_uids.keys():
			if int(prev_grid_uids[idx]) == pinned_uid:
				var di := _find_card_idx_by_uid(deck, pinned_uid)
				if di >= 0 and int(idx) >= 0 and int(idx) < GRID_SIZE:
					grid[int(idx)] = deck[di]
					used_uids[pinned_uid] = true
				break

	var avail_cells: Array[int] = []
	for i in range(GRID_SIZE):
		if grid[i] == null:
			avail_cells.append(i)
	for i in range(avail_cells.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := avail_cells[i]
		avail_cells[i] = avail_cells[j]
		avail_cells[j] = tmp

	var remaining: Array = []
	for c in deck:
		if not used_uids.has(int(c["uid"])):
			remaining.append(c)
	for i in range(remaining.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = remaining[i]
		remaining[i] = remaining[j]
		remaining[j] = tmp

	var draw_n := mini(avail_cells.size(), remaining.size())
	for k in range(draw_n):
		grid[avail_cells[k]] = remaining[k]
	return grid

func spin(deck: Array, relics: Array, context: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var grid := draw_grid(deck, relics, context, rng)
	var swap_pair: Array = context.get("swap_pair", [])
	if swap_pair.size() == 2 and relics.has("r10"):
		var a := int(swap_pair[0])
		var b := int(swap_pair[1])
		if a >= 0 and a < GRID_SIZE and b >= 0 and b < GRID_SIZE and a != b:
			var tmp = grid[a]
			grid[a] = grid[b]
			grid[b] = tmp
	return evaluate_grid(grid, deck, relics, context, rng)

func evaluate_grid(grid: Array, deck: Array, relics: Array, context: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var telescope := bool(context.get("telescope_active", false)) and relics.has("r24")
	var crayon_col := String(context.get("crayon_box_color", "red"))
	var pigments_snap: Dictionary = context.get("pigments", {}).duplicate(true)
	var unlocked_towers: Dictionary = context.get("unlocked_towers", {})
	var unlocked_barracks: Dictionary = context.get("unlocked_barracks", {})
	var discovered_colors: Dictionary = context.get("discovered_colors", {})
	var next_uid := int(context.get("next_uid", 5000))
	var die_bw_used := bool(context.get("die_bw_used_wave", false))
	var painter_pity := bool(context.get("painter_pity", false))

	var cell_outputs: Array = []
	cell_outputs.resize(GRID_SIZE)
	for i in range(GRID_SIZE):
		cell_outputs[i] = {"pigments": {}, "mult": 1, "note": ""}

	var pigments_gained := {}
	var links: Array = []
	var recipes_dropped: Array = []
	var research_unlocks := 0
	var builder_tower_drafts: Array = []
	var builder_barracks_drafts: Array = []
	var builder_building_drafts: Array = []
	var researcher_building_drafts: Array = []
	var destroyed_uids: Array[int] = []
	var added_cards: Array = []
	var rerolls_gained := 0
	var guarantee_u := false
	var painter_lacked_combo := false
	var painter_present := false

	var wave_buffs := {
		"black_shred": 0.0,
		"wall_shield_pct": 0.0,
		"orange_dmg": 0.0,
		"orange_aoe": 0.0,
		"green_dur": 0.0,
		"purple_chain": 0,
		"purple_range": 0.0,
		"brown_shred_dur": 0.0,
		"turquoise_freeze": 0.0,
		"magenta_aoe": 0.0,
		"prism_radius": 0.0,
		"prism_aspd": 0.0,
		"thief_mark": false,
		"thief_slow": false,
		"wall_heal_pct": 0.0,
		"wall_dr_15s": false,
		"collector_speed": 0.0,
		"roller_slow": false,
		"cavalry_aspd": 0.0,
		"nami_dmg": 0.0,
	}

	var _add_pigment := func(col: String, qty: int, cell_i: int = -1) -> void:
		if qty <= 0 or col == "":
			return
		pigments_gained[col] = int(pigments_gained.get(col, 0)) + qty
		pigments_snap[col] = int(pigments_snap.get(col, 0)) + qty
		if cell_i >= 0:
			var co: Dictionary = cell_outputs[cell_i]["pigments"]
			co[col] = int(co.get(col, 0)) + qty

	# 1. Painter (S13) recipe drops
	for idx in range(GRID_SIZE):
		var c = grid[idx]
		if c == null or String(c["id"]) != "s13_painter":
			continue
		painter_present = true
		var nbs := _neighbors_of(idx, telescope)
		var nb_colors := {}
		var bonus_rate := 0.08 if relics.has("r03") else 0.0
		if painter_pity:
			bonus_rate += 0.15
		for ni in nbs:
			var nc = grid[ni]
			if nc == null:
				continue
			var scol := _cell_swatch_color(nc, crayon_col)
			if scol != "":
				nb_colors[scol] = ni
			var nsid := String(nc["id"])
			if nsid == "s14_palette":
				bonus_rate += 0.08
			elif nsid == "s22_lamp" and int(nc.get("uses_left", 0)) != 0:
				bonus_rate += 0.12
			elif nsid == "s24_bucket":
				bonus_rate += 0.10
			elif nsid == "s35_wand":
				bonus_rate += 0.15
		bonus_rate = minf(0.20, bonus_rate)

		var eligible: Array = []
		for rkey in GameData.RECIPES.keys():
			var rec: Dictionary = GameData.RECIPES[rkey]
			var ok := true
			for inp in rec["inputs"].keys():
				if not nb_colors.has(inp):
					ok = false
					break
			if ok:
				eligible.append(rkey)
		if eligible.is_empty():
			painter_lacked_combo = true
			continue

		var tier_w := {"U": 5.0, "R": 2.0, "RAINBOW": 1.0}
		var wsum := 0.0
		for rk in eligible:
			wsum += float(tier_w.get(String(GameData.RECIPES[rk]["tier"]), 1.0))
		var rpick := rng.randf() * wsum
		var acc := 0.0
		var chosen_rk := String(eligible[0])
		for rk in eligible:
			acc += float(tier_w.get(String(GameData.RECIPES[rk]["tier"]), 1.0))
			if rpick <= acc:
				chosen_rk = String(rk)
				break

		var rec_def: Dictionary = GameData.RECIPES[chosen_rk]
		var base_drop := 0.70 if rec_def["tier"] == "U" else (0.45 if rec_def["tier"] == "R" else 0.25)
		var final_drop := minf(0.95, base_drop + bonus_rate)
		for inp in rec_def["inputs"].keys():
			links.append([idx, int(nb_colors[inp]), GameData.get_color_hex(String(inp))])
		if rng.randf() <= final_drop:
			var rec_inst := {
				"out_color": chosen_rk,
				"inputs": rec_def["inputs"].duplicate(true),
				"out_qty": int(rec_def["out_qty"]),
				"rate": float(rec_def["rate"]),
				"tier": String(rec_def["tier"]),
			}
			if bool(rec_def.get("random_4th", false)):
				var c4 := String(GameData.ALL_CU_COLORS[rng.randi_range(0, GameData.ALL_CU_COLORS.size() - 1)])
				rec_inst["fourth_color"] = c4
				rec_inst["inputs"][c4] = int(rec_inst["inputs"].get(c4, 0)) + 1
			recipes_dropped.append(rec_inst)
			cell_outputs[idx]["note"] = "Công thức %s!" % GameData.get_color_name(chosen_rk)
		else:
			cell_outputs[idx]["note"] = "Họa sĩ trượt (%d%%)" % int(round(final_drop * 100.0))

	# 2. Researcher (S38) + Blueprint (S39) + Build Plans -> high-tier odds
	var bp_prog_step := 2 if relics.has("r25") else 1
	var has_r25 := relics.has("r25")
	for idx in range(GRID_SIZE):
		var c = grid[idx]
		if c == null or String(c["id"]) != "s38_researcher":
			continue
		var r_build_tiers: Array = []
		var r_build_idxs: Array[int] = []
		for ni in _neighbors_of(idx, telescope):
			var nc = grid[ni]
			if nc == null:
				continue
			var nsid := String(nc["id"])
			if nsid == "s39_blueprint":
				nc["progress"] = int(nc.get("progress", 0)) + bp_prog_step
				links.append([idx, ni, Color("#0284c7")])
				if int(nc["progress"]) >= 3:
					nc["progress"] = 0
					research_unlocks += 1
					cell_outputs[ni]["note"] = "Nghiên cứu 3/3!"
				else:
					cell_outputs[ni]["note"] = "%d/3" % int(nc["progress"])
			else:
				var sym_r: Dictionary = GameData.SYMBOLS.get(nsid, {})
				var grp_r := String(sym_r.get("group", ""))
				if grp_r == "tower_sym" or grp_r == "barracks_sym":
					r_build_tiers.append(String(sym_r.get("tier", "C")))
					r_build_idxs.append(ni)
		if not r_build_tiers.is_empty():
			for ri_cell in r_build_idxs:
				links.append([idx, ri_cell, Color("#0284c7")])
			var rd := roll_researcher_building_draft(r_build_tiers, discovered_colors, has_r25, rng)
			if bool(rd.get("triggered", false)) and not Array(rd.get("options", [])).is_empty():
				researcher_building_drafts.append(rd["options"])
				cell_outputs[idx]["note"] = "Nghiên cứu bậc cao!"

	# 3. Builder (S37) + Split Build Plan Symbols (50/50 Tower or Barracks)
	var has_r26 := relics.has("r26")
	var req_adj := 1 if has_r26 else 2
	for idx in range(GRID_SIZE):
		var c = grid[idx]
		if c == null or String(c["id"]) != "s37_builder":
			continue
		var adj_build_tiers: Array = []
		var adj_build_idxs: Array[int] = []
		for ni in _neighbors_of(idx, telescope):
			var nc = grid[ni]
			if nc == null:
				continue
			var sym: Dictionary = GameData.SYMBOLS.get(String(nc["id"]), {})
			var grp := String(sym.get("group", ""))
			if grp == "tower_sym" or grp == "barracks_sym":
				adj_build_tiers.append(String(sym.get("tier", "C")))
				adj_build_idxs.append(ni)
		if adj_build_tiers.size() >= req_adj:
			for bi in adj_build_idxs:
				links.append([idx, bi, Color("#eab308")])
			var bdraft := roll_builder_building_draft(adj_build_tiers, unlocked_towers, unlocked_barracks, has_r26, rng)
			if not bdraft.is_empty():
				builder_building_drafts.append(bdraft)
				var t_ids: Array[String] = []
				var b_ids: Array[String] = []
				for opt_d in bdraft:
					if String(opt_d["kind"]) == "tower":
						t_ids.append(String(opt_d["id"]))
					else:
						b_ids.append(String(opt_d["id"]))
				if not t_ids.is_empty():
					builder_tower_drafts.append(t_ids)
				if not b_ids.is_empty():
					builder_barracks_drafts.append(b_ids)
				cell_outputs[idx]["note"] = "Chế tạo Trụ/Nhà!"

	# 4. Interactions, Nature, Containers & Animals
	var consumed_this_spin := {}
	for idx in range(GRID_SIZE):
		var c = grid[idx]
		if c == null or consumed_this_spin.has(int(c["uid"])):
			continue
		var sid := String(c["id"])
		var nbs := _neighbors_of(idx, telescope)

		if sid == "s15_key":
			for ni in nbs:
				var nc = grid[ni]
				if nc == null or consumed_this_spin.has(int(nc["uid"])):
					continue
				var nsid := String(nc["id"])
				if nsid == "s16_lockbox":
					_add_pigment.call(_least_chromatic_color(pigments_snap), 4, ni)
					consumed_this_spin[int(c["uid"])] = true
					consumed_this_spin[int(nc["uid"])] = true
					links.append([idx, ni, Color("#eab308")])
					break
				elif nsid == "s23_satchel":
					rerolls_gained += 1
					guarantee_u = true
					_add_pigment.call("black" if rng.randf() < 0.5 else "white", 1, ni)
					consumed_this_spin[int(c["uid"])] = true
					consumed_this_spin[int(nc["uid"])] = true
					links.append([idx, ni, Color("#eab308")])
					break
				elif nsid == "s25_pouch":
					for _k in range(3):
						_add_pigment.call(String(GameData.CHROMATIC_COMMON[rng.randi_range(0, 2)]), 1, ni)
					consumed_this_spin[int(c["uid"])] = true
					consumed_this_spin[int(nc["uid"])] = true
					break
				elif nsid == "s43_paint_chest":
					_open_paint_chest(ni, discovered_colors, recipes_dropped, _add_pigment, rng)
					consumed_this_spin[int(c["uid"])] = true
					consumed_this_spin[int(nc["uid"])] = true
					links.append([idx, ni, Color("#eab308")])
					break

		elif sid == "s27_eraser":
			var erased_mult := 1
			for ni in nbs:
				var nc = grid[ni]
				if nc != null and String(nc["id"]) == "s35_wand":
					erased_mult = 2
			for ni in nbs:
				var nc = grid[ni]
				if nc == null or consumed_this_spin.has(int(nc["uid"])):
					continue
				var nsid := String(nc["id"])
				if nsid == "s25_pouch":
					for _k in range(3 * erased_mult):
						_add_pigment.call(String(GameData.CHROMATIC_COMMON[rng.randi_range(0, 2)]), 1, idx)
					consumed_this_spin[int(nc["uid"])] = true
					break
				elif nsid == "s33_oyster":
					_add_pigment.call("turquoise", 1 * erased_mult, idx)
					consumed_this_spin[int(nc["uid"])] = true
					break

		elif sid == "s35_wand":
			for ni in nbs:
				var nc = grid[ni]
				if nc == null or consumed_this_spin.has(int(nc["uid"])):
					continue
				var nsid := String(nc["id"])
				if nsid == "s16_lockbox":
					_add_pigment.call(_least_chromatic_color(pigments_snap), 4, ni)
					consumed_this_spin[int(nc["uid"])] = true
				elif nsid == "s43_paint_chest":
					_open_paint_chest(ni, discovered_colors, recipes_dropped, _add_pigment, rng)
					consumed_this_spin[int(nc["uid"])] = true

		elif sid == "s37_builder":
			for ni in nbs:
				var nc = grid[ni]
				if nc != null and String(nc["id"]) == "s43_paint_chest" and not consumed_this_spin.has(int(nc["uid"])):
					_open_paint_chest(ni, discovered_colors, recipes_dropped, _add_pigment, rng)
					consumed_this_spin[int(nc["uid"])] = true

		elif sid == "s30_goldfish":
			for ni in nbs:
				var nc = grid[ni]
				if nc == null or consumed_this_spin.has(int(nc["uid"])):
					continue
				var nsid := String(nc["id"])
				if nsid == "tok_bubble":
					_add_pigment.call(_least_chromatic_color(pigments_snap), 3, idx)
					wave_buffs["thief_slow"] = true
					consumed_this_spin[int(nc["uid"])] = true
					links.append([idx, ni, Color("#0284c7")])
				elif nsid == "s24_bucket":
					_add_pigment.call("sky_blue", 1, idx)

		elif sid == "s42_cat":
			var wand_mult := 1
			var flute_mult := 1
			for ni in nbs:
				var nc = grid[ni]
				if nc == null:
					continue
				if String(nc["id"]) == "s35_wand":
					wand_mult = 2
				elif String(nc["id"]) == "s34_flute":
					flute_mult = 2
			for ni in nbs:
				var nc = grid[ni]
				if nc != null and String(nc["id"]) == "s31_milk" and not consumed_this_spin.has(int(nc["uid"])):
					c["permanent_bonus"] = int(c.get("permanent_bonus", 0)) + 1
					wave_buffs["nami_dmg"] = float(wave_buffs["nami_dmg"]) + 0.10
					consumed_this_spin[int(nc["uid"])] = true
					links.append([idx, ni, Color("#f43f5e")])
					break
			var cat_pay := (1 + int(c.get("permanent_bonus", 0))) * maxi(wand_mult, flute_mult)
			if int(c.get("permanent_bonus", 0)) > 0 or wand_mult > 1 or flute_mult > 1:
				_add_pigment.call(_least_chromatic_color(pigments_snap), cat_pay, idx)
			else:
				_add_pigment.call(_least_chromatic_color(pigments_snap), 1, idx)

		elif sid == "s20_seed":
			var has_bucket := false
			var seed_col := ""
			for ni in nbs:
				var nc = grid[ni]
				if nc == null:
					continue
				var nsid := String(nc["id"])
				if nsid == "s24_bucket":
					has_bucket = true
				elif nsid == "s01_red" or nsid == "s02_yellow" or nsid == "s03_sky_blue":
					if seed_col == "":
						seed_col = String(GameData.SYMBOLS[nsid]["color"])
			if has_bucket:
				c["id"] = "tok_flower"
				c["color_tag"] = seed_col if seed_col != "" else String(GameData.CHROMATIC_COMMON[rng.randi_range(0, 2)])
				cell_outputs[idx]["note"] = "Nở Hoa!"
			elif seed_col != "":
				c["progress"] = int(c.get("progress", 0)) + 1
				if int(c["progress"]) >= 2:
					c["id"] = "tok_flower"
					c["color_tag"] = seed_col
					c["progress"] = 0
					cell_outputs[idx]["note"] = "Nở Hoa!"

		elif sid == "s26_soap":
			wave_buffs["orange_aoe"] = maxf(float(wave_buffs["orange_aoe"]), 0.20)
			var bcol := String(GameData.CHROMATIC_COMMON[rng.randi_range(0, 2)])
			var bcard := make_card(next_uid, "tok_bubble", {"color_tag": bcol})
			next_uid += 1
			added_cards.append(bcard)
			if int(c.get("timer", -1)) > 0:
				c["timer"] = int(c["timer"]) - 1
				if int(c["timer"]) <= 0:
					consumed_this_spin[int(c["uid"])] = true

	# 5. Multipliers & Standard Payouts
	var r_present := false
	var y_present := false
	var b_present := false
	var lamp_used_this_spin := {}
	for idx in range(GRID_SIZE):
		var c = grid[idx]
		if c == null or consumed_this_spin.has(int(c["uid"])):
			continue
		var sid := String(c["id"])
		var sym: Dictionary = GameData.SYMBOLS.get(sid, {})
		var grp := String(sym.get("group", ""))
		var nbs := _neighbors_of(idx, telescope)

		if sid == "s01_red": r_present = true
		elif sid == "s02_yellow": y_present = true
		elif sid == "s03_sky_blue": b_present = true

		# Determine multiplier for swatch / flower / animal / tool
		var mult := 1
		var scol := _cell_swatch_color(c, crayon_col)
		for ni in nbs:
			var nc = grid[ni]
			if nc == null:
				continue
			var nsid := String(nc["id"])
			if scol != "":
				# S06..S11 parent x2 multiplier
				if nsid.begins_with("s06_") or nsid.begins_with("s07_") or nsid.begins_with("s08_") or nsid.begins_with("s09_") or nsid.begins_with("s10_") or nsid.begins_with("s11_"):
					var p_col := String(GameData.SYMBOLS[nsid].get("color", ""))
					if TowerMergeEngine.is_ancestor_color(p_col, scol):
						mult *= 2
				if nsid == "s22_lamp" and int(nc.get("uses_left", 0)) > 0:
					mult *= 2
					lamp_used_this_spin[int(nc["uid"])] = nc
				if sid == "tok_flower" and (nsid == "s24_bucket" or nsid == "s32_bee"):
					mult *= 2
				if (scol == "yellow" or scol == "green") and nsid == "s32_bee":
					mult *= 2
			if grp == "animal" and nsid == "s34_flute":
				mult *= 2
			if (sid == "s13_painter" or sid == "s14_palette" or sid == "s27_eraser") and nsid == "s35_wand":
				mult *= 2
			if nsid == "s36_crystal_prism":
				mult *= 2

		# R02 Rusty Gear: 3+ identical basic swatches adjacent in neighborhood
		if relics.has("r02") and (sid == "s01_red" or sid == "s02_yellow" or sid == "s03_sky_blue" or sid == "s04_black" or sid == "s05_white"):
			var same_cnt := 1
			for ni in nbs:
				if grid[ni] != null and String(grid[ni]["id"]) == sid:
					same_cnt += 1
			if same_cnt >= 3:
				mult *= 2

		mult = mini(mult, 4)
		cell_outputs[idx]["mult"] = mult

		# Apply individual card payouts
		if sid == "s01_red" or sid == "s02_yellow" or sid == "s03_sky_blue" or sid == "s04_black" or sid == "s05_white":
			_add_pigment.call(String(sym["color"]), 1 * mult, idx)
			if sid == "s04_black" or sid == "s05_white":
				for ni in nbs:
					var nc = grid[ni]
					if nc != null and (String(nc["id"]) == "s01_red" or String(nc["id"]) == "s02_yellow" or String(nc["id"]) == "s03_sky_blue"):
						if sid == "s04_black":
							wave_buffs["black_shred"] = maxf(float(wave_buffs["black_shred"]), 0.05)
						else:
							wave_buffs["wall_shield_pct"] = maxf(float(wave_buffs["wall_shield_pct"]), 0.05)
						break
		elif sid == "s06_orange":
			_add_pigment.call(String(sym["color"]), 1 * mult, idx)
			wave_buffs["orange_dmg"] = maxf(float(wave_buffs["orange_dmg"]), 0.10)
		elif sid == "s07_green":
			_add_pigment.call(String(sym["color"]), 1 * mult, idx)
			wave_buffs["green_dur"] = maxf(float(wave_buffs["green_dur"]), 1.5)
		elif sid == "s08_purple":
			_add_pigment.call(String(sym["color"]), 1 * mult, idx)
			wave_buffs["purple_chain"] = maxi(int(wave_buffs["purple_chain"]), 1)
		elif sid == "s09_brown":
			_add_pigment.call(String(sym["color"]), 1 * mult, idx)
			wave_buffs["brown_shred_dur"] = maxf(float(wave_buffs["brown_shred_dur"]), 0.20)
		elif sid == "s10_turquoise":
			_add_pigment.call(String(sym["color"]), 1 * mult, idx)
			wave_buffs["turquoise_freeze"] = maxf(float(wave_buffs["turquoise_freeze"]), 0.6)
		elif sid == "s11_magenta":
			_add_pigment.call(String(sym["color"]), 1 * mult, idx)
			wave_buffs["magenta_aoe"] = maxf(float(wave_buffs["magenta_aoe"]), 0.15)
		elif sid == "s12_prism":
			var r_adj := 0
			var has_s36 := false
			for ni in nbs:
				var nc = grid[ni]
				if nc == null:
					continue
				if String(nc["id"]) == "s36_crystal_prism":
					has_s36 = true
				elif String(GameData.SYMBOLS.get(String(nc["id"]), {}).get("rarity", "")) == "R":
					r_adj += 1
			if r_adj > 0:
				_add_pigment.call(_least_chromatic_color(pigments_snap), r_adj * mult, idx)
			if has_s36:
				wave_buffs["prism_radius"] = maxf(float(wave_buffs["prism_radius"]), 0.25)
				wave_buffs["prism_aspd"] = maxf(float(wave_buffs["prism_aspd"]), 0.15)
		elif sid == "tok_flower":
			_add_pigment.call(String(c.get("color_tag", "red")), 2 * mult, idx)
		elif sid == "tok_bubble":
			var btcol := String(c.get("color_tag", "sky_blue"))
			_add_pigment.call(btcol if btcol != "" else "sky_blue", 1 * mult, idx)
			if int(c.get("timer", -1)) > 0:
				c["timer"] = int(c["timer"]) - 1
				if int(c["timer"]) <= 0:
					consumed_this_spin[int(c["uid"])] = true
		elif sid == "s14_palette":
			var chrom_set := {}
			for ni in nbs:
				var nc = grid[ni]
				if nc != null and (String(nc["id"]) == "s01_red" or String(nc["id"]) == "s02_yellow" or String(nc["id"]) == "s03_sky_blue"):
					chrom_set[String(nc["id"])] = true
			if chrom_set.size() >= 2:
				var pairs := mini(2, chrom_set.size() - 1)
				_add_pigment.call(_least_chromatic_color(pigments_snap), pairs * mult, idx)
		elif sid == "s16_lockbox":
			c["progress"] = int(c.get("progress", 0)) + 1
			if int(c["progress"]) >= 2:
				c["progress"] = 0
				_add_pigment.call(_least_chromatic_color(pigments_snap), 1, idx)
		elif sid == "s17_dog":
			var near_human := false
			var near_blue := false
			for ni in nbs:
				var nc = grid[ni]
				if nc == null:
					continue
				if String(GameData.SYMBOLS.get(String(nc["id"]), {}).get("group", "")) == "human":
					near_human = true
				if String(nc["id"]) == "s03_sky_blue":
					near_blue = true
			if near_human:
				_add_pigment.call(_least_chromatic_color(pigments_snap), 1 * mult, idx)
			if near_blue:
				wave_buffs["thief_mark"] = true
		elif sid == "s18_trowel":
			for ni in nbs:
				var nc = grid[ni]
				if nc != null and (String(nc["id"]) == "s04_black" or String(nc["id"]) == "s05_white"):
					wave_buffs["wall_heal_pct"] = maxf(float(wave_buffs["wall_heal_pct"]), 0.10)
					wave_buffs["wall_dr_15s"] = true
					break
		elif sid == "s19_sketchbook":
			var near_art := false
			for ni in nbs:
				var nc = grid[ni]
				if nc != null and (String(nc["id"]) == "s21_crayon_box" or String(nc["id"]) == "s13_painter" or String(nc["id"]) == "s38_researcher"):
					near_art = true
					break
			if near_art:
				c["progress"] = int(c.get("progress", 0)) + 1
				if int(c["progress"]) >= 3:
					c["progress"] = 0
					rerolls_gained += 1
					_add_pigment.call(_least_chromatic_color(pigments_snap), 2, idx)
		elif sid == "s21_crayon_box":
			var cc := crayon_col if crayon_col != "" else "red"
			if GameData.CHROMATIC_COMMON.has(cc):
				_add_pigment.call(cc, 1, idx)
		elif sid == "s23_satchel":
			if int(c.get("timer", -1)) > 0:
				c["timer"] = int(c["timer"]) - 1
				if int(c["timer"]) <= 0:
					rerolls_gained += 1
					guarantee_u = true
					_add_pigment.call("black" if rng.randf() < 0.5 else "white", 1, idx)
					consumed_this_spin[int(c["uid"])] = true
		elif sid == "s25_pouch":
			for ni in nbs:
				if grid[ni] != null and String(GameData.SYMBOLS.get(String(grid[ni]["id"]), {}).get("group", "")) == "swatch":
					wave_buffs["collector_speed"] = maxf(float(wave_buffs["collector_speed"]), 0.25)
					break
		elif sid == "s28_roller":
			var has_r := false
			var has_w := false
			for ni in nbs:
				var nc = grid[ni]
				if nc == null:
					continue
				if String(nc["id"]) == "s01_red": has_r = true
				elif String(nc["id"]) == "s05_white": has_w = true
				var p_col := String(GameData.SYMBOLS.get(String(nc["id"]), {}).get("color", ""))
				if GameData.UNCOMMON_COLORS.has(p_col):
					var parents: Array = GameData.COLORS[p_col]["parents"]
					if not parents.is_empty():
						_add_pigment.call(String(parents[rng.randi_range(0, parents.size() - 1)]), 1, idx)
			if has_r and has_w:
				wave_buffs["roller_slow"] = true
		elif sid == "s29_magpie":
			var lc := _least_chromatic_color(pigments_snap)
			if int(pigments_snap.get(lc, 0)) > 0:
				pigments_snap[lc] = int(pigments_snap[lc]) - 1
				pigments_gained[lc] = int(pigments_gained.get(lc, 0)) - 1
			c["progress"] = int(c.get("progress", 0)) + 1
			if int(c["progress"]) >= 4:
				c["progress"] = 0
				_add_pigment.call(_least_chromatic_color(pigments_snap), 4 * mult, idx)
				var u_or_r := ["orange", "green", "purple", "brown", "turquoise", "magenta"]
				var rk := String(u_or_r[rng.randi_range(0, u_or_r.size() - 1)])
				var rd: Dictionary = GameData.RECIPES[rk]
				recipes_dropped.append({"out_color": rk, "inputs": rd["inputs"].duplicate(true), "out_qty": int(rd["out_qty"]), "rate": float(rd["rate"]), "tier": String(rd["tier"])})
		elif sid == "s31_milk":
			var near_pal := false
			for ni in nbs:
				if grid[ni] != null and String(grid[ni]["id"]) == "s14_palette":
					near_pal = true
					break
			_add_pigment.call("white" if near_pal else _least_chromatic_color(pigments_snap), 1, idx)
		elif sid == "s32_bee":
			wave_buffs["thief_mark"] = true
		elif sid == "s33_oyster":
			if rng.randf() < 0.25:
				_add_pigment.call("white" if rng.randf() < 0.5 else "sky_blue", 1 * mult, idx)
			for ni in nbs:
				if grid[ni] != null and String(grid[ni]["id"]) == "s10_turquoise":
					wave_buffs["turquoise_freeze"] = maxf(float(wave_buffs["turquoise_freeze"]), 0.25)
					break
		elif sid == "s34_flute":
			wave_buffs["cavalry_aspd"] = maxf(float(wave_buffs["cavalry_aspd"]), 0.20)
		elif sid == "s35_wand":
			wave_buffs["purple_range"] = maxf(float(wave_buffs["purple_range"]), 0.25)
		elif sid == "s40_color_die":
			var roll_d := rng.randi_range(1, 3)
			var rcol := String(GameData.CHROMATIC_COMMON[rng.randi_range(0, 2)])
			_add_pigment.call(rcol, roll_d, idx)
			if roll_d == 3 and not die_bw_used:
				die_bw_used = true
				_add_pigment.call("black" if rng.randf() < 0.5 else "white", 1, idx)
		elif sid == "s41_blank_paper":
			var empty_n := 0
			for ni in _neighbors_of(idx, false):
				if grid[ni] == null:
					empty_n += 1
			empty_n = mini(3, empty_n)
			if empty_n > 0:
				_add_pigment.call(_least_chromatic_color(pigments_snap), empty_n, idx)

	# Burn out lamp uses
	for luid in lamp_used_this_spin.keys():
		var lc: Dictionary = lamp_used_this_spin[luid]
		lc["uses_left"] = int(lc.get("uses_left", 5)) - 1
		if int(lc["uses_left"]) <= 0:
			consumed_this_spin[int(lc["uid"])] = true

	# R02 trio bonus
	if relics.has("r02") and r_present and y_present and b_present:
		_add_pigment.call(_least_chromatic_color(pigments_snap), 2)

	# R12 Black Pepper: +2 least chromatic per destroyed/consumed card
	for duid in consumed_this_spin.keys():
		destroyed_uids.append(int(duid))
	if relics.has("r12") and not destroyed_uids.is_empty():
		_add_pigment.call(_least_chromatic_color(pigments_snap), 2 * destroyed_uids.size())

	# R13 Plate Box: Painter without combo gives 1 free reroll (handled in RunState)
	var r13_trigger := relics.has("r13") and painter_present and painter_lacked_combo

	# Determine Ari's top 1 (or 2 with R14) swatch color(s) present on grid
	var swatch_candidates: Array = []
	for idx in range(GRID_SIZE):
		var c = grid[idx]
		if c == null:
			continue
		var scol := _cell_swatch_color(c, crayon_col)
		if scol != "" and not swatch_candidates.has(scol):
			swatch_candidates.append(scol)
	swatch_candidates.sort_custom(func(a: String, b: String) -> bool:
		var ra := GameData.get_tier_rank(String(GameData.COLORS.get(a, {}).get("tier", "C")))
		var rb := GameData.get_tier_rank(String(GameData.COLORS.get(b, {}).get("tier", "C")))
		return ra > rb
	)
	var ari_limit := 2 if relics.has("r14") else 1
	var ari_colors: Array[String] = []
	for i in range(mini(ari_limit, swatch_candidates.size())):
		ari_colors.append(String(swatch_candidates[i]))

	return {
		"grid": grid,
		"cell_outputs": cell_outputs,
		"links": links,
		"pigments_gained": pigments_gained,
		"recipes_dropped": recipes_dropped,
		"research_unlocks": research_unlocks,
		"builder_tower_drafts": builder_tower_drafts,
		"builder_barracks_drafts": builder_barracks_drafts,
		"builder_building_drafts": builder_building_drafts,
		"researcher_building_drafts": researcher_building_drafts,
		"destroyed_uids": destroyed_uids,
		"added_cards": added_cards,
		"rerolls_gained": rerolls_gained,
		"guarantee_u": guarantee_u,
		"r13_trigger": r13_trigger,
		"painter_dropped": not recipes_dropped.is_empty(),
		"painter_attempted": painter_present and not painter_lacked_combo,
		"ari_colors": ari_colors,
		"wave_buffs": wave_buffs,
		"die_bw_used": die_bw_used,
		"next_uid": next_uid,
	}

static func _open_paint_chest(cell_i: int, discovered_colors: Dictionary, recipes_dropped: Array, add_pigment: Callable, rng: RandomNumberGenerator) -> void:
	var disc_u: Array[String] = []
	for uc in GameData.UNCOMMON_COLORS:
		if bool(discovered_colors.get(uc, false)):
			disc_u.append(uc)
	if not disc_u.is_empty():
		add_pigment.call(String(disc_u[rng.randi_range(0, disc_u.size() - 1)]), 2, cell_i)
	else:
		var rk := String(GameData.RARE_COLORS[rng.randi_range(0, GameData.RARE_COLORS.size() - 1)])
		var rd: Dictionary = GameData.RECIPES[rk]
		recipes_dropped.append({"out_color": rk, "inputs": rd["inputs"].duplicate(true), "out_qty": int(rd["out_qty"]), "rate": float(rd["rate"]), "tier": String(rd["tier"])})
