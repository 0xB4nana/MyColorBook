class_name DevFeedbackCollector
extends RefCounted

const MAX_ACTIONS := 60
const MAX_LOGS := 200
const MAX_GODOT_LOG_LINES := 120
const REPORT_SCHEMA_VERSION := 1
const MAX_REDACT_DEPTH := 24

var recent_actions: Array[Dictionary] = []
var console_logs: Array[Dictionary] = []
var started_msec: int = 0

static var _compiled_rules: Array[Dictionary] = []

func _init() -> void:
	started_msec = Time.get_ticks_msec()

func _wall_timestamp() -> Dictionary:
	var dt := Time.get_datetime_dict_from_system()
	var unix_ms := int(round(Time.get_unix_time_from_system() * 1000.0))
	var ms_part := posmod(unix_ms, 1000)
	var iso := "%04d-%02d-%02dT%02d:%02d:%02d.%03d" % [
		int(dt["year"]), int(dt["month"]), int(dt["day"]),
		int(dt["hour"]), int(dt["minute"]), int(dt["second"]), ms_part
	]
	var stem := "%04d%02d%02d_%02d%02d%02d_%03d" % [
		int(dt["year"]), int(dt["month"]), int(dt["day"]),
		int(dt["hour"]), int(dt["minute"]), int(dt["second"]), ms_part
	]
	return {"iso": iso, "unix_ms": unix_ms, "stem": stem}

static func is_dev_enabled() -> bool:
	var args: PackedStringArray = OS.get_cmdline_args()
	var user_args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("--no-dev-feedback") or user_args.has("--no-dev-feedback"):
		return false
	if args.has("--dev-feedback") or user_args.has("--dev-feedback"):
		return true
	return OS.is_debug_build() or OS.has_feature("editor")

func clear() -> void:
	recent_actions.clear()
	console_logs.clear()
	started_msec = Time.get_ticks_msec()

func record_action(action_type: String, target: String, details: Dictionary = {}, meta: Dictionary = {}) -> void:
	var ts := snappedf(float(Time.get_ticks_msec() - started_msec) / 1000.0, 0.01)
	var stamp := _wall_timestamp()
	var rec := {
		"ts_sec": ts,
		"at": str(stamp["iso"]),
		"wave": int(meta.get("wave", 0)),
		"cycle": int(meta.get("cycle", 0)),
		"phase": str(meta.get("phase", "")),
		"action": action_type,
		"target": target,
		"details": details.duplicate(true),
	}
	recent_actions.append(rec)
	while recent_actions.size() > MAX_ACTIONS:
		recent_actions.pop_front()

func record_log(level: String, message: String, source: String = "app") -> void:
	var ts := snappedf(float(Time.get_ticks_msec() - started_msec) / 1000.0, 0.01)
	var stamp := _wall_timestamp()
	var rec := {
		"ts_sec": ts,
		"at": str(stamp["iso"]),
		"level": level,
		"source": source,
		"message": message,
	}
	console_logs.append(rec)
	while console_logs.size() > MAX_LOGS:
		console_logs.pop_front()

func read_engine_log_tail(max_lines: int = MAX_GODOT_LOG_LINES, log_path: String = "user://logs/godot.log") -> Array[String]:
	var out: Array[String] = []
	if max_lines <= 0:
		return out
	var abs_path := log_path
	if abs_path.begins_with("user://") or abs_path.begins_with("res://"):
		abs_path = ProjectSettings.globalize_path(abs_path)
	if not FileAccess.file_exists(abs_path):
		return out
	var f := FileAccess.open(abs_path, FileAccess.READ)
	if f == null:
		return out
	while not f.eof_reached():
		var line := f.get_line()
		if f.eof_reached() and line == "":
			break
		out.append(line)
	f.close()
	var start := maxi(0, out.size() - max_lines)
	var tail: Array[String] = []
	for i in range(start, out.size()):
		tail.append(out[i])
	return tail

