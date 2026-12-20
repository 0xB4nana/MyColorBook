extends SceneTree

# Headless State-Driven Local AI Player (Method A) for Ari & Nami: Storybook Color Defense.
# Calls LAN Strata OpenAI-compatible /v1/chat/completions to pick real actions turn-by-turn
# from compact JSON state + valid action list, executes them on RunState, and records real
# PlaytestLogger JSONL telemetry (including ai_decision events).
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File .\run_godot.ps1 -LocalAiPlay -UserArgs '--seeds=504','--max-waves=10'
# Env vars (never hardcode keys!):
#   LOCAL_AI_BASE_URL (default http://192.168.1.79:8080)
#   LOCAL_AI_MODEL    (default qwen4-35b-a3b-ud-q4_k_xl)
#   LOCAL_AI_API_KEY  (or STRATA_API_KEY)

const SYMBOL_PRIORITY := [
	"s37_builder", "s38_researcher", "s13_painter", "sym_tower_c",
	"s04_black", "s05_white", "s39_blueprint", "s24_bucket", "s14_palette"
]

var seeds: Array[int] = [504]
var max_waves: int = 10
var max_decisions: int = 220
var base_url: String = "http://192.168.1.79:8080"
var model_id: String = "qwen4-35b-a3b-ud-q4_k_xl"
var timeout_sec: float = 45.0
var api_key: String = ""

func _initialize() -> void:
	_parse_config()
	_main.call_deferred()

func _parse_config() -> void:
	var env_url := OS.get_environment("LOCAL_AI_BASE_URL")
	if env_url != "":
		base_url = env_url
	var env_model := OS.get_environment("LOCAL_AI_MODEL")
	if env_model != "":
		model_id = env_model
	api_key = OS.get_environment("LOCAL_AI_API_KEY")
	if api_key == "":
		api_key = OS.get_environment("STRATA_API_KEY")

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
			var vw := a.substr(12).strip_edges()
			if vw.is_valid_int():
				max_waves = clampi(vw.to_int(), 1, 30)
		elif a.begins_with("--max-decisions="):
			var vd := a.substr(16).strip_edges()
			if vd.is_valid_int():
				max_decisions = clampi(vd.to_int(), 1, 1000)
		elif a.begins_with("--base-url="):
			var vu := a.substr(11).strip_edges()
			if vu != "":
				base_url = vu
		elif a.begins_with("--model="):
			var vm := a.substr(8).strip_edges()
			if vm != "":
				model_id = vm
		elif a.begins_with("--timeout="):
			var vt := a.substr(10).strip_edges()
			if vt.is_valid_float():
				timeout_sec = clampf(vt.to_float(), 5.0, 180.0)

func _main() -> void:
	print("=== ARI & NAMI — LOCAL AI STATE-DRIVEN PLAYER (METHOD A) ===")
	print("Seeds: %s | MaxWaves: %d | MaxDecisions: %d | URL: %s | Model: %s | APIKeySet: %s" % [
		str(seeds), max_waves, max_decisions, base_url, model_id, str(api_key != "")
	])
	var http := HTTPRequest.new()
	http.timeout = timeout_sec
	root.add_child(http)
	await process_frame

	for seed_val in seeds:
		await _run_single(http, int(seed_val))

	http.queue_free()
	await process_frame
	quit(0)

func _build_state_summary(run: RunState) -> Dictionary:
	var pig: Dictionary = {
		"black": int(run.pigments.get("black", 0)),
		"white": int(run.pigments.get("white", 0)),
	}
	for k in run.pigments.keys():
		var v := int(run.pigments[k])
		if v > 0:
			pig[str(k)] = v
	var t_cnt := 0
	for tp in run.battle.tower_plots:
		if not (tp["tower"] as Dictionary).is_empty():
			t_cnt += 1
	var b_cnt := 0
	for bp in run.battle.barracks_plots:
		if not (bp["barracks"] as Dictionary).is_empty():
			b_cnt += 1
	var dmg_walls := 0
	for w in run.battle.walls:
		if float(w["hp"]) < float(w["max_hp"]) - 1.0:
			dmg_walls += 1
	return {
		"wave": run.wave,
		"tax_cycle": run.tax_cycle,
		"tax_due": run.get_tax_due(),
		"phase": run.phase,
		"city_hp": run.city_hp,
		"max_city_hp": run.max_city_hp,
		"debt_strikes": run.debt_strikes,
		"spins_this_wave": run.spins_this_wave,
		"spin_cost": run.get_spin_cost(),
		"deck_size": run.deck.size(),
		"bench_size": run.bench.size(),
		"relics_count": run.relics.size(),
		"pigments": pig,
		"towers_count": t_cnt,
		"barracks_count": b_cnt,
		"damaged_walls": dmg_walls,
	}

