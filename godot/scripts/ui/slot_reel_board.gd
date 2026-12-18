class_name SlotReelBoard
extends Control

signal spin_requested()
signal cell_selected(idx: int)
signal cell_hovered(idx: int)
signal cell_right_clicked(idx: int, global_pos: Vector2)
signal cell_tooltip_show(idx: int, global_pos: Vector2)
signal cell_tooltip_hide()
signal reels_stopped()
signal spin_animation_finished()
signal lower_tray_rect_changed(tray_rect: Rect2)
signal control_rects_changed(tray_rect: Rect2, recipes_btn_rect: Rect2, deck_btn_rect: Rect2)

var grid_cards: Array = []
var cell_outputs: Array = []
var links: Array = []
var selected_idx: int = -1
var hover_idx: int = -1
var pinned_uid: int = -1
var swap_idx_a: int = -1
var swap_mode: bool = false
var spin_enabled: bool = true
var spin_cost_bw: int = 1
var deck_count: int = 9
var deck_symbol_ids: Array[String] = []
var crayon_box_color: String = "red"
var props_visible := true:
	set(value):
		if props_visible != value:
			props_visible = value
			_cabinet_overlay.queue_redraw()
var tray_empty := false
var ari_samples: Array[String] = []
var _ink_progress := 1.0
var _shadow_oval := PackedVector2Array()
var _fresh_sample := false

var is_spinning: bool = false
var _spin_elapsed: float = 0.0
var _lever_anim_t: float = -1.0
var _lever_pull: float = 0.0
var _col_scroll: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
var _col_bounce: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
var _col_stopped: Array[bool] = [true, true, true, true, true]
var _col_stop_times: Array[float] = [0.42, 0.56, 0.70, 0.84, 0.98]
var _pending_result: Dictionary = {}
var _pending_finish_emit: bool = false
var _rmb_held: bool = false
var _rng := RandomNumberGenerator.new()

var _cabinet_rect: Rect2 = Rect2()
var _window_rect: Rect2 = Rect2()
var _reels_rect: Rect2 = Rect2()
var _lower_tray_rect: Rect2 = Rect2()
var _recipes_btn_rect: Rect2 = Rect2()
var _deck_btn_rect: Rect2 = Rect2()
var _lever_rect: Rect2 = Rect2()

func get_lower_tray_rect() -> Rect2:
	return _lower_tray_rect

func get_recipes_btn_rect() -> Rect2:
	return _recipes_btn_rect

func get_deck_btn_rect() -> Rect2:
	return _deck_btn_rect
var _tex_cache: Dictionary = {}
var _reels_clip: Control
var _cabinet_overlay: Control

class _ReelsClipLayer extends Control:
	var owner_board: SlotReelBoard
	func _draw() -> void:
		if owner_board != null:
			owner_board._draw_reels_contents(self)

class _CabinetOverlayLayer extends Control:
	var owner_board: SlotReelBoard
	func _draw() -> void:
		if owner_board != null:
			owner_board._draw_cabinet_overlay(self)

func _get_sym_tex(sid: String) -> Texture2D:
	var path := "res://assets_zine/symbols/%s.png" % sid
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex_cache[path]

func _get_ui_tex(name: String) -> Texture2D:
	var path := "res://assets_zine/ui/%s.png" % name
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex_cache[path]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = false
	custom_minimum_size = Vector2(360, 320)
	_rng.seed = 4040
	for j in range(24):
		_shadow_oval.append(Vector2.from_angle(j * TAU / 24.0) * Vector2(0.52, 0.098))
	var layer := _ReelsClipLayer.new()
	layer.owner_board = self
	layer.clip_contents = true
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	_reels_clip = layer

	var cab_ov := _CabinetOverlayLayer.new()
	cab_ov.owner_board = self
	cab_ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cab_ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cab_ov)
	_cabinet_overlay = cab_ov

func _has_point(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).has_point(point) or _lever_rect.has_point(point)

func set_result(res: Dictionary, animate: bool = false) -> void:
	if animate and not is_spinning:
		_pending_result = res
		is_spinning = true
		_spin_elapsed = 0.0
		_lever_anim_t = 0.0
		_lever_pull = 0.0
		_col_stopped = [false, false, false, false, false]
		for c in range(SlotEngine.GRID_COLS):
			_col_scroll[c] = float(c) * 1.7
			_col_bounce[c] = 0.0
		_pending_finish_emit = true
	else:
		grid_cards = res.get("grid", [])
		cell_outputs = res.get("cell_outputs", [])
		links = res.get("links", [])
		is_spinning = false
		_col_stopped = [true, true, true, true, true]
		queue_redraw()
		if _reels_clip != null:
			_reels_clip.queue_redraw()
		if _cabinet_overlay != null:
			_cabinet_overlay.queue_redraw()