static func _get_redaction_rules() -> Array[Dictionary]:
	if not _compiled_rules.is_empty():
		return _compiled_rules
	var specs := [
		{"pattern": "[A-Za-z0-9._%+\\-]+@[A-Za-z0-9.\\-]+\\.[A-Za-z]{2,}", "replacement": "[REDACTED_EMAIL]"},
		{"pattern": "(?i)\\b(Bearer|Basic)\\s+(?!\\[REDACTED_)([A-Za-z0-9\\-._~+/]+=*)", "replacement": "$1 [REDACTED_TOKEN]"},
		{"pattern": "\\b(?:sk-[A-Za-z0-9_\\-]{10,}|ghp_[A-Za-z0-9]{10,}|gho_[A-Za-z0-9]{10,}|AIza[A-Za-z0-9_\\-]{10,}|xox[baprs]-[A-Za-z0-9\\-]{10,}|AKIA[0-9A-Z]{10,})\\b", "replacement": "[REDACTED_API_KEY]"},
		# Double-quoted key-value secrets (handles JSON `"password": "val"` and prefixed keys `client_secret="a b"`)
		{"pattern": "(?i)(?<!reroll_)(?<!removal_)([A-Za-z0-9_\\-]*(?:api[_-]?key|access[_-]?token|auth[_-]?token|private[_-]?key|token|secret|password|passwd|pwd))([\"']?\\s*[:=]\\s*\")((?!\\[REDACTED_)[^\"]*)(\")", "replacement": "$1$2[REDACTED_SECRET]$4"},
		# Single-quoted key-value secrets
		{"pattern": "(?i)(?<!reroll_)(?<!removal_)([A-Za-z0-9_\\-]*(?:api[_-]?key|access[_-]?token|auth[_-]?token|private[_-]?key|token|secret|password|passwd|pwd))([\"']?\\s*[:=]\\s*')((?!\\[REDACTED_)[^']*)(')", "replacement": "$1$2[REDACTED_SECRET]$4"},
		# Unquoted key-value secrets (skip already-redacted tokens)
		{"pattern": "(?i)(?<!reroll_)(?<!removal_)([A-Za-z0-9_\\-]*(?:api[_-]?key|access[_-]?token|auth[_-]?token|private[_-]?key|token|secret|password|passwd|pwd))([\"']?\\s*[:=]\\s*)(?![\"']|\\[REDACTED_)([^\\s\"',;}\\]]+)", "replacement": "$1$2[REDACTED_SECRET]"},
		# Windows user paths (supports mixed slashes `C:\Users/Name` and doubled backslashes)
		{"pattern": "(?i)([A-Za-z]:[\\\\/]+Users[\\\\/]+)([^\\\\/\\s\"']+)", "replacement": "$1[REDACTED_USER]"},
		# Unix user paths
		{"pattern": "(?i)(/(?:Users|home)/)([^/\\s\"']+)", "replacement": "$1[REDACTED_USER]"},
		# IPv4 addresses with optional port (avoid matching `version=4.8.0.1`)
		{"pattern": "(?i)(?<!version=)(?<!version:)(?<!\\bv)\\b(?:\\d{1,3}\\.){3}\\d{1,3}(?::\\d{1,5})?\\b", "replacement": "[REDACTED_IP]"},
	]
	for spec in specs:
		var re := RegEx.new()
		var err := re.compile(str(spec["pattern"]))
		if err != OK:
			push_warning("DevFeedbackCollector: failed to compile redaction regex: %s" % str(spec["pattern"]))
			continue
		_compiled_rules.append({"regex": re, "replacement": str(spec["replacement"])})
	return _compiled_rules

static func _is_sensitive_key(key_name: String) -> bool:
	var k := key_name.to_lower().replace("-", "_")
	# Allowlist non-secret gameplay counters whose names contain "token"
	if k == "reroll_tokens" or k == "removal_tokens":
		return false
	var sensitive := [
		"password", "passwd", "pwd", "secret", "token", "api_key", "apikey",
		"authorization", "cookie", "credential", "email", "private_key"
	]
	for s in sensitive:
		if k.contains(str(s)):
			return true
	return false

static func redact_text(input: String, extra_secrets: Array[String] = []) -> String:
	var out := input
	if out == "":
		return ""

	for secret in extra_secrets:
		var s := str(secret)
		if s.length() >= 3:
			out = out.replace(s, "[REDACTED_SECRET]")

	var rules := _get_redaction_rules()
	for rule in rules:
		var re: RegEx = rule["regex"]
		out = re.sub(out, str(rule["replacement"]), true)

	return out

