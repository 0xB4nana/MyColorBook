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
		"ts": elapsed_s,
		"at": String(stamp["iso"]),
		"unix_ms": int(stamp["unix_ms"]),
		"ev": ev_name,
		"map": int(state_meta.get("map", 1)),
		"stage": int(state_meta.get("stage", 1)),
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
	var g := int(res.get("gold", 0))
	var w := int(res.get("wood", 0))
	var s := int(res.get("stone", 0))
	var m := int(res.get("mana", 0))
	var sm: Array = res.get("spec_mats", [])
	var bu: Array = res.get("bench_units", [])
	var ln: Array = res.get("links", [])
	var score := g + w * 2 + s * 2 + m * 3 + sm.size() * 15 + bu.size() * 12
	var tier := "NORMAL"
	if score >= 55 or not sm.is_empty() or not bu.is_empty() or ln.size() >= 6:
		tier = "JACKPOT"
	elif score >= 25 or ln.size() >= 4:
		tier = "BIG"
	return {"tier": tier, "score": score}