func _process(delta: float) -> void:
	var dirty := false
	if _ink_progress < 1.0:
		_ink_progress = minf(1.0, _ink_progress + delta / 0.26)
		_reels_clip.queue_redraw()
		_cabinet_overlay.queue_redraw()
	if _lever_anim_t >= 0.0:
		_lever_anim_t += delta
		if _lever_anim_t <= 0.22:
			var t := _lever_anim_t / 0.22
			_lever_pull = 1.0 - pow(1.0 - t, 3.0)
		elif _lever_anim_t <= 0.30:
			_lever_pull = 1.0
		elif _lever_anim_t <= 0.66:
			var u := (_lever_anim_t - 0.30) / 0.36
			var spring := pow(1.0 - u, 2.2) - sin(u * PI * 1.45) * 0.07 * (1.0 - u)
			_lever_pull = clampf(spring, -0.06, 1.02)
		else:
			_lever_pull = 0.0
			_lever_anim_t = -1.0
		dirty = true

	var bouncing := false
	for col in range(SlotEngine.GRID_COLS):
		if _col_bounce[col] > 0.0:
			_col_bounce[col] = maxf(0.0, _col_bounce[col] - delta)
			bouncing = true

	if is_spinning:
		_spin_elapsed += delta
		var all_done := true
		for col in range(SlotEngine.GRID_COLS):
			if not _col_stopped[col]:
				var rem: float = _col_stop_times[col] - _spin_elapsed
				var spd := lerpf(6.5, 15.0, clampf(rem / 0.35, 0.0, 1.0))
				_col_scroll[col] = _col_scroll[col] + delta * spd
				if _spin_elapsed >= _col_stop_times[col]:
					_col_stopped[col] = true
					_col_bounce[col] = 0.18
					bouncing = true
				else:
					all_done = false
		dirty = true
		if all_done:
			is_spinning = false
			grid_cards = _pending_result.get("grid", [])
			cell_outputs = _pending_result.get("cell_outputs", [])
			links = _pending_result.get("links", [])
			_fresh_sample = not _pending_result.get("ari_colors", []).is_empty()
			_ink_progress = 0.0
			reels_stopped.emit()
			if _pending_finish_emit:
				_pending_finish_emit = false
				spin_animation_finished.emit()
	if dirty or bouncing:
		queue_redraw()
		if _reels_clip != null:
			_reels_clip.queue_redraw()
		if _cabinet_overlay != null:
			_cabinet_overlay.queue_redraw()

func _cell_rect(idx: int) -> Rect2:
	var col := idx % SlotEngine.GRID_COLS
	var row := idx / SlotEngine.GRID_COLS
	var pad := 4.0
	var cw := (_reels_rect.size.x - pad * 4.0) / float(SlotEngine.GRID_COLS)
	var ch := (_reels_rect.size.y - pad * 3.0) / float(SlotEngine.GRID_ROWS)
	return Rect2(_reels_rect.position + Vector2(float(col) * (cw + pad), float(row) * (ch + pad)), Vector2(cw, ch))

func _hit_cell(pos: Vector2) -> int:
	if not _reels_rect.has_point(pos):
		return -1
	for i in range(SlotEngine.GRID_SIZE):
		if _cell_rect(i).has_point(pos):
			return i
	return -1

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var hi := _hit_cell(event.position)
		if hi != hover_idx:
			hover_idx = hi
			cell_hovered.emit(hi)
			queue_redraw()
			if _reels_clip != null:
				_reels_clip.queue_redraw()
		if _rmb_held:
			if hi >= 0:
				cell_tooltip_show.emit(hi, get_global_mouse_position())
			else:
				cell_tooltip_hide.emit()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if _lever_rect.has_point(event.position) and spin_enabled and not is_spinning:
				spin_requested.emit()
				return
			var ci := _hit_cell(event.position)
			if ci >= 0:
				selected_idx = ci
				cell_selected.emit(ci)
				queue_redraw()
				if _reels_clip != null:
					_reels_clip.queue_redraw()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed:
				_rmb_held = true
				var ci := _hit_cell(event.position)
				if ci >= 0:
					cell_right_clicked.emit(ci, get_global_mouse_position())
					cell_tooltip_show.emit(ci, get_global_mouse_position())
			else:
				_rmb_held = false
				cell_tooltip_hide.emit()

func _card_bg_name(card: Dictionary, sym: Dictionary) -> String:
	var sid := String(card["id"])
	var grp := String(sym.get("group", ""))
	if grp == "swatch":
		return _color_to_card_bg(String(sym.get("color", "red")))
	if sid == "s21_crayon_box":
		return _color_to_card_bg(crayon_box_color)
	if sid == "tok_flower":
		return _color_to_card_bg(String(card.get("color_tag", "red")))
	if sid == "s13_painter":
		return "card_bg_red"
	if sid == "s37_builder":
		return "card_bg_yellow"
	if sid == "s38_researcher" or sid == "s39_blueprint":
		return "card_bg_blue"
	if grp == "tower_sym":
		var tr := String(sym.get("tier", "C"))
		if tr == "RAINBOW": return "card_bg_rainbow"
		if tr == "R": return "card_bg_purple"
		if tr == "U": return "card_bg_green"
		return "card_bg_orange"
	if grp == "barracks_sym":
		var trb := String(sym.get("tier", "U"))
		return "card_bg_purple" if trb == "R" else "card_bg_orange"
	var rar := String(sym.get("rarity", "C"))
	if rar == "RAINBOW": return "card_bg_rainbow"
	if rar == "R": return "card_bg_blue"
	if rar == "U": return "card_bg_green"
	return "card_bg_cream"

func _color_to_card_bg(cid: String) -> String:
	match cid:
		"red", "magenta": return "card_bg_red"
		"yellow": return "card_bg_yellow"
		"sky_blue", "turquoise": return "card_bg_blue"
		"green": return "card_bg_green"
		"purple": return "card_bg_purple"
		"orange", "brown": return "card_bg_orange"
		"black": return "card_bg_gray"
		"prism": return "card_bg_rainbow"
		_: return "card_bg_cream"

