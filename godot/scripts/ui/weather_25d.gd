class_name Weather25D
extends RefCounted

const MODES := ["SUNNY", "RAIN", "STORM", "DUSK", "SNOW"]

var mode: String = "SUNNY"
var time_of_day: String = "DAY"
var time_s: float = 0.0
var _clouds: Array = []
var _drops: Array = []
var _splashes: Array = []
var _flakes: Array = []
var _motes: Array = []
var _stars: Array = []
var _flash_timer: float = 0.0
var _next_flash: float = 4.5
var _rng := RandomNumberGenerator.new()
var _cloud_texs: Array = []

func _init() -> void:
	_rng.seed = 2026
	for i in range(7):
		_clouds.append({
			"x": _rng.randf_range(0.0, 1200.0),
			"y": _rng.randf_range(16.0, 92.0),
			"w": _rng.randf_range(95.0, 165.0),
			"spd": _rng.randf_range(8.0, 18.0),
			"variant": i % 3,
		})
	for i in range(95):
		_drops.append({
			"x": _rng.randf_range(0.0, 1100.0),
			"y": _rng.randf_range(0.0, 700.0),
			"len": _rng.randf_range(12.0, 22.0),
			"spd": _rng.randf_range(440.0, 620.0),
		})
	for i in range(26):
		_splashes.append({
			"x": _rng.randf_range(20.0, 950.0),
			"y": _rng.randf_range(80.0, 620.0),
			"t": _rng.randf_range(0.0, 1.0),
		})
	for i in range(75):
		_flakes.append({
			"x": _rng.randf_range(0.0, 1000.0),
			"y": _rng.randf_range(0.0, 650.0),
			"r": _rng.randf_range(1.5, 3.0),
			"spd": _rng.randf_range(26.0, 52.0),
			"phase": _rng.randf_range(0.0, TAU),
		})
	for i in range(42):
		_motes.append({
			"x": _rng.randf_range(0.0, 1000.0),
			"y": _rng.randf_range(0.0, 650.0),
			"spd_y": _rng.randf_range(-16.0, -6.0),
			"phase": _rng.randf_range(0.0, TAU),
		})
	for i in range(36):
		_stars.append({
			"rx": _rng.randf_range(0.03, 0.97),
			"ry": _rng.randf_range(0.03, 0.22),
			"phase": _rng.randf_range(0.0, TAU),
		})

func set_mode(new_mode: String) -> void:
	var up := new_mode.to_upper()
	if MODES.has(up):
		mode = up

func cycle_mode() -> String:
	var idx := MODES.find(mode)
	mode = MODES[(idx + 1) % MODES.size()]
	return mode

func update(dt: float, view_size: Vector2) -> void:
	time_s += dt
	var vw := maxf(400.0, view_size.x)
	var vh := maxf(300.0, view_size.y)

	for cl in _clouds:
		cl["x"] = float(cl["x"]) + float(cl["spd"]) * dt
		if float(cl["x"]) > vw + 180.0:
			cl["x"] = -float(cl["w"]) - 60.0

	if mode == "RAIN" or mode == "STORM":
		for dr in _drops:
			dr["x"] = float(dr["x"]) - float(dr["spd"]) * 0.28 * dt
			dr["y"] = float(dr["y"]) + float(dr["spd"]) * dt
			if float(dr["y"]) > vh + 20.0 or float(dr["x"]) < -30.0:
				dr["x"] = _rng.randf_range(0.0, vw + 180.0)
				dr["y"] = _rng.randf_range(-60.0, -10.0)
		for sp in _splashes:
			sp["t"] = float(sp["t"]) + dt * 2.4
			if float(sp["t"]) >= 1.0:
				sp["t"] = 0.0
				sp["x"] = _rng.randf_range(20.0, vw - 20.0)
				sp["y"] = _rng.randf_range(60.0, vh - 20.0)

	if mode == "STORM":
		if _flash_timer > 0.0:
			_flash_timer = maxf(0.0, _flash_timer - dt)
		_next_flash -= dt
		if _next_flash <= 0.0:
			_flash_timer = 0.24
			_next_flash = _rng.randf_range(3.2, 7.5)
	else:
		_flash_timer = 0.0

	if mode == "SNOW":
		for fl in _flakes:
			fl["y"] = float(fl["y"]) + float(fl["spd"]) * dt
			fl["x"] = float(fl["x"]) + sin(time_s * 1.8 + float(fl["phase"])) * 16.0 * dt
			if float(fl["y"]) > vh + 10.0:
				fl["y"] = -10.0
				fl["x"] = _rng.randf_range(0.0, vw)

	if mode == "SUNNY" or mode == "DUSK":
		for m in _motes:
			m["y"] = float(m["y"]) + float(m["spd_y"]) * (2.2 if mode == "DUSK" else 0.7) * dt
			m["x"] = float(m["x"]) + (12.0 + sin(time_s + float(m["phase"])) * 10.0) * dt
			if float(m["y"]) < -10.0:
				m["y"] = vh + 10.0
				m["x"] = _rng.randf_range(0.0, vw)

func draw_world_cloud_shadows(cv: CanvasItem, to_screen: Callable, cam_zoom: float) -> void:
	for i in range(4):
		var cl: Dictionary = _clouds[i]
		var wx := fmod(float(cl["x"]) * 1.4 + float(i) * 320.0, 1750.0) - 100.0
		var wy := 240.0 + float(i) * 185.0
		var sp := to_screen.call(Vector2(wx, wy)) as Vector2
		var rx := float(cl["w"]) * 0.9 * cam_zoom
		var ry := rx * 0.34
		var pts := PackedVector2Array()
		for k in range(14):
			var a := float(k) / 14.0 * TAU
			pts.append(sp + Vector2(cos(a) * rx, sin(a) * ry))
		cv.draw_colored_polygon(pts, Color(0.04, 0.07, 0.04, 0.14 if mode == "SUNNY" else 0.22))