static func redact_variant(val: Variant, extra_secrets: Array[String] = [], depth: int = 0) -> Variant:
	if depth > MAX_REDACT_DEPTH:
		return "[MAX_DEPTH]"
	if val is String or val is StringName:
		return redact_text(str(val), extra_secrets)
	if val is PackedStringArray:
		var out_psa := PackedStringArray()
		for item in val:
			out_psa.append(redact_text(str(item), extra_secrets))
		return out_psa
	if val is Array:
		var out_arr: Array = []
		for item in val:
			out_arr.append(redact_variant(item, extra_secrets, depth + 1))
		return out_arr
	if val is Dictionary:
		var out_dict: Dictionary = {}
		for k in val.keys():
			var key_str := str(k)
			if _is_sensitive_key(key_str):
				var v = val[k]
				if v is String and str(v) == "":
					out_dict[k] = ""
				else:
					out_dict[k] = "[REDACTED_SECRET]"
			else:
				out_dict[k] = redact_variant(val[k], extra_secrets, depth + 1)
		return out_dict
	return val

static func capture_app_state(run: RunState, ui_meta: Dictionary = {}) -> Dictionary:
	var engine_info := {
		"godot_version": str(Engine.get_version_info().get("string", "")),
		"os_name": OS.get_name(),
		"is_debug": OS.is_debug_build(),
		"fps": Engine.get_frames_per_second(),
	}

	var run_snapshot: Dictionary = {}
	if run != null:
		var deck_ids: Array[String] = []
		for card in run.deck:
			if card is Dictionary and card.has("id"):
				deck_ids.append(str(card["id"]))
		var discovered: Array[String] = []
		for col in run.discovered_colors.keys():
			if bool(run.discovered_colors[col]):
				discovered.append(str(col))
		var towers: Array[String] = []
		for tid in run.unlocked_towers.keys():
			if bool(run.unlocked_towers[tid]):
				towers.append(str(tid))
		var barracks: Array[String] = []
		for bid in run.unlocked_barracks.keys():
			if bool(run.unlocked_barracks[bid]):
				barracks.append(str(bid))

		run_snapshot = {
			"seed": run.seed_used,
			"wave": run.wave,
			"tax_cycle": run.tax_cycle,
			"phase": run.phase,
			"status_log": run.status_log,
			"city_hp": run.city_hp,
			"max_city_hp": run.max_city_hp,
			"pigments": run.pigments.duplicate(true),
			"discovered_colors": discovered,
			"unlocked_towers": towers,
			"unlocked_barracks": barracks,
			"deck_size": run.deck.size(),
			"deck_ids": deck_ids,
			"relics": run.relics.duplicate(),
			"recipes": run.recipes.duplicate(true),
			"bench": run.bench.duplicate(true),
			"pending_symbol_draft": run.pending_symbol_draft.duplicate(),
			"pending_builder_draft": run.pending_builder_draft.duplicate(true),
			"pending_relic_draft": run.pending_relic_draft.duplicate(),
			"shop_offers": run.shop_offers.duplicate(true),
			"debt_black": run.debt_black,
			"debt_white": run.debt_white,
			"debt_strikes": run.debt_strikes,
			"spins_this_wave": run.spins_this_wave,
			"total_spins": run.total_spins,
			"reroll_tokens": run.reroll_tokens,
			"removal_tokens": run.removal_tokens,
			"current_ari_colors": run.current_ari_colors.duplicate(),
			"current_wave_buffs": run.current_wave_buffs.duplicate(true),
		}

	var battle_snapshot: Dictionary = {}
	if run != null and run.battle != null:
		var enemy_types: Dictionary = {}
		for e in run.battle.enemies:
			if e is Dictionary:
				var eid := str(e.get("id", e.get("kind", "")))
				if eid != "":
					enemy_types[eid] = int(enemy_types.get(eid, 0)) + 1

		var ari_pos: Array = [0.0, 0.0]
		if "ari" in run.battle and not run.battle.ari.is_empty() and run.battle.ari.has("pos") and run.battle.ari["pos"] is Vector2:
			var ap: Vector2 = run.battle.ari["pos"]
			ari_pos = [snappedf(ap.x, 0.1), snappedf(ap.y, 0.1)]

		var nami_pos: Array = [0.0, 0.0]
		if "nami" in run.battle and not run.battle.nami.is_empty() and run.battle.nami.has("pos") and run.battle.nami["pos"] is Vector2:
			var np: Vector2 = run.battle.nami["pos"]
			nami_pos = [snappedf(np.x, 0.1), snappedf(np.y, 0.1)]

		battle_snapshot = {
			"board": run._board_summary(),
			"enemies_alive": run.battle.enemies.size(),
			"enemy_types": enemy_types,
			"wave_active": run.battle.wave_active,
			"wave_time": snappedf(run.battle.wave_elapsed, 0.01),
			"builders_count": run.battle.builders.size(),
			"collectors_count": run.battle.collectors.size(),
			"ari_pos": ari_pos,
			"nami_pos": nami_pos,
			"page_color_pct": int(round(run.battle.get_restored_color_ratio() * 100.0)),
			"burning_tiles_count": run.battle.burning_tiles.size(),
		}

	var snapshot := {
		"engine": engine_info,
		"run": run_snapshot,
		"battle": battle_snapshot,
		"ui": ui_meta.duplicate(true),
	}
	return redact_variant(snapshot)