func _draw_round_box(r: Rect2, bg: Color, border: Color, bw: float, radius: int, shadow_sz: int = 0, bevel_bottom: float = 0.0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = int(round(bw))
	sb.border_width_top = int(round(bw))
	sb.border_width_right = int(round(bw))
	sb.border_width_bottom = int(round(bw + bevel_bottom))
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	if shadow_sz > 0:
		sb.shadow_color = Color(0.10, 0.08, 0.06, 0.24)
		sb.shadow_size = shadow_sz
		sb.shadow_offset = Vector2(2, 4)
	draw_style_box(sb, r)

func _draw_spin_cost_contents_on(cv: CanvasItem, pill_r: Rect2) -> void:
	var dfont: Font = UITheme.get_display_font()
	var cx := pill_r.get_center().x
	var cy := pill_r.get_center().y
	var txt_col: Color = UITheme.COL_INK if spin_enabled else Color("#dc2626")
	var icon_sz := clampf(pill_r.size.y * 0.56, 16.0, 26.0)
	var fsz := clampi(int(round(pill_r.size.y * 0.44)), 13, 18)
	var cost_txt := "-%d" % spin_cost_bw

	# Watercolor Black Ink Drop + Cost (left half)
	var blk_c := Vector2(cx - pill_r.size.x * 0.22, cy)
	var blk_tex := _get_sym_tex("s04_black")
	if blk_tex != null:
		cv.draw_texture_rect(blk_tex, Rect2(blk_c - Vector2(icon_sz * 0.5, icon_sz * 0.5), Vector2(icon_sz, icon_sz)), false)
	else:
		cv.draw_circle(blk_c, icon_sz * 0.36, Color("#1c1917"))
	cv.draw_string(dfont, Vector2(blk_c.x + icon_sz * 0.58, cy + float(fsz) * 0.36), cost_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, txt_col)

	# Watercolor White Ink Drop + Cost (right half)
	var wht_c := Vector2(cx + pill_r.size.x * 0.08, cy)
	var wht_tex := _get_sym_tex("s05_white")
	if wht_tex != null:
		cv.draw_texture_rect(wht_tex, Rect2(wht_c - Vector2(icon_sz * 0.5, icon_sz * 0.5), Vector2(icon_sz, icon_sz)), false)
	else:
		cv.draw_circle(wht_c, icon_sz * 0.36, Color("#fffef9"))
		cv.draw_arc(wht_c, icon_sz * 0.36, 0.0, TAU, 18, UITheme.COL_INK, 1.5, true)
	cv.draw_string(dfont, Vector2(wht_c.x + icon_sz * 0.58, cy + float(fsz) * 0.36), cost_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, txt_col)

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 60.0 or h < 60.0:
		return

	var cab_tex := _get_ui_tex("slot_cabinet_bg")
	# Leave room above the beam for the crow and below the cabinet for the books.
	var top_space := h * 0.092
	var base_space := h * 0.042
	var cab_aspect := float(cab_tex.get_width()) / maxf(1.0, float(cab_tex.get_height())) if cab_tex != null else (529.0 / 720.0)
	var right_frac := 0.068
	var avail_w := w - 2.0
	var avail_h := h - top_space - base_space
	var cab_h := minf(avail_h, avail_w / (cab_aspect * (1.0 + right_frac)))
	var cab_w := cab_h * cab_aspect
	var total_w := cab_w * (1.0 + right_frac)
	var start_x := maxf(2.0, (w - total_w) * 0.28)
	var start_y := top_space + (avail_h - cab_h) * 0.5

	_cabinet_rect = Rect2(start_x, start_y, cab_w, cab_h)
	_window_rect = Rect2(start_x + cab_w * 0.1672, start_y + cab_h * 0.1407, cab_w * 0.6624, cab_h * 0.4291)
	_reels_rect = _window_rect.grow(-6.0)
	var new_tray := Rect2(start_x + cab_w * 0.1913, start_y + cab_h * 0.7837, cab_w * 0.5852, cab_h * 0.1371)
	var new_rec := Rect2(start_x + cab_w * 0.0997, start_y + cab_h * 0.6584, cab_w * 0.0804, cab_h * 0.0591)
	var new_deck := Rect2(start_x + cab_w * 0.1881, start_y + cab_h * 0.6584, cab_w * 0.0804, cab_h * 0.0591)
	if not new_tray.is_equal_approx(_lower_tray_rect) or not new_rec.is_equal_approx(_recipes_btn_rect) or not new_deck.is_equal_approx(_deck_btn_rect):
		_lower_tray_rect = new_tray
		_recipes_btn_rect = new_rec
		_deck_btn_rect = new_deck
		emit_signal.call_deferred("lower_tray_rect_changed", _lower_tray_rect)
		emit_signal.call_deferred("control_rects_changed", _lower_tray_rect, _recipes_btn_rect, _deck_btn_rect)

	var clip_r := Rect2(start_x + cab_w * 0.1543, start_y + cab_h * 0.1312, cab_w * 0.6881, cab_h * 0.4480)
	if _reels_clip != null:
		_reels_clip.position = clip_r.position
		_reels_clip.size = clip_r.size
		_reels_clip.queue_redraw()
	if _cabinet_overlay != null:
		_cabinet_overlay.queue_redraw()

	# Layer 1a: Crisp Pale-Sky CRT Glass Screen fitting cleanly BEHIND curved bezel (no muddy edge bars)
	var crt_bg_r := Rect2(start_x + cab_w * 0.1399, start_y + cab_h * 0.1217, cab_w * 0.7170, cab_h * 0.4669)
	_draw_round_box(crt_bg_r, Color("#e4f0f6"), Color(0, 0, 0, 0), 0.0, 16, 0, 0.0)
	var lower_glass := Rect2(crt_bg_r.position.x, crt_bg_r.position.y + crt_bg_r.size.y * 0.54, crt_bg_r.size.x, crt_bg_r.size.y * 0.46)
	_draw_round_box(lower_glass, Color(0.84, 0.91, 0.96, 0.34), Color(0, 0, 0, 0), 0.0, 14, 0, 0.0)

	# Layer 1b: Soft airy pocket outlines on the pale-blue CRT glass
	for i in range(SlotEngine.GRID_SIZE):
		_draw_round_box(_cell_rect(i), Color(0.97, 0.99, 1.0, 0.52), Color(0.76, 0.83, 0.88, 0.62), 1.0, 6, 0, 0.0)

	# Layer 1c: Smooth 60 FPS Continuous Pull Lever drawn STRICTLY UNDERNEATH opaque right cabinet pillar
	var housing_tex := _get_ui_tex("ui_lever_housing")
	var knob_tex := _get_ui_tex("ui_lever_knob")
	var right_wall_x := start_x + cab_w * 0.9534
	var housing_h := cab_h * 0.215
	var h_aspect := float(housing_tex.get_width()) / maxf(1.0, float(housing_tex.get_height())) if housing_tex != null else (133.0 / 197.0)
	var housing_w := housing_h * h_aspect
	# Tuck left mounting flange (0..0.41) cleanly behind solid opaque right pillar of slot_cabinet_bg
	var housing_rect := Rect2(right_wall_x - housing_w * 0.405, start_y + cab_h * 0.3109 - housing_h * 0.45, housing_w, housing_h)
	var p := _lever_pull
	var p_clamped := clampf(p, 0.0, 1.0)
	# Follow the curved dark slot track inside ui_lever_housing.png
	var slot_x := housing_rect.position.x + housing_w * lerpf(0.6617, 0.7744, sin(p_clamped * PI))
	var slot_top_y := housing_rect.position.y + housing_h * 0.2081
	var slot_bot_y := housing_rect.position.y + housing_h * 0.7817
	var pivot := Vector2(slot_x, lerpf(slot_top_y, slot_bot_y, clampf(p, -0.05, 1.02)))
	var angle := lerpf(-1.18, 1.18, p)
	var arm_len := cab_h * 0.155 * (0.58 + 0.42 * absf(sin(angle)))
	var dir := Vector2(cos(angle), sin(angle))
	var knob_pos := pivot + dir * arm_len
	var knob_base := cab_h * 0.088
	var k_aspect := float(knob_tex.get_width()) / maxf(1.0, float(knob_tex.get_height())) if knob_tex != null else 1.0
	var knob_size := Vector2(knob_base * k_aspect, knob_base) * (1.0 + sin(p_clamped * PI) * 0.14)
	var knob_rect := Rect2(knob_pos - knob_size * 0.5, knob_size)
	var rest_slot_x := housing_rect.position.x + housing_w * 0.6617
	var rest_dir := Vector2(cos(-1.18), sin(-1.18))
	var rest_len := cab_h * 0.155 * (0.58 + 0.42 * absf(sin(-1.18)))
	var rest_knob_pos := Vector2(rest_slot_x, slot_top_y) + rest_dir * rest_len
	var rest_knob_size := Vector2(knob_base * k_aspect, knob_base)
	var visible_housing := Rect2(right_wall_x, housing_rect.position.y, housing_w * 0.60, housing_h)
	_lever_rect = visible_housing.merge(Rect2(rest_knob_pos - rest_knob_size * 0.5, rest_knob_size)).grow(10.0)
	var l_mod := Color.WHITE if spin_enabled else Color(0.76, 0.72, 0.70, 0.82)
	if housing_tex != null:
		draw_texture_rect(housing_tex, housing_rect, false, l_mod)
	else:
		_draw_round_box(housing_rect, Color("#d8cfc0"), Color("#261e1b"), 2.5, 10, 0, 0.0)
	# Metallic pivot cap seated cleanly inside the recessed curved slot track
	draw_circle(pivot, 5.4, Color("#261e1b") * l_mod)
	draw_circle(pivot, 3.5, Color("#8f949a") * l_mod)
	# Tapered anti-aliased metallic silver shaft with crisp dark-brown #261e1b contour & specular sheen
	var perp := Vector2(-dir.y, dir.x)
	var shaft_end := knob_pos - dir * (knob_size.y * 0.25)
	var r0_out := 4.0
	var r1_out := 5.0
	var poly_out := PackedVector2Array([
		pivot + perp * r0_out,
		shaft_end + perp * r1_out,
		shaft_end - perp * r1_out,
		pivot - perp * r0_out,
	])
	var r0_in := 2.4
	var r1_in := 3.2
	var poly_in := PackedVector2Array([
		pivot + perp * r0_in,
		shaft_end + perp * r1_in,
		shaft_end - perp * r1_in,
		pivot - perp * r0_in,
	])
	draw_colored_polygon(poly_out, Color("#261e1b") * l_mod)
	draw_colored_polygon(poly_in, Color("#c6ccd2") * l_mod)
	draw_polyline(PackedVector2Array([
		pivot + perp * r0_out,
		shaft_end + perp * r1_out,
		shaft_end - perp * r1_out,
		pivot - perp * r0_out,
		pivot + perp * r0_out,
	]), Color("#261e1b") * l_mod, 1.4, true)
	draw_line(pivot - perp * 0.9, shaft_end - perp * 1.1, Color("#f5f7fa") * l_mod, 1.8, true)
	# Soft ready halo + crisp watercolor red ball knob
	if spin_enabled and not is_spinning:
		draw_circle(knob_pos, knob_size.x * 0.48, Color(0.99, 0.88, 0.28, 0.36))
	if knob_tex != null:
		draw_texture_rect(knob_tex, knob_rect, false, l_mod)
	else:
		draw_circle(knob_pos, knob_size.x * 0.45, (Color("#e11d48") if spin_enabled else Color("#b4838a")))

func _draw_cabinet_overlay(cv: CanvasItem) -> void:
	if _cabinet_rect.size.x < 20.0:
		return
	var cab_w := _cabinet_rect.size.x
	var cab_tex := _get_ui_tex("slot_cabinet_bg")
	if cab_tex != null:
		cv.draw_texture_rect(cab_tex, _cabinet_rect, false)
	else:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0)
		sb.border_color = UITheme.COL_INK
		sb.set_border_width_all(4)
		sb.set_corner_radius_all(12)
		cv.draw_style_box(sb, _cabinet_rect)

	if props_visible:
		_draw_paper_props(cv)

	# Yellow Spin Cost Pill (-1 / -1) straddling the top beam cleanly over cabinet overlay
	var pill_tex := _get_ui_tex("ui_spin_cost_pill")
	var pill_w := cab_w * 0.48
	var pill_aspect := float(pill_tex.get_height()) / maxf(1.0, float(pill_tex.get_width())) if pill_tex != null else (52.0 / 204.0)
	var pill_h := pill_w * pill_aspect
	var cab_h := _cabinet_rect.size.y
	var pill_r := Rect2(_cabinet_rect.position.x + cab_w * 0.498 - pill_w * 0.5, _cabinet_rect.position.y + cab_h * 0.0390 - pill_h * 0.45, pill_w, pill_h)
	if pill_tex != null:
		var pmod := Color.WHITE if spin_enabled else Color(1.0, 0.84, 0.84, 0.96)
		cv.draw_texture_rect(pill_tex, pill_r, false, pmod)
	else:
		var psb := StyleBoxFlat.new()
		psb.bg_color = Color("#fae07d")
		psb.border_color = UITheme.COL_INK
		psb.set_border_width_all(2)
		psb.set_corner_radius_all(14)
		cv.draw_style_box(psb, pill_r)
	_draw_spin_cost_contents_on(cv, pill_r)