func _build_valid_actions(run: RunState) -> Array[Dictionary]:
	var actions: Array[Dictionary] = []

	if not run.pending_builder_draft.is_empty():
		var opts: Array = run.pending_builder_draft.get("options", [])
		for i in range(opts.size()):
			var opt_val = opts[i]
			var opt_desc := ""
			if opt_val is Dictionary:
				var od: Dictionary = opt_val
				opt_desc = "%s:%s" % [str(od.get("kind", "")), str(od.get("id", ""))]
			else:
				opt_desc = str(opt_val)
			actions.append({
				"type": "pick_builder",
				"option_idx": i,
				"label": "Pick builder option %d (%s)" % [i, opt_desc],
			})
		return actions

	if not run.pending_symbol_draft.is_empty():
		for sid in run.pending_symbol_draft:
			var s_id := str(sid)
			var sdef: Dictionary = GameData.SYMBOLS.get(s_id, {})
			actions.append({
				"type": "pick_symbol",
				"id": s_id,
				"label": "Pick symbol %s (%s)" % [s_id, str(sdef.get("name", s_id))],
			})
		actions.append({"type": "skip_symbol", "label": "Skip symbol draft"})
		if run.reroll_tokens > 0:
			actions.append({"type": "reroll_symbol", "label": "Reroll symbol draft (%d left)" % run.reroll_tokens})
		return actions

	if run.phase == "RELIC_DRAFT":
		for rid in run.pending_relic_draft:
			var r_id := str(rid)
			var rdef: Dictionary = GameData.RELICS.get(r_id, {})
			actions.append({
				"type": "pick_relic",
				"id": r_id,
				"label": "Pick relic %s (%s — %s)" % [r_id, str(rdef.get("name", r_id)), str(rdef.get("desc", ""))],
			})
		actions.append({"type": "skip_relic", "label": "Skip relic"})
		return actions

	if run.phase == "SHOP":
		var blk := int(run.pigments.get("black", 0))
		var wht := int(run.pigments.get("white", 0))
		for oi in range(run.shop_offers.size()):
			var off: Dictionary = run.shop_offers[oi]
			if bool(off.get("bought", false)):
				continue
			var cb := int(off.get("cost_black", 0))
			var cw := int(off.get("cost_white", 0))
			if blk >= cb and wht >= cw:
				actions.append({
					"type": "buy_shop",
					"offer_idx": oi,
					"label": "Buy %s (%dB/%dW)" % [str(off.get("kind", "item")), cb, cw],
				})
		actions.append({"type": "finish_shop", "label": "Finish shop & start next wave"})
		return actions

	if run.phase == "PREP":
		if run.can_spin() and run.spins_this_wave < 5:
			var sc := run.get_spin_cost()
			actions.append({"type": "spin", "label": "Spin 4x5 board (cost %dB/%dW)" % [sc, sc]})

		for ri in range(run.recipes.size()):
			if run.can_mix_recipe(ri):
				var rec: Dictionary = run.recipes[ri]
				actions.append({
					"type": "mix_recipe",
					"recipe_idx": ri,
					"label": "Mix recipe -> %s (+%d)" % [str(rec.get("out_color", "")), int(rec.get("out_qty", 1))],
				})

		# Bench deploy/merge actions (cap 4)
		var bench_added := 0
		for bi in range(run.bench.size()):
			if bench_added >= 4:
				break
			var card: Dictionary = run.bench[bi]
			var kind := str(card.get("kind", ""))
			var cid := str(card.get("id", ""))
			if kind == "tower":
				var deployed := false
				for tp in run.battle.tower_plots:
					var pid := str(tp["id"])
					if run.battle.can_place_tower_on(pid):
						actions.append({
							"type": "deploy_bench",
							"bench_idx": bi,
							"plot_id": pid,
							"label": "Deploy tower %s onto %s" % [cid, pid],
						})
						bench_added += 1
						deployed = true
						break
				if not deployed:
					for tp in run.battle.tower_plots:
						var mpid := str(tp["id"])
						if not (tp["tower"] as Dictionary).is_empty():
							actions.append({
								"type": "merge_bench",
								"bench_idx": bi,
								"plot_id": mpid,
								"label": "Merge tower %s onto %s" % [cid, mpid],
							})
							bench_added += 1
							break
			elif kind == "barracks":
				for bp in run.battle.barracks_plots:
					var bpid := str(bp["id"])
					if run.battle.can_place_barracks_on(bpid):
						actions.append({
							"type": "deploy_bench",
							"bench_idx": bi,
							"plot_id": bpid,
							"label": "Deploy barracks %s onto %s" % [cid, bpid],
						})
						bench_added += 1
						break

		# Paint secondary actions (cap 2)
		var paint_added := 0
		for tp in run.battle.tower_plots:
			if paint_added >= 2:
				break
			var tw: Dictionary = tp["tower"]
			if tw.is_empty() or str(tw.get("secondary_color", "")) != "":
				continue
			for col in GameData.COLOR_ORDER:
				var cs := str(col)
				if cs == "black" or cs == "white":
					continue
				if int(run.pigments.get(cs, 0)) >= 2:
					actions.append({
						"type": "paint_secondary",
						"plot_id": str(tp["id"]),
						"color_id": cs,
						"label": "Paint %s secondary %s (-1)" % [str(tp["id"]), cs],
					})
					paint_added += 1
					break

		# Repair most damaged wall (cap 1)
		var worst_wi := -1
		var worst_ratio := 1.0
		for wi in range(run.battle.walls.size()):
			var w: Dictionary = run.battle.walls[wi]
			var ratio := float(w["hp"]) / maxf(1.0, float(w["max_hp"]))
			if ratio < 0.99 and ratio < worst_ratio and run.battle.can_repair_wall(wi):
				var wc := str(w.get("color", "white"))
				if int(run.pigments.get(wc, 0)) >= 1:
					worst_ratio = ratio
					worst_wi = wi
		if worst_wi >= 0:
			var ww: Dictionary = run.battle.walls[worst_wi]
			actions.append({
				"type": "repair_wall",
				"wall_idx": worst_wi,
				"color_id": str(ww.get("color", "white")),
				"label": "Repair %s (%d%% HP)" % [str(ww["name"]), int(round(worst_ratio * 100.0))],
			})

		actions.append({"type": "start_wave", "label": "Start wave %d" % run.wave})

	return actions

