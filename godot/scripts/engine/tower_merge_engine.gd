class_name TowerMergeEngine
extends RefCounted

const EVOLUTION_PAIRS := {
	"red+yellow": "orange",
	"yellow+red": "orange",
	"yellow+sky_blue": "green",
	"sky_blue+yellow": "green",
	"sky_blue+red": "purple",
	"red+sky_blue": "purple",
	"orange+black": "brown",
	"black+orange": "brown",
	"green+sky_blue": "turquoise",
	"sky_blue+green": "turquoise",
	"orange+purple": "magenta",
	"purple+orange": "magenta",
}

static func is_ancestor_color(child_color: String, maybe_parent: String) -> bool:
	if child_color == maybe_parent:
		return false
	var visited := {}
	var stack: Array[String] = []
	for p in GameData.COLORS.get(child_color, {}).get("parents", []):
		stack.append(String(p))
	while not stack.is_empty():
		var cur: String = stack.pop_back()
		if cur == maybe_parent:
			return true
		if not visited.has(cur):
			visited[cur] = true
			for p in GameData.COLORS.get(cur, {}).get("parents", []):
				stack.append(String(p))
	return false

static func find_evolution_color(c1: String, c2: String) -> String:
	return String(EVOLUTION_PAIRS.get(c1 + "+" + c2, ""))