func _draw_paper_props(cv: CanvasItem) -> void:
	# Work in the painted cabinet's native coordinates. All props share its scale,
	# while the controls and the clipping rectangle remain in board coordinates.
	var basis := Transform2D(0.0, _cabinet_rect.position).scaled_local(_cabinet_rect.size / Vector2(529, 720))
	var nod := sin(PI * clampf(_lever_anim_t / 0.52, 0.0, 1.0))
	cv.draw_set_transform_matrix(basis.translated_local(Vector2(89, 41)).rotated_local(nod * 0.13))
	_draw_cutout(cv, "02-brush-crow", Vector2.ZERO, 128.0)
	cv.draw_set_transform_matrix(basis)
	if tray_empty:
		_draw_tray_sketch(cv)
	_draw_brush_pot(cv, basis.translated_local(Vector2(-32, 696)))
	cv.draw_set_transform_matrix(basis)
	_draw_cutout(cv, "07-sketchbooks", Vector2(66, 789), 145.0)
	_draw_cutout(cv, "01-ink-cat", Vector2(46, 734), 112.0)
	_draw_cutout(cv, "05-milk-ink-quill", Vector2(179, 769), 78.0)
	_draw_cutout(cv, "06-pigment-chest", Vector2(478, 769), 132.0)
	_draw_sample_paper(cv)
	cv.draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_cutout(cv: CanvasItem, asset: String, foot: Vector2, width: float) -> void:
	var tex := _get_ui_tex("popup/" + asset)
	if tex == null:
		return
	var extent := tex.get_size() * (width / tex.get_width())
	var rect := Rect2(foot - Vector2(width * 0.5, extent.y), extent)
	var shade := Color(0.27, 0.13, 0.06, 0.18)
	_draw_contact(cv, foot - Vector2(0, width * 0.06), width)
	cv.draw_texture_rect(tex, Rect2(rect.position + Vector2(7, 4), extent), false, shade)
	cv.draw_texture_rect(tex, rect, false)