func _pick_fallback_index(run: RunState, actions: Array[Dictionary]) -> int:
	if actions.is_empty():
		return -1
	for i in range(actions.size()):
		if str(actions[i]["type"]) == "pick_builder":
			return i
	var best_sym_idx := -1
	var best_sym_rank := 999
	for i in range(actions.size()):
		if str(actions[i]["type"]) == "pick_symbol":
			var sid := str(actions[i].get("id", ""))
			var rk := SYMBOL_PRIORITY.find(sid)
			if rk >= 0 and rk < best_sym_rank:
				best_sym_rank = rk
				best_sym_idx = i
	if best_sym_idx >= 0:
		return best_sym_idx
	for pref in ["pick_relic", "mix_recipe", "deploy_bench", "merge_bench", "repair_wall", "paint_secondary"]:
		for i in range(actions.size()):
			if str(actions[i]["type"]) == pref:
				return i
	if run.spins_this_wave < 2:
		for i in range(actions.size()):
			if str(actions[i]["type"]) == "spin":
				return i
	for pref2 in ["buy_shop", "finish_shop", "start_wave", "pick_symbol"]:
		for i in range(actions.size()):
			if str(actions[i]["type"]) == pref2:
				return i
	return 0

func _ask_local_ai(http: HTTPRequest, summary: Dictionary, actions: Array[Dictionary]) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	var opts_lines := PackedStringArray()
	for i in range(actions.size()):
		opts_lines.append("%d: %s" % [i, str(actions[i]["label"])])
	var user_msg := "State: %s\n\nValid actions:\n%s\n\nReply ONLY with JSON: {\"choice\": <int>, \"reason\": \"<short>\"}" % [
		JSON.stringify(summary), "\n".join(opts_lines)
	]
	var body_obj := {
		"model": model_id,
		"temperature": 0.2,
		"max_tokens": 1024,
		"messages": [
			{"role": "system", "content": "You are playing Ari & Nami: Storybook Color Defense. Choose the single best valid action index. Output compact JSON only: {\"choice\": <int>, \"reason\": \"<under 15 words>\"}."},
			{"role": "user", "content": user_msg},
		],
	}
	var headers := PackedStringArray(["Content-Type: application/json"])
	if api_key != "":
		headers.append("Authorization: Bearer " + api_key)
	var url := base_url.trim_suffix("/") + "/v1/chat/completions"
	var err := http.request(url, headers, HTTPClient.METHOD_POST, JSON.stringify(body_obj))
	if err != OK:
		return {"choice": -1, "reason": "http.request error " + str(err), "ai_used": false, "latency_ms": Time.get_ticks_msec() - t0, "http_code": 0, "error": "request_failed"}

	var resp: Array = await http.request_completed
	var latency := Time.get_ticks_msec() - t0
	var http_code := int(resp[1])
	var body_bytes: PackedByteArray = resp[3]
	var body_str := body_bytes.get_string_from_utf8()

	if http_code != 200:
		var err_msg := "HTTP %d" % http_code
		if http_code == 401:
			err_msg = "HTTP 401 Unauthorized (set LOCAL_AI_API_KEY env var)"
		return {"choice": -1, "reason": err_msg, "ai_used": false, "latency_ms": latency, "http_code": http_code, "error": err_msg}

	var parsed = JSON.parse_string(body_str)
	if not (parsed is Dictionary):
		return {"choice": -1, "reason": "invalid API JSON", "ai_used": false, "latency_ms": latency, "http_code": http_code, "error": "bad_json"}
	var choices: Array = (parsed as Dictionary).get("choices", [])
	if choices.is_empty():
		return {"choice": -1, "reason": "empty choices", "ai_used": false, "latency_ms": latency, "http_code": http_code, "error": "no_choices"}
	var msg: Dictionary = (choices[0] as Dictionary).get("message", {})
	var content := str(msg.get("content", ""))

	var choice_idx := -1
	var reason := ""
	var i0 := content.find("{")
	var i1 := content.rfind("}")
	if i0 >= 0 and i1 > i0:
		var inner = JSON.parse_string(content.substr(i0, i1 - i0 + 1))
		if inner is Dictionary and (inner as Dictionary).has("choice"):
			choice_idx = int(inner["choice"])
			reason = str(inner.get("reason", ""))
	if choice_idx < 0:
		var re := RegEx.new()
		if re.compile("\"choice\"\\s*:\\s*(\\d+)") == OK:
			var m := re.search(content)
			if m != null:
				choice_idx = m.get_string(1).to_int()
	if choice_idx < 0 or choice_idx >= actions.size():
		return {"choice": -1, "reason": "invalid choice index", "ai_used": false, "latency_ms": latency, "http_code": http_code, "error": "bad_choice"}

	return {"choice": choice_idx, "reason": reason, "ai_used": true, "latency_ms": latency, "http_code": http_code, "error": ""}