static func _merge_invested(inv_a: Dictionary, inv_b: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k in inv_a.keys():
		out[k] = int(inv_a[k])
	for k in inv_b.keys():
		out[k] = int(out.get(k, 0)) + int(inv_b[k])
	return out

static func _pick_catalyst(t_a: Dictionary, t_b: Dictionary) -> String:
	var cat_a := String(t_a.get("prism_catalyst", ""))
	if cat_a != "":
		return cat_a
	var cat_b := String(t_b.get("prism_catalyst", ""))
	if cat_b != "":
		return cat_b
	var sec_a := String(t_a.get("secondary_color", ""))
	if sec_a != "" and GameData.get_tier_rank(String(GameData.COLORS.get(sec_a, {}).get("tier", "C"))) <= 2:
		return sec_a
	var sec_b := String(t_b.get("secondary_color", ""))
	if sec_b != "" and GameData.get_tier_rank(String(GameData.COLORS.get(sec_b, {}).get("tier", "C"))) <= 2:
		return sec_b
	return ""

static func preview_merge(source: Dictionary, target: Dictionary, unlocked_towers: Dictionary) -> Dictionary:
	if source.is_empty() or target.is_empty():
		return {"valid": false, "reason": "Missing source or target tower."}

	var src_col := String(source.get("primary_color", ""))
	var dst_col := String(target.get("primary_color", ""))
	var src_tid := String(source.get("tower_id", ""))
	var dst_tid := String(target.get("tower_id", ""))
	var src_star := int(source.get("star", 1))
	var dst_star := int(target.get("star", 1))
	var src_tier := String(GameData.TOWERS.get(src_tid, {}).get("tier", "C"))
	var dst_tier := String(GameData.TOWERS.get(dst_tid, {}).get("tier", "C"))

	# Priority 1: Same primary_color -> Star Up (1 -> 2 -> 3)
	if src_col == dst_col:
		if dst_star >= 3:
			return {"valid": false, "reason": "Target tower is already max ★3."}
		var next_star := mini(3, maxi(src_star, dst_star) + 1)
		var kept_sec := String(target.get("secondary_color", ""))
		if kept_sec == "":
			kept_sec = String(source.get("secondary_color", ""))
		var res_stacks := mini(2, int(target.get("resonance_stacks", 0)) + int(source.get("resonance_stacks", 0)))
		var catalyst := _pick_catalyst(target, source)
		var ftrack := String(target.get("fusion_track", "NONE"))
		if ftrack == "NONE":
			ftrack = String(source.get("fusion_track", "NONE"))
		return {
			"valid": true,
			"kind": "STAR_UP",
			"title": "Upgrade ★%d %s" % [next_star, String(GameData.TOWERS[dst_tid]["name"])],
			"desc": "Keeps secondary paint & ritual progress.",
			"result": {
				"tower_id": dst_tid,
				"primary_color": dst_col,
				"star": next_star,
				"secondary_color": kept_sec,
				"resonance_stacks": res_stacks,
				"fusion_track": ftrack,
				"prism_catalyst": catalyst,
			}
		}

	# Priority 2: Complete 3-Color Rituals
	var dst_track := String(target.get("fusion_track", "NONE"))
	var dst_sec := String(target.get("secondary_color", ""))
	if dst_track == "TRI_UNCOMMON_2_OF_3" and GameData.UNCOMMON_COLORS.has(src_col) and src_col != dst_col and src_col != dst_sec:
		var stars := maxi(src_star, dst_star)
		return {
			"valid": true,
			"kind": "RITUAL_MINI_PRISM",
			"title": "Tri-Color Ritual -> Tri-Color Spire (T12b)",
			"desc": "Combined Orange + Green + Purple! Random UnCommon effect per shot.",
			"result": {
				"tower_id": "t12b_mini_prism",
				"primary_color": "mini_prism",
				"star": stars,
				"secondary_color": "",
				"resonance_stacks": mini(2, int(target.get("resonance_stacks", 0)) + int(source.get("resonance_stacks", 0))),
				"fusion_track": "NONE",
				"prism_catalyst": "",
			}
		}

	if dst_track == "DUAL_RARE_2_OF_3" and GameData.RARE_COLORS.has(src_col) and src_col != dst_col and src_col != dst_sec:
		var stars := maxi(src_star, dst_star)
		var cat := _pick_catalyst(target, source)
		var extra_res := 1 if cat != "" else 0
		return {
			"valid": true,
			"kind": "RITUAL_PRISM",
			"title": "Prism Ritual -> Prism Spire (T12)",
			"desc": "Combined 3 Rare colors!" + (" Catalyst %s grants +1 Resonance!" % GameData.get_color_name(cat) if cat != "" else " Random Rare effect per shot."),
			"result": {
				"tower_id": "t12_prism",
				"primary_color": "prism",
				"star": stars,
				"secondary_color": "",
				"resonance_stacks": mini(2, int(target.get("resonance_stacks", 0)) + int(source.get("resonance_stacks", 0)) + extra_res),
				"fusion_track": "NONE",
				"prism_catalyst": cat,
			}
		}

	# Priority 3: Official 12-Color Evolution Pair (when evolved tower is unlocked)
	var evo_color := find_evolution_color(src_col, dst_col)
	if evo_color != "":
		var evo_tid := GameData.get_tower_by_color(evo_color)
		if evo_tid != "" and bool(unlocked_towers.get(evo_tid, false)):
			return {
				"valid": true,
				"kind": "EVOLVE",
				"title": "Evolve -> %s" % String(GameData.TOWERS[evo_tid]["name"]),
				"desc": "%s + %s evolves to higher tier tower!" % [GameData.get_color_name(dst_col), GameData.get_color_name(src_col)],
				"result": {
					"tower_id": evo_tid,
					"primary_color": evo_color,
					"star": maxi(1, mini(src_star, dst_star)),
					"secondary_color": "",
					"resonance_stacks": 0,
					"fusion_track": "NONE",
					"prism_catalyst": "",
				}
			}

	# Priority 4: Rare + Different Rare -> Dual-Rare (2/3 Prism)
	if GameData.RARE_COLORS.has(dst_col) and GameData.RARE_COLORS.has(src_col):
		var cat := _pick_catalyst(target, source)
		var rem_rare := ""
		for rc in GameData.RARE_COLORS:
			if rc != dst_col and rc != src_col:
				rem_rare = rc
		return {
			"valid": true,
			"kind": "DUAL_RARE",
			"title": "Dual-Rare 2/3 (%s + %s)" % [GameData.get_color_name(dst_col), GameData.get_color_name(src_col)],
			"desc": "Dual Rare effects. Add %s to complete T12 Prism!" % GameData.get_color_name(rem_rare),
			"result": {
				"tower_id": dst_tid,
				"primary_color": dst_col,
				"star": maxi(src_star, dst_star),
				"secondary_color": src_col,
				"resonance_stacks": int(target.get("resonance_stacks", 0)),
				"fusion_track": "DUAL_RARE_2_OF_3",
				"prism_catalyst": cat,
			}
		}

	# Priority 5: UnCommon + Different UnCommon -> 2/3 Tri-Color
	if GameData.UNCOMMON_COLORS.has(dst_col) and GameData.UNCOMMON_COLORS.has(src_col):
		var rem_uc := ""
		for uc in GameData.UNCOMMON_COLORS:
			if uc != dst_col and uc != src_col:
				rem_uc = uc
		return {
			"valid": true,
			"kind": "TRI_UNCOMMON_STEP",
			"title": "Tri-Color Step 2/3 (%s + %s)" % [GameData.get_color_name(dst_col), GameData.get_color_name(src_col)],
			"desc": "Add %s to forge T12b Tri-Color Spire!" % GameData.get_color_name(rem_uc),
			"result": {
				"tower_id": dst_tid,
				"primary_color": dst_col,
				"star": maxi(src_star, dst_star),
				"secondary_color": src_col,
				"resonance_stacks": int(target.get("resonance_stacks", 0)),
				"fusion_track": "TRI_UNCOMMON_2_OF_3",
				"prism_catalyst": "",
			}
		}

	# Priority 6: Cross-tier or Non-recipe Same-tier -> Higher tier primary + Resonance or Secondary
	var src_rank := GameData.get_tier_rank(src_tier)
	var dst_rank := GameData.get_tier_rank(dst_tier)
	var primary_tower := target if dst_rank >= src_rank else source
	var absorbed_tower := source if dst_rank >= src_rank else target

	var p_tid := String(primary_tower.get("tower_id", ""))
	var p_col := String(primary_tower.get("primary_color", ""))
	var a_col := String(absorbed_tower.get("primary_color", ""))
	var p_star := int(primary_tower.get("star", 1))
	var p_sec := String(primary_tower.get("secondary_color", ""))
	var p_res := int(primary_tower.get("resonance_stacks", 0))
	var p_track := String(primary_tower.get("fusion_track", "NONE"))
	var p_cat := String(primary_tower.get("prism_catalyst", ""))

	# Prism / Mini-Prism absorbing lower tower -> +1 Resonance stack
	if p_tid == "t12_prism" or p_tid == "t12b_mini_prism":
		var next_res := mini(2, p_res + 1)
		return {
			"valid": true,
			"kind": "RESONANCE",
			"title": "Resonance %s (%d/2)" % [String(GameData.TOWERS[p_tid]["name"]), next_res],
			"desc": "Absorbs %s for +15%% primary trait power." % GameData.get_color_name(a_col),
			"result": {
				"tower_id": p_tid,
				"primary_color": p_col,
				"star": p_star,
				"secondary_color": p_sec,
				"resonance_stacks": next_res,
				"fusion_track": p_track,
				"prism_catalyst": p_cat,
			}
		}

	if GameData.RARE_COLORS.has(p_col) and GameData.get_tier_rank(String(GameData.COLORS.get(a_col, {}).get("tier", "C"))) <= 2:
		p_cat = a_col

	if is_ancestor_color(p_col, a_col):
		var next_res := mini(2, p_res + 1)
		var out_sec := p_sec if p_sec != "" else a_col
		return {
			"valid": true,
			"kind": "RESONANCE",
			"title": "Resonance (%s + %s)" % [GameData.get_color_name(p_col), GameData.get_color_name(a_col)],
			"desc": "Parent color boosts primary power +15%%" + (" & primes Prism catalyst!" if p_cat != "" else "."),
			"result": {
				"tower_id": p_tid,
				"primary_color": p_col,
				"star": p_star,
				"secondary_color": out_sec,
				"resonance_stacks": next_res,
				"fusion_track": p_track,
				"prism_catalyst": p_cat,
			}
		}

	return {
		"valid": true,
		"kind": "DUAL_COLOR",
		"title": "Dual-Color %s [+ %s]" % [String(GameData.TOWERS[p_tid]["name"]), GameData.get_color_name(a_col)],
		"desc": "Keeps %s primary + adds %s secondary trait." % [GameData.get_color_name(p_col), GameData.get_color_name(a_col)],
		"result": {
			"tower_id": p_tid,
			"primary_color": p_col,
			"star": p_star,
			"secondary_color": a_col,
			"resonance_stacks": p_res,
			"fusion_track": p_track,
			"prism_catalyst": p_cat,
		}
	}

static func execute_merge(source: Dictionary, target: Dictionary, unlocked_towers: Dictionary, has_r27: bool = false, rng: RandomNumberGenerator = null) -> Dictionary:
	var prev := preview_merge(source, target, unlocked_towers)
	if not bool(prev.get("valid", false)):
		return prev
	var res: Dictionary = prev["result"].duplicate(true)
	var invested := _merge_invested(target.get("invested_colors", {}), source.get("invested_colors", {}))
	res["invested_colors"] = invested

	var refunded_color := ""
	if has_r27 and not invested.is_empty():
		var keys := invested.keys()
		var idx := rng.randi_range(0, keys.size() - 1) if rng != null else 0
		refunded_color = String(keys[idx])
	prev["result"] = res
	prev["refunded_color"] = refunded_color
	return prev