func _draw_contact(cv: CanvasItem, foot: Vector2, width: float) -> void:
	for i in range(3):
		var scale_by := width * (1.0 - i * 0.18)
		var xform := Transform2D(0.0, foot + Vector2(width * 0.10, 0)).scaled_local(Vector2.ONE * scale_by)
		cv.draw_colored_polygon(xform * _shadow_oval, Color(0.32, 0.15, 0.06, 0.11))

func _draw_tray_sketch(cv: CanvasItem) -> void:
	var pencil := Color(0.42, 0.24, 0.13, 0.56)
	var paper := PackedVector2Array([Vector2(145, 591), Vector2(181, 592), Vector2(187, 589),
		Vector2(353, 588), Vector2(369, 591), Vector2(366, 610), Vector2(370, 618),
		Vector2(365, 647), Vector2(305, 649), Vector2(298, 646), Vector2(150, 650),
		Vector2(145, 633), Vector2(149, 627)])
	cv.draw_colored_polygon(paper, Color(1.0, 0.97, 0.88, 0.74))
	cv.draw_polyline(paper, Color(0.6, 0.39, 0.18, 0.23), 1.2, true)
	for x in [220, 294]:
		var p := Vector2(x, 620)
		cv.draw_polyline(PackedVector2Array([p + Vector2(0, -18), p + Vector2(-10, -2),
			p + Vector2(-11, 5), p + Vector2(-8, 11), p + Vector2(-2, 14), p + Vector2(5, 13),
			p + Vector2(10, 9), p + Vector2(11, 3), p + Vector2(8, -4), p + Vector2(0, -18)]), pencil, 1.6, true)
		cv.draw_arc(p + Vector2(0, 3), 7.2, 1.7, 3.0, 8, pencil, 1.3, true)
	cv.draw_line(Vector2(249, 620), Vector2(265, 619), pencil, 1.6, true)
	cv.draw_line(Vector2(257, 612), Vector2(257, 628), pencil, 1.6, true)