func generate_repro_steps(state_snapshot: Dictionary) -> Array[String]:
	var steps: Array[String] = []
	var run_state: Dictionary = state_snapshot.get("run", {})
	var seed_val = run_state.get("seed", 0)
	steps.append("Launch the game with seed %s (e.g. run_godot.ps1 -Play -UserArgs '--seed=%s','--dev-feedback')." % [str(seed_val), str(seed_val)])

	for action in recent_actions:
		var wave := int(action.get("wave", 0))
		var phase := str(action.get("phase", ""))
		var act := str(action.get("action", ""))
		var target := str(action.get("target", ""))
		var details = action.get("details", {})
		var details_str := ""
		if details is Dictionary and not (details as Dictionary).is_empty():
			details_str = " " + JSON.stringify(redact_variant(details))
		var line := "[W%d %s] %s on %s%s" % [wave, phase, act, target, details_str]
		steps.append(redact_text(line))

	steps.append("Observe the issue at Wave %s, Cycle %s, Phase %s." % [
		str(run_state.get("wave", "?")),
		str(run_state.get("tax_cycle", "?")),
		str(run_state.get("phase", "?")),
	])
	return steps

func build_report_payload(user_feedback: Dictionary, state_snapshot: Dictionary, screenshot_filename: String = "screenshot.png") -> Dictionary:
	var stamp := _wall_timestamp()
	var redacted_state: Dictionary = redact_variant(state_snapshot)
	var fb := {
		"title": redact_text(str(user_feedback.get("title", ""))),
		"category": redact_text(str(user_feedback.get("category", ""))),
		"severity": redact_text(str(user_feedback.get("severity", ""))),
		"expected": redact_text(str(user_feedback.get("expected", ""))),
		"notes": redact_text(str(user_feedback.get("notes", ""))),
	}

	var engine_tail: Array[String] = []
	for line in read_engine_log_tail():
		engine_tail.append(redact_text(line))

	return {
		"schema_version": REPORT_SCHEMA_VERSION,
		"created_at": str(stamp["iso"]),
		"feedback": fb,
		"screenshot": screenshot_filename,
		"repro_steps": generate_repro_steps(redacted_state),
		"state": redacted_state,
		"recent_actions": redact_variant(recent_actions),
		"console_logs": redact_variant(console_logs),
		"engine_log_tail": engine_tail,
	}