func draw_screen_atmosphere(cv: CanvasItem, view_size: Vector2, torch_screen_pts: Array = []) -> void:
	var vw := view_size.x
	var vh := view_size.y

	if time_of_day == "NIGHT":
		cv.draw_rect(Rect2(Vector2.ZERO, view_size), Color(0.04, 0.06, 0.19, 0.36), true)
		for st in _stars:
			var tw := 0.45 + 0.55 * sin(time_s * 2.4 + float(st["phase"]))
			var sx := float(st["rx"]) * vw
			var sy := float(st["ry"]) * vh
			cv.draw_rect(Rect2(Vector2(sx, sy), Vector2(2.0, 2.0)), Color(0.92, 0.95, 1.0, tw * 0.72), true)
		for pt in torch_screen_pts:
			if pt is Vector2:
				cv.draw_circle(pt, 46.0, Color(1.0, 0.70, 0.28, 0.11))
				cv.draw_circle(pt, 22.0, Color(1.0, 0.88, 0.48, 0.16))

	# 1. Ambient atmospheric wash & sunbeams / lightning
	match mode:
		"SUNNY":
			if time_of_day != "NIGHT":
				# Soft warm golden sunbeams from NW corner
				for b in range(4):
					var x0 := 40.0 + float(b) * 145.0
					var beam := PackedVector2Array([
						Vector2(x0, 0.0),
						Vector2(x0 + 68.0, 0.0),
						Vector2(x0 + 285.0, vh * 0.85),
						Vector2(x0 + 185.0, vh * 0.85),
					])
					cv.draw_colored_polygon(beam, Color(1.0, 0.92, 0.58, 0.055))
		"RAIN":
			cv.draw_rect(Rect2(Vector2.ZERO, view_size), Color(0.10, 0.20, 0.34, 0.18), true)
		"STORM":
			cv.draw_rect(Rect2(Vector2.ZERO, view_size), Color(0.06, 0.10, 0.22, 0.30), true)
			if _flash_timer > 0.0:
				cv.draw_rect(Rect2(Vector2.ZERO, view_size), Color(0.85, 0.93, 1.0, (_flash_timer / 0.24) * 0.42), true)
		"DUSK":
			cv.draw_rect(Rect2(Vector2.ZERO, view_size), Color(0.55, 0.20, 0.08, 0.18), true)
		"SNOW":
			cv.draw_rect(Rect2(Vector2.ZERO, view_size), Color(0.75, 0.88, 0.98, 0.14), true)

	# 2. Drifting crisp pixel-art cloud sprites across top sky/margin
	if _cloud_texs.is_empty():
		for cp in ["res://assets/env/env_cloud_1.png", "res://assets/env/env_cloud_2.png", "res://assets/env/env_cloud_3.png"]:
			var ct := load(cp)
			if ct != null:
				_cloud_texs.append(ct)

	var cl_tint := Color(1.0, 1.0, 1.0, 0.86)
	if mode == "RAIN" or mode == "STORM":
		cl_tint = Color(0.56, 0.64, 0.78, 0.84)
	elif mode == "DUSK":
		cl_tint = Color(0.98, 0.68, 0.50, 0.84)
	elif time_of_day == "NIGHT":
		cl_tint = Color(0.72, 0.78, 0.94, 0.76)

	for cl in _clouds:
		var cx := float(cl["x"])
		var cy := float(cl["y"])
		var w := float(cl["w"])
		if cx + w < -20.0 or cx > vw + 20.0:
			continue
		if not _cloud_texs.is_empty():
			var ctex: Texture2D = _cloud_texs[int(cl.get("variant", 0)) % _cloud_texs.size()]
			var sc := clampf(w / maxf(1.0, float(ctex.get_width())), 1.4, 2.2)
			var dst_sz := Vector2(float(ctex.get_width()), float(ctex.get_height())) * sc
			cv.draw_texture_rect(ctex, Rect2(Vector2(cx, cy), dst_sz), false, cl_tint)

	# 3. Foreground precipitation / embers / motes
	if mode == "RAIN" or mode == "STORM":
		var rcol := Color(0.76, 0.90, 1.0, 0.56 if mode == "RAIN" else 0.72)
		for dr in _drops:
			var p0 := Vector2(float(dr["x"]), float(dr["y"]))
			var ln := float(dr["len"])
			cv.draw_line(p0, p0 + Vector2(-ln * 0.28, ln), rcol, 1.3)
		for sp in _splashes:
			var t := float(sp["t"])
			var sc := Vector2(float(sp["x"]), float(sp["y"]))
			var rad := 2.0 + t * 6.0
			var scol := Color(0.80, 0.93, 1.0, (1.0 - t) * 0.48)
			cv.draw_arc(sc, rad, 0.0, TAU, 10, scol, 1.0)
	elif mode == "SNOW":
		for fl in _flakes:
			cv.draw_circle(Vector2(float(fl["x"]), float(fl["y"])), float(fl["r"]), Color(0.96, 0.98, 1.0, 0.80))
	elif mode == "DUSK":
		for m in _motes:
			cv.draw_rect(Rect2(Vector2(float(m["x"]), float(m["y"])), Vector2(2.6, 2.6)), Color("#fb923c"), true)
	elif mode == "SUNNY":
		for m in _motes:
			cv.draw_rect(Rect2(Vector2(float(m["x"]), float(m["y"])), Vector2(2.4, 2.4)), Color(1.0, 0.94, 0.65, 0.65), true)