func _draw_brush_pot(cv: CanvasItem, base: Transform2D) -> void:
	var ink := Color("#51311f")
	var paint := [Color("#ed7360"), Color("#4298aa"), Color("#edb442")]
	var tilt := sin(PI * clampf(_lever_anim_t / 0.46, 0.0, 1.0)) * 0.085
	for i in range(3):
		var brush := base.translated_local(Vector2((i - 1) * 8, 3)).rotated_local((i - 1) * 0.24 + tilt - 0.05)
		cv.draw_set_transform_matrix(brush)
		var tip := Vector2(0, -67 if i == 1 else -52)
		cv.draw_line(Vector2.ZERO, tip, ink, 9.0, true)
		cv.draw_line(Vector2.ZERO, tip, paint[i], 5.0, true)
		cv.draw_line(tip, tip + Vector2(0, 14), Color("#f0d6a0"), 6.0, true)
		var bristles := PackedVector2Array([tip + Vector2(-5, 0), tip + Vector2(-7, -10),
			tip + Vector2(-3, -20), tip + Vector2(1, -29), tip + Vector2(6, -12),
			tip + Vector2(5, -4), tip + Vector2(4, 0)])
		cv.draw_colored_polygon(bristles, paint[i].darkened(0.18))
		bristles.append(bristles[0])
		cv.draw_polyline(bristles, ink, 2.0, true)
		cv.draw_line(tip + Vector2(-3, -5), tip + Vector2(-1, -18), Color("#f9d998"), 1.4, true)
	cv.draw_set_transform_matrix(base)
	var pot := PackedVector2Array([Vector2(-22, -3), Vector2(22, -3), Vector2(24, 2),
		Vector2(19, 8), Vector2(26, 28), Vector2(25, 48), Vector2(18, 58),
		Vector2(-12, 60), Vector2(-23, 54), Vector2(-26, 38), Vector2(-23, 20),
		Vector2(-18, 7), Vector2(-23, 3)])
	_draw_contact(cv, Vector2(0, 58), 60.0)
	cv.draw_colored_polygon(pot, Color("#f4d9a6"))
	pot.append(pot[0])
	cv.draw_polyline(pot, Color("#fff3d7"), 7.5, true)
	cv.draw_polyline(pot, ink, 2.3, true)
	cv.draw_line(Vector2(-18, 6), Vector2(19, 6), ink, 1.7, true)
	cv.draw_polyline(PackedVector2Array([Vector2(-12, 12), Vector2(-18, 30), Vector2(-16, 44)]), Color("#fff1cc"), 4.5, true)
	for i in range(3):
		var dab := Vector2(-9 + i * 9, 22 + i * 11)
		cv.draw_line(dab, dab + Vector2(6, -5), paint[i], 7.0, true)
		cv.draw_circle(dab + Vector2(9, -10), 2.1, paint[i])

func _draw_sample_paper(cv: CanvasItem) -> void:
	var card := PackedVector2Array([Vector2(520, 711), Vector2(575, 701), Vector2(563, 759),
		Vector2(549, 773), Vector2(500, 769)])
	_draw_contact(cv, Vector2(535, 770), 74.0)
	cv.draw_colored_polygon(card, Color("#ffedc8"))
	card.append(card[0])
	cv.draw_polyline(card, Color("#764427"), 1.8, true)
	cv.draw_polyline(PackedVector2Array([Vector2(549, 773), Vector2(550, 758), Vector2(563, 759)]), Color("#925b32"), 1.5, true)
	var t := smoothstep(0.0, 1.0, _ink_progress) if _fresh_sample else 1.0
	for i in range(mini(2, ari_samples.size())):
		var color := GameData.get_color_hex(ari_samples[i])
		var start := Vector2(525, 729) + Vector2(-6, 20) * i
		for j in range(4):
			var a := start + Vector2(-2 * j + j % 2 * 4, j * 3)
			var b := a + Vector2(31 + j % 3 * 2, -8) * t
			cv.draw_line(a, b, color.lerp(Color("#aa6838"), 0.32), 5.0, true)
			cv.draw_line(a, b, color.lightened(0.07 * j), 4.0, true)