func _execute_action(run: RunState, act: Dictionary) -> bool:
	var t := str(act.get("type", ""))
	match t:
		"pick_builder":
			return run.pick_builder_draft(int(act["option_idx"]))
		"pick_symbol":
			return run.pick_symbol_draft(str(act["id"]))
		"skip_symbol":
			run.skip_symbol_draft()
			return true
		"reroll_symbol":
			return run.reroll_symbol_draft()
		"pick_relic":
			return run.pick_relic(str(act["id"]))
		"skip_relic":
			return run.pick_relic("")
		"buy_shop":
			return run.buy_shop_offer(int(act["offer_idx"]))
		"finish_shop":
			run.finish_shop()
			return true
		"spin":
			var sr: Dictionary = run.do_spin()
			return bool(sr.get("ok", false))
		"mix_recipe":
			var mr: Dictionary = run.mix_recipe(int(act["recipe_idx"]))
			return bool(mr.get("ok", false))
		"deploy_bench":
			return run.deploy_bench_card(int(act["bench_idx"]), str(act["plot_id"]))
		"merge_bench":
			return run.merge_bench_onto_plot(int(act["bench_idx"]), str(act["plot_id"]))
		"paint_secondary":
			return run.paint_tower_secondary(str(act["plot_id"]), str(act["color_id"]))
		"repair_wall":
			return run.repair_wall(int(act["wall_idx"]), str(act["color_id"]))
		"start_wave":
			return run.start_wave()
	return false