func render_markdown_report(payload: Dictionary) -> String:
	var fb: Dictionary = payload.get("feedback", {})
	var state: Dictionary = payload.get("state", {})
	var run_state: Dictionary = state.get("run", {})
	var engine_info: Dictionary = state.get("engine", {})

	var md := "# Bug Report: %s\n\n" % str(fb.get("title", "Untitled"))
	md += "| Field | Value |\n| --- | --- |\n"
	md += "| Created | %s |\n" % str(payload.get("created_at", ""))
	md += "| Category | %s |\n" % str(fb.get("category", ""))
	md += "| Severity | %s |\n" % str(fb.get("severity", ""))
	md += "| Seed | %s |\n" % str(run_state.get("seed", ""))
	md += "| Wave/Cycle/Phase | %s / %s / %s |\n" % [
		str(run_state.get("wave", "")),
		str(run_state.get("tax_cycle", "")),
		str(run_state.get("phase", "")),
	]
	md += "| Screenshot | %s |\n" % str(payload.get("screenshot", ""))
	md += "| Godot Version | %s |\n" % str(engine_info.get("godot_version", ""))
	md += "| OS | %s |\n\n" % str(engine_info.get("os_name", ""))

	md += "## Summary & Notes\n\n"
	md += "**Expected:** %s\n\n" % str(fb.get("expected", ""))
	md += "**Actual / Notes:** %s\n\n" % str(fb.get("notes", ""))

	md += "## Reproduction Steps\n\n"
	var steps: Array = payload.get("repro_steps", [])
	for i in range(steps.size()):
		md += "%d. %s\n" % [i + 1, str(steps[i])]
	md += "\n"

	md += "## Application State Snapshot\n\n"
	md += "```json\n%s\n```\n\n" % JSON.stringify(state, "  ").replace("```", "'''")

	md += "## Recent User Actions\n\n"
	var actions: Array = payload.get("recent_actions", [])
	if actions.is_empty():
		md += "_No actions recorded._\n\n"
	else:
		for act in actions:
			var a: Dictionary = act
			var det = a.get("details", {})
			var det_s := ""
			if det is Dictionary and not (det as Dictionary).is_empty():
				det_s = " — `%s`" % JSON.stringify(det).replace("`", "'")
			md += "- [W%d %s] %s on %s%s\n" % [
				int(a.get("wave", 0)),
				str(a.get("phase", "")),
				str(a.get("action", "")),
				str(a.get("target", "")),
				det_s,
			]
		md += "\n"

	md += "## Console Logs & Engine Log Tail\n\n"
	md += "```\n"
	var logs: Array = payload.get("console_logs", [])
	for log_entry in logs:
		var l: Dictionary = log_entry
		md += "[%s] %s: %s\n" % [
			str(l.get("at", "")),
			str(l.get("level", "")),
			str(l.get("message", "")).replace("```", "'''"),
		]
	var tail: Array = payload.get("engine_log_tail", [])
	for line in tail:
		md += "%s\n" % str(line).replace("```", "'''")
	md += "```\n"

	return redact_text(md)

func _cleanup_failed_bundle(abs_dir: String) -> void:
	for fname in ["screenshot.png", "bug_report.json", "bug_report.md"]:
		var fp := abs_dir.path_join(fname)
		if FileAccess.file_exists(fp):
			DirAccess.remove_absolute(fp)
	if DirAccess.dir_exists_absolute(abs_dir):
		DirAccess.remove_absolute(abs_dir)

func save_report_bundle(report_dir_base: String, user_feedback: Dictionary, state_snapshot: Dictionary, screenshot_image: Image = null) -> Dictionary:
	var base_dir := report_dir_base
	if base_dir.begins_with("res://") or base_dir.begins_with("user://"):
		base_dir = ProjectSettings.globalize_path(base_dir)

	var stamp := _wall_timestamp()
	var stem := str(stamp["stem"])
	var dir_name := "bug_" + stem
	var abs_dir := base_dir.path_join(dir_name)
	var seq := 2
	while DirAccess.dir_exists_absolute(abs_dir):
		abs_dir = base_dir.path_join("%s_%d" % [dir_name, seq])
		seq += 1

	var err := DirAccess.make_dir_recursive_absolute(abs_dir)
	if err != OK:
		return {"ok": false, "error": "Failed to create report directory: %s" % abs_dir}

	var screenshot_filename := ""
	var shot_path := ""
	if screenshot_image != null:
		screenshot_filename = "screenshot.png"
		shot_path = abs_dir.path_join(screenshot_filename)
		var save_err := screenshot_image.save_png(shot_path)
		if save_err != OK:
			_cleanup_failed_bundle(abs_dir)
			return {"ok": false, "error": "Failed to save screenshot: %s" % shot_path}

	var payload := build_report_payload(user_feedback, state_snapshot, screenshot_filename)
	var json_path := abs_dir.path_join("bug_report.json")
	var md_path := abs_dir.path_join("bug_report.md")

	var json_text := JSON.stringify(payload, "  ")
	var json_file := FileAccess.open(json_path, FileAccess.WRITE)
	if json_file == null:
		_cleanup_failed_bundle(abs_dir)
		return {"ok": false, "error": "Failed to open JSON report file: %s" % json_path}
	json_file.store_string(json_text)
	json_file.close()

	var md_text := render_markdown_report(payload)
	var md_file := FileAccess.open(md_path, FileAccess.WRITE)
	if md_file == null:
		_cleanup_failed_bundle(abs_dir)
		return {"ok": false, "error": "Failed to open Markdown report file: %s" % md_path}
	md_file.store_string(md_text)
	md_file.close()

	return {
		"ok": true,
		"dir": abs_dir,
		"markdown_path": md_path,
		"json_path": json_path,
		"screenshot_path": shot_path,
		"markdown": md_text,
		"payload": payload,
	}