func _draw_reels_contents(cv: CanvasItem) -> void:
	if _reels_rect.size.x < 20.0 or _reels_rect.size.y < 20.0:
		return
	var font: Font = UITheme.get_body_font()
	var origin_off := _reels_rect.position - (_reels_clip.position if _reels_clip != null else _reels_rect.position)
	var pad := 4.0
	var cw := (_reels_rect.size.x - pad * 4.0) / float(SlotEngine.GRID_COLS)
	var ch := (_reels_rect.size.y - pad * 3.0) / float(SlotEngine.GRID_ROWS)
	var step_y := ch + pad

	# Draw column-by-column so scrolling cards wrap smoothly behind the outer silver bezel
	for col in range(SlotEngine.GRID_COLS):
		var col_x := origin_off.x + float(col) * (cw + pad)
		var spinning_col := is_spinning and not _col_stopped[col]
		if spinning_col:
			var sc := _col_scroll[col]
			var base_row := int(floor(sc))
			var frac := (sc - float(base_row)) * step_y
			var fallback_pool: Array[String] = ["s01_red", "s02_yellow", "s03_sky_blue", "s04_black", "s05_white", "s13_painter", "s37_builder", "sym_tower_c"]
			var pool: Array[String] = deck_symbol_ids if not deck_symbol_ids.is_empty() else fallback_pool
			for vr in range(-1, SlotEngine.GRID_ROWS + 1):
				var pidx := posmod(base_row - vr + col * 3, pool.size())
				var sid_s := String(pool[pidx])
				var sym_s: Dictionary = GameData.SYMBOLS.get(sid_s, {})
				var r_y := origin_off.y + float(vr) * step_y + frac
				var sr := Rect2(col_x + 0.5, r_y + 0.5, cw - 1.0, ch - 1.0)
				_draw_card_tile_on(cv, sr, {"id": sid_s, "uid": -1}, sym_s, false, false, false, -1, font)
			continue

		var b_t := clampf(_col_bounce[col] / 0.18, 0.0, 1.0)
		var bounce_y := sin((1.0 - b_t) * PI * 1.4) * b_t * 7.0 if b_t > 0.0 else 0.0
		var active_grid: Array = _pending_result.get("grid", grid_cards) if is_spinning else grid_cards
		for row in range(SlotEngine.GRID_ROWS):
			var idx := row * SlotEngine.GRID_COLS + col
			if idx >= active_grid.size() or active_grid[idx] == null:
				continue
			var card: Dictionary = active_grid[idx]
			var sid := String(card["id"])
			var sym: Dictionary = GameData.SYMBOLS.get(sid, {})
			var tile := Rect2(col_x + 0.5, origin_off.y + float(row) * step_y + bounce_y + 0.5, cw - 1.0, ch - 1.0)
			_draw_card_tile_on(cv, tile, card, sym, swap_mode and swap_idx_a == idx, (idx == selected_idx or idx == hover_idx), not is_spinning, idx, font)

	# Combo ink lines
	if not is_spinning:
		var clip_pos := _reels_clip.position if _reels_clip != null else _reels_rect.position
		for lk in links:
			if lk.size() >= 3:
				var a := _cell_rect(int(lk[0])).get_center() - clip_pos
				var b := _cell_rect(int(lk[1])).get_center() - clip_pos
				var lc: Color = lk[2]
				lc.a = 0.78
				var tip := a.lerp(b, smoothstep(0.0, 1.0, _ink_progress))
				cv.draw_line(a, tip, lc, 2.6, true)
				cv.draw_circle(a, 3.5, lc)
				cv.draw_circle(tip, 3.5, lc)