func _run_single(http: HTTPRequest, seed_val: int) -> void:
	var run := RunState.new(seed_val)
	var log_path := run.start_logging("res://logs", "playtest")
	var outcome := "PLAYGAME_CAP"
	var decisions := 0
	var ai_used := 0
	var ai_fallbacks := 0
	var total_ai_ms := 0
	var last_http_code := 0
	var warned_err := false
	var failed_action_keys: Dictionary = {}
	var last_turn_sig := ""

	var loop_iter := 0
	while loop_iter < 600 and decisions < max_decisions and run.wave <= max_waves and run.phase != "GAME_OVER" and run.phase != "VICTORY":
		loop_iter += 1
		if run.phase == "COMBAT":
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
				outcome = "COMBAT_TIMEOUT"
				break
			continue
		if run.phase == "TAX":
			run.resolve_tax()
			continue

		var turn_sig := "%d|%s|%d|%d" % [run.wave, run.phase, run.total_spins, run.bench.size()]
		if turn_sig != last_turn_sig:
			last_turn_sig = turn_sig
			failed_action_keys.clear()

		var raw_actions := _build_valid_actions(run)
		var actions: Array[Dictionary] = []
		for ra in raw_actions:
			if not failed_action_keys.has(str(ra.get("label", ""))):
				actions.append(ra)
		if actions.is_empty():
			break

		var chosen_idx := 0
		var used_ai := false
		var reason := "single_valid_action"
		var latency_ms := 0
		if actions.size() > 1:
			var summary := _build_state_summary(run)
			var ai_res := await _ask_local_ai(http, summary, actions)
			last_http_code = int(ai_res.get("http_code", 0))
			latency_ms = int(ai_res.get("latency_ms", 0))
			total_ai_ms += latency_ms
			if bool(ai_res.get("ai_used", false)):
				chosen_idx = int(ai_res["choice"])
				reason = str(ai_res.get("reason", ""))
				used_ai = true
				ai_used += 1
			else:
				chosen_idx = _pick_fallback_index(run, actions)
				reason = "fallback: " + str(ai_res.get("error", ""))
				ai_fallbacks += 1
				if not warned_err:
					warned_err = true
					print("NOTE [seed=%d]: Local AI unavailable (%s) -> using smart fallback for remaining steps." % [seed_val, str(ai_res.get("reason", ""))])

		var chosen_act: Dictionary = actions[chosen_idx]
		var act_ok := _execute_action(run, chosen_act)
		if not act_ok:
			failed_action_keys[str(chosen_act.get("label", ""))] = true
		run.logger.log_event("ai_decision", run._log_meta(), {
			"decision_no": decisions + 1,
			"action": str(chosen_act.get("label", "")),
			"action_type": str(chosen_act.get("type", "")),
			"action_ok": act_ok,
			"reason": reason,
			"ai_used": used_ai,
			"latency_ms": latency_ms,
		})
		decisions += 1

	if run.phase == "GAME_OVER" or run.phase == "VICTORY":
		outcome = run.phase
	else:
		if decisions >= max_decisions:
			outcome = "DECISION_CAP"
		run.stop_logging(outcome)

	var avg_ms := int(round(float(total_ai_ms) / float(maxi(1, ai_used + ai_fallbacks))))
	var summary_out := {
		"seed": seed_val,
		"strategy": "local_ai_state",
		"outcome": outcome,
		"wave": run.wave,
		"tax_cycle": run.tax_cycle,
		"city_hp": run.city_hp,
		"max_city_hp": run.max_city_hp,
		"total_spins": run.total_spins,
		"deck_size": run.deck.size(),
		"relics_count": run.relics.size(),
		"page_color_pct": int(round(run.battle.get_restored_color_ratio() * 100.0)),
		"black": int(run.pigments.get("black", 0)),
		"white": int(run.pigments.get("white", 0)),
		"debt_strikes": run.debt_strikes,
		"ai_decisions": decisions,
		"ai_used": ai_used,
		"ai_fallbacks": ai_fallbacks,
		"avg_ai_ms": avg_ms,
		"last_http_code": last_http_code,
		"log_path": log_path,
	}
	print("PLAYGAME_LOG: " + log_path)
	print("PLAYGAME_SUMMARY: " + JSON.stringify(summary_out))
