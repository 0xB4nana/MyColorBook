class_name PlaytestLogger
extends RefCounted

## Writes structured JSONL telemetry for real gameplay sessions so economy, DPS,
## pacing, and difficulty curves can be analyzed quantitatively.

var enabled: bool = false
var file_path: String = ""
var latest_pointer_path: String = ""
var started_msec: int = 0
var session_started_at: String = ""
var session_unix_ms: int = 0
var event_count: int = 0
var _file: FileAccess = null

func _wall_timestamp() -> Dictionary:
	var dt := Time.get_datetime_dict_from_system()
	var unix_ms := int(round(Time.get_unix_time_from_system() * 1000.0))
	var ms_part := posmod(unix_ms, 1000)
	var iso := "%04d-%02d-%02dT%02d:%02d:%02d.%03d" % [
		int(dt["year"]), int(dt["month"]), int(dt["day"]),
		int(dt["hour"]), int(dt["minute"]), int(dt["second"]), ms_part
	]
	return {"dt": dt, "unix_ms": unix_ms, "ms": ms_part, "iso": iso}

func start_session(log_dir: String = "res://logs", prefix: String = "playtest") -> String:
	close_session()
	var abs_dir: String = ProjectSettings.globalize_path(log_dir) if (log_dir.begins_with("res://") or log_dir.begins_with("user://")) else log_dir
	DirAccess.make_dir_recursive_absolute(abs_dir)
	var stamp := _wall_timestamp()
	var dt: Dictionary = stamp["dt"]
	var stem := "%s_%04d%02d%02d_%02d%02d%02d_%03d" % [
		prefix, int(dt["year"]), int(dt["month"]), int(dt["day"]),
		int(dt["hour"]), int(dt["minute"]), int(dt["second"]), int(stamp["ms"])
	]
	var abs_file := abs_dir.path_join(stem + ".jsonl")
	var seq := 2
	while FileAccess.file_exists(abs_file):
		abs_file = abs_dir.path_join("%s_%d.jsonl" % [stem, seq])
		seq += 1
	var f := FileAccess.open(abs_file, FileAccess.WRITE)
	if f == null:
		push_warning("PlaytestLogger failed to open log file: %s" % abs_file)
		return ""
	_file = f
	file_path = abs_file
	enabled = true
	started_msec = Time.get_ticks_msec()
	session_started_at = String(stamp["iso"])
	session_unix_ms = int(stamp["unix_ms"])
	event_count = 0

	latest_pointer_path = abs_dir.path_join("latest_path.txt")
	var ptr := FileAccess.open(latest_pointer_path, FileAccess.WRITE)
	if ptr != null:
		ptr.store_line(abs_file)
		ptr.flush()
		ptr.close()
	return abs_file

func log_event(ev_name: String, state_meta: Dictionary, payload: Dictionary = {}) -> void:
	if not enabled or _file == null:
		return
	var elapsed_s := snappedf(float(Time.get_ticks_msec() - started_msec) / 1000.0, 0.01)
	var stamp := _wall_timestamp()
	var rec := {
		"schema": 2,
		"ts": elapsed_s,
		"at": String(stamp["iso"]),
		"unix_ms": int(stamp["unix_ms"]),
		"ev": ev_name,
		"wave": int(state_meta.get("wave", state_meta.get("stage", 1))),
		"stage": int(state_meta.get("wave", state_meta.get("stage", 1))),
		"cycle": int(state_meta.get("cycle", 1)),
		"phase": String(state_meta.get("phase", "")),
		"data": payload,
	}
	_file.store_line(JSON.stringify(rec))
	_file.flush()
	event_count += 1

func close_session() -> void:
	if _file != null:
		_file.flush()
		_file.close()
		_file = null
	enabled = false

static func classify_spin_tier(res: Dictionary) -> Dictionary:
	var pg: Dictionary = res.get("pigments_gained", {})
	var score := 0
	for col_k in pg.keys():
		var col := String(col_k)
		var qty := int(pg[col_k])
		if qty <= 0:
			continue
		var w := 1
		if col == "orange" or col == "green" or col == "purple":
			w = 3
		elif col == "brown" or col == "turquoise" or col == "magenta":
			w = 6
		elif col == "prism":
			w = 12
		score += qty * w
	var rec_drops: Array = res.get("recipes_dropped", [])
	var td_drops: Array = res.get("builder_tower_drafts", [])
	var bd_drops: Array = res.get("builder_barracks_drafts", [])
	var res_unlocks := int(res.get("research_unlocks", 0))
	var ln: Array = res.get("links", [])
	score += rec_drops.size() * 6 + (td_drops.size() + bd_drops.size()) * 8 + res_unlocks * 12 + ln.size() * 2
	var tier := "NORMAL"
	if score >= 28 or not rec_drops.is_empty() or not td_drops.is_empty() or not bd_drops.is_empty() or res_unlocks > 0 or ln.size() >= 6:
		tier = "JACKPOT"
	elif score >= 14 or ln.size() >= 4:
		tier = "BIG"
	return {"tier": tier, "score": score}