func _draw_card_tile_on(cv: CanvasItem, tile: Rect2, card: Dictionary, sym: Dictionary, is_swap: bool, is_hl: bool, show_overlays: bool, idx: int, font: Font) -> void:
	var sid := String(card["id"])
	var accent := _card_accent_color(card, sym)
	var bg_tex := _get_ui_tex(_card_bg_name(card, sym))
	if bg_tex != null:
		cv.draw_rect(Rect2(tile.position + Vector2(2, 2.5), tile.size), Color(0.10, 0.08, 0.06, 0.22), true)
		cv.draw_texture_rect(bg_tex, tile, false)
	else:
		cv.draw_rect(tile, accent.lerp(Color("#fffef9"), 0.56), true)
		cv.draw_rect(tile, UITheme.COL_INK, false, 2.0)

	if is_swap:
		cv.draw_rect(tile.grow(1.0), Color("#eab308"), false, 3.0)
	elif is_hl:
		cv.draw_rect(tile.grow(0.5), Color("#0284c7"), false, 2.5)

	# Bigger non-swatch icons (Painter, Builder, Researcher, Towers, Barracks, etc.)
	var grp := String(sym.get("group", ""))
	var ratio := 0.80 if grp == "swatch" else 0.90
	var icon_sz := minf(tile.size.x, tile.size.y) * ratio
	var sym_tex := _get_sym_tex(sid)
	if sym_tex != null:
		cv.draw_texture_rect(sym_tex, Rect2(tile.get_center() - Vector2(icon_sz * 0.5, icon_sz * 0.5), Vector2(icon_sz, icon_sz)), false)

	if not show_overlays:
		return

	var badge := ""
	if int(card.get("progress", 0)) > 0:
		if sid == "s39_blueprint" or sid == "s19_sketchbook":
			badge = "%d/3" % int(card["progress"])
		elif sid == "s16_lockbox":
			badge = "%d/2" % int(card["progress"])
		else:
			badge = "+%d" % int(card["progress"])
	elif int(card.get("timer", -1)) > 0:
		badge = "%dT" % int(card["timer"])
	elif int(card.get("permanent_bonus", 0)) > 0:
		badge = "+%d" % int(card["permanent_bonus"])
	if badge != "":
		var br := Rect2(tile.end.x - 24.0, tile.position.y + 2.0, 22.0, 12.0)
		cv.draw_rect(br, Color("#fffef9"), true)
		cv.draw_rect(br, UITheme.COL_RED, false, 1.2)
		cv.draw_string(font, Vector2(br.position.x + 2.0, br.end.y - 2.0), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, UITheme.COL_RED)

	if int(card.get("uid", -1)) == pinned_uid and pinned_uid >= 0:
		cv.draw_circle(Vector2(tile.position.x + 7.5, tile.position.y + 7.5), 4.5, Color("#e11d48"))
		cv.draw_arc(Vector2(tile.position.x + 7.5, tile.position.y + 7.5), 4.5, 0.0, TAU, 10, UITheme.COL_INK, 1.2)

	if idx >= 0 and idx < cell_outputs.size():
		var out: Dictionary = cell_outputs[idx]
		var mult := int(out.get("mult", 1))
		if mult > 1:
			var mr := Rect2(tile.position.x + 2.0, tile.position.y + 2.0, 20.0, 12.0)
			cv.draw_rect(mr, Color("#f3e8ff"), true)
			cv.draw_rect(mr, Color("#9333ea"), false, 1.2)
			cv.draw_string(font, Vector2(mr.position.x + 2.0, mr.end.y - 2.0), "x%d" % mult, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#7e22ce"))

func _card_accent_color(card: Dictionary, sym: Dictionary) -> Color:
	var grp := String(sym.get("group", ""))
	if grp == "swatch":
		return GameData.get_color_hex(String(sym.get("color", "red")))
	if String(card["id"]) == "s21_crayon_box":
		return GameData.get_color_hex(crayon_box_color)
	if String(card["id"]) == "tok_flower":
		return GameData.get_color_hex(String(card.get("color_tag", "red")))
	if grp == "tower_sym" or grp == "barracks_sym":
		return UITheme.get_rarity_color(String(sym.get("tier", "C")))
	return UITheme.get_rarity_color(String(sym.get("rarity", "C")))

func _draw_symbol_icon(c: Vector2, sid: String, _card: Dictionary, accent: Color, sz: float = 48.0) -> void:
	var tex := _get_sym_tex(sid)
	if tex != null:
		draw_texture_rect(tex, Rect2(c - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz)), false)
		return
	var grp := String(GameData.SYMBOLS.get(sid, {}).get("group", ""))
	if grp == "swatch" or sid == "tok_flower":
		# Hand-drawn paint droplet
		var pts := PackedVector2Array([c + Vector2(0, -11), c + Vector2(8, 1), c + Vector2(6, 9), c + Vector2(0, 11), c + Vector2(-6, 9), c + Vector2(-8, 1)])
		draw_colored_polygon(pts, accent)
		var ring := pts.duplicate()
		ring.append(pts[0])
		draw_polyline(ring, UITheme.COL_INK, 1.8)
	elif grp == "tower_sym":
		# Mini tower silhouette
		var body := Rect2(c + Vector2(-7, -6), Vector2(14, 16))
		draw_rect(body, accent, true)
		draw_rect(body, UITheme.COL_INK, false, 1.8)
		var roof := PackedVector2Array([c + Vector2(-9, -6), c + Vector2(0, -14), c + Vector2(9, -6)])
		draw_colored_polygon(roof, Color("#e11d48"))
		draw_polyline(PackedVector2Array([roof[0], roof[1], roof[2], roof[0]]), UITheme.COL_INK, 1.8)
	elif grp == "barracks_sym":
		var house := Rect2(c + Vector2(-9, -4), Vector2(18, 13))
		draw_rect(house, accent, true)
		draw_rect(house, UITheme.COL_INK, false, 1.8)
		var roof := PackedVector2Array([c + Vector2(-11, -4), c + Vector2(0, -12), c + Vector2(11, -4)])
		draw_colored_polygon(roof, Color("#f97316"))
		draw_polyline(PackedVector2Array([roof[0], roof[1], roof[2], roof[0]]), UITheme.COL_INK, 1.8)
	elif grp == "human":
		# Goofy zine character head + eyes
		draw_circle(c + Vector2(0, -5), 7.5, Color("#fffdf9"))
		draw_arc(c + Vector2(0, -5), 7.5, 0.0, TAU, 14, UITheme.COL_INK, 1.8)
		draw_circle(c + Vector2(-2.5, -5.5), 1.4, UITheme.COL_INK)
		draw_circle(c + Vector2(2.5, -5.5), 1.4, UITheme.COL_INK)
		draw_rect(Rect2(c + Vector2(-6, 3), Vector2(12, 8)), accent, true)
		draw_rect(Rect2(c + Vector2(-6, 3), Vector2(12, 8)), UITheme.COL_INK, false, 1.6)
	elif grp == "animal":
		# Critter silhouette (solid black/accent + big white eye)
		draw_circle(c + Vector2(0, -2), 8.0, UITheme.COL_INK)
		draw_circle(c + Vector2(2.5, -3.5), 2.8, Color.WHITE)
		draw_circle(c + Vector2(3.0, -3.5), 1.1, UITheme.COL_INK)
	else:
		# Tool / Container / Magic card
		var box := Rect2(c + Vector2(-8, -8), Vector2(16, 16))
		draw_rect(box, accent.lerp(Color.WHITE, 0.4), true)
		draw_rect(box, UITheme.COL_INK, false, 1.8)
		draw_line(c + Vector2(-5, 0), c + Vector2(5, 0), UITheme.COL_INK, 1.6)
		draw_line(c + Vector2(0, -5), c + Vector2(0, 5), UITheme.COL_INK, 1.6)
