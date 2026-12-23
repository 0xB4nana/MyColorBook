class_name MainUI
extends Control

var run: RunState
var left_tab: String = "item" # "item", "mix"
var paused: bool = false
var speed_2x: bool = false
var selected_bench_idx: int = -1
var _swap_pick_a: int = -1
var _swap_mode: bool = false
var _paint_mode_open: bool = false
var _coat_mode_open: bool = false
var _tactical_color: String = "red"
var _tactical_toolbar: HBoxContainer
var _diff_btn: Button
var _trap_tool_btn: Button
var _bar_tool_btn: Button
var _hc_tool_btn: Button
var _tcol_btn: Button
var _tac_pause_lbl: Label

var _screenshot_path: String = ""
var _screenshot_frames: int = 0

# Top HUD
var _wave_ribbon: Control
var _spin_cost_banner: Control
var _cycle_badge: Control
var _tax_badge: Control
var _heart_rect: TextureRect
var _hud_hp_lbl: Label
var _inks_h: HBoxContainer
var _ink_count_lbls: Dictionary = {}
var _visible_ink_colors: Array[String] = []
var _spd_btn: Button
var _pause_btn: Button
var _replay_btn: Button
var _story_back: Control
var _story_top: Control
var _items_banner_rect: TextureRect
var _items_banner_lbl: Label
var _items_wrap: Control
var _tab_scroll: ScrollContainer

# Overlays (Post-spin Draft modal + Full-page Symbol Deck Dialog + Floating Secondary Color Popover + Hold-RMB Tooltip)
var _draft_overlay: PanelContainer
var _draft_body: VBoxContainer
var _last_draft_sig: String = ""
var _deck_dialog: PanelContainer
var _deck_dialog_hdr: Label
var _deck_dialog_body: VBoxContainer
var _deck_open: bool = false
var _paint_popover: PanelContainer
var _paint_popover_grid: HFlowContainer
var _paint_anchor_btn: Button
var _hold_tooltip: PanelContainer
var _tip_icon: TextureRect
var _tip_title: Label
var _tip_meta: Label
var _tip_desc: RichTextLabel

# Dev-only feedback collector & modal (guarded by DevFeedbackCollector.is_dev_enabled())
var feedback: DevFeedbackCollector = DevFeedbackCollector.new()
var _dev_feedback_btn: Button
var _feedback_modal: PanelContainer
var _fb_preview_tex: TextureRect
var _fb_summary_lbl: Label
var _fb_title_edit: LineEdit
var _fb_category_opt: OptionButton
var _fb_severity_opt: OptionButton
var _fb_expected_edit: LineEdit
var _fb_notes_edit: TextEdit
var _fb_status_lbl: Label
var _fb_open: bool = false
var _paused_before_feedback: bool = false
var _pending_feedback_shot: Image = null
var _pending_feedback_state: Dictionary = {}
var _last_status_logged: String = ""

class SpinCostBanner extends Control:
	var cost_bw: int = 1
	var affordable: bool = true
	var _pill_tex: Texture2D = null

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(152, 34)
		var pp := "res://assets_zine/ui/ui_spin_cost_pill.png"
		if ResourceLoader.exists(pp):
			_pill_tex = load(pp) as Texture2D

	func _draw() -> void:
		if _pill_tex != null:
			var mod := Color.WHITE if affordable else Color(1.0, 0.84, 0.84, 0.96)
			draw_texture_rect(_pill_tex, Rect2(Vector2.ZERO, size), false, mod)
		else:
			var pill := StyleBoxFlat.new()
			pill.bg_color = Color("#fae07d") if affordable else Color("#fee2e2")
			pill.border_color = UITheme.COL_INK
			pill.set_border_width_all(2)
			pill.set_corner_radius_all(14)
			draw_style_box(pill, Rect2(Vector2(2, 2), Vector2(size.x - 4, size.y - 4)))

		var dfont: Font = UITheme.get_display_font()
		var cx := size.x * 0.5
		var cy := size.y * 0.5
		var txt_col: Color = UITheme.COL_INK if affordable else UITheme.COL_RED

		# Hand-inked Black Droplet + Cost
		var blk_c := Vector2(cx - 36.0, cy + 1.0)
		var blk_drop := PackedVector2Array([
			blk_c + Vector2(0.0, -8.5),
			blk_c + Vector2(5.5, 1.0),
			blk_c + Vector2(3.5, 6.5),
			blk_c + Vector2(-3.5, 6.5),
			blk_c + Vector2(-5.5, 1.0),
		])
		draw_colored_polygon(blk_drop, Color("#1c1917"))
		var bring := blk_drop.duplicate()
		bring.append(blk_drop[0])
		draw_polyline(bring, UITheme.COL_INK, 1.5)
		draw_circle(blk_c + Vector2(-1.8, 1.0), 1.5, Color(1, 1, 1, 0.65))
		draw_string(dfont, Vector2(blk_c.x + 10.0, cy + 5.0), "-%d" % cost_bw, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, txt_col)

		# Hand-inked White Droplet + Cost
		var wht_c := Vector2(cx + 16.0, cy + 1.0)
		var wht_drop := PackedVector2Array([
			wht_c + Vector2(0.0, -8.5),
			wht_c + Vector2(5.5, 1.0),
			wht_c + Vector2(3.5, 6.5),
			wht_c + Vector2(-3.5, 6.5),
			wht_c + Vector2(-5.5, 1.0),
		])
		draw_colored_polygon(wht_drop, Color("#fffef9"))
		var wring := wht_drop.duplicate()
		wring.append(wht_drop[0])
		draw_polyline(wring, UITheme.COL_INK, 1.6)
		draw_string(dfont, Vector2(wht_c.x + 10.0, cy + 5.0), "-%d" % cost_bw, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, txt_col)

class CycleBookmarkBadge extends Control:
	var cycle_text: String = "1/6"
	var _cyc_tex: Texture2D = null

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(62, 92)
		var cp := "res://assets_zine/ui/ui_cycle_ribbon.png"
		if ResourceLoader.exists(cp):
			_cyc_tex = load(cp) as Texture2D

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if _cyc_tex != null:
			draw_texture_rect(_cyc_tex, Rect2(Vector2.ZERO, size), false)
		else:
			var pts := PackedVector2Array([
				Vector2(4, 0), Vector2(w - 4, 0), Vector2(w - 4, h - 2),
				Vector2(w * 0.5, h - 14), Vector2(4, h - 2),
			])
			draw_colored_polygon(pts, Color("#ccaee9"))
			var ring := pts.duplicate()
			ring.append(pts[0])
			draw_polyline(ring, UITheme.COL_INK, 2.0, true)
		var dfont: Font = UITheme.get_display_font()
		var bfont: Font = UITheme.get_body_font()
		var cx := w * 0.51
		var lsz := bfont.get_string_size("CYCLE", HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
		draw_string(bfont, Vector2(cx - lsz.x * 0.5, 42.0), "CYCLE", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UITheme.COL_INK)
		var c_fs := 16
		while c_fs > 10 and dfont.get_string_size(cycle_text, HORIZONTAL_ALIGNMENT_LEFT, -1, c_fs).x > w - 14.0:
			c_fs -= 1
		var vsz := dfont.get_string_size(cycle_text, HORIZONTAL_ALIGNMENT_LEFT, -1, c_fs)
		draw_string(dfont, Vector2(cx - vsz.x * 0.5, 63.0), cycle_text, HORIZONTAL_ALIGNMENT_LEFT, -1, c_fs, UITheme.COL_INK)

class WaveRibbonBanner extends Control:
	var wave_text: String = "WAVE 1/30"
	var _ribbon_tex: Texture2D = null

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(214, 46)
		var rp := "res://assets_zine/ui/ui_wave_ribbon.png"
		if ResourceLoader.exists(rp):
			_ribbon_tex = load(rp) as Texture2D

	func _draw() -> void:
		if _ribbon_tex != null:
			draw_texture_rect(_ribbon_tex, Rect2(Vector2.ZERO, size), false)
		else:
			draw_rect(Rect2(4, 6, size.x - 8, size.y - 12), Color("#f6ead2"), true)
			draw_rect(Rect2(4, 6, size.x - 8, size.y - 12), UITheme.COL_INK, false, 2.0)
		var dfont: Font = UITheme.get_display_font()
		var sz_w := dfont.get_string_size(wave_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15)
		var tx := (size.x - sz_w.x) * 0.5
		draw_string(dfont, Vector2(tx, size.y * 0.49), wave_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UITheme.COL_INK)

class TaxBookmarkBadge extends Control:
	var tax_text: String = "3/3"
	var debt_text: String = "0/3"
	var has_debt: bool = false
	var _tax_tex: Texture2D = null

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		custom_minimum_size = Vector2(60, 90)
		var tp := "res://assets_zine/ui/ui_tax_ribbon.png"
		if ResourceLoader.exists(tp):
			_tax_tex = load(tp) as Texture2D

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if _tax_tex != null:
			draw_texture_rect(_tax_tex, Rect2(Vector2.ZERO, size), false)
		else:
			var pts := PackedVector2Array([
				Vector2(4, 0), Vector2(w - 4, 0), Vector2(w - 4, h - 2),
				Vector2(w * 0.5, h - 14), Vector2(4, h - 2),
			])
			draw_colored_polygon(pts, Color("#f2c879"))
			var ring := pts.duplicate()
			ring.append(pts[0])
			draw_polyline(ring, UITheme.COL_INK, 2.0, true)
		var dfont: Font = UITheme.get_display_font()
		var bfont: Font = UITheme.get_body_font()
		var cx := w * 0.51
		var lsz := bfont.get_string_size("TAX", HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
		draw_string(bfont, Vector2(cx - lsz.x * 0.5, 35.0), "TAX", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UITheme.COL_INK)
		var t_fs := 14
		while t_fs > 9 and dfont.get_string_size(tax_text, HORIZONTAL_ALIGNMENT_LEFT, -1, t_fs).x > w - 14.0:
			t_fs -= 1
		var tsz := dfont.get_string_size(tax_text, HORIZONTAL_ALIGNMENT_LEFT, -1, t_fs)
		draw_string(dfont, Vector2(cx - tsz.x * 0.5, 52.0), tax_text, HORIZONTAL_ALIGNMENT_LEFT, -1, t_fs, UITheme.COL_INK)
		var d_str := "D:%s" % debt_text
		var d_fs := 9
		while d_fs > 7 and bfont.get_string_size(d_str, HORIZONTAL_ALIGNMENT_LEFT, -1, d_fs).x > w - 12.0:
			d_fs -= 1
		var dsz := bfont.get_string_size(d_str, HORIZONTAL_ALIGNMENT_LEFT, -1, d_fs)
		draw_string(bfont, Vector2(cx - dsz.x * 0.5, 65.0), d_str, HORIZONTAL_ALIGNMENT_LEFT, -1, d_fs, UITheme.COL_RED if has_debt else UITheme.COL_INK_SOFT)

class StorybookBackLayer extends Control:
	var split_ratio: float = 0.40
	var _back_tex: Texture2D = null

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bp := "res://assets_zine/ui/storybook_back.png"
		if ResourceLoader.exists(bp):
			_back_tex = load(bp) as Texture2D

	func _draw_brass_corner(pts: PackedVector2Array) -> void:
		draw_colored_polygon(pts, Color("#d4aa58"))
		var inner_c := pts.duplicate()
		var ring := pts.duplicate()
		ring.append(pts[0])
		draw_polyline(ring, UITheme.COL_INK, 2.0, true)
		draw_line(inner_c[0], inner_c[2], Color("#9e7330"), 1.3)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 100.0 or h < 100.0:
			return
		if _back_tex != null:
			draw_texture_rect(_back_tex, Rect2(Vector2.ZERO, size), false)
			return
		# Warm Oak Wood Plank Desk
		draw_rect(Rect2(Vector2.ZERO, size), UITheme.COL_DESK, true)
		var plank_h := 74.0
		var py := 0.0
		var pi := 0
		while py < h:
			if pi % 2 == 1:
				draw_rect(Rect2(0.0, py, w, plank_h), Color(0.0, 0.0, 0.0, 0.04), true)
			draw_line(Vector2(0.0, py), Vector2(w, py), Color(0.45, 0.28, 0.14, 0.35), 1.6)
			py += plank_h
			pi += 1

		# Slate-Blue Cloth Hardcover with Drop Shadow
		var book := Rect2(38.0, 10.0, w - 64.0, h - 20.0)
		var sb_cover := StyleBoxFlat.new()
		sb_cover.bg_color = UITheme.COL_BOOK_COVER
		sb_cover.border_color = UITheme.COL_INK
		sb_cover.set_border_width_all(2)
		sb_cover.set_corner_radius_all(12)
		sb_cover.shadow_color = Color(0.08, 0.05, 0.03, 0.36)
		sb_cover.shadow_size = 9
		sb_cover.shadow_offset = Vector2(4, 6)
		draw_style_box(sb_cover, book)

		# 4 Antique Brass Corner Caps
		var cs := 26.0
		_draw_brass_corner(PackedVector2Array([book.position + Vector2(2, 2), book.position + Vector2(cs, 2), book.position + Vector2(2, cs)]))
		_draw_brass_corner(PackedVector2Array([Vector2(book.end.x - 2, book.position.y + 2), Vector2(book.end.x - cs, book.position.y + 2), Vector2(book.end.x - 2, book.position.y + cs)]))
		_draw_brass_corner(PackedVector2Array([Vector2(book.position.x + 2, book.end.y - 2), Vector2(book.position.x + cs, book.end.y - 2), Vector2(book.position.x + 2, book.end.y - cs)]))
		_draw_brass_corner(PackedVector2Array([book.end - Vector2(2, 2), book.end - Vector2(cs, 2), book.end - Vector2(2, cs)]))

		# Thick Lower Stacked Page Edge Block (warm parchment edges peeking out left/right/bottom)
		var pages := Rect2(book.position.x + 22.0, book.position.y + 8.0, book.size.x - 40.0, book.size.y - 26.0)
		var spine_x := pages.position.x + pages.size.x * split_ratio
		for layer_i in range(4, 0, -1):
			var lr := Rect2(
				pages.position.x - float(layer_i) * 2.2,
				pages.position.y + float(layer_i) * 0.7,
				pages.size.x + float(layer_i) * 4.4,
				pages.size.y + float(layer_i) * 2.3
			)
			var poly := StorybookTopPageLayer.arch_spread_poly(lr, spine_x, 4.0)
			draw_colored_polygon(poly, Color("#dccbb1") if layer_i % 2 == 1 else Color("#e7d8c0"))
			var sring := poly.duplicate()
			sring.append(poly[0])
			draw_polyline(sring, Color(0.18, 0.14, 0.10, 0.58), 1.2, true)

class StorybookTopPageLayer extends Control:
	var split_ratio: float = 0.40
	var _grain_tex: Texture2D = null
	var _top_tex: Texture2D = null

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var gp := "res://assets_zine/ui/paper_grain.png"
		if ResourceLoader.exists(gp):
			_grain_tex = load(gp) as Texture2D
		var tp := "res://assets_zine/ui/storybook_top_page.png"
		if ResourceLoader.exists(tp):
			_top_tex = load(tp) as Texture2D

	static func arch_spread_poly(rect: Rect2, spine_x: float, arch_px: float = 4.0) -> PackedVector2Array:
		var pts := PackedVector2Array()
		var x0 := rect.position.x
		var x1 := rect.end.x
		var y0 := rect.position.y
		var y1 := rect.end.y
		var steps_l := 24
		for i in range(steps_l + 1):
			var t := float(i) / float(steps_l)
			var px := lerpf(x0, spine_x, t)
			var dy := -sin(t * PI) * (arch_px * 0.7) + (t * t) * arch_px
			pts.append(Vector2(px, y0 + dy))
		var steps_r := 32
		for i in range(1, steps_r + 1):
			var t := float(i) / float(steps_r)
			var px := lerpf(spine_x, x1, t)
			var dy := -sin(t * PI) * (arch_px * 0.7) + ((1.0 - t) * (1.0 - t)) * arch_px
			pts.append(Vector2(px, y0 + dy))
		for i in range(steps_r, -1, -1):
			var t := float(i) / float(steps_r)
			var px := lerpf(spine_x, x1, t)
			var dy := -sin(t * PI) * (arch_px * 0.7) + ((1.0 - t) * (1.0 - t)) * arch_px
			pts.append(Vector2(px, y1 + dy))
		for i in range(steps_l - 1, -1, -1):
			var t := float(i) / float(steps_l)
			var px := lerpf(x0, spine_x, t)
			var dy := -sin(t * PI) * (arch_px * 0.7) + (t * t) * arch_px
			pts.append(Vector2(px, y1 + dy))
		return pts

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 100.0 or h < 100.0:
			return
		if _top_tex != null:
			draw_texture_rect(_top_tex, Rect2(Vector2.ZERO, size), false)
			return
		var book := Rect2(38.0, 10.0, w - 64.0, h - 20.0)
		var pages := Rect2(book.position.x + 22.0, book.position.y + 8.0, book.size.x - 40.0, book.size.y - 26.0)
		var spine_x := pages.position.x + pages.size.x * split_ratio

		# Top Warm-Cream Parchment Page (physically covers right flaps of sticky notes underneath!)
		var page_poly := arch_spread_poly(pages, spine_x, 4.2)
		draw_colored_polygon(page_poly, UITheme.COL_PAPER)
		if _grain_tex != null:
			draw_texture_rect(_grain_tex, pages.grow(-3.0), true, Color(1.0, 1.0, 1.0, 0.20))

		# Spine crease shadow at 40% (2/5 - 3/5)
		for step_i in range(1, 8):
			var t := float(step_i) / 7.0
			var alpha := 0.14 * (1.0 - t)
			var dx := t * 28.0
			draw_rect(Rect2(spine_x - dx, pages.position.y + 3.0, 4.5, pages.size.y - 2.0), Color(0.32, 0.24, 0.16, alpha), true)
			draw_rect(Rect2(spine_x + dx - 4.5, pages.position.y + 3.0, 4.5, pages.size.y - 2.0), Color(0.32, 0.24, 0.16, alpha), true)
		draw_line(Vector2(spine_x, pages.position.y + 4.0), Vector2(spine_x, pages.end.y + 4.0), Color(0.18, 0.14, 0.10, 0.72), 2.0)

		var pring := page_poly.duplicate()
		pring.append(page_poly[0])
		draw_polyline(pring, UITheme.COL_INK, 2.2, true)

class RibbonChoiceButton extends Button:
	var rarity: String = "C"
	var icon_tex: Texture2D = null
	var title_text: String = ""
	var rarity_label: String = "COMMON"
	var desc_text: String = ""
	var _hovered: bool = false
	var _pressed_down: bool = false

	static func normalize_rarity(r: String) -> String:
		var up := r.strip_edges().to_upper()
		if up == "RAINBOW" or up == "PRISM":
			return "RAINBOW"
		if up == "R" or up == "RARE":
			return "R"
		if up == "U" or up == "UNCOMMON":
			return "U"
		return "C"

	static func rarity_palette(r: String) -> Dictionary:
		match normalize_rarity(r):
			"U":
				return {
					"bg": Color("#dcfce7"),
					"shade": Color("#bbf7d0"),
					"hover": Color("#ecfdf5"),
					"accent": Color("#16a34a"),
					"badge": "UNCOMMON",
					"rainbow": false,
				}
			"R":
				return {
					"bg": Color("#dbeafe"),
					"shade": Color("#bfdbfe"),
					"hover": Color("#eff6ff"),
					"accent": Color("#0284c7"),
					"badge": "RARE",
					"rainbow": false,
				}
			"RAINBOW":
				return {
					"bg": Color("#fce7f3"),
					"shade": Color("#e9d5ff"),
					"hover": Color("#fff7fb"),
					"accent": Color("#db2777"),
					"badge": "RAINBOW",
					"rainbow": true,
				}
			_:
				return {
					"bg": Color("#fbf5e4"),
					"shade": Color("#eae0c6"),
					"hover": Color("#fffef8"),
					"accent": Color("#6b5d4d"),
					"badge": "COMMON",
					"rainbow": false,
				}

	func setup(p_rarity: String, p_icon_path: String, p_title: String, p_desc: String) -> void:
		rarity = normalize_rarity(p_rarity)
		title_text = p_title
		desc_text = p_desc
		var pal := rarity_palette(rarity)
		rarity_label = String(pal["badge"])
		var accent: Color = pal["accent"]
		if p_icon_path != "" and ResourceLoader.exists(p_icon_path):
			icon_tex = load(p_icon_path) as Texture2D

		UITheme.style_image_button(self)
		text = ""
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		custom_minimum_size = Vector2(0, 108)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var pad := MarginContainer.new()
		pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pad.add_theme_constant_override("margin_left", 32)
		pad.add_theme_constant_override("margin_right", 38)
		pad.add_theme_constant_override("margin_top", 8)
		pad.add_theme_constant_override("margin_bottom", 10)
		add_child(pad)

		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 10)
		pad.add_child(row)

		var icon_frame := PanelContainer.new()
		icon_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_frame.custom_minimum_size = Vector2(52, 52)
		icon_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var frame_sb := UITheme.make_paper_card_3d(Color("#fffdf8"), accent, 4, 4, 8, 2)
		frame_sb.border_width_bottom = 3
		icon_frame.add_theme_stylebox_override("panel", frame_sb)
		row.add_child(icon_frame)

		var ic := TextureRect.new()
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.texture = icon_tex
		ic.custom_minimum_size = Vector2(40, 40)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_frame.add_child(ic)

		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 3)
		row.add_child(col)

		var hdr := HBoxContainer.new()
		hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hdr.add_theme_constant_override("separation", 6)
		col.add_child(hdr)

		var tlbl := Label.new()
		tlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tlbl.text = title_text
		tlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tlbl.add_theme_font_override("font", UITheme.get_display_font())
		tlbl.add_theme_font_size_override("font_size", 15)
		tlbl.add_theme_color_override("font_color", UITheme.COL_INK)
		hdr.add_child(tlbl)

		var dlbl := RichTextLabel.new()
		dlbl.bbcode_enabled = true
		dlbl.fit_content = true
		dlbl.scroll_active = false
		dlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dlbl.add_theme_font_override("normal_font", UITheme.get_body_font())
		dlbl.add_theme_font_size_override("normal_font_size", 12)
		dlbl.add_theme_constant_override("line_separation", 2)
		dlbl.add_theme_color_override("default_color", Color("#3a3531"))
		dlbl.text = UITheme.iconize_bbcode(desc_text, 22)
		col.add_child(dlbl)

		mouse_entered.connect(func() -> void:
			_hovered = true
			queue_redraw()
		)
		mouse_exited.connect(func() -> void:
			_hovered = false
			_pressed_down = false
			queue_redraw()
		)
		button_down.connect(func() -> void:
			_pressed_down = true
			queue_redraw()
		)
		button_up.connect(func() -> void:
			_pressed_down = false
			queue_redraw()
		)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 40.0 or h < 30.0:
			return
		var pal := rarity_palette(rarity)
		var accent: Color = pal["accent"]
		var fill_col: Color = pal["hover"] if _hovered else pal["bg"]
		var shade_col: Color = pal["shade"]
		var tip_w := 24.0
		var notch_w := 25.0
		var pad_y := 3.0
		var lift_x := (-4.0 if (_hovered and not _pressed_down) else (1.0 if _pressed_down else 0.0))
		var off := Vector2(lift_x, 0.0)

		var p0 := Vector2(tip_w, pad_y) + off
		var p1 := Vector2(w - 3.0, pad_y) + off
		var p2 := Vector2(w - 3.0 - notch_w, h * 0.5) + off
		var p3 := Vector2(w - 3.0, h - pad_y) + off
		var p4 := Vector2(tip_w, h - pad_y) + off
		var p5 := Vector2(2.0, h * 0.5) + off
		var poly := PackedVector2Array([p0, p1, p2, p3, p4, p5])

		# Drop shadow under ribbon banner
		var sh_off := Vector2(5.0, 6.0) if _hovered else Vector2(3.0, 4.0)
		var sh_poly := PackedVector2Array()
		for pt in poly:
			sh_poly.append(pt + sh_off)
		draw_colored_polygon(sh_poly, Color(0.11, 0.08, 0.06, 0.24))

		# Main rarity watercolor fill
		if bool(pal["rainbow"]):
			var boost := 0.04 if _hovered else 0.0
			var stops := [
				Color("#fbcfe8").lightened(boost),
				Color("#e9d5ff").lightened(boost),
				Color("#bae6fd").lightened(boost),
				Color("#bbf7d0").lightened(boost),
				Color("#fef08a").lightened(boost),
				Color("#fed7aa").lightened(boost),
			]
			var x_start := p0.x
			var x_end := p2.x
			var n_bands := 18
			# Left pointed tip in first stop color
			draw_colored_polygon(PackedVector2Array([p5, p0, p4]), stops[0])
			for bi in range(n_bands):
				var t0 := float(bi) / float(n_bands)
				var t1 := float(bi + 1) / float(n_bands)
				var bx0 := lerpf(x_start, x_end, t0)
				var bx1 := lerpf(x_start, x_end, t1)
				var f := t0 * float(stops.size() - 1)
				var idx_c := mini(int(f), stops.size() - 2)
				var col_b: Color = stops[idx_c].lerp(stops[idx_c + 1], f - float(idx_c))
				draw_colored_polygon(PackedVector2Array([
					Vector2(bx0, pad_y),
					Vector2(bx1 + 0.6, pad_y),
					Vector2(bx1 + 0.6, h - pad_y),
					Vector2(bx0, h - pad_y),
				]), col_b)
			# Right swallowtail swallow arms in final warm gold-peach stop
			draw_colored_polygon(PackedVector2Array([Vector2(x_end - 0.5, pad_y), p1, p2]), stops[stops.size() - 1])
			draw_colored_polygon(PackedVector2Array([p2, p3, Vector2(x_end - 0.5, h - pad_y)]), stops[stops.size() - 1])
			draw_colored_polygon(PackedVector2Array([Vector2(x_end - 0.5, pad_y), p2, Vector2(x_end - 0.5, h - pad_y)]), stops[stops.size() - 2].lerp(stops[stops.size() - 1], 0.5))
		else:
			draw_colored_polygon(poly, fill_col)
			# Soft lower bevel shadow clipped inside lower half of ribbon
			var y_mid := lerpf(pad_y, h - pad_y, 0.72)
			var x_notch_l := lerpf(p2.x, p3.x, (y_mid - h * 0.5) / (h - pad_y - h * 0.5))
			var x_tip_l := lerpf(p5.x, p4.x, (y_mid - h * 0.5) / (h - pad_y - h * 0.5))
			draw_colored_polygon(PackedVector2Array([Vector2(x_tip_l, y_mid), Vector2(x_notch_l, y_mid), p3, p4]), Color(shade_col.r, shade_col.g, shade_col.b, 0.65))

		# Subtle left chevron arrow accent pointing left
		var chev := PackedVector2Array([p5, p0, Vector2(p0.x + 8.0, h * 0.5), p4])
		draw_colored_polygon(chev, Color(accent.r, accent.g, accent.b, 0.16))

		# Top inner crisp gloss line
		draw_line(p0 + Vector2(2.0, 2.0), p1 + Vector2(-4.0, 2.0), Color(1.0, 1.0, 1.0, 0.62), 2.0, true)

		# Hand-inked dark outline matching Image 3
		var ring := poly.duplicate()
		ring.append(poly[0])
		draw_polyline(ring, UITheme.COL_INK, 2.8, true)
		if _hovered:
			draw_polyline(ring, Color(accent.r, accent.g, accent.b, 0.55), 1.4, true)

# Left Page
var _reel_board: SlotReelBoard
var _btn_recipes: Button
var _btn_recipes_glow: Panel
var _btn_recipes_badge: Panel
var _btn_deck: Button
var _left_tab_body: VBoxContainer
var _recipes_known_count: int = -1
var _recipes_alert: bool = false
var _recipes_blink_t: float = 0.0
var _recipes_run_id: int = -1

# Right Page
var _battlefield: BattlefieldView
var _battle_action_dock: HBoxContainer
var bench_tab: String = "tower" # "tower", "barracks", "builder", "army"
var _bench_tab_btns: Dictionary = {}
var selected_blueprint_kind: String = ""
var selected_blueprint_id: String = ""
var _bench_flow: HBoxContainer
var _bench_scroll: ScrollContainer
var _inspector_wrap: CenterContainer
var _inspector_panel: PanelContainer
var _inspector_row: HBoxContainer
var _wall_repair_box: HBoxContainer
var _wr_lbl: Label
var _wr_bar: ProgressBar
var _wr_bar_fill: StyleBoxFlat
var _wr_ink_icon: TextureRect
var _wr_cost_lbl: Label
var _wr_rep_btn: Button
var _wr_rep_all_btn: Button
var _wr_styled_col: String = ""
var _bench_zoom_card: PanelContainer
var _bench_zoom_tween: Tween
var _last_zoom_bench_idx: int = -1
var _insp_rep_btn: Button
var _insp_rep_pid: String = ""
var _wave_cta_btn: Button

# Pre-Game Configuration Overlay (Zine Storybook)
var _config_overlay: Control
var _cfg_mode: String = "NORMAL"
var _cfg_map: String = "classic_15"
var _cfg_seed_edit: LineEdit
var _cfg_mode_btns: Dictionary = {}
var _cfg_map_btns: Dictionary = {}
var _cfg_summary_lbl: Label
var _cfg_close_btn: Button
var _config_open: bool = false

func _ready() -> void:
	theme = UITheme.build_theme()
	var seed_arg := 0
	var map_arg := "classic_15"
	var show_config_arg := false
	var is_demo_or_shot := false
	for earg in OS.get_cmdline_args():
		if String(earg) == "-s" or String(earg) == "--script" or String(earg).begins_with("--screenshot="):
			is_demo_or_shot = true
			break
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			seed_arg = int(arg.substr(7))
		elif arg.begins_with("--map="):
			var mp := arg.substr(6)
			if BattleEngine.MAP_PRESETS.has(mp):
				map_arg = mp
		elif arg == "--show-config":
			show_config_arg = true
		elif arg.begins_with("--screenshot="):
			_screenshot_path = arg.substr(13)
			_screenshot_frames = 4
			is_demo_or_shot = true
		elif arg == "--demo-battle":
			is_demo_or_shot = true
		elif arg == "--demo-spin":
			is_demo_or_shot = true
		elif arg == "--no-log":
			is_demo_or_shot = true

	_cfg_map = map_arg
	_cfg_mode = "NORMAL"
	run = RunState.new(seed_arg, map_arg, "NORMAL")
	_build_ui()

	for arg in OS.get_cmdline_user_args():
		if arg == "--demo-battle":
			_setup_demo_battle()
		elif arg == "--demo-spin":
			_setup_demo_spin()
		elif arg.begins_with("--rot="):
			_battlefield.set_camera_rotation_immediate(int(arg.substr(6)))
		elif arg.begins_with("--bench-tab="):
			var bt := arg.substr(12)
			if bt in ["tower", "barracks", "builder", "army"]:
				bench_tab = bt

	if not is_demo_or_shot:
		run.start_logging("res://logs", "playtest")

	_log_dev("INFO", "Session initialized (seed=%d, map=%s, dev_feedback=%s)" % [run.seed_used, run.map_preset, str(DevFeedbackCollector.is_dev_enabled())], "main_ui")
	_refresh_all()
	if (not is_demo_or_shot) or show_config_arg:
		_open_config_overlay(true)

func _exit_tree() -> void:
	if run != null:
		run.stop_logging("CLOSED")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and run != null:
		run.stop_logging("CLOSED")

func _process(delta: float) -> void:
	if _screenshot_frames > 0:
		_screenshot_frames -= 1
		if _screenshot_frames == 0 and _screenshot_path != "":
			_save_screenshot(_screenshot_path)
			get_tree().quit(0)
			return

	if _battlefield != null:
		_battlefield.keyboard_orbit_enabled = not (_fb_open or _deck_open)
	if paused:
		_sync_recipes_button_blink(delta)
		return
	_sync_recipes_button_blink(delta)
	var sim_dt := delta * (2.0 if speed_2x else 1.0)
	var prev_phase := run.phase
	run.step(sim_dt)
	if run.phase != prev_phase or run.phase == "COMBAT" or run.phase == "VICTORY":
		_refresh_hud()
		if run.phase != prev_phase:
			_refresh_all()

func _save_screenshot(path: String) -> void:
	var abs_p := ProjectSettings.globalize_path(path) if (path.begins_with("res://") or path.begins_with("user://")) else path
	var dir := abs_p.get_base_dir()
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(abs_p)

func _build_ui() -> void:
	_story_back = StorybookBackLayer.new()
	_story_back.z_index = 0
	_story_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_story_back)

	_story_top = StorybookTopPageLayer.new()
	_story_top.z_index = 4
	_story_top.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_story_top)

	var book_pad := MarginContainer.new()
	book_pad.z_index = 6
	book_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	book_pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	book_pad.add_theme_constant_override("margin_left", 96)
	book_pad.add_theme_constant_override("margin_right", 96)
	book_pad.add_theme_constant_override("margin_top", 34)
	book_pad.add_theme_constant_override("margin_bottom", 74)
	add_child(book_pad)

	# Open Storybook Spread (Left Spin Console Page + Center Sewn Spine / Lever + Right Battle Page)
	# Use anchored Control instead of HBoxContainer so right-page content can never push or shrink the left Slot Machine.
	var split := Control.new()
	split.mouse_filter = Control.MOUSE_FILTER_IGNORE
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	book_pad.add_child(split)

	# LEFT PAGE (~41.2%, draws over sewn spine so protruding lever straddles cleanly between Spin & Battle)
	var left_panel := PanelContainer.new()
	left_panel.z_index = 2
	left_panel.clip_contents = false
	left_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_panel.anchor_left = 0.0
	left_panel.anchor_right = 0.412
	left_panel.anchor_top = 0.0
	left_panel.anchor_bottom = 1.0
	left_panel.offset_left = 0.0
	left_panel.offset_right = 0.0
	left_panel.offset_top = 0.0
	left_panel.offset_bottom = 0.0
	left_panel.add_theme_stylebox_override("panel", UITheme.make_transparent_panel(2, 2))
	split.add_child(left_panel)

	var left_stage := Control.new()
	left_stage.clip_contents = false
	left_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.add_child(left_stage)

	# Approved Image-1 Unified Spin Machine + Lower Pedestal Base
	_reel_board = SlotReelBoard.new()
	_reel_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_reel_board.custom_minimum_size = Vector2(320, 440)
	_reel_board.spin_requested.connect(_on_spin_requested)
	_reel_board.cell_selected.connect(_on_slot_cell_clicked)
	_reel_board.cell_tooltip_show.connect(_on_slot_cell_tooltip_show)
	_reel_board.cell_tooltip_hide.connect(_hide_hold_tooltip)
	_reel_board.spin_animation_finished.connect(func() -> void:
		_refresh_all()
		if not run.last_spin_result.get("ari_colors", []).is_empty():
			_battlefield.pulse_brush()
	)
	_reel_board.control_rects_changed.connect(_on_console_rects_changed)
	left_stage.add_child(_reel_board)

	# 2 Physical Round Arcade Push-Buttons mounted on Left Side of Gamble Ledge
	_btn_recipes = Button.new()
	_btn_recipes.z_index = 4
	_btn_recipes.text = ""
	_btn_recipes.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_btn_recipes.expand_icon = true
	_btn_recipes.focus_mode = Control.FOCUS_NONE
	_btn_recipes.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if ResourceLoader.exists("res://assets_zine/ui/ui_arcade_btn_recipes.png"):
		_btn_recipes.icon = load("res://assets_zine/ui/ui_arcade_btn_recipes.png") as Texture2D
	UITheme.style_image_button(_btn_recipes)
	_btn_recipes_glow = Panel.new()
	_btn_recipes_glow.z_index = 3
	_btn_recipes_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_btn_recipes_glow.visible = false
	var glow_sb := StyleBoxFlat.new()
	glow_sb.bg_color = Color(1.0, 0.90, 0.28, 0.44)
	glow_sb.border_color = Color(1.0, 0.96, 0.45, 0.96)
	glow_sb.set_border_width_all(3)
	glow_sb.set_corner_radius_all(28)
	_btn_recipes_glow.add_theme_stylebox_override("panel", glow_sb)
	left_stage.add_child(_btn_recipes_glow)
	_btn_recipes.pressed.connect(func() -> void:
		left_tab = "mix" if left_tab != "mix" else "item"
		if left_tab == "mix":
			_recipes_alert = false
		_track_action("toggle_tab", "recipes_btn", {"left_tab": left_tab})
		_refresh_all()
	)
	left_stage.add_child(_btn_recipes)
	_btn_recipes_badge = Panel.new()
	_btn_recipes_badge.z_index = 5
	_btn_recipes_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_btn_recipes_badge.visible = false
	var badge_sb := StyleBoxFlat.new()
	badge_sb.bg_color = Color(1.0, 0.36, 0.14, 1.0)
	badge_sb.border_color = Color(1.0, 0.96, 0.65, 1.0)
	badge_sb.set_border_width_all(2)
	badge_sb.set_corner_radius_all(7)
	_btn_recipes_badge.add_theme_stylebox_override("panel", badge_sb)
	left_stage.add_child(_btn_recipes_badge)

	_btn_deck = Button.new()
	_btn_deck.z_index = 4
	_btn_deck.text = ""
	_btn_deck.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_btn_deck.expand_icon = true
	_btn_deck.focus_mode = Control.FOCUS_NONE
	_btn_deck.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if ResourceLoader.exists("res://assets_zine/ui/ui_arcade_btn_deck.png"):
		_btn_deck.icon = load("res://assets_zine/ui/ui_arcade_btn_deck.png") as Texture2D
	UITheme.style_image_button(_btn_deck)
	_btn_deck.pressed.connect(func() -> void:
		_deck_open = not _deck_open
		_track_action("toggle_dialog", "deck_btn", {"deck_open": _deck_open})
		_refresh_all()
	)
	left_stage.add_child(_btn_deck)

	# Recessed Pedestal Tray (positioned dynamically inside slot_cabinet_bg's lower compartment)
	_items_wrap = Control.new()
	_items_wrap.z_index = 3
	_items_wrap.clip_contents = false
	_items_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_stage.add_child(_items_wrap)

	_tab_scroll = ScrollContainer.new()
	_tab_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tab_scroll.offset_left = 4.0
	_tab_scroll.offset_right = -4.0
	_tab_scroll.offset_top = 14.0
	_tab_scroll.offset_bottom = -4.0
	_tab_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_items_wrap.add_child(_tab_scroll)

	var tab_card := PanelContainer.new()
	tab_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var tab_sb := UITheme.make_transparent_panel(6, 4)
	tab_sb.content_margin_right = 12
	tab_card.add_theme_stylebox_override("panel", tab_sb)
	_tab_scroll.add_child(tab_card)

	_left_tab_body = VBoxContainer.new()
	_left_tab_body.add_theme_constant_override("separation", 5)
	tab_card.add_child(_left_tab_body)

	var ib_path := "res://assets_zine/ui/ui_tray_banner_blank.png"
	if not ResourceLoader.exists(ib_path):
		ib_path = "res://assets_zine/ui/ui_items_banner.png"
	if ResourceLoader.exists(ib_path):
		_items_banner_rect = TextureRect.new()
		_items_banner_rect.z_index = 2
		_items_banner_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_items_banner_rect.texture = load(ib_path) as Texture2D
		_items_banner_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_items_banner_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_items_wrap.add_child(_items_banner_rect)
		_items_banner_rect.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_items_banner_rect.offset_left = -88.0
		_items_banner_rect.offset_right = 88.0
		_items_banner_rect.offset_top = -15.0
		_items_banner_rect.offset_bottom = 13.0
		_items_banner_lbl = Label.new()
		_items_banner_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_items_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_items_banner_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_items_banner_lbl.text = "ITEMS & RELICS"
		_items_banner_lbl.add_theme_font_override("font", UITheme.get_display_font())
		_items_banner_lbl.add_theme_font_size_override("font_size", 11)
		_items_banner_lbl.add_theme_color_override("font_color", UITheme.COL_INK)
		_items_banner_rect.add_child(_items_banner_lbl)

	# RIGHT PAGE (~58.2%)
	var right_panel := PanelContainer.new()
	right_panel.clip_contents = true
	right_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_panel.anchor_left = 0.418
	right_panel.anchor_right = 1.0
	right_panel.anchor_top = 0.0
	right_panel.anchor_bottom = 1.0
	right_panel.offset_left = 0.0
	right_panel.offset_right = 0.0
	right_panel.offset_top = 0.0
	right_panel.offset_bottom = 0.0
	right_panel.add_theme_stylebox_override("panel", UITheme.make_transparent_panel(4, 2))
	split.add_child(right_panel)

	var right_v := VBoxContainer.new()
	right_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_v.add_theme_constant_override("separation", 5)
	right_panel.add_child(right_v)

	# Right Page Top HUD: Spine/Ribbon Clear Spacer + Heart + HP · Ink-Pot Bottles · Fast-Forward · Pause
	var right_hdr := HBoxContainer.new()
	right_hdr.add_theme_constant_override("separation", 5)
	right_v.add_child(right_hdr)

	var rh_spine_pad := Control.new()
	rh_spine_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rh_spine_pad.custom_minimum_size = Vector2(78, 0)
	right_hdr.add_child(rh_spine_pad)

	var hearts_box := HBoxContainer.new()
	hearts_box.add_theme_constant_override("separation", 4)
	right_hdr.add_child(hearts_box)
	var h_tex: Texture2D = load("res://assets_zine/ui/ui_heart.png") as Texture2D if ResourceLoader.exists("res://assets_zine/ui/ui_heart.png") else null
	_heart_rect = TextureRect.new()
	_heart_rect.texture = h_tex
	_heart_rect.custom_minimum_size = Vector2(26, 26)
	_heart_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_heart_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hearts_box.add_child(_heart_rect)

	_hud_hp_lbl = Label.new()
	_hud_hp_lbl.add_theme_font_override("font", UITheme.get_display_font())
	_hud_hp_lbl.add_theme_font_size_override("font_size", 14)
	_hud_hp_lbl.add_theme_color_override("font_color", UITheme.COL_RED)
	hearts_box.add_child(_hud_hp_lbl)

	# Dynamic Ink-Pot Bottles HUD spread wide across the header (no scrollbar)
	_inks_h = HBoxContainer.new()
	_inks_h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inks_h.alignment = BoxContainer.ALIGNMENT_CENTER
	_inks_h.add_theme_constant_override("separation", 6)
	right_hdr.add_child(_inks_h)

	_spd_btn = Button.new()
	_spd_btn.text = ""
	_spd_btn.custom_minimum_size = Vector2(34, 34)
	_spd_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_spd_btn.expand_icon = true
	_spd_btn.tooltip_text = "Fast Forward (1x)"
	if ResourceLoader.exists("res://assets_zine/ui/ui_icon_ff.png"):
		_spd_btn.icon = load("res://assets_zine/ui/ui_icon_ff.png") as Texture2D
	UITheme.style_image_button(_spd_btn)
	_spd_btn.pressed.connect(func() -> void:
		speed_2x = not speed_2x
		_spd_btn.modulate = Color("#fde047") if speed_2x else Color.WHITE
		_spd_btn.tooltip_text = "Fast Forward (2x ON)" if speed_2x else "Fast Forward (1x)"
		_track_action("toggle_speed", "fast_forward_btn", {"speed_2x": speed_2x})
	)
	right_hdr.add_child(_spd_btn)

	_pause_btn = Button.new()
	_pause_btn.text = ""
	_pause_btn.custom_minimum_size = Vector2(34, 34)
	_pause_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_btn.expand_icon = true
	_pause_btn.tooltip_text = "Pause"
	if ResourceLoader.exists("res://assets_zine/ui/ui_icon_pause.png"):
		_pause_btn.icon = load("res://assets_zine/ui/ui_icon_pause.png") as Texture2D
	UITheme.style_image_button(_pause_btn)
	_pause_btn.pressed.connect(func() -> void:
		paused = not paused
		_battlefield.motion_paused = paused
		var ip := "res://assets_zine/ui/ui_icon_play.png" if paused else "res://assets_zine/ui/ui_icon_pause.png"
		if ResourceLoader.exists(ip):
			_pause_btn.icon = load(ip) as Texture2D
		_pause_btn.modulate = Color("#bbf7d0") if paused else Color.WHITE
		_pause_btn.tooltip_text = "Resume" if paused else "Pause"
		if _tac_pause_lbl != null:
			_tac_pause_lbl.visible = paused and run.phase == "COMBAT"
		_track_action("toggle_pause", "pause_btn", {"paused": paused})
	)
	right_hdr.add_child(_pause_btn)

	_replay_btn = Button.new()
	_replay_btn.text = "Replay"
	_replay_btn.custom_minimum_size = Vector2(54, 30)
	_replay_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_replay_btn.focus_mode = Control.FOCUS_NONE
	_replay_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_replay_btn.tooltip_text = "New Run / Config — Configure Mode & Map Size before starting a new run"
	UITheme.style_button(_replay_btn, Color("#e0f2fe"), Color("#bae6fd"), Color("#7dd3fc"), UITheme.COL_INK, 8)
	_replay_btn.add_theme_font_override("font", UITheme.get_display_font())
	_replay_btn.add_theme_font_size_override("font_size", 11)
	_replay_btn.pressed.connect(func() -> void: _open_config_overlay(false))
	right_hdr.add_child(_replay_btn)

	if DevFeedbackCollector.is_dev_enabled():
		_dev_feedback_btn = Button.new()
		_dev_feedback_btn.text = "BUG"
		_dev_feedback_btn.custom_minimum_size = Vector2(42, 30)
		_dev_feedback_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_dev_feedback_btn.focus_mode = Control.FOCUS_NONE
		_dev_feedback_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_dev_feedback_btn.tooltip_text = "Report Bug / Feedback (Dev Only · F9)"
		UITheme.style_button(_dev_feedback_btn, Color("#fef08a"), Color("#fde047"), Color("#facc15"), UITheme.COL_INK, 8)
		_dev_feedback_btn.add_theme_font_override("font", UITheme.get_display_font())
		_dev_feedback_btn.add_theme_font_size_override("font_size", 11)
		_dev_feedback_btn.pressed.connect(_open_feedback_modal)
		right_hdr.add_child(_dev_feedback_btn)

	var rh_end_pad := Control.new()
	rh_end_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rh_end_pad.custom_minimum_size = Vector2(6, 0)
	right_hdr.add_child(rh_end_pad)

	_battlefield = BattlefieldView.new()
	_battlefield.run_state = run
	_battlefield.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_battlefield.plot_clicked.connect(_on_plot_clicked)
	_battlefield.wall_clicked.connect(_on_wall_clicked)
	_battlefield.plot_drag_merged.connect(_on_plot_drag_merged)
	_battlefield.bench_dropped_on_plot.connect(_on_bench_dropped_on_plot)
	_battlefield.blueprint_dropped_on_plot.connect(_on_blueprint_dropped_on_plot)
	_battlefield.inspect_tooltip_show.connect(_show_hold_tooltip)
	_battlefield.inspect_tooltip_hide.connect(_hide_hold_tooltip)
	_battlefield.tool_tile_clicked.connect(_on_tool_tile_clicked)
	_battlefield.rally_requested.connect(_on_rally_requested)
	_battlefield.nami_selected.connect(func() -> void:
		_paint_mode_open = false
		_coat_mode_open = false
		_refresh_all()
	)
	right_v.add_child(_battlefield)

	# Tactical Pause Banner
	_tac_pause_lbl = Label.new()
	_tac_pause_lbl.visible = false
	_tac_pause_lbl.text = "TACTICAL PAUSE (Space)"
	_tac_pause_lbl.z_index = 9
	_tac_pause_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tac_pause_lbl.add_theme_font_override("font", UITheme.get_display_font())
	_tac_pause_lbl.add_theme_font_size_override("font_size", 13)
	_tac_pause_lbl.add_theme_color_override("font_color", Color("#fef08a"))
	_tac_pause_lbl.add_theme_constant_override("outline_size", 4)
	_tac_pause_lbl.add_theme_color_override("font_outline_color", Color("#1c1917"))
	_battlefield.add_child(_tac_pause_lbl)
	_tac_pause_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_tac_pause_lbl.offset_left = -110.0
	_tac_pause_lbl.offset_right = 110.0
	_tac_pause_lbl.offset_top = 74.0
	_tac_pause_lbl.offset_bottom = 94.0

	# Top-left battlefield kept clean (outer traps/barricades/hard-color moved to full-width Builder bench tab!)
	_tactical_toolbar = null
	_diff_btn = null
	_trap_tool_btn = null
	_bar_tool_btn = null
	_hc_tool_btn = null
	_tcol_btn = null

	_wave_ribbon = WaveRibbonBanner.new()
	_battlefield.add_child(_wave_ribbon)
	_wave_ribbon.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_wave_ribbon.offset_left = -107.0
	_wave_ribbon.offset_right = 107.0
	_wave_ribbon.offset_top = 0.0
	_wave_ribbon.offset_bottom = 46.0

	# Compact floating plot inspector pill inside battlefield (bottom-center/left, clear of Start/Repair dock)
	_inspector_wrap = CenterContainer.new()
	_inspector_wrap.visible = false
	_inspector_wrap.z_index = 6
	_inspector_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inspector_wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_inspector_wrap.offset_top = -108.0
	_inspector_wrap.offset_bottom = -60.0
	_battlefield.add_child(_inspector_wrap)

	_inspector_panel = PanelContainer.new()
	_inspector_panel.visible = false
	_inspector_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_inspector_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_inspector_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_inspector_panel.add_theme_stylebox_override("panel", UITheme.make_paper_card_3d(Color("#fcf7ea"), UITheme.COL_INK, 10, 5, 10, 3))
	_inspector_wrap.add_child(_inspector_panel)

	_inspector_row = HBoxContainer.new()
	_inspector_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_inspector_row.add_theme_constant_override("separation", 8)
	_inspector_panel.add_child(_inspector_row)

	# In-Battlefield Bottom-Right Action Dock: Compact Wall Repair + Start Wave Button
	_battle_action_dock = HBoxContainer.new()
	_battle_action_dock.name = "BattleActionDock"
	_battle_action_dock.z_index = 8
	_battle_action_dock.alignment = BoxContainer.ALIGNMENT_END
	_battle_action_dock.add_theme_constant_override("separation", 6)
	_battle_action_dock.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_battle_action_dock.offset_left = -310.0
	_battle_action_dock.offset_right = -8.0
	_battle_action_dock.offset_top = -60.0
	_battle_action_dock.offset_bottom = -6.0
	_battlefield.add_child(_battle_action_dock)

	_wall_repair_box = HBoxContainer.new()
	_wall_repair_box.alignment = BoxContainer.ALIGNMENT_END
	_wall_repair_box.add_theme_constant_override("separation", 6)
	_battle_action_dock.add_child(_wall_repair_box)

	_wave_cta_btn = Button.new()
	_wave_cta_btn.text = ""
	_wave_cta_btn.custom_minimum_size = Vector2(62, 50)
	_wave_cta_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_cta_btn.expand_icon = true
	_wave_cta_btn.tooltip_text = "Start Wave"
	if ResourceLoader.exists("res://assets_zine/ui/ui_icon_start_wave.png"):
		_wave_cta_btn.icon = load("res://assets_zine/ui/ui_icon_start_wave.png") as Texture2D
	UITheme.style_image_button(_wave_cta_btn)
	_wave_cta_btn.pressed.connect(_on_wave_cta_pressed)
	_battle_action_dock.add_child(_wave_cta_btn)

	# Full-Width Right Page Bottom Dock: 4 Tabs (Tower · Nhà · Builder · Lính) + Scrollable Card Strip
	var bottom_v := VBoxContainer.new()
	bottom_v.custom_minimum_size = Vector2(0, 108)
	bottom_v.add_theme_constant_override("separation", 4)
	right_v.add_child(bottom_v)

	var tab_row := HBoxContainer.new()
	tab_row.custom_minimum_size = Vector2(0, 26)
	tab_row.add_theme_constant_override("separation", 5)
	bottom_v.add_child(tab_row)
	_bench_tab_btns.clear()
	for td in [["tower", "Tower"], ["barracks", "Nhà"], ["builder", "Builder"], ["army", "Lính"]]:
		var tid_s := String(td[0])
		var tlabel := String(td[1])
		var tb := Button.new()
		tb.name = "BenchTab_" + tid_s
		tb.text = tlabel
		tb.focus_mode = Control.FOCUS_NONE
		tb.custom_minimum_size = Vector2(82, 24)
		tb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tb.add_theme_font_override("font", UITheme.get_display_font())
		tb.add_theme_font_size_override("font_size", 11)
		tb.pressed.connect(func() -> void:
			bench_tab = tid_s
			if tid_s != "tower" and tid_s != "barracks":
				selected_blueprint_kind = ""
				selected_blueprint_id = ""
				selected_bench_idx = -1
				if _battlefield != null:
					_battlefield.drag_blueprint_kind = ""
					_battlefield.drag_blueprint_id = ""
					_battlefield.drag_bench_idx = -1
			_track_action("switch_bench_tab", tid_s)
			_refresh_all()
		)
		tab_row.add_child(tb)
		_bench_tab_btns[tid_s] = tb

	_bench_scroll = ScrollContainer.new()
	_bench_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bench_scroll.custom_minimum_size = Vector2(0, 78)
	_bench_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_bench_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	bottom_v.add_child(_bench_scroll)

	_bench_flow = HBoxContainer.new()
	_bench_flow.alignment = BoxContainer.ALIGNMENT_BEGIN
	_bench_flow.add_theme_constant_override("separation", 6)
	_bench_scroll.add_child(_bench_flow)

	_cycle_badge = CycleBookmarkBadge.new()
	_cycle_badge.z_index = 12
	_cycle_badge.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_cycle_badge.anchor_left = 0.423
	_cycle_badge.anchor_right = 0.423
	_cycle_badge.offset_left = -28.0
	_cycle_badge.offset_right = 28.0
	_cycle_badge.offset_top = 4.0
	_cycle_badge.offset_bottom = 94.0
	add_child(_cycle_badge)

	_tax_badge = TaxBookmarkBadge.new()
	_tax_badge.z_index = 12
	_tax_badge.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_tax_badge.anchor_left = 0.474
	_tax_badge.anchor_right = 0.474
	_tax_badge.offset_left = -32.0
	_tax_badge.offset_right = 32.0
	_tax_badge.offset_top = 4.0
	_tax_badge.offset_bottom = 94.0
	add_child(_tax_badge)

	# Zoomed Bench Playing-Card Preview (pushes to screen center near book spine when a bench card is selected)
	_bench_zoom_card = PanelContainer.new()
	_bench_zoom_card.visible = false
	_bench_zoom_card.z_index = 26
	_bench_zoom_card.custom_minimum_size = Vector2(178, 242)
	_bench_zoom_card.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_bench_zoom_card.anchor_left = 0.455
	_bench_zoom_card.anchor_right = 0.455
	_bench_zoom_card.anchor_top = 0.50
	_bench_zoom_card.anchor_bottom = 0.50
	_bench_zoom_card.offset_left = -89.0
	_bench_zoom_card.offset_right = 89.0
	_bench_zoom_card.offset_top = -121.0
	_bench_zoom_card.offset_bottom = 121.0
	_bench_zoom_card.pivot_offset = Vector2(89.0, 121.0)
	add_child(_bench_zoom_card)

	# Full-Left-Spinner-Page Draft Overlay (pops open over the entire left page after reel spin finishes)
	_draft_overlay = PanelContainer.new()
	_draft_overlay.visible = false
	_draft_overlay.z_index = 20
	_draft_overlay.add_theme_stylebox_override("panel", UITheme.make_paper_card_3d(Color(0.968, 0.938, 0.862, 0.94), UITheme.COL_INK, 14, 16, 12, 8))
	_draft_overlay.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_draft_overlay.anchor_left = 0.070
	_draft_overlay.anchor_right = 0.398
	_draft_overlay.anchor_top = 0.048
	_draft_overlay.anchor_bottom = 0.930
	add_child(_draft_overlay)
	var draft_sc := ScrollContainer.new()
	draft_sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	draft_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	draft_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_draft_overlay.add_child(draft_sc)
	_draft_body = VBoxContainer.new()
	_draft_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_draft_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_draft_body.alignment = BoxContainer.ALIGNMENT_CENTER
	_draft_body.add_theme_constant_override("separation", 14)
	draft_sc.add_child(_draft_body)

	# Full-Left-Page Symbol Deck Dialog (overlays Gamble Machine when Deck button pressed)
	_deck_dialog = PanelContainer.new()
	_deck_dialog.visible = false
	_deck_dialog.z_index = 22
	_deck_dialog.add_theme_stylebox_override("panel", UITheme.make_paper_card_3d(Color(0.972, 0.945, 0.875, 0.97), UITheme.COL_INK, 14, 14, 14, 8))
	_deck_dialog.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_deck_dialog.anchor_left = 0.070
	_deck_dialog.anchor_right = 0.398
	_deck_dialog.anchor_top = 0.048
	_deck_dialog.anchor_bottom = 0.930
	add_child(_deck_dialog)
	var deck_root_v := VBoxContainer.new()
	deck_root_v.add_theme_constant_override("separation", 8)
	_deck_dialog.add_child(deck_root_v)
	var deck_top_h := HBoxContainer.new()
	deck_top_h.add_theme_constant_override("separation", 8)
	deck_root_v.add_child(deck_top_h)
	_deck_dialog_hdr = Label.new()
	_deck_dialog_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deck_dialog_hdr.add_theme_font_override("font", UITheme.get_display_font())
	_deck_dialog_hdr.add_theme_font_size_override("font_size", 17)
	_deck_dialog_hdr.add_theme_color_override("font_color", UITheme.COL_INK)
	deck_top_h.add_child(_deck_dialog_hdr)
	var deck_tip := Label.new()
	deck_tip.text = "Hold RMB: Info"
	deck_tip.add_theme_font_size_override("font_size", 11)
	deck_tip.add_theme_color_override("font_color", UITheme.COL_INK_SOFT)
	deck_top_h.add_child(deck_tip)
	var deck_close := Button.new()
	deck_close.text = "Close"
	deck_close.custom_minimum_size = Vector2(64, 30)
	UITheme.style_button(deck_close, Color("#fee2e2"), Color("#fecaca"))
	deck_close.pressed.connect(func() -> void:
		_deck_open = false
		_rebuild_deck_dialog()
		_reel_board.props_visible = not _draft_overlay.visible
	)
	deck_top_h.add_child(deck_close)
	var deck_sc := ScrollContainer.new()
	deck_sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deck_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	deck_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	deck_root_v.add_child(deck_sc)
	_deck_dialog_body = VBoxContainer.new()
	_deck_dialog_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deck_dialog_body.add_theme_constant_override("separation", 8)
	deck_sc.add_child(_deck_dialog_body)

	# Global Hold-Right-Click Tooltip Card
	_hold_tooltip = PanelContainer.new()
	_hold_tooltip.visible = false
	_hold_tooltip.z_index = 50
	_hold_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hold_tooltip.add_theme_stylebox_override("panel", UITheme.make_tooltip_card())
	add_child(_hold_tooltip)
	var tip_h := HBoxContainer.new()
	tip_h.add_theme_constant_override("separation", 8)
	tip_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hold_tooltip.add_child(tip_h)
	_tip_icon = TextureRect.new()
	_tip_icon.custom_minimum_size = Vector2(36, 36)
	_tip_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tip_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tip_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_h.add_child(_tip_icon)
	var tip_v := VBoxContainer.new()
	tip_v.add_theme_constant_override("separation", 2)
	tip_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_h.add_child(tip_v)
	_tip_title = Label.new()
	_tip_title.add_theme_font_override("font", UITheme.get_display_font())
	_tip_title.add_theme_font_size_override("font_size", 13)
	tip_v.add_child(_tip_title)
	_tip_meta = Label.new()
	_tip_meta.add_theme_font_size_override("font_size", 10)
	_tip_meta.add_theme_color_override("font_color", UITheme.COL_BLUE)
	tip_v.add_child(_tip_meta)
	_tip_desc = RichTextLabel.new()
	_tip_desc.bbcode_enabled = true
	_tip_desc.fit_content = true
	_tip_desc.scroll_active = false
	_tip_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_desc.custom_minimum_size = Vector2(220, 0)
	_tip_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_desc.add_theme_font_override("normal_font", UITheme.get_body_font())
	_tip_desc.add_theme_font_size_override("normal_font_size", 11)
	_tip_desc.add_theme_constant_override("line_separation", 2)
	_tip_desc.add_theme_color_override("default_color", UITheme.COL_INK)
	tip_v.add_child(_tip_desc)

	# Floating Secondary Color Picker Popover (prevents pushing bottom bar layout)
	_paint_popover = PanelContainer.new()
	_paint_popover.visible = false
	_paint_popover.z_index = 40
	_paint_popover.add_theme_stylebox_override("panel", UITheme.make_paper_card_3d(Color("#faf3e1"), UITheme.COL_INK, 10, 8, 12, 5))
	add_child(_paint_popover)
	var pop_v := VBoxContainer.new()
	pop_v.add_theme_constant_override("separation", 6)
	_paint_popover.add_child(pop_v)
	var pop_hdr := Label.new()
	pop_hdr.text = "Secondary Color (-2 Ink)"
	pop_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pop_hdr.add_theme_font_override("font", UITheme.get_display_font())
	pop_hdr.add_theme_font_size_override("font_size", 12)
	pop_hdr.add_theme_color_override("font_color", UITheme.COL_INK)
	pop_v.add_child(pop_hdr)
	_paint_popover_grid = HFlowContainer.new()
	_paint_popover_grid.custom_minimum_size = Vector2(216, 0)
	_paint_popover_grid.add_theme_constant_override("h_separation", 6)
	_paint_popover_grid.add_theme_constant_override("v_separation", 6)
	pop_v.add_child(_paint_popover_grid)

	_build_config_overlay()

	if DevFeedbackCollector.is_dev_enabled():
		_build_feedback_modal()

func _on_console_rects_changed(tray_r: Rect2, rec_r: Rect2, deck_r: Rect2) -> void:
	if _items_wrap != null and tray_r.size.x >= 40.0 and tray_r.size.y >= 30.0:
		_items_wrap.position = tray_r.position
		_items_wrap.size = tray_r.size
	if _btn_recipes != null and rec_r.size.x >= 16.0:
		_btn_recipes.position = rec_r.position
		_btn_recipes.size = rec_r.size
		if _btn_recipes_glow != null:
			_btn_recipes_glow.position = rec_r.position - Vector2(6.0, 6.0)
			_btn_recipes_glow.size = rec_r.size + Vector2(12.0, 12.0)
			var gsb := _btn_recipes_glow.get_theme_stylebox("panel") as StyleBoxFlat
			if gsb != null:
				gsb.set_corner_radius_all(maxi(10, int((rec_r.size.y + 12.0) * 0.5)))
		if _btn_recipes_badge != null:
			_btn_recipes_badge.position = rec_r.position + Vector2(rec_r.size.x - 10.0, -3.0)
			_btn_recipes_badge.size = Vector2(13.0, 13.0)
	if _btn_deck != null and deck_r.size.x >= 16.0:
		_btn_deck.position = deck_r.position
		_btn_deck.size = deck_r.size

func _on_lower_tray_rect_changed(tray_r: Rect2) -> void:
	if _items_wrap == null or tray_r.size.x < 40.0 or tray_r.size.y < 30.0:
		return
	_items_wrap.position = tray_r.position
	_items_wrap.size = tray_r.size

func _on_spin_requested() -> void:
	_hide_hold_tooltip()
	_deck_open = false
	if _deck_dialog != null:
		_deck_dialog.visible = false
	if _draft_overlay != null:
		_draft_overlay.visible = false
	var res := run.do_spin()
	_track_action("spin", "slot_lever", {"ok": bool(res.get("ok", false)), "total_spins": run.total_spins})
	if bool(res.get("ok", false)):
		_reel_board.set_result(res["result"], true)
	else:
		_log_dev("WARN", "Spin blocked: %s" % String(res.get("reason", "")), "spin")
	_refresh_all()

func _show_hold_tooltip(info: Dictionary, gpos: Vector2) -> void:
	if _hold_tooltip == null or info.is_empty():
		return
	var ipath := String(info.get("icon", ""))
	if ipath != "" and ResourceLoader.exists(ipath):
		_tip_icon.texture = load(ipath) as Texture2D
		_tip_icon.visible = true
	else:
		_tip_icon.visible = false
	var rar := String(info.get("rarity", ""))
	if rar != "":
		var pal := RibbonChoiceButton.rarity_palette(rar)
		var accent: Color = pal["accent"]
		var tip_sb := UITheme.make_paper_card_3d(pal["bg"], accent, 10, 8, 8, 5)
		tip_sb.border_width_left = 2
		tip_sb.border_width_top = 2
		tip_sb.border_width_right = 2
		tip_sb.border_width_bottom = 4
		_hold_tooltip.add_theme_stylebox_override("panel", tip_sb)
		_tip_title.add_theme_color_override("font_color", accent.darkened(0.32))
		_tip_meta.add_theme_color_override("font_color", accent.darkened(0.10))
	else:
		_hold_tooltip.add_theme_stylebox_override("panel", UITheme.make_tooltip_card())
		_tip_title.add_theme_color_override("font_color", UITheme.COL_INK)
		_tip_meta.add_theme_color_override("font_color", UITheme.COL_BLUE)
	_tip_title.text = String(info.get("title", ""))
	_tip_meta.text = String(info.get("meta", ""))
	_tip_meta.visible = _tip_meta.text != ""
	_tip_desc.text = UITheme.iconize_bbcode(String(info.get("desc", "")), 22)
	_hold_tooltip.visible = true
	_hold_tooltip.reset_size()
	var vp := get_viewport_rect().size
	var tsz := _hold_tooltip.size
	var pos := gpos + Vector2(14.0, 14.0)
	pos.x = clampf(pos.x, 8.0, maxf(8.0, vp.x - tsz.x - 10.0))
	pos.y = clampf(pos.y, 8.0, maxf(8.0, vp.y - tsz.y - 10.0))
	_hold_tooltip.position = pos

func _hide_hold_tooltip() -> void:
	if _hold_tooltip != null:
		_hold_tooltip.visible = false

func _attach_hold_rmb_tooltip(ctrl: Control, info: Dictionary) -> void:
	ctrl.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_RIGHT:
			if ev.pressed:
				_show_hold_tooltip(info, get_global_mouse_position())
			else:
				_hide_hold_tooltip()
	)

func _on_slot_cell_tooltip_show(idx: int, gpos: Vector2) -> void:
	var grid: Array = run.last_spin_result.get("grid", [])
	if idx < 0 or idx >= grid.size() or grid[idx] == null:
		_hide_hold_tooltip()
		return
	var card: Dictionary = grid[idx]
	var sid := String(card["id"])
	var sym: Dictionary = GameData.SYMBOLS.get(sid, {})
	var meta_parts: Array[String] = []
	if int(card.get("permanent_bonus", 0)) > 0:
		meta_parts.append("Bonus +%d" % int(card["permanent_bonus"]))
	if int(card.get("progress", 0)) > 0:
		meta_parts.append("Progress %d/3" % int(card["progress"]))
	_show_hold_tooltip({
		"icon": "res://assets_zine/symbols/%s.png" % sid,
		"title": String(sym.get("name", sid)),
		"meta": " · ".join(meta_parts),
		"desc": String(sym.get("desc", "")),
		"rarity": String(sym.get("rarity", sym.get("tier", "C"))),
	}, gpos)

func _on_slot_cell_clicked(idx: int) -> void:
	if _swap_mode and run.relics.has("r10"):
		if _swap_pick_a < 0:
			_swap_pick_a = idx
			_reel_board.swap_idx_a = idx
			_track_action("swap_pick_a", "slot_cell_%d" % idx, {"idx": idx})
			_reel_board.queue_redraw()
		else:
			run.swap_grid_cells_r10(_swap_pick_a, idx)
			_track_action("swap_cells", "slot_cell_%d_%d" % [_swap_pick_a, idx], {"a": _swap_pick_a, "b": idx})
			_swap_pick_a = -1
			_swap_mode = false
			_reel_board.swap_mode = false
			_reel_board.swap_idx_a = -1
			_refresh_all()
		return
	var grid: Array = run.last_spin_result.get("grid", [])
	if idx < grid.size() and grid[idx] != null and run.relics.has("r09"):
		run.toggle_pin_relic(int(grid[idx]["uid"]))
		_track_action("toggle_pin", "slot_cell_%d" % idx, {"uid": int(grid[idx]["uid"])})
		_refresh_all()

func _on_plot_clicked(plot_id: String) -> void:
	if plot_id == "":
		_paint_mode_open = false
		_refresh_all()
		return
	if selected_blueprint_kind != "" and selected_blueprint_id != "":
		_on_blueprint_dropped_on_plot(selected_blueprint_kind, selected_blueprint_id, plot_id)
		return
	if selected_bench_idx >= 0:
		_on_bench_dropped_on_plot(selected_bench_idx, plot_id)
		return
	_track_action("select_plot", plot_id)
	_paint_mode_open = false
	_refresh_all()

func _on_blueprint_dropped_on_plot(kind: String, item_id: String, plot_id: String) -> void:
	var ok := run.deploy_blueprint(kind, item_id, plot_id)
	if ok:
		_track_action("deploy_blueprint", "%s:%s->%s" % [kind, item_id, plot_id])
		# Keep blueprint selected so players can quickly build multiple copies while affordable!
	_refresh_all()

func _on_wall_clicked(_seg_idx: int) -> void:
	_track_action("select_wall", "wall_%d" % _seg_idx, {"wall_idx": _seg_idx})
	selected_bench_idx = -1
	_paint_mode_open = false
	_battlefield.drag_bench_idx = -1
	_refresh_all()

func _on_plot_drag_merged(src_pid: String, dst_pid: String) -> void:
	var ok := run.merge_plot_onto_plot(src_pid, dst_pid)
	_track_action("merge_plots", "%s->%s" % [src_pid, dst_pid], {"ok": ok})
	_refresh_all()

func _on_bench_dropped_on_plot(b_idx: int, plot_id: String) -> void:
	var ok := false
	var act_kind := "deploy_bench"
	if run.battle.can_place_tower_on(plot_id) or run.battle.can_place_barracks_on(plot_id):
		ok = run.deploy_bench_card(b_idx, plot_id)
	else:
		act_kind = "merge_bench"
		ok = run.merge_bench_onto_plot(b_idx, plot_id)
	if not ok:
		var p_pos := BattleEngine.CITADEL_POS
		var tp_f := run.battle.get_tower_plot(plot_id)
		var bp_f := run.battle.get_barracks_plot(plot_id)
		if not tp_f.is_empty():
			p_pos = Vector2(tp_f["pos"])
		elif not bp_f.is_empty():
			p_pos = Vector2(bp_f["pos"])
		var msg := run.status_log if run.status_log != "" else "Cannot build here!"
		run.battle.effects.append({"kind": "dmg_num", "pos": p_pos + Vector2(0.0, -22.0), "text": msg, "color": Color("#ef4444"), "timer": 0.90, "max_timer": 0.90})
	_track_action(act_kind, plot_id, {"bench_idx": b_idx, "ok": ok})
	selected_bench_idx = -1
	_battlefield.drag_bench_idx = -1
	_refresh_all()

func _on_wave_cta_pressed() -> void:
	if run.phase == "PREP":
		var ok := run.start_wave()
		_track_action("start_wave", "wave_cta_btn", {"wave": run.wave, "ok": ok})
	elif run.phase == "TAX":
		run.resolve_tax()
		_track_action("resolve_tax", "wave_cta_btn", {"cycle": run.tax_cycle})
	elif run.phase == "SHOP":
		run.finish_shop()
		_track_action("finish_shop", "wave_cta_btn", {"next_wave": run.wave})
	_refresh_all()

func _compute_visible_inks() -> Array[String]:
	var out: Array[String] = []
	for bc in GameData.COMMON_COLORS:
		out.append(String(bc))
	for mc in ["orange", "green", "purple", "brown", "turquoise", "magenta", "prism"]:
		if int(run.pigments.get(mc, 0)) > 0 or bool(run.discovered_colors.get(mc, false)):
			out.append(String(mc))
	return out

func _ink_bottle_tex_path(cid: String) -> String:
	if cid == "sky_blue":
		return "res://assets_zine/ui/ink_blue.png"
	return "res://assets_zine/ui/ink_%s.png" % cid

func _color_symbol_tex_path(cid: String) -> String:
	match cid:
		"red": return "res://assets_zine/symbols/s01_red.png"
		"yellow": return "res://assets_zine/symbols/s02_yellow.png"
		"sky_blue": return "res://assets_zine/symbols/s03_sky_blue.png"
		"black": return "res://assets_zine/symbols/s04_black.png"
		"white": return "res://assets_zine/symbols/s05_white.png"
		_: return _ink_bottle_tex_path(cid)

func _make_color_icon_rect(cid: String, px: int = 18) -> TextureRect:
	var tr := TextureRect.new()
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.custom_minimum_size = Vector2(px, px)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var sp := _color_symbol_tex_path(cid)
	if ResourceLoader.exists(sp):
		tr.texture = load(sp) as Texture2D
	return tr

func _make_cost_row(costs: Array, icon_px: int = 17, font_px: int = 12, join_str: String = "+") -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 3)
	for i in range(costs.size()):
		if i > 0 and join_str != "":
			var plus := Label.new()
			plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
			plus.text = join_str
			plus.add_theme_font_size_override("font_size", font_px)
			plus.add_theme_color_override("font_color", UITheme.COL_INK_SOFT)
			hb.add_child(plus)
		var item: Array = costs[i]
		hb.add_child(_make_color_icon_rect(String(item[0]), icon_px))
		var num := Label.new()
		num.mouse_filter = Control.MOUSE_FILTER_IGNORE
		num.text = String(item[1])
		num.add_theme_font_override("font", UITheme.get_display_font())
		num.add_theme_font_size_override("font_size", font_px)
		num.add_theme_color_override("font_color", UITheme.COL_INK)
		hb.add_child(num)
	return hb

func _make_rich_option_btn(lead_icon_path: String, title_txt: String, trailing_node: Control, bg: Color, hover_bg: Color, lead_px: int = 24) -> Button:
	var btn := Button.new()
	btn.text = ""
	btn.custom_minimum_size = Vector2(0, 40)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_button(btn, bg, hover_bg)
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 8)
	m.add_theme_constant_override("margin_right", 8)
	m.add_theme_constant_override("margin_top", 2)
	m.add_theme_constant_override("margin_bottom", 2)
	btn.add_child(m)
	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 6)
	m.add_child(hb)
	if lead_icon_path != "" and ResourceLoader.exists(lead_icon_path):
		var tr := TextureRect.new()
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.texture = load(lead_icon_path) as Texture2D
		tr.custom_minimum_size = Vector2(lead_px, lead_px)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hb.add_child(tr)
	var lbl := RichTextLabel.new()
	lbl.bbcode_enabled = true
	lbl.fit_content = true
	lbl.scroll_active = false
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = UITheme.iconize_bbcode(title_txt, 22)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	lbl.add_theme_font_override("normal_font", UITheme.get_body_font())
	lbl.add_theme_font_size_override("normal_font_size", 12)
	lbl.add_theme_color_override("default_color", UITheme.COL_INK)
	hb.add_child(lbl)
	if trailing_node != null:
		trailing_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(trailing_node)
	return btn

func _ink_label_color(cid: String) -> Color:
	match cid:
		"yellow": return Color("#ca8a04")
		"white": return UITheme.COL_INK_SOFT
		"black": return UITheme.COL_INK
		_: return GameData.get_color_hex(cid)

func _sync_ink_bottles() -> void:
	var target := _compute_visible_inks()
	if target == _visible_ink_colors and not _ink_count_lbls.is_empty():
		return
	_visible_ink_colors = target
	_ink_count_lbls.clear()
	_clear_children(_inks_h)

	var n_inks := target.size()
	var icon_px := 28 if n_inks <= 6 else (24 if n_inks <= 8 else (20 if n_inks <= 10 else 18))
	var sep_px := 6 if n_inks <= 6 else (4 if n_inks <= 8 else (2 if n_inks <= 10 else 1))
	var lbl_fs := 11 if n_inks <= 8 else (10 if n_inks <= 10 else 9)
	_inks_h.add_theme_constant_override("separation", sep_px)
	for cid in target:
		var col_v := VBoxContainer.new()
		col_v.add_theme_constant_override("separation", -1)
		_inks_h.add_child(col_v)
		var tpath := _ink_bottle_tex_path(cid)
		if ResourceLoader.exists(tpath):
			var itex := TextureRect.new()
			itex.texture = load(tpath) as Texture2D
			itex.custom_minimum_size = Vector2(icon_px, icon_px)
			itex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			itex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			col_v.add_child(itex)
		var clbl := Label.new()
		clbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		clbl.add_theme_font_override("font", UITheme.get_display_font())
		clbl.add_theme_font_size_override("font_size", lbl_fs)
		clbl.add_theme_color_override("font_color", _ink_label_color(cid))
		col_v.add_child(clbl)
		_ink_count_lbls[cid] = clbl

func _refresh_hud() -> void:
	if _wave_ribbon != null:
		_wave_ribbon.wave_text = "WAVE %d/30" % run.wave
		_wave_ribbon.queue_redraw()
	if _cycle_badge != null:
		_cycle_badge.cycle_text = "%d/6" % run.tax_cycle
		_cycle_badge.queue_redraw()
	if _reel_board != null:
		_reel_board.spin_cost_bw = run.get_spin_cost()
		_reel_board.spin_enabled = run.can_spin()
		_reel_board.queue_redraw()
	_hud_hp_lbl.text = "%d/%d" % [run.city_hp, run.max_city_hp]
	if _heart_rect != null:
		var hp_ratio := clampf(float(run.city_hp) / maxf(1.0, float(run.max_city_hp)), 0.0, 1.0)
		_heart_rect.modulate = Color.WHITE if hp_ratio > 0.0 else Color(0.5, 0.5, 0.5, 0.35)

	_sync_ink_bottles()
	for cid in _ink_count_lbls.keys():
		var lbl: Label = _ink_count_lbls[cid]
		lbl.text = "%d" % int(run.pigments.get(cid, 0))

	if _tax_badge != null:
		var tdue := run.get_tax_due()
		_tax_badge.tax_text = "%d/%d" % [tdue, tdue]
		_tax_badge.debt_text = "%d/3" % run.debt_strikes
		_tax_badge.has_debt = (run.debt_strikes > 0)
		_tax_badge.tooltip_text = "Cycle Tax Due: %dB / %dW · Debt Strikes: %d/3" % [tdue, tdue, run.debt_strikes]
		_tax_badge.queue_redraw()
	if run != null and run.status_log != _last_status_logged:
		_last_status_logged = run.status_log
		_log_dev("INFO", run.status_log, "run_state")
	_sync_wall_repair()

func _refresh_all() -> void:
	if _battlefield != null:
		_battlefield.run_state = run
	_refresh_hud()
	_reel_board.spin_enabled = run.can_spin()
	_reel_board.spin_cost_bw = run.get_spin_cost()
	_reel_board.deck_count = run.deck.size()
	var d_ids: Array[String] = []
	for dc in run.deck:
		d_ids.append(String(dc["id"]))
	_reel_board.deck_symbol_ids = d_ids
	_reel_board.pinned_uid = run.pinned_uid
	_reel_board.crayon_box_color = run.crayon_box_color
	_reel_board.tray_empty = (left_tab == "mix" and run.recipes.is_empty())
	if not _reel_board.is_spinning:
		_reel_board.ari_samples = run.current_ari_colors.duplicate()
		_battlefield.brush_colors = _reel_board.ari_samples
		_reel_board.set_result(run.last_spin_result, false)

	if _btn_recipes != null:
		var mixable := 0
		for i in range(run.recipes.size()):
			if run.can_mix_recipe(i):
				mixable += 1
		_btn_recipes.tooltip_text = "Color Recipes (%d, %d ready)" % [run.recipes.size(), mixable]
	_sync_recipes_button_blink(0.0)
	if _btn_deck != null:
		_btn_deck.modulate = Color(0.84, 0.96, 1.0, 1.0) if _deck_open else Color.WHITE
		_btn_deck.tooltip_text = "Symbol Deck (%d cards)" % run.deck.size()

	_rebuild_left_tab()
	_rebuild_draft_overlay()
	_rebuild_deck_dialog()
	_reel_board.props_visible = not (_draft_overlay.visible or _deck_dialog.visible)
	_rebuild_bench()
	_rebuild_inspector()

	var sw_icon := "res://assets_zine/ui/ui_icon_start_wave.png"
	if run.phase == "PREP":
		if ResourceLoader.exists(sw_icon): _wave_cta_btn.icon = load(sw_icon) as Texture2D
		UITheme.style_image_button(_wave_cta_btn)
		_wave_cta_btn.modulate = Color.WHITE
		_wave_cta_btn.tooltip_text = "Start Wave %d" % run.wave
		_wave_cta_btn.disabled = false
	elif run.phase == "COMBAT":
		if ResourceLoader.exists(sw_icon): _wave_cta_btn.icon = load(sw_icon) as Texture2D
		UITheme.style_image_button(_wave_cta_btn)
		_wave_cta_btn.modulate = Color(0.75, 0.75, 0.75, 0.72)
		_wave_cta_btn.tooltip_text = "In Combat..."
		_wave_cta_btn.disabled = true
	elif run.phase == "TAX":
		if ResourceLoader.exists("res://assets_zine/ui/ui_tax_scroll.png"):
			_wave_cta_btn.icon = load("res://assets_zine/ui/ui_tax_scroll.png") as Texture2D
		UITheme.style_image_button(_wave_cta_btn)
		_wave_cta_btn.modulate = Color.WHITE
		_wave_cta_btn.tooltip_text = "Pay Tax (%dB/%dW)" % [run.get_tax_due(), run.get_tax_due()]
		_wave_cta_btn.disabled = false
	elif run.phase == "SHOP":
		if ResourceLoader.exists(sw_icon): _wave_cta_btn.icon = load(sw_icon) as Texture2D
		UITheme.style_image_button(_wave_cta_btn)
		_wave_cta_btn.modulate = Color.WHITE
		_wave_cta_btn.tooltip_text = "Next Wave %d" % (run.wave + 1)
		_wave_cta_btn.disabled = false
	elif run.phase == "VICTORY":
		UITheme.style_image_button(_wave_cta_btn)
		_wave_cta_btn.modulate = Color(0.75, 0.75, 0.75, 0.65)
		_wave_cta_btn.tooltip_text = "Page Restored!"
		_wave_cta_btn.disabled = true
	else:
		UITheme.style_image_button(_wave_cta_btn)
		_wave_cta_btn.modulate = Color(0.75, 0.75, 0.75, 0.65)
		_wave_cta_btn.tooltip_text = "Defeated"
		_wave_cta_btn.disabled = true

func _clear_children(node: Node) -> void:
	for ch in node.get_children():
		ch.queue_free()

func _style_icon_option_btn(btn: Button, icon_path: String, title_txt: String, bg: Color, hover_bg: Color, icon_px: int = 30) -> void:
	btn.text = title_txt
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.add_theme_constant_override("icon_max_width", icon_px)
	if icon_path != "" and ResourceLoader.exists(icon_path):
		btn.icon = load(icon_path) as Texture2D
	UITheme.style_button(btn, bg, hover_bg)

func _animate_draft_cards(cards: Array[Control], header: Control, footer: Control) -> void:
	if _draft_overlay == null:
		return
	_draft_overlay.modulate.a = 0.0
	var tw_ov := _draft_overlay.create_tween()
	tw_ov.tween_property(_draft_overlay, "modulate:a", 1.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if header != null:
		header.modulate.a = 0.0
		var tw_h := header.create_tween()
		tw_h.tween_property(header, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for i in range(cards.size()):
		var card := cards[i]
		card.modulate.a = 0.0
		card.offset_left = 92.0
		card.offset_right = 92.0
		var tw := card.create_tween()
		tw.tween_interval(0.06 + float(i) * 0.14)
		tw.set_parallel(true)
		tw.tween_property(card, "offset_left", 0.0, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(card, "offset_right", 0.0, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(card, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if footer != null:
		footer.modulate.a = 0.0
		var tw_f := footer.create_tween()
		tw_f.tween_interval(0.06 + float(cards.size()) * 0.14)
		tw_f.tween_property(footer, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _add_ribbon_slot(rarity: String, icon_path: String, title_txt: String, desc_txt: String, on_click: Callable, min_h: float = 108.0) -> RibbonChoiceButton:
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(0, min_h + 4.0)
	slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot.clip_contents = false
	_draft_body.add_child(slot)
	var rb := RibbonChoiceButton.new()
	rb.setup(rarity, icon_path, title_txt, desc_txt)
	rb.custom_minimum_size = Vector2(0, min_h)
	rb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rb.pressed.connect(on_click)
	slot.add_child(rb)
	return rb

func _compute_draft_sig() -> String:
	if _reel_board != null and _reel_board.is_spinning:
		return ""
	if run.phase == "GAME_OVER" or run.phase == "VICTORY":
		return "end:%s:%d:%d" % [run.phase, run.wave, run.total_spins]
	if run.phase == "TAX":
		return "tax:%d:%d:%d" % [run.tax_cycle, run.debt_black, run.debt_white]
	if run.phase == "RELIC_DRAFT":
		return "rel:%s" % ",".join(run.pending_relic_draft)
	if run.phase == "SHOP":
		var shop_flags := PackedStringArray()
		for off in run.shop_offers:
			shop_flags.append("1" if bool(off.get("bought", false)) else "0")
		return "shop:%d:%d:%s:%d:%d" % [run.wave, run.tax_cycle, ",".join(shop_flags), int(run.pigments.get("black", 0)), int(run.pigments.get("white", 0))]
	if not run.pending_builder_draft.is_empty():
		var opts: Array = run.pending_builder_draft.get("options", [])
		var op_s := PackedStringArray()
		for o in opts:
			if o is Dictionary:
				var od: Dictionary = o
				op_s.append("%s:%s" % [String(od.get("kind", "")), String(od.get("id", ""))])
			else:
				op_s.append(String(o))
		return "bld:%s:%s:%s" % [String(run.pending_builder_draft.get("source", "builder")), String(run.pending_builder_draft.get("kind", "")), ",".join(op_s)]
	if not run.pending_symbol_draft.is_empty():
		var syms := PackedStringArray()
		for s in run.pending_symbol_draft:
			syms.append(String(s))
		return "sym:%s:%s:%d:%d" % [run.phase, ",".join(syms), run.reroll_tokens, run.total_spins]
	return ""

func _relic_icon_path(rid: String) -> String:
	var rnum := maxi(1, int(String(rid).substr(1)))
	var charm_idx := ((rnum - 1) % 12) + 1
	var cpath := "res://assets_zine/relics/charm_%02d.png" % charm_idx
	return cpath if ResourceLoader.exists(cpath) else "res://assets_zine/ui/ui_tab_relics.png"

func _rebuild_draft_overlay() -> void:
	if _draft_overlay == null or _draft_body == null:
		return
	var sig := _compute_draft_sig()
	if sig == "":
		_last_draft_sig = ""
		_clear_children(_draft_body)
		_draft_overlay.visible = false
		return
	if sig == _last_draft_sig and _draft_overlay.visible:
		return
	_last_draft_sig = sig
	_deck_open = false
	if _deck_dialog != null:
		_deck_dialog.visible = false
	_clear_children(_draft_body)

	if run.phase == "GAME_OVER" or run.phase == "VICTORY":
		_draft_overlay.visible = true
		var is_win := run.phase == "VICTORY"
		var end_hdr := Label.new()
		if is_win:
			end_hdr.text = "100% COLOR RESTORED — VICTORY!" if run.victory_reason == "COLOR_100" else "WAVE 30 CLEARED — VICTORY!"
		else:
			end_hdr.text = "CITADEL FALLEN — GAME OVER"
		end_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		end_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		end_hdr.add_theme_font_override("font", UITheme.get_display_font())
		end_hdr.add_theme_font_size_override("font_size", 20)
		end_hdr.add_theme_color_override("font_color", UITheme.COL_GREEN if is_win else UITheme.COL_RED)
		_draft_body.add_child(end_hdr)

		var end_sub := Label.new()
		var pct := int(round(run.battle.get_restored_color_ratio() * 100.0)) if run.battle != null else 0
		end_sub.text = "Wave %d/30 · Cycle %d/6\nCity HP: %d/%d · Total Spins: %d\nPage Color Restored: %d%%\nRelics: %d · Deck: %d cards" % [
			run.wave, run.tax_cycle, run.city_hp, run.max_city_hp,
			run.total_spins, pct, run.relics.size(), run.deck.size()
		]
		end_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		end_sub.add_theme_font_size_override("font_size", 13)
		end_sub.add_theme_color_override("font_color", UITheme.COL_INK)
		_draft_body.add_child(end_sub)

		if run.logger != null and run.logger.file_path != "":
			var log_lbl := Label.new()
			log_lbl.text = "Log saved: %s" % run.logger.file_path.get_file()
			log_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			log_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			log_lbl.add_theme_font_size_override("font_size", 11)
			log_lbl.add_theme_color_override("font_color", UITheme.COL_INK_SOFT)
			_draft_body.add_child(log_lbl)

		var restart_btn := Button.new()
		restart_btn.text = "Play Again (New Run)"
		restart_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		restart_btn.custom_minimum_size = Vector2(210, 42)
		UITheme.style_button(restart_btn, Color("#bbf7d0") if is_win else Color("#fde047"), Color("#86efac") if is_win else Color("#facc15"), UITheme.COL_INK, UITheme.COL_INK, 12)
		restart_btn.add_theme_font_override("font", UITheme.get_display_font())
		restart_btn.add_theme_font_size_override("font_size", 14)
		restart_btn.pressed.connect(_restart_run)
		_draft_body.add_child(restart_btn)
		return

	if run.phase == "TAX":
		_draft_overlay.visible = true
		var lbl := Label.new()
		lbl.text = "TAX CYCLE %d/6 · STEP 1/3" % run.tax_cycle
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_override("font", UITheme.get_display_font())
		lbl.add_theme_font_size_override("font_size", 20)
		_draft_body.add_child(lbl)
		var sub := Label.new()
		sub.text = "Pay Ink Tax -> Pick 1 Symbol -> Pick 1 Item"
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.add_theme_font_size_override("font_size", 11)
		sub.add_theme_color_override("font_color", UITheme.COL_INK_SOFT)
		_draft_body.add_child(sub)
		var due_h := HBoxContainer.new()
		due_h.alignment = BoxContainer.ALIGNMENT_CENTER
		due_h.add_theme_constant_override("separation", 6)
		var due_pre := Label.new()
		due_pre.text = "Due:"
		due_pre.add_theme_font_size_override("font_size", 14)
		due_h.add_child(due_pre)
		due_h.add_child(_make_cost_row([["black", str(run.get_tax_due())], ["white", str(run.get_tax_due())]], 20, 15, "+"))
		_draft_body.add_child(due_h)
		var debt_h := HBoxContainer.new()
		debt_h.alignment = BoxContainer.ALIGNMENT_CENTER
		debt_h.add_theme_constant_override("separation", 6)
		var debt_pre := Label.new()
		debt_pre.text = "Debt:"
		debt_pre.add_theme_font_size_override("font_size", 12)
		debt_pre.add_theme_color_override("font_color", UITheme.COL_INK_SOFT)
		debt_h.add_child(debt_pre)
		debt_h.add_child(_make_cost_row([["black", str(run.debt_black)], ["white", str(run.debt_white)]], 16, 12, "/"))
		_draft_body.add_child(debt_h)
		var pay_btn := Button.new()
		_style_icon_option_btn(pay_btn, "res://assets_zine/ui/ui_tax_scroll.png", "Confirm Tax Payment", Color("#fde047"), Color("#facc15"))
		pay_btn.pressed.connect(func() -> void:
			run.resolve_tax()
			_track_action("confirm_tax", "tax_confirm_btn", {"cycle": run.tax_cycle})
			_refresh_all()
		)
		_draft_body.add_child(pay_btn)
		return

	if run.phase == "RELIC_DRAFT":
		_draft_overlay.visible = true
		var hdr := Label.new()
		hdr.text = "CHOOSE 1 ITEM · STEP 3/3"
		hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hdr.add_theme_font_override("font", UITheme.get_display_font())
		hdr.add_theme_font_size_override("font_size", 19)
		_draft_body.add_child(hdr)
		var cards: Array[Control] = []
		for rid in run.pending_relic_draft:
			var rdef: Dictionary = GameData.RELICS[rid]
			var r_id := String(rid)
			var rb := _add_ribbon_slot(String(rdef.get("rarity", "U")), _relic_icon_path(r_id), String(rdef["name"]), String(rdef["desc"]), func() -> void:
				run.pick_relic(r_id)
				_track_action("pick_relic", r_id)
				_refresh_all()
			)
			cards.append(rb)
		var skip_r := Button.new()
		skip_r.text = "Skip Item"
		skip_r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		skip_r.custom_minimum_size = Vector2(120, 32)
		UITheme.style_button(skip_r)
		skip_r.pressed.connect(func() -> void:
			run.pick_relic("")
			_track_action("skip_relic", "skip_item_btn")
			_refresh_all()
		)
		_draft_body.add_child(skip_r)
		_animate_draft_cards(cards, hdr, skip_r)
		return

	if run.phase == "SHOP":
		_draft_overlay.visible = true
		var sh_h := HBoxContainer.new()
		sh_h.alignment = BoxContainer.ALIGNMENT_CENTER
		sh_h.add_theme_constant_override("separation", 6)
		_draft_body.add_child(sh_h)
		var sh_lbl := Label.new()
		sh_lbl.text = "CYCLE %d SHOP" % run.tax_cycle
		sh_lbl.add_theme_font_override("font", UITheme.get_display_font())
		sh_lbl.add_theme_font_size_override("font_size", 20)
		sh_h.add_child(sh_lbl)
		sh_h.add_child(_make_color_icon_rect("black", 18))
		sh_h.add_child(_make_color_icon_rect("white", 18))

		for i in range(run.shop_offers.size()):
			var off: Dictionary = run.shop_offers[i]
			var label := ""
			var ip := "res://assets_zine/ui/ui_tab_shop.png"
			var ok := not bool(off.get("bought", false))
			if String(off["kind"]) == "recipe":
				var rc_c := String(off["recipe"]["out_color"])
				label = "Buy %s Recipe" % GameData.get_color_name(rc_c)
				ip = _ink_bottle_tex_path(rc_c)
			elif String(off["kind"]) == "tower_card":
				var tid_s := String(off["id"])
				label = "Buy %s Card" % String(GameData.TOWERS[tid_s]["name"])
				ip = "res://assets_zine/towers/%s.png" % ("t12_prism" if tid_s == "t12b_mini_prism" else tid_s)
			elif String(off["kind"]) == "barracks_card":
				var bid_s := String(off["id"])
				label = "Buy %s Card" % String(GameData.BARRACKS[bid_s]["name"])
				ip = "res://assets_zine/barracks/%s.png" % bid_s
			else:
				label = "Buy +1 Symbol Removal"
				ip = "res://assets_zine/symbols/s27_eraser.png"
			var can_afford := int(run.pigments.get("black", 0)) >= int(off["cost_black"]) and int(run.pigments.get("white", 0)) >= int(off["cost_white"])
			var purchasable := ok and can_afford
			var trailing_box := HBoxContainer.new()
			trailing_box.add_theme_constant_override("separation", 6)
			trailing_box.add_child(_make_cost_row([["black", str(int(off["cost_black"]))], ["white", str(int(off["cost_white"]))]], 17, 12, "+"))
			if not ok:
				var sold_l := Label.new()
				sold_l.text = "[SOLD]"
				sold_l.add_theme_font_override("font", UITheme.get_display_font())
				sold_l.add_theme_font_size_override("font_size", 11)
				sold_l.add_theme_color_override("font_color", UITheme.COL_INK_SOFT)
				trailing_box.add_child(sold_l)
			var sb := _make_rich_option_btn(ip, label, trailing_box, Color("#fce7f3") if purchasable else Color("#f5f5f4"), Color("#fbcfe8"), 24)
			sb.disabled = not purchasable
			if not ok:
				sb.tooltip_text = "Already purchased"
			elif not can_afford:
				sb.tooltip_text = "Need %d Black & %d White ink" % [int(off["cost_black"]), int(off["cost_white"])]
			else:
				sb.tooltip_text = "%s (-%dB / -%dW)" % [label, int(off["cost_black"]), int(off["cost_white"])]
			var oi := i
			sb.pressed.connect(func() -> void:
				var ok_buy := run.buy_shop_offer(oi)
				_track_action("buy_shop_offer", "offer_%d" % oi, {"ok": ok_buy})
				_refresh_all()
			)
			_draft_body.add_child(sb)

		var done_b := Button.new()
		done_b.text = "Continue -> Wave %d" % (run.wave + 1)
		done_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		done_b.custom_minimum_size = Vector2(180, 36)
		UITheme.style_button(done_b, Color("#dcfce7"), Color("#bbf7d0"))
		done_b.pressed.connect(func() -> void:
			run.finish_shop()
			_track_action("finish_shop", "shop_continue_btn", {"next_wave": run.wave})
			_refresh_all()
		)
		_draft_body.add_child(done_b)
		return

	if not run.pending_builder_draft.is_empty():
		_draft_overlay.visible = true
		var default_kind := String(run.pending_builder_draft.get("kind", "tower"))
		var src_name := String(run.pending_builder_draft.get("source", "builder"))
		var opts: Array = run.pending_builder_draft["options"]
		var bh := Label.new()
		bh.text = ("RESEARCHER DRAFT 1/%d (HIGH TIER)" % opts.size()) if src_name == "researcher" else ("BUILDER DRAFT 1/%d TO BENCH" % opts.size())
		bh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bh.add_theme_font_override("font", UITheme.get_display_font())
		bh.add_theme_font_size_override("font_size", 18 if src_name == "researcher" else 19)
		_draft_body.add_child(bh)
		var cards: Array[Control] = []
		for i in range(opts.size()):
			var opt_val = opts[i]
			var opt_kind := default_kind
			var oid := ""
			if opt_val is Dictionary:
				var od: Dictionary = opt_val
				opt_kind = String(od.get("kind", "tower"))
				oid = String(od.get("id", ""))
			else:
				oid = String(opt_val)
			var info: Dictionary = GameData.TOWERS[oid] if opt_kind == "tower" else GameData.BARRACKS[oid]
			var folder := "towers" if opt_kind == "tower" else "barracks"
			var tex_oid := "t12_prism" if oid == "t12b_mini_prism" else oid
			var tier_str := String(info.get("tier", "C"))
			var tag_prefix := "[Tower] " if opt_kind == "tower" else "[Barracks] "
			var desc_txt := tag_prefix + String(info.get("desc", info.get("role", "")))
			var idx_c := i
			var ob := _add_ribbon_slot(tier_str, "res://assets_zine/%s/%s.png" % [folder, tex_oid], String(info["name"]), desc_txt, func() -> void:
				run.pick_builder_draft(idx_c)
				_track_action("pick_builder_draft", oid, {"kind": opt_kind, "idx": idx_c})
				_refresh_all()
			)
			cards.append(ob)
		_animate_draft_cards(cards, bh, null)
		return

	if not run.pending_symbol_draft.is_empty():
		_draft_overlay.visible = true
		var sh := HBoxContainer.new()
		sh.add_theme_constant_override("separation", 6)
		_draft_body.add_child(sh)
		var slbl := Label.new()
		slbl.text = "PICK 1 SYMBOL · STEP 2/3" if run.phase == "TAX_SYMBOL_DRAFT" else "PICK 1 SYMBOL"
		slbl.add_theme_font_override("font", UITheme.get_display_font())
		slbl.add_theme_font_size_override("font_size", 18 if run.phase == "TAX_SYMBOL_DRAFT" else 20)
		slbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sh.add_child(slbl)
		var deck_peek_btn := Button.new()
		deck_peek_btn.custom_minimum_size = Vector2(54, 34)
		deck_peek_btn.focus_mode = Control.FOCUS_NONE
		deck_peek_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		deck_peek_btn.text = "%d" % run.deck.size()
		deck_peek_btn.tooltip_text = "View Symbol Deck (%d cards)" % run.deck.size()
		var dp_icon := "res://assets_zine/ui/ui_arcade_btn_deck.png"
		if not ResourceLoader.exists(dp_icon):
			dp_icon = "res://assets_zine/ui/ui_tab_symbols.png"
		if ResourceLoader.exists(dp_icon):
			deck_peek_btn.icon = load(dp_icon) as Texture2D
		deck_peek_btn.add_theme_constant_override("icon_max_width", 20)
		UITheme.style_button(deck_peek_btn, Color("#e0f2fe"), Color("#bae6fd"))
		deck_peek_btn.pressed.connect(func() -> void:
			_deck_open = not _deck_open
			_rebuild_deck_dialog()
			_reel_board.props_visible = not (_draft_overlay.visible or _deck_dialog.visible)
		)
		sh.add_child(deck_peek_btn)
		var rbtn := Button.new()
		rbtn.custom_minimum_size = Vector2(54, 34)
		rbtn.focus_mode = Control.FOCUS_NONE
		rbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		rbtn.text = "%d" % run.reroll_tokens
		rbtn.tooltip_text = "Reroll Choices (%d left)" % run.reroll_tokens
		if ResourceLoader.exists("res://assets_zine/ui/ui_icon_reroll.png"):
			rbtn.icon = load("res://assets_zine/ui/ui_icon_reroll.png") as Texture2D
		rbtn.add_theme_constant_override("icon_max_width", 20)
		rbtn.disabled = run.reroll_tokens <= 0
		UITheme.style_button(rbtn)
		rbtn.pressed.connect(func() -> void:
			run.reroll_symbol_draft()
			_track_action("reroll_symbol_draft", "reroll_btn", {"reroll_tokens": run.reroll_tokens})
			_refresh_all()
		)
		sh.add_child(rbtn)
		var slot_h := 92.0 if run.pending_symbol_draft.size() >= 4 else 102.0
		var cards: Array[Control] = []
		for sid in run.pending_symbol_draft:
			var sdef: Dictionary = GameData.SYMBOLS[sid]
			var s_id := String(sid)
			var rar := String(sdef.get("rarity", "C"))
			var sb := _add_ribbon_slot(rar, "res://assets_zine/symbols/%s.png" % s_id, String(sdef["name"]), String(sdef["desc"]), func() -> void:
				run.pick_symbol_draft(s_id)
				_track_action("pick_symbol", s_id)
				_refresh_all()
			, slot_h)
			cards.append(sb)
		var skip_s := Button.new()
		skip_s.text = "Skip"
		skip_s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		skip_s.custom_minimum_size = Vector2(120, 32)
		UITheme.style_button(skip_s)
		skip_s.pressed.connect(func() -> void:
			run.skip_symbol_draft()
			_track_action("skip_symbol_draft", "skip_symbol_btn")
			_refresh_all()
		)
		_draft_body.add_child(skip_s)
		_animate_draft_cards(cards, sh, skip_s)
		return

	_last_draft_sig = ""
	_draft_overlay.visible = false

func _rebuild_left_tab() -> void:
	_clear_children(_left_tab_body)
	if _items_banner_rect != null:
		_items_banner_rect.visible = true
	if _items_banner_lbl != null:
		_items_banner_lbl.text = "ITEMS & RELICS" if left_tab == "item" else "COLOR RECIPES"
	if _tab_scroll != null:
		_tab_scroll.offset_top = 14.0

	if left_tab == "item":
		if (run.relics.has("r10") or (run.relics.has("r24") and not run.telescope_used_cycle)) and run.phase == "PREP":
			var rel_h := HBoxContainer.new()
			rel_h.add_theme_constant_override("separation", 6)
			_left_tab_body.add_child(rel_h)
			if run.relics.has("r10"):
				var b10 := Button.new()
				b10.text = "Swap 2 Cells" if not _swap_mode else "Pick 2 cells..."
				UITheme.style_button(b10, Color("#fef9c3"), Color("#fde047"))
				b10.pressed.connect(func() -> void:
					_swap_mode = not _swap_mode
					_swap_pick_a = -1
					_reel_board.swap_mode = _swap_mode
					_reel_board.swap_idx_a = -1
					_refresh_all()
				)
				rel_h.add_child(b10)
			if run.relics.has("r24") and not run.telescope_used_cycle:
				var b24 := Button.new()
				b24.text = "Telescope ON" if run.telescope_armed else "Activate All-Adj"
				UITheme.style_button(b24, Color("#fbcfe8"), Color("#f9a8d4"))
				b24.pressed.connect(func() -> void:
					run.activate_telescope()
					_refresh_all()
				)
				rel_h.add_child(b24)

		if not run.relics.is_empty():
			var r_grid := HFlowContainer.new()
			r_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			r_grid.add_theme_constant_override("h_separation", 8)
			r_grid.add_theme_constant_override("v_separation", 6)
			_left_tab_body.add_child(r_grid)
			for rid in run.relics:
				var rdef: Dictionary = GameData.RELICS[rid]
				var rnum := maxi(1, int(String(rid).substr(1)))
				var charm_idx := ((rnum - 1) % 12) + 1
				var cpath := "res://assets_zine/relics/charm_%02d.png" % charm_idx
				var icon_p := cpath if ResourceLoader.exists(cpath) else "res://assets_zine/ui/ui_tab_relics.png"
				var charm_box := PanelContainer.new()
				charm_box.custom_minimum_size = Vector2(44, 44)
				charm_box.tooltip_text = "%s — %s" % [String(rdef["name"]), String(rdef["desc"])]
				charm_box.add_theme_stylebox_override("panel", UITheme.make_transparent_panel(2, 2))
				var ric := TextureRect.new()
				ric.texture = load(icon_p) as Texture2D
				ric.custom_minimum_size = Vector2(40, 40)
				ric.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ric.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				charm_box.add_child(ric)
				_attach_hold_rmb_tooltip(charm_box, {
					"icon": icon_p,
					"title": String(rdef["name"]),
					"meta": "Relic Charm",
					"desc": String(rdef["desc"]),
					"rarity": String(rdef.get("rarity", "C")),
				})
				r_grid.add_child(charm_box)
		else:
			var empty_r := Label.new()
			empty_r.text = "No relics yet — earn one every 5 waves (Tax Cycle)."
			empty_r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			empty_r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			empty_r.add_theme_font_size_override("font_size", 10)
			empty_r.add_theme_color_override("font_color", UITheme.COL_INK_SOFT)
			_left_tab_body.add_child(empty_r)

	elif left_tab == "mix":
		if run.recipes.is_empty():
			var empty_m := Label.new()
			empty_m.text = "Spin Painters or visit Cycle Shop for recipes."
			empty_m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			empty_m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			empty_m.add_theme_font_size_override("font_size", 10)
			empty_m.add_theme_color_override("font_color", UITheme.COL_INK_SOFT)
			_left_tab_body.add_child(empty_m)
		for i in range(run.recipes.size()):
			var rec: Dictionary = run.recipes[i]
			var cost_pairs: Array = []
			for c in rec["inputs"].keys():
				cost_pairs.append([String(c), str(int(rec["inputs"][c]))])
			var ok := run.can_mix_recipe(i)
			var out_c := String(rec["out_color"])
			var trailing := _make_cost_row(cost_pairs, 20, 12, "+")
			var btn := _make_rich_option_btn(_ink_bottle_tex_path(out_c), "+%d · %d%%" % [int(rec["out_qty"]), int(round(float(rec["rate"]) * 100.0))], trailing, Color("#fff3d6") if ok else Color("#efe7d6"), Color("#fde3a7"), 24)
			btn.disabled = not ok
			var ri := i
			btn.pressed.connect(func() -> void:
				var mix_res := run.mix_recipe(ri)
				_track_action("mix_recipe", out_c, {"idx": ri, "ok": bool(mix_res.get("ok", false))})
				_refresh_all()
			)
			_left_tab_body.add_child(btn)

func _rebuild_deck_dialog() -> void:
	if _deck_dialog == null or _deck_dialog_body == null:
		return
	if not _deck_open:
		_deck_dialog.visible = false
		return
	_deck_dialog.visible = true
	_deck_dialog_hdr.text = "SYMBOL DECK (%d) · Removals: %d" % [run.deck.size(), run.removal_tokens]
	_clear_children(_deck_dialog_body)

	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	_deck_dialog_body.add_child(flow)

	var can_remove := run.removal_tokens > 0 and run.phase == "PREP" and run.deck.size() > 1
	var grouped: Array[Dictionary] = []
	var grp_idx: Dictionary = {}
	for card in run.deck:
		var c_sid := String(card["id"])
		var c_uid := int(card["uid"])
		var prog := int(card.get("progress", 0))
		var bon := int(card.get("permanent_bonus", 0))
		if not grp_idx.has(c_sid):
			grp_idx[c_sid] = grouped.size()
			grouped.append({"id": c_sid, "uids": [c_uid], "max_prog": prog, "max_bonus": bon})
		else:
			var g: Dictionary = grouped[int(grp_idx[c_sid])]
			g["uids"].append(c_uid)
			g["max_prog"] = maxi(int(g["max_prog"]), prog)
			g["max_bonus"] = maxi(int(g["max_bonus"]), bon)

	for grp in grouped:
		var sid := String(grp["id"])
		var uids: Array = grp["uids"]
		var cnt := uids.size()
		var sdef: Dictionary = GameData.SYMBOLS.get(sid, {})
		var rar := String(sdef.get("rarity", sdef.get("tier", "C")))
		var pal := RibbonChoiceButton.rarity_palette(rar)
		var accent: Color = pal["accent"]
		var bg_col: Color = pal["bg"]
		var spath := "res://assets_zine/symbols/%s.png" % sid
		var sname := String(sdef.get("name", sid))
		var sdesc := String(sdef.get("desc", ""))

		var cell := Control.new()
		cell.custom_minimum_size = Vector2(58, 58)
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		flow.add_child(cell)

		var tile := PanelContainer.new()
		tile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tile.offset_top = 4.0
		tile.offset_right = -4.0
		tile.tooltip_text = "%s ×%d — Hold RMB for details" % [sname, cnt]
		var t_sb := UITheme.make_paper_card_3d(bg_col, accent, 4, 4, 8, 2)
		t_sb.border_width_bottom = 3
		tile.add_theme_stylebox_override("panel", t_sb)
		cell.add_child(tile)

		if ResourceLoader.exists(spath):
			var ic := TextureRect.new()
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ic.texture = load(spath) as Texture2D
			ic.custom_minimum_size = Vector2(34, 34)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tile.add_child(ic)

		var cnt_lbl := Label.new()
		cnt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cnt_lbl.text = "%d" % cnt
		cnt_lbl.set_anchors_preset(Control.PRESET_TOP_LEFT)
		cnt_lbl.offset_left = 5.0
		cnt_lbl.offset_top = 3.0
		cnt_lbl.add_theme_font_override("font", UITheme.get_display_font())
		cnt_lbl.add_theme_font_size_override("font_size", 11)
		cnt_lbl.add_theme_color_override("font_color", UITheme.COL_INK)
		cnt_lbl.add_theme_constant_override("outline_size", 3)
		cnt_lbl.add_theme_color_override("font_outline_color", Color("#fffef9"))
		cell.add_child(cnt_lbl)

		var extra := ""
		if sid == "s39_blueprint" and int(grp["max_prog"]) > 0:
			extra = "%d/3" % int(grp["max_prog"])
		elif int(grp["max_bonus"]) > 0:
			extra = "+%d" % int(grp["max_bonus"])
		if extra != "":
			var badge := Label.new()
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			badge.text = extra
			badge.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
			badge.offset_left = 2.0
			badge.offset_top = -14.0
			badge.add_theme_font_size_override("font_size", 10)
			badge.add_theme_color_override("font_color", Color("#ffffff"))
			var b_sb := StyleBoxFlat.new()
			b_sb.bg_color = UITheme.COL_INK
			b_sb.set_corner_radius_all(4)
			b_sb.content_margin_left = 3
			b_sb.content_margin_right = 3
			badge.add_theme_stylebox_override("normal", b_sb)
			cell.add_child(badge)

		_attach_hold_rmb_tooltip(tile, {
			"icon": spath,
			"title": "%s (×%d)" % [sname, cnt] if extra == "" else "%s (×%d) [%s]" % [sname, cnt, extra],
			"meta": "Owned: %d" % cnt,
			"desc": sdesc,
			"rarity": rar,
		})

		if can_remove:
			var rm := Button.new()
			rm.text = "×"
			rm.focus_mode = Control.FOCUS_NONE
			rm.mouse_filter = Control.MOUSE_FILTER_STOP
			rm.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			rm.tooltip_text = "Remove 1 %s (-1 Removal)" % sname
			rm.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			rm.offset_left = -20.0
			rm.offset_top = 0.0
			rm.offset_right = -1.0
			rm.offset_bottom = 20.0
			var rm_n := StyleBoxEmpty.new()
			var rm_h := StyleBoxFlat.new()
			rm_h.bg_color = Color(0.12, 0.10, 0.08, 0.14)
			rm_h.set_corner_radius_all(8)
			var rm_p := rm_h.duplicate() as StyleBoxFlat
			rm_p.bg_color = Color(0.12, 0.10, 0.08, 0.24)
			rm.add_theme_stylebox_override("normal", rm_n)
			rm.add_theme_stylebox_override("hover", rm_h)
			rm.add_theme_stylebox_override("pressed", rm_p)
			rm.add_theme_stylebox_override("focus", rm_n)
			rm.add_theme_color_override("font_color", Color("#1c1917"))
			rm.add_theme_color_override("font_hover_color", Color("#dc2626"))
			rm.add_theme_color_override("font_pressed_color", Color("#000000"))
			rm.add_theme_font_size_override("font_size", 14)
			rm.add_theme_constant_override("outline_size", 2)
			rm.add_theme_color_override("font_outline_color", Color("#fffef9"))
			var cuid := int(uids[uids.size() - 1])
			rm.pressed.connect(func() -> void:
				var ok_rm := run.remove_deck_card(cuid)
				_track_action("remove_deck_card", sid, {"uid": cuid, "ok": ok_rm})
				_refresh_all()
			)
			cell.add_child(rm)

func _sync_bench_tab_buttons() -> void:
	var unlocked_t := 0
	for tid in GameData.TOWERS.keys():
		if bool(run.unlocked_towers.get(tid, false)) and bool(GameData.TOWERS[tid].get("draftable", true)):
			unlocked_t += 1
	var unlocked_b := 0
	for bid in GameData.BARRACKS.keys():
		if bool(run.unlocked_barracks.get(bid, false)):
			unlocked_b += 1
	var trap_cnt := run.battle.outer_traps.size() + run.battle.outer_barricades.size()
	var total_alive := 0
	var total_cap := 0
	for bid in GameData.BARRACKS.keys():
		var c_b := run.battle.get_barracks_type_cap(String(bid))
		if c_b > 0:
			total_cap += c_b
			total_alive += run.battle.get_barracks_type_count(String(bid))

	var labels := {
		"tower": "Tower (%d)" % unlocked_t,
		"barracks": "Nhà (%d)" % unlocked_b,
		"builder": "Builder (%d)" % trap_cnt if trap_cnt > 0 else "Builder",
		"army": "Lính (%d/%d)" % [total_alive, total_cap] if total_cap > 0 else "Lính",
	}
	var active_cols := {
		"tower": Color("#fef08a"),
		"barracks": Color("#fed7aa"),
		"builder": Color("#bae6fd"),
		"army": Color("#bbf7d0"),
	}
	for k in _bench_tab_btns.keys():
		var tb: Button = _bench_tab_btns[k]
		var is_act := (String(k) == bench_tab)
		tb.text = String(labels.get(k, k))
		var bg: Color = active_cols.get(k, Color("#fef08a")) if is_act else Color("#f5efe2")
		UITheme.style_button(tb, bg, bg.lightened(0.06), bg.darkened(0.05), UITheme.COL_INK, 7)

func _rebuild_bench() -> void:
	_sync_bench_tab_buttons()
	_clear_children(_bench_flow)
	match bench_tab:
		"barracks":
			_rebuild_bench_blueprints("barracks")
		"builder":
			_rebuild_bench_builder_tools()
		"army":
			_rebuild_bench_army()
		_:
			_rebuild_bench_blueprints("tower")
	_rebuild_bench_zoom_card()

func _rebuild_bench_blueprints(kind: String) -> void:
	var is_t := (kind == "tower")
	var ids: Array[String] = []
	var src_dict: Dictionary = GameData.TOWERS if is_t else GameData.BARRACKS
	var unlocked_map: Dictionary = run.unlocked_towers if is_t else run.unlocked_barracks
	for item_id in src_dict.keys():
		var iid := String(item_id)
		if is_t and not bool(src_dict[iid].get("draftable", true)):
			continue
		if bool(unlocked_map.get(iid, false)):
			ids.append(iid)

	if run.free_build_vouchers > 0:
		var vb := Label.new()
		vb.text = "Voucher -1\n×%d" % run.free_build_vouchers
		vb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		vb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.custom_minimum_size = Vector2(56, 72)
		vb.add_theme_font_override("font", UITheme.get_display_font())
		vb.add_theme_font_size_override("font_size", 9)
		vb.add_theme_color_override("font_color", Color("#92400e"))
		_bench_flow.add_child(vb)

	if ids.is_empty():
		var hint := Label.new()
		hint.text = "Chưa mở khóa Nhà Lính — Quay Builder / Researcher + Build Plan để mở!" if not is_t else "Chưa mở khóa Trụ nào."
		hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hint.add_theme_font_size_override("font_size", 11)
		hint.add_theme_color_override("font_color", UITheme.COL_INK_SOFT)
		_bench_flow.add_child(hint)
		return

	for iid in ids:
		var info: Dictionary = src_dict[iid]
		var c_col_id := String(info.get("color", "orange")) if is_t else String(Array(info.get("unlock_colors", ["orange"]))[0])
		var base_c := GameData.get_color_hex(c_col_id)
		var eff_cost := run._blueprint_effective_cost(info.get("cost", {}))
		var affordable := run.can_pay_cost(eff_cost)
		var is_sel := (selected_blueprint_kind == kind and selected_blueprint_id == iid)
		var ipath := "res://assets_zine/%s/%s.png" % ["towers" if is_t else "barracks", ("t12_prism" if iid == "t12b_mini_prism" else iid)]

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(58, 72)
		btn.text = ""
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.tooltip_text = "%s — Click chọn rồi click ô trên thành để Xây / Merge" % String(info["name"])
		btn.modulate = Color.WHITE if affordable else Color(0.84, 0.82, 0.80, 0.90)
		var bg := Color("#fef08a") if is_sel else Color("#fcf7ea")
		var brd := Color("#ca8a04") if is_sel else base_c.darkened(0.18)
		var sb_n := UITheme.make_paper_card_3d(bg, brd, 4, 3, 7, 2 if not is_sel else 3)
		btn.add_theme_stylebox_override("normal", sb_n)
		btn.add_theme_stylebox_override("hover", UITheme.make_paper_card_3d(bg.lightened(0.06), brd, 4, 3, 7, 3))
		btn.add_theme_stylebox_override("pressed", UITheme.make_paper_card_3d(bg.darkened(0.05), brd, 4, 3, 7, 1))
		btn.add_theme_stylebox_override("focus", sb_n)

		var cv := VBoxContainer.new()
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cv.offset_left = 3.0
		cv.offset_right = -3.0
		cv.offset_top = 3.0
		cv.offset_bottom = -3.0
		cv.add_theme_constant_override("separation", 2)
		btn.add_child(cv)

		var stripe := ColorRect.new()
		stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stripe.color = base_c
		stripe.custom_minimum_size = Vector2(0, 5)
		cv.add_child(stripe)

		var art_wrap := PanelContainer.new()
		art_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		art_wrap.add_theme_stylebox_override("panel", UITheme.make_paper_card_3d(base_c.lerp(Color("#fffef9"), 0.78), Color(0, 0, 0, 0.16), 2, 1, 4, 0))
		cv.add_child(art_wrap)

		var art := TextureRect.new()
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ResourceLoader.exists(ipath):
			art.texture = load(ipath) as Texture2D
		art.custom_minimum_size = Vector2(34, 34)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art_wrap.add_child(art)

		var cost_pairs: Array = []
		for ck in eff_cost.keys():
			cost_pairs.append([String(ck), str(int(eff_cost[ck]))])
		if not cost_pairs.is_empty():
			var cr := _make_cost_row(cost_pairs.slice(0, 2), 11, 9, "")
			cr.alignment = BoxContainer.ALIGNMENT_CENTER
			cv.add_child(cr)

		_attach_hold_rmb_tooltip(btn, {
			"icon": ipath,
			"title": String(info.get("name", iid)),
			"meta": "Tower Blueprint" if is_t else "Barracks Blueprint (+%d Cap)" % int(info.get("pop_cap_base", 4)),
			"desc": String(info.get("desc", info.get("role", ""))),
		})
		btn.pressed.connect(func() -> void:
			if selected_blueprint_kind == kind and selected_blueprint_id == iid:
				selected_blueprint_kind = ""
				selected_blueprint_id = ""
			else:
				selected_blueprint_kind = kind
				selected_blueprint_id = iid
				selected_bench_idx = -1
				if _battlefield != null:
					_battlefield.active_tool_mode = ""
					_battlefield.drag_bench_idx = -1
			if _battlefield != null:
				_battlefield.drag_blueprint_kind = selected_blueprint_kind
				_battlefield.drag_blueprint_id = selected_blueprint_id
			_track_action("select_blueprint", "%s:%s" % [kind, iid])
			_refresh_all()
		)
		_bench_flow.add_child(btn)

func _rebuild_bench_builder_tools() -> void:
	# 1. Non-B/W Color Picker card
	if not GameData.is_colored_pigment(_tactical_color):
		_tactical_color = "red"
	var c_hex := GameData.get_color_hex(_tactical_color)
	var col_btn := Button.new()
	col_btn.custom_minimum_size = Vector2(72, 72)
	col_btn.focus_mode = Control.FOCUS_NONE
	col_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	col_btn.text = "Màu đặt\n%s (%d)" % [String(GameData.COLORS.get(_tactical_color, {}).get("short", _tactical_color)), int(run.pigments.get(_tactical_color, 0))]
	col_btn.add_theme_font_override("font", UITheme.get_display_font())
	col_btn.add_theme_font_size_override("font_size", 10)
	UITheme.style_button(col_btn, c_hex.lerp(Color("#fffef9"), 0.58), c_hex.lerp(Color("#fffef9"), 0.40), c_hex, UITheme.COL_INK, 8)
	col_btn.tooltip_text = "Chọn màu (trừ Đen/Trắng) để đặt Bẫy, Rào Chắn và Tô Ô Màu"
	col_btn.pressed.connect(func() -> void:
		var pool: Array[String] = []
		for cid in GameData.COLOR_ORDER:
			var cs := String(cid)
			if GameData.is_colored_pigment(cs) and (int(run.pigments.get(cs, 0)) > 0 or GameData.CHROMATIC_COMMON.has(cs)):
				pool.append(cs)
		if pool.is_empty():
			return
		var idx := pool.find(_tactical_color)
		_tactical_color = pool[(idx + 1) % pool.size()]
		if _battlefield != null:
			_battlefield.active_tool_color = _tactical_color
		_refresh_all()
	)
	_bench_flow.add_child(col_btn)

	# 2. Four Outer Defense Tools (Replace-only, no repair!)
	var tool_defs := [
		["trap_net", "Bẫy Lưới\n-2 màu", Color("#fef08a"), "Trói cứng + kéo quái bay xuống đất. Không sửa — chỉ thay thế."],
		["trap_spike", "Bẫy Chông\n-2 màu", Color("#fed7aa"), "Sát thương diện rộng + trừ giáp bầy thú. Không sửa — chỉ thay thế."],
		["trap_oil", "Dầu Lửa\n-2 màu", Color("#fecaca"), "Làm chậm -45%, bùng cháy lan sang rừng/cỏ!"],
		["barricade", "Rào Chắn\n-2 màu", Color("#e0f2fe"), "Chặn & gom hướng thú triều. Không sửa — chỉ thay thế."],
		["hard_color", "Tô Cứng\nÔ Màu", Color("#fbcfe8"), "Khóa màu vĩnh viễn ô đất khỏi quái ăn màu."],
	]
	var cur_mode := _battlefield.active_tool_mode if _battlefield != null else ""
	for td in tool_defs:
		var tmode := String(td[0])
		var ttxt := String(td[1])
		var tcol: Color = td[2]
		var tdesc := String(td[3])
		var is_act := (cur_mode == tmode)
		var tb := Button.new()
		tb.name = "BuilderTool_" + tmode
		tb.custom_minimum_size = Vector2(82, 72)
		tb.text = ttxt
		tb.focus_mode = Control.FOCUS_NONE
		tb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tb.tooltip_text = tdesc
		tb.add_theme_font_override("font", UITheme.get_display_font())
		tb.add_theme_font_size_override("font_size", 10)
		var brd_c := Color("#ca8a04") if is_act else UITheme.COL_INK
		UITheme.style_button(tb, tcol.lightened(0.08) if is_act else tcol, tcol.lightened(0.14), tcol.darkened(0.08), brd_c, 8)
		tb.pressed.connect(func() -> void:
			_toggle_battle_tool(tmode)
			_refresh_all()
		)
		_bench_flow.add_child(tb)

	# 3. Builders status card
	var busy := 0
	for bld in run.battle.builders:
		if bool(bld.get("working", false)) or int(bld.get("target_wall_idx", -1)) >= 0 or String(bld.get("target_struct_id", "")) != "":
			busy += 1
	var b_card := PanelContainer.new()
	b_card.custom_minimum_size = Vector2(98, 72)
	b_card.add_theme_stylebox_override("panel", UITheme.make_paper_card_3d(Color("#fcf7ea"), UITheme.COL_INK, 6, 4, 8, 2))
	var bv := VBoxContainer.new()
	bv.alignment = BoxContainer.ALIGNMENT_CENTER
	b_card.add_child(bv)
	var bl := Label.new()
	bl.text = "Thợ Xây\n%d/%d bận\n(Cycle %d)" % [busy, run.battle.builders.size(), run.tax_cycle]
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bl.add_theme_font_override("font", UITheme.get_display_font())
	bl.add_theme_font_size_override("font_size", 10)
	bl.add_theme_color_override("font_color", UITheme.COL_INK)
	bv.add_child(bl)
	_bench_flow.add_child(b_card)

func _rebuild_bench_army() -> void:
	# 1. Nami Hero Card
	var n_card := PanelContainer.new()
	n_card.custom_minimum_size = Vector2(118, 72)
	n_card.add_theme_stylebox_override("panel", UITheme.make_paper_card_3d(Color("#fff1f2"), Color("#be123c"), 6, 4, 8, 2))
	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 3)
	n_card.add_child(nv)
	var n_hp := int(round(float(run.battle.nami.get("hp", 0.0))))
	var n_mhp := int(round(float(run.battle.nami.get("max_hp", 220.0))))
	var nl := Label.new()
	nl.text = "Nami Lv%d · %d/%d" % [int(run.battle.nami.get("level", 1)), n_hp, n_mhp]
	nl.add_theme_font_override("font", UITheme.get_display_font())
	nl.add_theme_font_size_override("font_size", 10)
	nl.add_theme_color_override("font_color", Color("#9f1239"))
	nv.add_child(nl)
	var n_flag := Button.new()
	n_flag.text = "Cắm Cờ Nami"
	n_flag.focus_mode = Control.FOCUS_NONE
	n_flag.custom_minimum_size = Vector2(0, 28)
	n_flag.add_theme_font_override("font", UITheme.get_display_font())
	n_flag.add_theme_font_size_override("font_size", 10)
	UITheme.style_button(n_flag, Color("#fecdd3"), Color("#fda4af"), Color("#fb7185"), UITheme.COL_INK, 6)
	n_flag.pressed.connect(func() -> void:
		if _battlefield != null:
			_battlefield.selected_nami = true
			_battlefield.selected_plot_id = ""
			_battlefield.active_tool_mode = "rally"
			_battlefield.rally_barracks_type = ""
		_refresh_all()
	)
	nv.add_child(n_flag)
	_bench_flow.add_child(n_card)

	# 2. Squad card per built Barracks type
	var any_built := false
	for bid_k in GameData.BARRACKS.keys():
		var bid := String(bid_k)
		var cap := run.battle.get_barracks_type_cap(bid)
		if cap <= 0:
			continue
		any_built = true
		var bdef: Dictionary = GameData.BARRACKS[bid]
		var alive := run.battle.get_barracks_type_count(bid)
		var avg_star := run.battle.get_barracks_type_avg_star(bid)
		var rcost: Dictionary = bdef.get("recruit_cost", {})
		var rcol := String(rcost.keys()[0]) if not rcost.is_empty() else "red"
		var rqty := int(rcost.get(rcol, 1))
		var rhex := GameData.get_color_hex(rcol)
		var can_rec := (alive < cap) and run.can_pay_cost(rcost)

		var scard := PanelContainer.new()
		scard.name = "ArmyCard_" + bid
		scard.custom_minimum_size = Vector2(158, 72)
		scard.add_theme_stylebox_override("panel", UITheme.make_paper_card_3d(Color("#fcf7ea"), rhex.darkened(0.22), 6, 4, 8, 2))
		var sv := VBoxContainer.new()
		sv.add_theme_constant_override("separation", 3)
		scard.add_child(sv)

		var top_h := HBoxContainer.new()
		top_h.add_theme_constant_override("separation", 4)
		sv.add_child(top_h)
		var title_l := Label.new()
		title_l.text = "%s (%d/%d)" % [String(bdef["name"]).split(" ")[0], alive, cap]
		title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_l.add_theme_font_override("font", UITheme.get_display_font())
		title_l.add_theme_font_size_override("font_size", 10)
		title_l.add_theme_color_override("font_color", UITheme.COL_INK)
		top_h.add_child(title_l)
		var st_l := Label.new()
		st_l.text = "★%.1f" % avg_star
		st_l.add_theme_font_size_override("font_size", 9)
		st_l.add_theme_color_override("font_color", Color("#b45309"))
		top_h.add_child(st_l)

		var btn_h := HBoxContainer.new()
		btn_h.add_theme_constant_override("separation", 4)
		sv.add_child(btn_h)

		var rec_btn := Button.new()
		rec_btn.name = "RecruitBtn_" + bid
		rec_btn.text = "+1 (%d %s)" % [rqty, String(GameData.COLORS.get(rcol, {}).get("short", rcol))]
		rec_btn.disabled = not can_rec
		rec_btn.focus_mode = Control.FOCUS_NONE
		rec_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rec_btn.custom_minimum_size = Vector2(0, 30)
		rec_btn.add_theme_font_override("font", UITheme.get_display_font())
		rec_btn.add_theme_font_size_override("font_size", 10)
		UITheme.style_button(rec_btn, rhex.lerp(Color("#fffef9"), 0.56) if can_rec else Color("#e5e2db"), rhex.lerp(Color("#fffef9"), 0.36), rhex, UITheme.COL_INK, 6)
		rec_btn.pressed.connect(func() -> void:
			if run.recruit_soldier(bid):
				_track_action("recruit_soldier", bid)
			_refresh_all()
		)
		btn_h.add_child(rec_btn)

		var flag_btn := Button.new()
		flag_btn.name = "RallyTypeBtn_" + bid
		flag_btn.text = "Cờ"
		flag_btn.tooltip_text = "Cắm cờ tập trung toàn bộ %s" % String(bdef["name"])
		flag_btn.focus_mode = Control.FOCUS_NONE
		flag_btn.custom_minimum_size = Vector2(36, 30)
		flag_btn.add_theme_font_override("font", UITheme.get_display_font())
		flag_btn.add_theme_font_size_override("font_size", 10)
		var flag_act := (_battlefield != null and _battlefield.active_tool_mode == "rally_type" and _battlefield.rally_barracks_type == bid)
		UITheme.style_button(flag_btn, Color("#86efac") if flag_act else Color("#dcfce7"), Color("#4ade80"), Color("#22c55e"), UITheme.COL_INK, 6)
		flag_btn.pressed.connect(func() -> void:
			if _battlefield != null:
				_battlefield.active_tool_mode = "rally_type"
				_battlefield.rally_barracks_type = bid
				_battlefield.selected_nami = false
			_refresh_all()
		)
		btn_h.add_child(flag_btn)
		_bench_flow.add_child(scard)

	if not any_built:
		var hint := Label.new()
		hint.text = "Chưa xây Nhà Lính nào! Mở Tab [Nhà] để xây, rồi quay lại đây mua lính bằng màu."
		hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hint.add_theme_font_size_override("font_size", 11)
		hint.add_theme_color_override("font_color", UITheme.COL_INK_SOFT)
		_bench_flow.add_child(hint)

func _rebuild_bench_zoom_card() -> void:
	if _bench_zoom_card == null:
		return
	var use_bp := (selected_blueprint_kind != "" and selected_blueprint_id != "")
	var use_legacy := (not use_bp and selected_bench_idx >= 0 and selected_bench_idx < run.bench.size())
	if (not use_bp and not use_legacy) or run.phase != "PREP":
		if _bench_zoom_tween != null and _bench_zoom_tween.is_valid():
			_bench_zoom_tween.kill()
		_bench_zoom_card.visible = false
		_last_zoom_bench_idx = -1
		return
	_clear_children(_bench_zoom_card)
	var is_t := false
	var item_id := ""
	var info: Dictionary = {}
	var eff_cost: Dictionary = {}
	var zoom_sig := -1
	if use_bp:
		is_t = (selected_blueprint_kind == "tower")
		item_id = selected_blueprint_id
		info = GameData.TOWERS.get(item_id, {}) if is_t else GameData.BARRACKS.get(item_id, {})
		if info.is_empty():
			_bench_zoom_card.visible = false
			return
		eff_cost = run._blueprint_effective_cost(info.get("cost", {}))
		zoom_sig = item_id.hash()
	else:
		var card: Dictionary = run.bench[selected_bench_idx]
		is_t = (String(card["kind"]) == "tower")
		item_id = String(card["id"])
		info = GameData.TOWERS[item_id] if is_t else GameData.BARRACKS[item_id]
		eff_cost = run._effective_build_cost(info.get("cost", {}), int(card.get("waves_waiting", 0)))
		zoom_sig = selected_bench_idx

	var c_col_id := String(info.get("color", "orange")) if is_t else String(Array(info.get("unlock_colors", ["orange"]))[0])
	var base_c := GameData.get_color_hex(c_col_id)
	var ipath := "res://assets_zine/%s/%s.png" % ["towers" if is_t else "barracks", ("t12_prism" if item_id == "t12b_mini_prism" else item_id)]

	_bench_zoom_card.add_theme_stylebox_override("panel", UITheme.make_paper_card_3d(Color("#fcf7ea"), base_c.darkened(0.20), 10, 8, 12, 5))

	var zv := VBoxContainer.new()
	zv.add_theme_constant_override("separation", 5)
	_bench_zoom_card.add_child(zv)

	# Header: Name + Close X
	var hdr_h := HBoxContainer.new()
	hdr_h.add_theme_constant_override("separation", 4)
	zv.add_child(hdr_h)

	var name_l := Label.new()
	name_l.text = String(info.get("name", item_id))
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_l.add_theme_font_override("font", UITheme.get_display_font())
	name_l.add_theme_font_size_override("font_size", 12)
	name_l.add_theme_color_override("font_color", UITheme.COL_INK)
	hdr_h.add_child(name_l)

	var close_x := Button.new()
	close_x.text = "×"
	close_x.custom_minimum_size = Vector2(22, 22)
	close_x.focus_mode = Control.FOCUS_NONE
	UITheme.style_image_button(close_x)
	close_x.add_theme_font_size_override("font_size", 15)
	close_x.pressed.connect(func() -> void:
		selected_bench_idx = -1
		selected_blueprint_kind = ""
		selected_blueprint_id = ""
		if _battlefield != null:
			_battlefield.drag_bench_idx = -1
			_battlefield.drag_blueprint_kind = ""
			_battlefield.drag_blueprint_id = ""
		_refresh_all()
	)
	hdr_h.add_child(close_x)

	# Center art frame
	var art_box := PanelContainer.new()
	art_box.add_theme_stylebox_override("panel", UITheme.make_paper_card_3d(base_c.lerp(Color("#fffef9"), 0.74), base_c.darkened(0.10), 6, 4, 8, 2))
	zv.add_child(art_box)

	var big_art := TextureRect.new()
	if ResourceLoader.exists(ipath):
		big_art.texture = load(ipath) as Texture2D
	big_art.custom_minimum_size = Vector2(72, 72)
	big_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	big_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art_box.add_child(big_art)

	# Cost row
	var cost_pairs: Array = []
	for ck in eff_cost.keys():
		cost_pairs.append([String(ck), str(int(eff_cost[ck]))])
	if not cost_pairs.is_empty():
		var cr_big := _make_cost_row(cost_pairs, 16, 11, "+")
		cr_big.alignment = BoxContainer.ALIGNMENT_CENTER
		zv.add_child(cr_big)

	# Compact stat/desc line
	var stat_txt := ""
	if is_t:
		stat_txt = "DMG %d · RNG %d · CD %.2fs" % [int(info.get("dmg", 0)), int(info.get("range", 0)), float(info.get("cd", 1.0))]
	else:
		var rcost: Dictionary = info.get("recruit_cost", {})
		var r_str := ""
		for rk in rcost.keys():
			r_str += "%d %s " % [int(rcost[rk]), String(GameData.COLORS.get(rk, {}).get("short", rk))]
		stat_txt = "Cap +%d · HP %d · Lính: %s" % [int(info.get("pop_cap_base", 4)), int(info.get("unit_hp", 0)), r_str.strip_edges()]
	var desc_s := String(info.get("desc", ""))
	if desc_s != "":
		stat_txt += "\n" + desc_s
	var stat_l := Label.new()
	stat_l.text = stat_txt
	stat_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stat_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stat_l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stat_l.add_theme_font_size_override("font_size", 9)
	stat_l.add_theme_color_override("font_color", UITheme.COL_INK_SOFT)
	zv.add_child(stat_l)

	# Hint (+ Recycle footer ONLY for legacy 1-shot bench cards)
	var can_afford := run.can_pay_cost(eff_cost)
	var hint_l := Label.new()
	hint_l.text = "Click plot to Build / Merge" if can_afford else "Not enough ink!"
	hint_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_l.add_theme_font_size_override("font_size", 9)
	hint_l.add_theme_color_override("font_color", base_c.darkened(0.28) if can_afford else UITheme.COL_RED)
	zv.add_child(hint_l)

	if use_legacy:
		var rec_b := Button.new()
		rec_b.text = "Recycle +1"
		rec_b.custom_minimum_size = Vector2(0, 28)
		rec_b.focus_mode = Control.FOCUS_NONE
		if ResourceLoader.exists("res://assets_zine/symbols/s04_black.png"):
			rec_b.icon = load("res://assets_zine/symbols/s04_black.png") as Texture2D
		rec_b.add_theme_constant_override("icon_max_width", 15)
		UITheme.style_button(rec_b, Color("#e2e8f0"), Color("#cbd5e1"), UITheme.COL_INK, UITheme.COL_INK, 8)
		var rec_idx := selected_bench_idx
		rec_b.pressed.connect(func() -> void:
			run.recycle_bench_card(rec_idx, true)
			_track_action("recycle_bench", "bench_%d" % rec_idx)
			selected_bench_idx = -1
			if _battlefield != null:
				_battlefield.drag_bench_idx = -1
			_refresh_all()
		)
		zv.add_child(rec_b)

	_bench_zoom_card.visible = true
	if zoom_sig != _last_zoom_bench_idx:
		_last_zoom_bench_idx = zoom_sig
		if _bench_zoom_tween != null and _bench_zoom_tween.is_valid():
			_bench_zoom_tween.kill()
		_bench_zoom_card.scale = Vector2(0.55, 0.55)
		_bench_zoom_card.modulate = Color(1, 1, 1, 0.0)
		_bench_zoom_card.offset_top = 40.0
		_bench_zoom_card.offset_bottom = 282.0
		_bench_zoom_tween = create_tween().set_parallel(true)
		_bench_zoom_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_bench_zoom_tween.tween_property(_bench_zoom_card, "scale", Vector2.ONE, 0.18)
		_bench_zoom_tween.tween_property(_bench_zoom_card, "modulate:a", 1.0, 0.14)
		_bench_zoom_tween.tween_property(_bench_zoom_card, "offset_top", -121.0, 0.18)
		_bench_zoom_tween.tween_property(_bench_zoom_card, "offset_bottom", 121.0, 0.18)

func _sync_recipes_button_blink(delta: float = 0.0) -> void:
	if run == null or _btn_recipes == null:
		return
	var rid := run.get_instance_id()
	if rid != _recipes_run_id:
		_recipes_run_id = rid
		_recipes_known_count = run.recipes.size()
		_recipes_alert = false
	var r_cnt := run.recipes.size()
	if r_cnt > _recipes_known_count:
		_recipes_known_count = r_cnt
		if left_tab != "mix":
			_recipes_alert = true
	elif r_cnt < _recipes_known_count:
		_recipes_known_count = r_cnt
	if left_tab == "mix":
		_recipes_alert = false
	var mixable := 0
	for i in range(r_cnt):
		if run.can_mix_recipe(i):
			mixable += 1
	var should_blink := (left_tab != "mix") and (_recipes_alert or mixable > 0)
	if should_blink:
		_recipes_blink_t += maxf(delta, 0.0)
		var pulse := 0.5 + 0.5 * sin(_recipes_blink_t * 6.5)
		if _btn_recipes_glow != null:
			_btn_recipes_glow.visible = true
			_btn_recipes_glow.modulate = Color(1.0, 1.0, 1.0, 0.35 + 0.65 * pulse)
		if _btn_recipes_badge != null:
			_btn_recipes_badge.visible = true
			_btn_recipes_badge.modulate = Color(1.0, 1.0, 1.0, 0.65 + 0.35 * pulse)
		_btn_recipes.modulate = Color(1.0, 0.96, 0.72, 1.0).lerp(Color(1.38, 1.24, 0.62, 1.0), pulse)
	else:
		_recipes_blink_t = 0.0
		if _btn_recipes_glow != null:
			_btn_recipes_glow.visible = false
		if _btn_recipes_badge != null:
			_btn_recipes_badge.visible = false
		_btn_recipes.modulate = Color(1.0, 0.96, 0.72, 1.0) if left_tab == "mix" else Color.WHITE

func _get_active_wall_idx() -> int:
	if run == null or run.battle == null or run.battle.walls.is_empty():
		return -1
	var wi := _battlefield.selected_wall_idx if _battlefield != null else mini(10, run.battle.walls.size() - 1)
	if wi < 0 or wi >= run.battle.walls.size():
		wi = mini(10, run.battle.walls.size() - 1)
	var best_wi := -1
	var best_hp := INF
	var best_ratio := INF
	for pass_idle in [true, false]:
		for idx_w in range(run.battle.walls.size()):
			var w0: Dictionary = run.battle.walls[idx_w]
			var hp0 := float(w0["hp"])
			var max0 := maxf(1.0, float(w0["max_hp"]))
			if hp0 >= max0 - 0.1:
				continue
			if pass_idle and bool(w0.get("repair_in_progress", false)):
				continue
			var r0 := hp0 / max0
			if hp0 < best_hp - 0.05 or (absf(hp0 - best_hp) <= 0.05 and r0 < best_ratio - 0.001):
				best_hp = hp0
				best_ratio = r0
				best_wi = idx_w
		if best_wi >= 0:
			break
	if best_wi >= 0:
		var cur_w: Dictionary = run.battle.walls[wi]
		var cur_hp := float(cur_w["hp"])
		var cur_max := maxf(1.0, float(cur_w["max_hp"]))
		var cur_in_prog := bool(cur_w.get("repair_in_progress", false))
		var best_in_prog := bool(run.battle.walls[best_wi].get("repair_in_progress", false))
		if cur_hp >= cur_max - 0.1 or (cur_in_prog and not best_in_prog) or cur_hp > best_hp + 0.05:
			wi = best_wi
			if _battlefield != null:
				_battlefield.selected_wall_idx = wi
	return wi

func _ensure_wall_repair_ui() -> void:
	if _wall_repair_box == null or (_wr_rep_btn != null and is_instance_valid(_wr_rep_btn)):
		return
	_clear_children(_wall_repair_box)

	_wr_rep_btn = Button.new()
	_wr_rep_btn.text = ""
	_wr_rep_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_wr_rep_btn.custom_minimum_size = Vector2(118, 52)
	_wr_rep_btn.focus_mode = Control.FOCUS_NONE
	_wr_rep_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_wr_rep_btn.pressed.connect(func() -> void:
		var wi := _get_active_wall_idx()
		if wi < 0 or wi >= run.battle.walls.size():
			return
		var wcol := String(run.battle.walls[wi].get("color", "red"))
		if run.repair_wall(wi, wcol):
			_track_action("repair_wall", "wall_%d" % wi, {"color": wcol})
			_refresh_all()
			if _battlefield != null:
				_battlefield.queue_redraw()
	)
	_wall_repair_box.add_child(_wr_rep_btn)

	var inner_v := VBoxContainer.new()
	inner_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner_v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner_v.offset_left = 6.0
	inner_v.offset_right = -6.0
	inner_v.offset_top = 5.0
	inner_v.offset_bottom = -5.0
	inner_v.alignment = BoxContainer.ALIGNMENT_CENTER
	inner_v.add_theme_constant_override("separation", 3)
	_wr_rep_btn.add_child(inner_v)

	var top_h := HBoxContainer.new()
	top_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_h.alignment = BoxContainer.ALIGNMENT_CENTER
	top_h.add_theme_constant_override("separation", 3)
	inner_v.add_child(top_h)

	if ResourceLoader.exists("res://assets_zine/ui/ui_icon_brick.png"):
		var brk := TextureRect.new()
		brk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		brk.texture = load("res://assets_zine/ui/ui_icon_brick.png") as Texture2D
		brk.custom_minimum_size = Vector2(14, 14)
		brk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		brk.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		top_h.add_child(brk)

	_wr_lbl = Label.new()
	_wr_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wr_lbl.clip_text = true
	_wr_lbl.add_theme_font_size_override("font_size", 9)
	_wr_lbl.add_theme_color_override("font_color", UITheme.COL_INK)
	top_h.add_child(_wr_lbl)

	_wr_ink_icon = TextureRect.new()
	_wr_ink_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wr_ink_icon.custom_minimum_size = Vector2(14, 14)
	_wr_ink_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_wr_ink_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top_h.add_child(_wr_ink_icon)

	_wr_cost_lbl = Label.new()
	_wr_cost_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wr_cost_lbl.add_theme_font_override("font", UITheme.get_display_font())
	_wr_cost_lbl.add_theme_font_size_override("font_size", 10)
	_wr_cost_lbl.add_theme_color_override("font_color", UITheme.COL_INK)
	top_h.add_child(_wr_cost_lbl)

	_wr_bar = ProgressBar.new()
	_wr_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wr_bar.custom_minimum_size = Vector2(104, 8)
	_wr_bar.min_value = 0.0
	_wr_bar.show_percentage = false
	var sb_bg := StyleBoxFlat.new()
	sb_bg.bg_color = Color("#b8b2a6")
	sb_bg.border_color = UITheme.COL_INK
	sb_bg.set_border_width_all(1)
	sb_bg.set_corner_radius_all(3)
	_wr_bar_fill = StyleBoxFlat.new()
	_wr_bar_fill.bg_color = Color("#e11d48").lerp(Color("#f59e0b"), 0.25)
	_wr_bar_fill.set_corner_radius_all(2)
	_wr_bar.add_theme_stylebox_override("background", sb_bg)
	_wr_bar.add_theme_stylebox_override("fill", _wr_bar_fill)
	inner_v.add_child(_wr_bar)

	_wr_rep_all_btn = Button.new()
	_wr_rep_all_btn.visible = false
	_wr_rep_all_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_wr_rep_all_btn.custom_minimum_size = Vector2(46, 52)
	_wr_rep_all_btn.focus_mode = Control.FOCUS_NONE
	_wr_rep_all_btn.text = "All"
	_wr_rep_all_btn.add_theme_font_size_override("font_size", 9)
	UITheme.style_button(_wr_rep_all_btn, Color("#dcfce7"), Color("#bbf7d0"), UITheme.COL_INK, UITheme.COL_INK, 8)
	_wr_rep_all_btn.pressed.connect(func() -> void:
		var cnt := run.repair_all_damaged()
		if cnt > 0:
			_track_action("repair_all", "all", {"count": cnt})
			_refresh_all()
			if _battlefield != null:
				_battlefield.queue_redraw()
	)
	_wall_repair_box.add_child(_wr_rep_all_btn)
	_wr_styled_col = ""

func _sync_wall_repair() -> void:
	_ensure_wall_repair_ui()
	if _wr_rep_btn == null or not is_instance_valid(_wr_rep_btn):
		return
	var wi := _get_active_wall_idx()
	if wi < 0:
		return
	var w: Dictionary = run.battle.walls[wi]
	var wall_col := String(w.get("color", "red"))
	var col_def: Dictionary = GameData.COLORS.get(wall_col, {})
	var col_name := GameData.get_color_name(wall_col)
	var col_hex := Color(String(col_def.get("hex", "#e11d48")))

	var short_nm := String(w["name"]).replace("Bastion", "Bast.").replace("Corner", "Crn.")
	_wr_lbl.text = short_nm
	_wr_bar.max_value = maxf(1.0, float(w["max_hp"]))
	_wr_bar.value = float(w["hp"])
	_wr_bar_fill.bg_color = col_hex.lerp(Color("#f59e0b"), 0.25)

	var rep_cost := run.get_wall_repair_cost(wi)
	if wall_col != _wr_styled_col:
		_wr_styled_col = wall_col
		var sym_p := _color_symbol_tex_path(wall_col)
		if _wr_ink_icon != null:
			_wr_ink_icon.texture = (load(sym_p) as Texture2D) if ResourceLoader.exists(sym_p) else null
		UITheme.style_button(
			_wr_rep_btn,
			col_hex.lerp(Color("#fffef9"), 0.78),
			col_hex.lerp(Color("#fffef9"), 0.60),
			UITheme.COL_INK,
			UITheme.COL_INK,
			9
		)

	var in_prog := bool(w.get("repair_in_progress", false))
	var can_rep := run.battle.can_repair_wall(wi) and int(run.pigments.get(wall_col, 0)) >= rep_cost
	_wr_rep_btn.text = ""
	_wr_rep_btn.icon = null
	_wr_rep_btn.disabled = not can_rep
	if in_prog:
		var rpct_i := int(round(float(w.get("repair_pct", 0.0)) * 100.0))
		if _wr_cost_lbl != null:
			_wr_cost_lbl.text = "%d%%" % rpct_i
		_wr_rep_btn.tooltip_text = "Builders repairing %s (%d%% complete) · %d Builders active" % [String(w["name"]), rpct_i, run.battle.builders.size()]
	else:
		if _wr_cost_lbl != null:
			_wr_cost_lbl.text = "-%d" % rep_cost
		if not run.battle.can_repair_wall(wi):
			_wr_rep_btn.tooltip_text = "%s (%d/%d) is at full HP or Breach-Locked (click any wall to select)" % [String(w["name"]), int(ceil(float(w["hp"]))), int(w["max_hp"])]
		elif int(run.pigments.get(wall_col, 0)) < rep_cost:
			_wr_rep_btn.tooltip_text = "Need %d %s Ink to repair %s (%d/%d)" % [rep_cost, col_name, String(w["name"]), int(ceil(float(w["hp"]))), int(w["max_hp"])]
		elif run.phase != "COMBAT":
			_wr_rep_btn.tooltip_text = "Instant Repair %s (%d/%d) to 100%% (-%d %s Ink)" % [String(w["name"]), int(ceil(float(w["hp"]))), int(w["max_hp"]), rep_cost, col_name]
		else:
			_wr_rep_btn.tooltip_text = "Dispatch Builders to repair %s (%d/%d) (-%d %s Ink)" % [String(w["name"]), int(ceil(float(w["hp"]))), int(w["max_hp"]), rep_cost, col_name]

	if _wr_rep_all_btn != null and is_instance_valid(_wr_rep_all_btn):
		var rep_sum := run.get_repair_all_summary()
		var tot_d := int(rep_sum["total_damaged"])
		var aff_d := int(rep_sum["affordable_count"])
		if run.phase != "COMBAT" and tot_d > 0:
			_wr_rep_all_btn.visible = true
			_wr_rep_all_btn.text = "All\n%d" % tot_d
			_wr_rep_all_btn.disabled = aff_d <= 0
			var parts: Array[String] = []
			var cost_map: Dictionary = rep_sum["costs"]
			for ck in cost_map.keys():
				parts.append("%d %s" % [int(cost_map[ck]), GameData.get_color_name(String(ck))])
			_wr_rep_all_btn.tooltip_text = "Repair all damaged walls & structures (%d/%d affordable · Total: %s)" % [aff_d, tot_d, ", ".join(parts)]
		else:
			_wr_rep_all_btn.visible = false

	if _insp_rep_btn != null and is_instance_valid(_insp_rep_btn) and _insp_rep_pid != "":
		var sd_i := run.battle.get_structure_data(_insp_rep_pid)
		if not sd_i.is_empty():
			var d_i: Dictionary = sd_i["data"]
			if bool(d_i.get("repair_in_progress", false)):
				var pct_i := int(round(float(d_i.get("repair_pct", 0.0)) * 100.0))
				_insp_rep_btn.text = "%d%%" % pct_i
				_insp_rep_btn.disabled = true
			elif float(d_i.get("hp", 0.0)) >= float(d_i.get("max_hp", 1.0)) - 0.1:
				_insp_rep_btn.visible = false
			else:
				var ci_i := run.get_structure_repair_cost(_insp_rep_pid)
				_insp_rep_btn.text = "Repair -%d" % int(ci_i["qty"])
				_insp_rep_btn.disabled = int(run.pigments.get(String(ci_i["color"]), 0)) < int(ci_i["qty"])

func _rebuild_wall_repair() -> void:
	_sync_wall_repair()

func _position_paint_popover() -> void:
	if _paint_popover == null or not _paint_popover.visible or _paint_anchor_btn == null or not is_instance_valid(_paint_anchor_btn):
		return
	_paint_popover.reset_size()
	var br: Rect2 = _paint_anchor_btn.get_global_rect()
	var psz: Vector2 = _paint_popover.size
	var vp: Vector2 = get_viewport_rect().size
	var px := clampf(br.get_center().x - psz.x * 0.5, 8.0, maxf(8.0, vp.x - psz.x - 16.0))
	var py := clampf(br.position.y - psz.y - 8.0, 8.0, maxf(8.0, vp.y - psz.y - 8.0))
	_paint_popover.position = Vector2(px, py)

func _rebuild_paint_popover(pid: String) -> void:
	if _paint_popover == null or _paint_popover_grid == null:
		return
	_clear_children(_paint_popover_grid)
	var shown := 0
	for cid in GameData.COLOR_ORDER:
		var qty := int(run.pigments.get(cid, 0))
		if qty > 0:
			shown += 1
			var c_id := String(cid)
			var chex := GameData.get_color_hex(c_id)
			var cb := Button.new()
			cb.text = ""
			cb.custom_minimum_size = Vector2(44, 44)
			cb.disabled = qty < 2
			cb.tooltip_text = ("%s (%d) — Paint Secondary (-2)" % [GameData.get_color_name(c_id), qty]) if qty >= 2 else ("Need 2 %s Ink to paint" % GameData.get_color_name(c_id))
			cb.focus_mode = Control.FOCUS_NONE
			UITheme.style_button(cb, chex.lerp(Color("#fffef9"), 0.72), chex.lerp(Color("#fffef9"), 0.42), chex.darkened(0.25), UITheme.COL_INK, 10)
			var icon_tr := _make_color_icon_rect(c_id, 22)
			icon_tr.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
			icon_tr.offset_left = 7.0
			icon_tr.offset_top = 5.0
			icon_tr.offset_right = 29.0
			icon_tr.offset_bottom = 27.0
			cb.add_child(icon_tr)
			var q_lbl := Label.new()
			q_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			q_lbl.text = "%d" % qty
			q_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
			q_lbl.offset_left = -22.0
			q_lbl.offset_top = -15.0
			q_lbl.offset_right = -4.0
			q_lbl.offset_bottom = -2.0
			q_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			q_lbl.add_theme_font_override("font", UITheme.get_display_font())
			q_lbl.add_theme_font_size_override("font_size", 10)
			q_lbl.add_theme_color_override("font_color", UITheme.COL_INK)
			q_lbl.add_theme_constant_override("outline_size", 3)
			q_lbl.add_theme_color_override("font_outline_color", Color("#fffef9"))
			cb.add_child(q_lbl)
			cb.pressed.connect(func() -> void:
				var ok_p := run.paint_tower_secondary(pid, c_id)
				_track_action("paint_secondary", pid, {"color": c_id, "ok": ok_p})
				_paint_mode_open = false
				_paint_popover.visible = false
				if ok_p and _battlefield != null:
					_battlefield.selected_plot_id = ""
				_refresh_all()
			)
			_paint_popover_grid.add_child(cb)
	if shown == 0:
		var none_l := Label.new()
		none_l.text = "No pigments available."
		none_l.add_theme_font_size_override("font_size", 11)
		_paint_popover_grid.add_child(none_l)
	_paint_popover.visible = true
	call_deferred("_position_paint_popover")

func _toggle_battle_tool(mode: String) -> void:
	if _battlefield == null:
		return
	_battlefield.active_tool_mode = "" if _battlefield.active_tool_mode == mode else mode
	if _battlefield.active_tool_mode != "":
		selected_bench_idx = -1
		selected_blueprint_kind = ""
		selected_blueprint_id = ""
		_battlefield.drag_bench_idx = -1
		_battlefield.drag_blueprint_kind = ""
		_battlefield.drag_blueprint_id = ""
		_battlefield.active_tool_color = _tactical_color
		_rebuild_bench_zoom_card()
	_sync_tactical_toolbar()

func _sync_tactical_toolbar() -> void:
	if _battlefield == null:
		return
	_battlefield.active_tool_color = _tactical_color
	if _tac_pause_lbl != null:
		_tac_pause_lbl.visible = paused and run.phase == "COMBAT"

func _on_tool_tile_clicked(tool_mode: String, gx: int, gy: int, wpos: Vector2) -> void:
	var ok := false
	if tool_mode in ["trap", "trap_net", "trap_spike", "trap_oil", "barricade"]:
		var tc := _tactical_color if GameData.is_colored_pigment(_tactical_color) else "red"
		ok = run.place_outer_defense(gx, gy, tool_mode, tc)
	elif tool_mode == "hard_color":
		ok = run.hard_color_plot(gx, gy, _tactical_color)
	if ok:
		_track_action("tool_" + tool_mode, "%d,%d" % [gx, gy], {"color": _tactical_color})
		_refresh_all()
	else:
		var reason := "Blocked!"
		if run.status_log.contains("Cần ") or run.status_log.contains("Need "):
			reason = "Need Ink!"
		elif run.status_log.contains("giới hạn") or run.status_log.contains("cap "):
			reason = "Cap Reached!"
		run.battle.effects.append({"kind": "dmg_num", "pos": wpos + Vector2(0.0, -18.0), "text": reason, "color": Color("#ef4444"), "timer": 0.72, "max_timer": 0.72})
	_sync_tactical_toolbar()

func _on_rally_requested(target_id: String, wpos: Vector2) -> void:
	var ok := false
	if target_id == "nami":
		ok = run.battle.set_nami_rally(wpos)
	elif target_id.begins_with("type:"):
		ok = run.battle.set_barracks_type_rally(target_id.substr(5), wpos)
	else:
		ok = run.battle.set_barracks_rally(target_id, wpos)
	if ok:
		run.status_log = "Rally flag moved on colored ground!"
		if _battlefield != null and (_battlefield.active_tool_mode == "rally" or _battlefield.active_tool_mode == "rally_type"):
			_battlefield.active_tool_mode = ""
			_battlefield.rally_barracks_type = ""
		_track_action("set_rally", target_id, {"x": int(wpos.x), "y": int(wpos.y)})
	else:
		run.status_log = "Rally flags can ONLY be placed on colored ground tiles!"
	_sync_tactical_toolbar()
	_refresh_all()

func _rebuild_coat_popover(pid: String) -> void:
	if _paint_popover == null or _paint_popover_grid == null:
		return
	var bp := run.battle.get_barracks_plot(pid)
	if bp.is_empty() or Dictionary(bp["barracks"]).is_empty():
		return
	var bd: Dictionary = bp["barracks"]
	var bid := String(bd.get("barracks_id", ""))
	var btier := String(GameData.BARRACKS.get(bid, {}).get("tier", "U"))
	var unit_cnt := run.battle.get_barracks_unit_count(pid)
	_clear_children(_paint_popover_grid)
	var shown := 0
	for cid in GameData.COLOR_ORDER:
		var qty := int(run.pigments.get(cid, 0))
		if qty <= 0 and not GameData.COMMON_COLORS.has(cid):
			continue
		shown += 1
		var c_id := String(cid)
		var cost := GameData.calc_coat_color_cost(btier, unit_cnt, c_id)
		var chex := GameData.get_color_hex(c_id)
		var cb := Button.new()
		cb.text = ""
		cb.custom_minimum_size = Vector2(46, 46)
		cb.disabled = qty < cost
		cb.tooltip_text = "Coat %s (%d units) · Cost: %d %s (have %d)" % [GameData.get_color_name(c_id), unit_cnt, cost, GameData.get_color_name(c_id), qty]
		cb.focus_mode = Control.FOCUS_NONE
		UITheme.style_button(cb, chex.lerp(Color("#fffef9"), 0.72), chex.lerp(Color("#fffef9"), 0.42), chex.darkened(0.25), UITheme.COL_INK, 10)
		var icon_tr := _make_color_icon_rect(c_id, 22)
		icon_tr.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		icon_tr.offset_left = 8.0
		icon_tr.offset_top = 4.0
		icon_tr.offset_right = 30.0
		icon_tr.offset_bottom = 26.0
		cb.add_child(icon_tr)
		var q_lbl := Label.new()
		q_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		q_lbl.text = "-%d" % cost
		q_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		q_lbl.offset_left = -26.0
		q_lbl.offset_top = -15.0
		q_lbl.offset_right = -4.0
		q_lbl.offset_bottom = -2.0
		q_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		q_lbl.add_theme_font_override("font", UITheme.get_display_font())
		q_lbl.add_theme_font_size_override("font_size", 10)
		q_lbl.add_theme_color_override("font_color", UITheme.COL_INK)
		q_lbl.add_theme_constant_override("outline_size", 3)
		q_lbl.add_theme_color_override("font_outline_color", Color("#fffef9"))
		cb.add_child(q_lbl)
		cb.pressed.connect(func() -> void:
			var ok_c := run.coat_barracks(pid, c_id)
			_track_action("coat_barracks", pid, {"color": c_id, "cost": cost, "ok": ok_c})
			_coat_mode_open = false
			_paint_popover.visible = false
			_refresh_all()
		)
		_paint_popover_grid.add_child(cb)
	if shown == 0:
		var none_l := Label.new()
		none_l.text = "No ink available."
		none_l.add_theme_font_size_override("font_size", 11)
		_paint_popover_grid.add_child(none_l)
	_paint_popover.visible = true
	call_deferred("_position_paint_popover")

func _rebuild_inspector() -> void:
	_clear_children(_inspector_row)
	_insp_rep_btn = null
	_insp_rep_pid = ""
	_rebuild_wall_repair()
	_sync_tactical_toolbar()
	_paint_anchor_btn = null
	if _battlefield != null and _battlefield.selected_nami:
		var nlbl := Label.new()
		nlbl.text = "Nami (Lv.%d · HP %d/%d)" % [int(run.battle.nami.get("level", 1)), int(ceil(float(run.battle.nami.get("hp", 0.0)))), int(run.battle.nami.get("max_hp", 220.0))]
		nlbl.add_theme_font_override("font", UITheme.get_display_font())
		nlbl.add_theme_font_size_override("font_size", 12)
		nlbl.add_theme_color_override("font_color", UITheme.COL_INK)
		_inspector_row.add_child(nlbl)
		var nr_btn := Button.new()
		nr_btn.text = "Rally"
		nr_btn.custom_minimum_size = Vector2(62, 30)
		nr_btn.tooltip_text = "Click a colored tile (or quick RMB) to set Nami's Rally Flag"
		UITheme.style_button(nr_btn, Color("#ffe4e6") if _battlefield.active_tool_mode != "rally" else Color("#fde047"), Color("#fecdd3"), UITheme.COL_INK, UITheme.COL_INK, 10)
		nr_btn.pressed.connect(func() -> void: _toggle_battle_tool("rally"))
		_inspector_row.add_child(nr_btn)
		var nclose := Button.new()
		nclose.text = "×"
		nclose.custom_minimum_size = Vector2(24, 24)
		UITheme.style_image_button(nclose)
		nclose.pressed.connect(func() -> void:
			_battlefield.selected_nami = false
			_battlefield.active_tool_mode = ""
			_refresh_all()
		)
		_inspector_row.add_child(nclose)
		if _inspector_wrap != null: _inspector_wrap.visible = true
		if _inspector_panel != null:
			_inspector_panel.visible = true
			_inspector_panel.reset_size()
		return
	var pid := _battlefield.selected_plot_id
	if pid != "":
		var tp := run.battle.get_tower_plot(pid)
		if not tp.is_empty() and not tp["tower"].is_empty():
			var tw: Dictionary = tp["tower"]
			var tid_str := String(tw["tower_id"])
			var tdef: Dictionary = GameData.TOWERS[tid_str]
			var tcol := GameData.get_color_hex(String(tw.get("primary_color", "red")))
			var tbadge := PanelContainer.new()
			tbadge.custom_minimum_size = Vector2(30, 30)
			tbadge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			tbadge.add_theme_stylebox_override("panel", UITheme.make_paper_card_3d(tcol.lerp(Color("#fffef9"), 0.72), tcol.darkened(0.2), 2, 2, 6, 1))
			var tic := TextureRect.new()
			var tpath := "res://assets_zine/towers/%s.png" % ("t12_prism" if tid_str == "t12b_mini_prism" else tid_str)
			if ResourceLoader.exists(tpath):
				tic.texture = load(tpath) as Texture2D
			tic.custom_minimum_size = Vector2(24, 24)
			tic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tbadge.add_child(tic)
			_inspector_row.add_child(tbadge)

			var lbl := Label.new()
			var t_hp_i := float(tw.get("hp", 140.0))
			var t_max_i := float(tw.get("max_hp", 140.0))
			var t_in_rep := bool(tw.get("repair_in_progress", false))
			lbl.text = "%s ★%d" % [String(tdef["name"]), int(tw["star"])]
			lbl.add_theme_font_override("font", UITheme.get_display_font())
			lbl.add_theme_font_size_override("font_size", 12)
			lbl.add_theme_color_override("font_color", UITheme.COL_INK)
			_inspector_row.add_child(lbl)

			if t_hp_i < t_max_i - 0.1 or t_in_rep:
				var thp_lbl := Label.new()
				thp_lbl.text = "(%d/%d)" % [int(ceil(t_hp_i)), int(t_max_i)]
				thp_lbl.add_theme_font_size_override("font_size", 11)
				thp_lbl.add_theme_color_override("font_color", Color("#d97706") if t_in_rep else UITheme.COL_RED)
				_inspector_row.add_child(thp_lbl)

				var t_cost := run.get_structure_repair_cost(pid)
				var t_rcol := String(t_cost["color"])
				var t_rqty := int(t_cost["qty"])
				var t_rbtn := Button.new()
				t_rbtn.custom_minimum_size = Vector2(0, 30)
				t_rbtn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				t_rbtn.add_theme_constant_override("icon_max_width", 16)
				var t_symp := _color_symbol_tex_path(t_rcol)
				if ResourceLoader.exists(t_symp):
					t_rbtn.icon = load(t_symp) as Texture2D
				var t_hex := GameData.get_color_hex(t_rcol)
				UITheme.style_button(t_rbtn, t_hex.lerp(Color("#fffef9"), 0.78), t_hex.lerp(Color("#fffef9"), 0.60), UITheme.COL_INK, UITheme.COL_INK, 11)
				if t_in_rep:
					t_rbtn.text = "%d%%" % int(round(float(tw.get("repair_pct", 0.0)) * 100.0))
					t_rbtn.disabled = true
					t_rbtn.tooltip_text = "Builders repairing this Tower"
				else:
					t_rbtn.text = "Repair -%d" % t_rqty
					t_rbtn.disabled = int(run.pigments.get(t_rcol, 0)) < t_rqty
					t_rbtn.tooltip_text = "Repair Tower (-%d %s Ink)" % [t_rqty, GameData.get_color_name(t_rcol)]
				t_rbtn.pressed.connect(func() -> void:
					if run.repair_structure(pid):
						_track_action("repair_structure", pid, {"color": t_rcol, "qty": t_rqty})
						_refresh_all()
				)
				_inspector_row.add_child(t_rbtn)
				_insp_rep_btn = t_rbtn
				_insp_rep_pid = pid

			var sec_col := String(tw.get("secondary_color", ""))
			if sec_col != "":
				var pl_l := Label.new()
				pl_l.text = "+"
				pl_l.add_theme_font_override("font", UITheme.get_display_font())
				pl_l.add_theme_font_size_override("font_size", 12)
				_inspector_row.add_child(pl_l)
				_inspector_row.add_child(_make_color_icon_rect(sec_col, 18))

			var paint_btn := Button.new()
			paint_btn.text = "Paint"
			paint_btn.tooltip_text = "Paint Secondary Color (-2 Ink)"
			paint_btn.custom_minimum_size = Vector2(76, 30)
			paint_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			paint_btn.add_theme_constant_override("icon_max_width", 18)
			if ResourceLoader.exists("res://assets_zine/symbols/s14_palette.png"):
				paint_btn.icon = load("res://assets_zine/symbols/s14_palette.png") as Texture2D
			UITheme.style_button(paint_btn, Color("#ffedd5"), Color("#fed7aa"), UITheme.COL_INK, UITheme.COL_INK, 11)
			paint_btn.pressed.connect(func() -> void:
				_coat_mode_open = false
				_paint_mode_open = not _paint_mode_open
				_refresh_all()
			)
			_inspector_row.add_child(paint_btn)
			_paint_anchor_btn = paint_btn

			var tm_t := Button.new()
			var cur_tm_t := String(tp.get("target_mode", "nearest"))
			tm_t.text = "Threat" if cur_tm_t == "threat" else "Nearest"
			tm_t.tooltip_text = "Toggle Target Priority: Nearest / Highest Threat"
			tm_t.custom_minimum_size = Vector2(64, 30)
			tm_t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			UITheme.style_button(tm_t, Color("#fde68a") if cur_tm_t == "threat" else Color("#e2e8f0"), Color("#fcd34d"), UITheme.COL_INK, UITheme.COL_INK, 10)
			tm_t.pressed.connect(func() -> void:
				var nxt_m := run.battle.toggle_target_mode(pid)
				_track_action("target_mode", pid, {"mode": nxt_m})
				_refresh_all()
			)
			_inspector_row.add_child(tm_t)

			var close_t := Button.new()
			close_t.text = "×"
			close_t.custom_minimum_size = Vector2(24, 24)
			close_t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			close_t.focus_mode = Control.FOCUS_NONE
			UITheme.style_image_button(close_t)
			close_t.add_theme_font_size_override("font_size", 16)
			close_t.add_theme_color_override("font_color", UITheme.COL_INK_SOFT)
			close_t.add_theme_color_override("font_hover_color", UITheme.COL_RED)
			close_t.pressed.connect(func() -> void:
				_paint_mode_open = false
				if _battlefield != null:
					_battlefield.selected_plot_id = ""
				_refresh_all()
			)
			_inspector_row.add_child(close_t)

			if _inspector_wrap != null:
				_inspector_wrap.visible = true
			if _inspector_panel != null:
				_inspector_panel.visible = true
				_inspector_panel.reset_size()

			if _paint_mode_open:
				_rebuild_paint_popover(pid)
			elif _paint_popover != null:
				_paint_popover.visible = false
			return

		var bp := run.battle.get_barracks_plot(pid)
		if not bp.is_empty() and not bp["barracks"].is_empty():
			if _paint_popover != null:
				_paint_popover.visible = false
			var bd: Dictionary = bp["barracks"]
			var bid_str := String(bd["barracks_id"])
			var bdef: Dictionary = GameData.BARRACKS[bid_str]
			var bbadge := PanelContainer.new()
			bbadge.custom_minimum_size = Vector2(30, 30)
			bbadge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			bbadge.add_theme_stylebox_override("panel", UITheme.make_paper_card_3d(Color("#fef3c7"), UITheme.COL_INK, 2, 2, 6, 1))
			var bic := TextureRect.new()
			var bpath := "res://assets_zine/barracks/%s.png" % bid_str
			if ResourceLoader.exists(bpath):
				bic.texture = load(bpath) as Texture2D
			bic.custom_minimum_size = Vector2(24, 24)
			bic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			bic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			bbadge.add_child(bic)
			_inspector_row.add_child(bbadge)

			var blbl := Label.new()
			var b_hp_i := float(bd.get("hp", 150.0))
			var b_max_i := float(bd.get("max_hp", 150.0))
			var b_in_rep := bool(bd.get("repair_in_progress", false))
			blbl.text = "%s ★%d · %d Skill" % [String(bdef["name"]), int(bd["star"]), bd["skills"].size()]
			blbl.add_theme_font_override("font", UITheme.get_display_font())
			blbl.add_theme_font_size_override("font_size", 12)
			blbl.add_theme_color_override("font_color", UITheme.COL_INK)
			_inspector_row.add_child(blbl)
			if b_hp_i < b_max_i - 0.1 or b_in_rep:
				var bhp_lbl := Label.new()
				bhp_lbl.text = "(%d/%d)" % [int(ceil(b_hp_i)), int(b_max_i)]
				bhp_lbl.add_theme_font_size_override("font_size", 11)
				bhp_lbl.add_theme_color_override("font_color", Color("#d97706") if b_in_rep else UITheme.COL_RED)
				_inspector_row.add_child(bhp_lbl)

				var b_cost := run.get_structure_repair_cost(pid)
				var b_rcol := String(b_cost["color"])
				var b_rqty := int(b_cost["qty"])
				var b_rbtn := Button.new()
				b_rbtn.custom_minimum_size = Vector2(0, 30)
				b_rbtn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				b_rbtn.add_theme_constant_override("icon_max_width", 16)
				var b_symp := _color_symbol_tex_path(b_rcol)
				if ResourceLoader.exists(b_symp):
					b_rbtn.icon = load(b_symp) as Texture2D
				var b_hex := GameData.get_color_hex(b_rcol)
				UITheme.style_button(b_rbtn, b_hex.lerp(Color("#fffef9"), 0.78), b_hex.lerp(Color("#fffef9"), 0.60), UITheme.COL_INK, UITheme.COL_INK, 11)
				if b_in_rep:
					b_rbtn.text = "%d%%" % int(round(float(bd.get("repair_pct", 0.0)) * 100.0))
					b_rbtn.disabled = true
					b_rbtn.tooltip_text = "Builders repairing this Barracks"
				else:
					b_rbtn.text = "Repair -%d" % b_rqty
					b_rbtn.disabled = int(run.pigments.get(b_rcol, 0)) < b_rqty
					b_rbtn.tooltip_text = "Repair Barracks (-%d %s Ink)" % [b_rqty, GameData.get_color_name(b_rcol)]
				b_rbtn.pressed.connect(func() -> void:
					if run.repair_structure(pid):
						_track_action("repair_structure", pid, {"color": b_rcol, "qty": b_rqty})
						_refresh_all()
				)
				_inspector_row.add_child(b_rbtn)
				_insp_rep_btn = b_rbtn
				_insp_rep_pid = pid
			if int(bd["star"]) < 3:
				var up_b := Button.new()
				up_b.text = "Upgrade ★"
				up_b.custom_minimum_size = Vector2(0, 30)
				UITheme.style_button(up_b, Color("#fef08a"), Color("#fde047"), UITheme.COL_INK, UITheme.COL_INK, 11)
				up_b.pressed.connect(func() -> void:
					var ok_u := run.upgrade_barracks_with_pigments(pid)
					_track_action("upgrade_barracks", pid, {"ok": ok_u})
					_refresh_all()
				)
				_inspector_row.add_child(up_b)
			if int(bd["star"]) >= 1:
				var rr_b := Button.new()
				rr_b.text = "Roll Skill"
				rr_b.custom_minimum_size = Vector2(0, 30)
				UITheme.style_button(rr_b, UITheme.COL_CARD, Color("#fef3c7"), UITheme.COL_INK, UITheme.COL_INK, 11)
				rr_b.pressed.connect(func() -> void:
					var ok_rr := run.reroll_barracks_skill(pid)
					_track_action("reroll_barracks_skill", pid, {"ok": ok_rr})
					_refresh_all()
				)
				_inspector_row.add_child(rr_b)

			var rally_b := Button.new()
			rally_b.text = "Rally"
			rally_b.tooltip_text = "Click a colored tile (or quick RMB) to set squad Rally Flag"
			rally_b.custom_minimum_size = Vector2(54, 30)
			UITheme.style_button(rally_b, Color("#dcfce7") if _battlefield.active_tool_mode != "rally" else Color("#fde047"), Color("#bbf7d0"), UITheme.COL_INK, UITheme.COL_INK, 10)
			rally_b.pressed.connect(func() -> void: _toggle_battle_tool("rally"))
			_inspector_row.add_child(rally_b)

			var tm_b := Button.new()
			var cur_tm_b := String(bp.get("target_mode", "nearest"))
			tm_b.text = "Threat" if cur_tm_b == "threat" else "Nearest"
			tm_b.tooltip_text = "Toggle Target Priority: Nearest / Highest Threat"
			tm_b.custom_minimum_size = Vector2(60, 30)
			UITheme.style_button(tm_b, Color("#fde68a") if cur_tm_b == "threat" else Color("#e2e8f0"), Color("#fcd34d"), UITheme.COL_INK, UITheme.COL_INK, 10)
			tm_b.pressed.connect(func() -> void:
				var nxt_mb := run.battle.toggle_target_mode(pid)
				_track_action("target_mode", pid, {"mode": nxt_mb})
				_refresh_all()
			)
			_inspector_row.add_child(tm_b)

			var coat_b := Button.new()
			var cur_coat := String(bd.get("coat_color", ""))
			coat_b.text = "Coat" if cur_coat == "" else GameData.get_color_name(cur_coat)
			coat_b.tooltip_text = "Coat squad in Ink for corruption immunity + buffs (cleared end of wave)"
			coat_b.custom_minimum_size = Vector2(56, 30)
			var coat_bg := GameData.get_color_hex(cur_coat).lerp(Color("#fffef9"), 0.55) if cur_coat != "" else Color("#fce7f3")
			UITheme.style_button(coat_b, coat_bg, coat_bg.lightened(0.08), UITheme.COL_INK, UITheme.COL_INK, 10)
			coat_b.pressed.connect(func() -> void:
				_paint_mode_open = false
				_coat_mode_open = not _coat_mode_open
				_refresh_all()
			)
			_inspector_row.add_child(coat_b)
			_paint_anchor_btn = coat_b

			var close_b := Button.new()
			close_b.text = "×"
			close_b.custom_minimum_size = Vector2(24, 24)
			close_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			close_b.focus_mode = Control.FOCUS_NONE
			UITheme.style_image_button(close_b)
			close_b.add_theme_font_size_override("font_size", 16)
			close_b.add_theme_color_override("font_color", UITheme.COL_INK_SOFT)
			close_b.add_theme_color_override("font_hover_color", UITheme.COL_RED)
			close_b.pressed.connect(func() -> void:
				_paint_mode_open = false
				if _battlefield != null:
					_battlefield.selected_plot_id = ""
				_refresh_all()
			)
			_inspector_row.add_child(close_b)

			if _inspector_wrap != null:
				_inspector_wrap.visible = true
			if _inspector_panel != null:
				_inspector_panel.visible = true
				_inspector_panel.reset_size()
			if _coat_mode_open:
				_rebuild_coat_popover(pid)
			elif _paint_popover != null:
				_paint_popover.visible = false
			return
	if _inspector_wrap != null:
		_inspector_wrap.visible = false
	if _inspector_panel != null:
		_inspector_panel.visible = false
	if _paint_popover != null:
		_paint_popover.visible = false

func _track_action(action_type: String, target: String, details: Dictionary = {}) -> void:
	if feedback == null:
		return
	var meta := {}
	if run != null:
		meta = {"wave": run.wave, "cycle": run.tax_cycle, "phase": run.phase}
	feedback.record_action(action_type, target, details, meta)

func _log_dev(level: String, message: String, source: String = "app") -> void:
	if feedback == null:
		return
	feedback.record_log(level, message, source)

func _collect_ui_state_meta() -> Dictionary:
	return {
		"left_tab": left_tab,
		"paused": paused,
		"speed_2x": speed_2x,
		"deck_open": _deck_open,
		"draft_visible": _draft_overlay != null and _draft_overlay.visible,
		"paint_popover_open": _paint_mode_open,
		"selected_bench_idx": selected_bench_idx,
		"selected_plot_id": _battlefield.selected_plot_id if _battlefield != null else "",
		"selected_wall_idx": _battlefield.selected_wall_idx if _battlefield != null else -1,
		"swap_mode": _swap_mode,
		"viewport_size": [int(get_viewport_rect().size.x), int(get_viewport_rect().size.y)],
	}

func _restart_run(seed_val: int = 0, log_dir: String = "res://logs", force_log: bool = false, map_preset: String = "", diff_mode: String = "") -> void:
	if _fb_open:
		_close_feedback_modal()
	if _config_open:
		_config_open = false
		if _config_overlay != null:
			_config_overlay.visible = false
	var use_map := map_preset if (map_preset != "" and BattleEngine.MAP_PRESETS.has(map_preset)) else (run.map_preset if run != null else _cfg_map)
	var use_diff := diff_mode if diff_mode != "" else (run.difficulty if run != null else _cfg_mode)
	_cfg_map = use_map
	_cfg_mode = use_diff
	if run != null:
		run.stop_logging("RESTARTED")
	run = RunState.new(seed_val, use_map, use_diff)
	left_tab = "item"
	paused = false
	speed_2x = false
	selected_bench_idx = -1
	_swap_pick_a = -1
	_swap_mode = false
	_paint_mode_open = false
	_coat_mode_open = false
	_tactical_color = "red"
	_deck_open = false
	_last_draft_sig = ""
	_recipes_alert = false
	_last_status_logged = ""
	_last_zoom_bench_idx = -1
	if _bench_zoom_card != null:
		_bench_zoom_card.visible = false
	if _paint_popover != null:
		_paint_popover.visible = false
	if _deck_dialog != null:
		_deck_dialog.visible = false
	if _spd_btn != null:
		_spd_btn.modulate = Color.WHITE
		_spd_btn.tooltip_text = "Fast Forward (1x)"
	if _pause_btn != null:
		if ResourceLoader.exists("res://assets_zine/ui/ui_icon_pause.png"):
			_pause_btn.icon = load("res://assets_zine/ui/ui_icon_pause.png") as Texture2D
		_pause_btn.modulate = Color.WHITE
		_pause_btn.tooltip_text = "Pause"
	if _battlefield != null:
		_battlefield.run_state = run
		_battlefield.selected_plot_id = ""
		var south_wi := run.battle.get_wall_idx_at_grid(BattleEngine.citadel_center_tile(), BattleEngine.CITADEL_MAX)
		_battlefield.selected_wall_idx = south_wi if south_wi >= 0 else 0
		_battlefield.selected_nami = false
		_battlefield.active_tool_mode = ""
		_battlefield._dragging_plot_id = ""
		_battlefield.drag_bench_idx = -1
		_battlefield.motion_paused = false
		_battlefield.cam_zoom = 1.0
		_battlefield.cam_center = BattleEngine.CITADEL_POS
	if _reel_board != null:
		_reel_board.swap_mode = false
		_reel_board.swap_idx_a = -1
	if feedback != null:
		feedback.clear()
	var should_log := true
	if not force_log:
		for earg in OS.get_cmdline_args():
			if String(earg) == "-s" or String(earg) == "--script" or String(earg).begins_with("--screenshot="):
				should_log = false
				break
		for arg in OS.get_cmdline_user_args():
			if arg == "--no-log" or arg.begins_with("--screenshot="):
				should_log = false
				break
	if should_log:
		run.start_logging(log_dir, "playtest")
	_log_dev("INFO", "Run restarted (seed=%d, map=%s, mode=%s)" % [run.seed_used, run.map_preset, run.difficulty], "main_ui")
	_refresh_all()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if (event.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]) and not _fb_open and not _deck_open and not _config_open:
			var fo := get_viewport().gui_get_focus_owner()
			if not ((fo is LineEdit) or (fo is TextEdit)):
				get_viewport().set_input_as_handled()
				return
		if event.keycode == KEY_SPACE and not _fb_open and not _deck_open and not _config_open:
			if run != null and (run.phase == "COMBAT" or run.phase == "PREP"):
				paused = not paused
				if _battlefield != null:
					_battlefield.motion_paused = paused
				if _pause_btn != null:
					var ip_s := "res://assets_zine/ui/ui_icon_play.png" if paused else "res://assets_zine/ui/ui_icon_pause.png"
					if ResourceLoader.exists(ip_s):
						_pause_btn.icon = load(ip_s) as Texture2D
					_pause_btn.modulate = Color("#bbf7d0") if paused else Color.WHITE
					_pause_btn.tooltip_text = "Resume (Space)" if paused else "Pause (Space)"
				if _tac_pause_lbl != null:
					_tac_pause_lbl.visible = paused and run.phase == "COMBAT"
				_track_action("toggle_pause", "space_key", {"paused": paused})
				get_viewport().set_input_as_handled()
		elif event.keycode == KEY_F9 and DevFeedbackCollector.is_dev_enabled():
			if _fb_open:
				_close_feedback_modal()
			else:
				_open_feedback_modal()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE:
			if _fb_open:
				_close_feedback_modal()
				get_viewport().set_input_as_handled()
			elif _deck_open:
				_deck_open = false
				_rebuild_deck_dialog()
				if _reel_board != null:
					_reel_board.props_visible = not _draft_overlay.visible
				get_viewport().set_input_as_handled()
			elif _paint_mode_open or _coat_mode_open:
				_paint_mode_open = false
				_coat_mode_open = false
				if _paint_popover != null:
					_paint_popover.visible = false
				get_viewport().set_input_as_handled()
			elif _battlefield != null and _battlefield.active_tool_mode != "":
				_battlefield.active_tool_mode = ""
				_sync_tactical_toolbar()
				get_viewport().set_input_as_handled()
			elif selected_bench_idx >= 0 or _swap_mode:
				selected_bench_idx = -1
				_swap_mode = false
				_swap_pick_a = -1
				if _battlefield != null:
					_battlefield.drag_bench_idx = -1
				if _reel_board != null:
					_reel_board.swap_mode = false
					_reel_board.swap_idx_a = -1
				_refresh_all()
				get_viewport().set_input_as_handled()

func _make_light_input_style(bg: Color = Color("#fffef9"), border: Color = UITheme.COL_INK) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	return sb

func _build_feedback_modal() -> void:
	_feedback_modal = PanelContainer.new()
	_feedback_modal.visible = false
	_feedback_modal.z_index = 60
	_feedback_modal.custom_minimum_size = Vector2(560, 490)
	_feedback_modal.set_anchors_preset(Control.PRESET_CENTER)
	_feedback_modal.offset_left = -280.0
	_feedback_modal.offset_right = 280.0
	_feedback_modal.offset_top = -255.0
	_feedback_modal.offset_bottom = 255.0
	_feedback_modal.add_theme_stylebox_override("panel", UITheme.make_paper_card_3d(Color("#fcf7ea"), UITheme.COL_INK, 16, 14, 14, 8))
	add_child(_feedback_modal)

	var input_normal := _make_light_input_style(Color("#fffef9"), UITheme.COL_INK)
	var input_focus := _make_light_input_style(Color("#ffffff"), UITheme.COL_BLUE)
	var placeholder_col := Color("#78716c")

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 8)
	_feedback_modal.add_child(root_v)

	var hdr_h := HBoxContainer.new()
	hdr_h.add_theme_constant_override("separation", 8)
	root_v.add_child(hdr_h)

	var hdr_lbl := Label.new()
	hdr_lbl.text = "DEV BUG REPORT & FEEDBACK"
	hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_lbl.add_theme_font_override("font", UITheme.get_display_font())
	hdr_lbl.add_theme_font_size_override("font_size", 16)
	hdr_lbl.add_theme_color_override("font_color", UITheme.COL_INK)
	hdr_h.add_child(hdr_lbl)

	var close_x := Button.new()
	close_x.text = "×"
	close_x.custom_minimum_size = Vector2(30, 28)
	close_x.focus_mode = Control.FOCUS_NONE
	UITheme.style_button(close_x, Color("#fee2e2"), Color("#fecaca"))
	close_x.pressed.connect(_close_feedback_modal)
	hdr_h.add_child(close_x)

	var sum_h := HBoxContainer.new()
	sum_h.add_theme_constant_override("separation", 10)
	root_v.add_child(sum_h)

	var prev_frame := PanelContainer.new()
	prev_frame.custom_minimum_size = Vector2(188, 108)
	prev_frame.add_theme_stylebox_override("panel", UITheme.make_paper_card_3d(Color("#e5decb"), UITheme.COL_INK, 3, 3, 6, 2))
	sum_h.add_child(prev_frame)

	_fb_preview_tex = TextureRect.new()
	_fb_preview_tex.custom_minimum_size = Vector2(180, 100)
	_fb_preview_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fb_preview_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	prev_frame.add_child(_fb_preview_tex)

	_fb_summary_lbl = Label.new()
	_fb_summary_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fb_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fb_summary_lbl.add_theme_font_size_override("font_size", 12)
	_fb_summary_lbl.add_theme_color_override("font_color", UITheme.COL_INK_SOFT)
	sum_h.add_child(_fb_summary_lbl)

	var title_lbl := Label.new()
	title_lbl.text = "Title"
	title_lbl.add_theme_font_size_override("font_size", 12)
	root_v.add_child(title_lbl)

	_fb_title_edit = LineEdit.new()
	_fb_title_edit.placeholder_text = "Short summary of the bug or feedback..."
	_fb_title_edit.add_theme_stylebox_override("normal", input_normal)
	_fb_title_edit.add_theme_stylebox_override("focus", input_focus)
	_fb_title_edit.add_theme_color_override("font_color", UITheme.COL_INK)
	_fb_title_edit.add_theme_color_override("font_placeholder_color", placeholder_col)
	_fb_title_edit.add_theme_color_override("caret_color", UITheme.COL_INK)
	root_v.add_child(_fb_title_edit)

	var meta_h := HBoxContainer.new()
	meta_h.add_theme_constant_override("separation", 10)
	root_v.add_child(meta_h)

	var cat_v := VBoxContainer.new()
	cat_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cat_v.add_theme_constant_override("separation", 2)
	meta_h.add_child(cat_v)
	var cat_l := Label.new()
	cat_l.text = "Category"
	cat_l.add_theme_font_size_override("font_size", 11)
	cat_v.add_child(cat_l)
	_fb_category_opt = OptionButton.new()
	for cat_name in ["Bug", "Usability", "Balance", "Visual", "Performance"]:
		_fb_category_opt.add_item(cat_name)
	UITheme.style_button(_fb_category_opt, Color("#fffef9"), Color("#f5efe0"), Color("#ede3cc"), UITheme.COL_INK, 6)
	cat_v.add_child(_fb_category_opt)

	var sev_v := VBoxContainer.new()
	sev_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sev_v.add_theme_constant_override("separation", 2)
	meta_h.add_child(sev_v)
	var sev_l := Label.new()
	sev_l.text = "Severity"
	sev_l.add_theme_font_size_override("font_size", 11)
	sev_v.add_child(sev_l)
	_fb_severity_opt = OptionButton.new()
	for sev_name in ["Medium", "Low", "High", "Blocker"]:
		_fb_severity_opt.add_item(sev_name)
	UITheme.style_button(_fb_severity_opt, Color("#fffef9"), Color("#f5efe0"), Color("#ede3cc"), UITheme.COL_INK, 6)
	sev_v.add_child(_fb_severity_opt)

	var exp_lbl := Label.new()
	exp_lbl.text = "Expected Behavior"
	exp_lbl.add_theme_font_size_override("font_size", 12)
	root_v.add_child(exp_lbl)

	_fb_expected_edit = LineEdit.new()
	_fb_expected_edit.placeholder_text = "What did you expect to happen?"
	_fb_expected_edit.add_theme_stylebox_override("normal", input_normal)
	_fb_expected_edit.add_theme_stylebox_override("focus", input_focus)
	_fb_expected_edit.add_theme_color_override("font_color", UITheme.COL_INK)
	_fb_expected_edit.add_theme_color_override("font_placeholder_color", placeholder_col)
	_fb_expected_edit.add_theme_color_override("caret_color", UITheme.COL_INK)
	root_v.add_child(_fb_expected_edit)

	var notes_lbl := Label.new()
	notes_lbl.text = "Actual Behavior & Notes (emails, tokens, keys, paths, IPs auto-redacted)"
	notes_lbl.add_theme_font_size_override("font_size", 12)
	root_v.add_child(notes_lbl)

	_fb_notes_edit = TextEdit.new()
	_fb_notes_edit.custom_minimum_size = Vector2(0, 96)
	_fb_notes_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_fb_notes_edit.placeholder_text = "Describe what happened and any extra context..."
	_fb_notes_edit.add_theme_stylebox_override("normal", input_normal)
	_fb_notes_edit.add_theme_stylebox_override("focus", input_focus)
	_fb_notes_edit.add_theme_color_override("font_color", UITheme.COL_INK)
	_fb_notes_edit.add_theme_color_override("font_placeholder_color", placeholder_col)
	_fb_notes_edit.add_theme_color_override("caret_color", UITheme.COL_INK)
	root_v.add_child(_fb_notes_edit)

	var btn_h := HBoxContainer.new()
	btn_h.add_theme_constant_override("separation", 8)
	root_v.add_child(btn_h)

	var submit_btn := Button.new()
	submit_btn.text = "Generate Report & Copy MD"
	submit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	submit_btn.custom_minimum_size = Vector2(0, 36)
	UITheme.style_button(submit_btn, Color("#bbf7d0"), Color("#86efac"), Color("#4ade80"), UITheme.COL_INK, 10)
	submit_btn.pressed.connect(_submit_feedback_report)
	btn_h.add_child(submit_btn)

	var cancel_btn := Button.new()
	cancel_btn.text = "Cancel"
	cancel_btn.custom_minimum_size = Vector2(90, 36)
	UITheme.style_button(cancel_btn)
	cancel_btn.pressed.connect(_close_feedback_modal)
	btn_h.add_child(cancel_btn)

	_fb_status_lbl = Label.new()
	_fb_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fb_status_lbl.add_theme_font_size_override("font_size", 11)
	_fb_status_lbl.add_theme_color_override("font_color", UITheme.COL_BLUE)
	root_v.add_child(_fb_status_lbl)

func _open_feedback_modal() -> void:
	if _feedback_modal == null:
		return
	# Capture screenshot & app state BEFORE showing the modal
	var shot: Image = null
	var vp := get_viewport()
	if DisplayServer.get_name() != "headless" and vp != null and vp.get_texture() != null:
		shot = vp.get_texture().get_image()
	_pending_feedback_shot = shot
	_pending_feedback_state = DevFeedbackCollector.capture_app_state(run, _collect_ui_state_meta())

	if _fb_preview_tex != null:
		if shot != null and not shot.is_empty():
			_fb_preview_tex.texture = ImageTexture.create_from_image(shot)
		else:
			_fb_preview_tex.texture = null

	if _fb_summary_lbl != null:
		var rinfo: Dictionary = _pending_feedback_state.get("run", {})
		_fb_summary_lbl.text = "Seed: %s\nWave %s · Cycle %s · %s\nActions captured: %d\nApp logs captured: %d\nRedaction: ACTIVE (PII/keys/paths/IPs)" % [
			str(rinfo.get("seed", 0)),
			str(rinfo.get("wave", 1)),
			str(rinfo.get("tax_cycle", 1)),
			str(rinfo.get("phase", "")),
			feedback.recent_actions.size(),
			feedback.console_logs.size(),
		]

	_paused_before_feedback = paused
	paused = true
	if _battlefield != null:
		_battlefield.motion_paused = true
	_fb_open = true
	_fb_status_lbl.text = ""
	_feedback_modal.visible = true
	_fb_title_edit.grab_focus()
	_log_dev("INFO", "Opened dev feedback modal", "feedback")

func _close_feedback_modal() -> void:
	if _feedback_modal == null:
		return
	_fb_open = false
	_feedback_modal.visible = false
	paused = _paused_before_feedback
	if _battlefield != null:
		_battlefield.motion_paused = paused

func _submit_feedback_report(report_base_dir: String = "res://bug_reports") -> Dictionary:
	if _feedback_modal == null:
		return {"ok": false, "error": "Feedback modal not initialized"}
	var cat := _fb_category_opt.get_item_text(_fb_category_opt.selected) if _fb_category_opt.selected >= 0 else "Bug"
	var sev := _fb_severity_opt.get_item_text(_fb_severity_opt.selected) if _fb_severity_opt.selected >= 0 else "Medium"
	var user_fb := {
		"title": _fb_title_edit.text.strip_edges() if _fb_title_edit.text.strip_edges() != "" else "Untitled Feedback",
		"category": cat,
		"severity": sev,
		"expected": _fb_expected_edit.text.strip_edges(),
		"notes": _fb_notes_edit.text.strip_edges(),
	}
	if _pending_feedback_state.is_empty():
		_pending_feedback_state = DevFeedbackCollector.capture_app_state(run, _collect_ui_state_meta())
	var res := feedback.save_report_bundle(report_base_dir, user_fb, _pending_feedback_state, _pending_feedback_shot)
	if bool(res.get("ok", false)):
		if DisplayServer.get_name() != "headless":
			DisplayServer.clipboard_set(String(res.get("markdown", "")))
		var saved_md := String(res.get("markdown_path", ""))
		_fb_status_lbl.text = "Saved & copied MD: %s" % saved_md
		_log_dev("INFO", "Saved dev feedback report to %s" % saved_md, "feedback")
	else:
		_fb_status_lbl.text = "Failed: %s" % String(res.get("error", "unknown error"))
		_log_dev("ERROR", "Failed to save dev feedback report: %s" % String(res.get("error", "")), "feedback")
	return res

func _build_config_overlay() -> void:
	_config_overlay = Control.new()
	_config_overlay.name = "PreGameConfigOverlay"
	_config_overlay.visible = false
	_config_overlay.z_index = 45
	_config_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_config_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_config_overlay)

	var bg := ColorRect.new()
	bg.color = Color(0.14, 0.11, 0.08, 0.56)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_config_overlay.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	_config_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(560, 440)
	var card_sb := StyleBoxFlat.new()
	card_sb.bg_color = Color("#fbf7ee")
	card_sb.border_color = UITheme.COL_INK
	card_sb.set_border_width_all(3)
	card_sb.set_corner_radius_all(14)
	card_sb.shadow_color = Color(0.12, 0.09, 0.06, 0.34)
	card_sb.shadow_size = 14
	card_sb.shadow_offset = Vector2(0, 6)
	card_sb.content_margin_left = 26
	card_sb.content_margin_right = 26
	card_sb.content_margin_top = 22
	card_sb.content_margin_bottom = 22
	card.add_theme_stylebox_override("panel", card_sb)
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)

	# Header
	var hdr_row := HBoxContainer.new()
	v.add_child(hdr_row)
	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	hdr_row.add_child(title_box)

	var title := Label.new()
	title.text = "ARI & NAMI — NEW CAMPAIGN"
	title.add_theme_font_override("font", UITheme.get_display_font())
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", UITheme.COL_INK)
	title_box.add_child(title)

	var sub := Label.new()
	sub.text = "Choose your battle mode and storybook map before defending the citadel"
	sub.add_theme_font_override("font", UITheme.get_body_font())
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", Color("#6b5e50"))
	title_box.add_child(sub)

	_cfg_close_btn = Button.new()
	_cfg_close_btn.text = "✕"
	_cfg_close_btn.custom_minimum_size = Vector2(32, 32)
	_cfg_close_btn.focus_mode = Control.FOCUS_NONE
	UITheme.style_button(_cfg_close_btn, Color("#f1ede2"), Color("#e7dfd1"), Color("#d6ccc2"), UITheme.COL_INK, 8)
	_cfg_close_btn.pressed.connect(func() -> void: _close_config_overlay())
	hdr_row.add_child(_cfg_close_btn)

	# Divider
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 2)
	sep.color = Color(0.18, 0.14, 0.11, 0.18)
	v.add_child(sep)

	# Section 1: Game Mode
	var mode_lbl := Label.new()
	mode_lbl.text = "GAME MODE"
	mode_lbl.add_theme_font_override("font", UITheme.get_display_font())
	mode_lbl.add_theme_font_size_override("font_size", 13)
	mode_lbl.add_theme_color_override("font_color", UITheme.COL_INK)
	v.add_child(mode_lbl)

	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 10)
	v.add_child(mode_row)
	_cfg_mode_btns.clear()
	var mode_defs := [
		["NORMAL", "Normal\n30 Waves · Balanced", true],
		["HARD", "Hard\n(Coming Soon)", false],
		["ENDLESS", "Endless\n(Coming Soon)", false],
	]
	for md in mode_defs:
		var m_id := String(md[0])
		var m_txt := String(md[1])
		var m_ok := bool(md[2])
		var mb := Button.new()
		mb.text = m_txt
		mb.disabled = not m_ok
		mb.focus_mode = Control.FOCUS_NONE
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.custom_minimum_size = Vector2(0, 54)
		mb.add_theme_font_override("font", UITheme.get_display_font())
		mb.add_theme_font_size_override("font_size", 12)
		if m_ok:
			mb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			mb.pressed.connect(func() -> void:
				_cfg_mode = m_id
				_refresh_config_overlay()
			)
		else:
			mb.tooltip_text = "Coming soon in a future update"
		mode_row.add_child(mb)
		_cfg_mode_btns[m_id] = mb

	# Section 2: Map Size
	var map_lbl := Label.new()
	map_lbl.text = "MAP SIZE"
	map_lbl.add_theme_font_override("font", UITheme.get_display_font())
	map_lbl.add_theme_font_size_override("font_size", 13)
	map_lbl.add_theme_color_override("font_color", UITheme.COL_INK)
	v.add_child(map_lbl)

	var map_row := HBoxContainer.new()
	map_row.add_theme_constant_override("separation", 12)
	v.add_child(map_row)
	_cfg_map_btns.clear()
	var map_defs := [
		["classic_15", "Classic 15×15\nCitadel 5×5 · 16 walls · 8 towers · 6 barracks"],
		["large_21", "Large 21×21 (New)\nCitadel 7×7 · 24 walls · 8 towers · 12 barracks"],
	]
	for mpd in map_defs:
		var mp_id := String(mpd[0])
		var mp_txt := String(mpd[1])
		var mpb := Button.new()
		mpb.text = mp_txt
		mpb.focus_mode = Control.FOCUS_NONE
		mpb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mpb.custom_minimum_size = Vector2(0, 68)
		mpb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mpb.add_theme_font_override("font", UITheme.get_display_font())
		mpb.add_theme_font_size_override("font_size", 12)
		mpb.pressed.connect(func() -> void:
			_cfg_map = mp_id
			_refresh_config_overlay()
		)
		map_row.add_child(mpb)
		_cfg_map_btns[mp_id] = mpb

	# Section 3: Optional Seed
	var seed_row := HBoxContainer.new()
	seed_row.add_theme_constant_override("separation", 8)
	v.add_child(seed_row)
	var seed_lbl := Label.new()
	seed_lbl.text = "Map Seed:"
	seed_lbl.add_theme_font_override("font", UITheme.get_display_font())
	seed_lbl.add_theme_font_size_override("font_size", 13)
	seed_lbl.add_theme_color_override("font_color", UITheme.COL_INK)
	seed_row.add_child(seed_lbl)

	_cfg_seed_edit = LineEdit.new()
	_cfg_seed_edit.placeholder_text = "Random (leave blank)"
	_cfg_seed_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cfg_seed_edit.custom_minimum_size = Vector2(0, 34)
	var le_sb := StyleBoxFlat.new()
	le_sb.bg_color = Color("#fffef9")
	le_sb.border_color = UITheme.COL_INK
	le_sb.set_border_width_all(2)
	le_sb.set_corner_radius_all(8)
	le_sb.content_margin_left = 10
	le_sb.content_margin_right = 10
	_cfg_seed_edit.add_theme_stylebox_override("normal", le_sb)
	_cfg_seed_edit.add_theme_color_override("font_color", UITheme.COL_INK)
	_cfg_seed_edit.add_theme_color_override("font_placeholder_color", Color("#8c7e6d"))
	seed_row.add_child(_cfg_seed_edit)

	var rnd_btn := Button.new()
	rnd_btn.text = "Random"
	rnd_btn.custom_minimum_size = Vector2(78, 34)
	rnd_btn.focus_mode = Control.FOCUS_NONE
	rnd_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UITheme.style_button(rnd_btn, Color("#fef3c7"), Color("#fde68a"), Color("#fcd34d"), UITheme.COL_INK, 8)
	rnd_btn.add_theme_font_override("font", UITheme.get_display_font())
	rnd_btn.add_theme_font_size_override("font_size", 12)
	rnd_btn.pressed.connect(func() -> void:
		_cfg_seed_edit.text = str(randi_range(1000, 999999))
	)
	seed_row.add_child(rnd_btn)

	# Summary line
	_cfg_summary_lbl = Label.new()
	_cfg_summary_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cfg_summary_lbl.add_theme_font_override("font", UITheme.get_body_font())
	_cfg_summary_lbl.add_theme_font_size_override("font_size", 12)
	_cfg_summary_lbl.add_theme_color_override("font_color", Color("#574c40"))
	v.add_child(_cfg_summary_lbl)

	# Primary Start Button
	var start_btn := Button.new()
	start_btn.name = "ConfigStartGameBtn"
	start_btn.text = "START GAME"
	start_btn.custom_minimum_size = Vector2(0, 48)
	start_btn.focus_mode = Control.FOCUS_NONE
	start_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UITheme.style_button(start_btn, Color("#86efac"), Color("#4ade80"), Color("#22c55e"), UITheme.COL_INK, 10)
	start_btn.add_theme_font_override("font", UITheme.get_display_font())
	start_btn.add_theme_font_size_override("font_size", 18)
	start_btn.pressed.connect(func() -> void:
		var raw_s := _cfg_seed_edit.text.strip_edges() if _cfg_seed_edit != null else ""
		var s_val := int(raw_s) if raw_s.is_valid_int() else 0
		_start_configured_run(_cfg_map, _cfg_mode, s_val)
	)
	v.add_child(start_btn)
	_refresh_config_overlay()

func _refresh_config_overlay() -> void:
	for m_id in _cfg_mode_btns.keys():
		var mb: Button = _cfg_mode_btns[m_id]
		if mb.disabled:
			UITheme.style_button(mb, Color("#ede8dc"), Color("#ede8dc"), Color("#ede8dc"), Color("#9b9185"), 10)
		elif String(m_id) == _cfg_mode:
			UITheme.style_button(mb, Color("#fef08a"), Color("#fde047"), Color("#facc15"), UITheme.COL_INK, 10)
		else:
			UITheme.style_button(mb, Color("#fffef9"), Color("#f4eee0"), Color("#ebe2ce"), UITheme.COL_INK, 10)
	for mp_id in _cfg_map_btns.keys():
		var mpb: Button = _cfg_map_btns[mp_id]
		if String(mp_id) == _cfg_map:
			UITheme.style_button(mpb, Color("#bae6fd"), Color("#7dd3fc"), Color("#38bdf8"), UITheme.COL_INK, 10)
		else:
			UITheme.style_button(mpb, Color("#fffef9"), Color("#f4eee0"), Color("#ebe2ce"), UITheme.COL_INK, 10)
	if _cfg_summary_lbl != null:
		var pcfg: Dictionary = BattleEngine.MAP_PRESETS.get(_cfg_map, BattleEngine.MAP_PRESETS["classic_15"])
		var cit_s := "7×7" if _cfg_map == "large_21" else "5×5"
		_cfg_summary_lbl.text = "%s · %s (Citadel %s — %d walls · %d towers · %d barracks)" % [
			_cfg_mode.capitalize(),
			String(pcfg["name"]),
			cit_s,
			int(pcfg["walls"]),
			int(pcfg["towers"]),
			int(pcfg["barracks"]),
		]

func _open_config_overlay(is_initial: bool = false) -> void:
	if _config_overlay == null:
		return
	if run != null:
		_cfg_map = run.map_preset
		_cfg_mode = run.difficulty
	if _cfg_close_btn != null:
		_cfg_close_btn.visible = not is_initial
	_config_open = true
	paused = true
	if _battlefield != null:
		_battlefield.motion_paused = true
	_refresh_config_overlay()
	_config_overlay.visible = true

func _close_config_overlay() -> void:
	_config_open = false
	if _config_overlay != null:
		_config_overlay.visible = false
	paused = false
	if _battlefield != null:
		_battlefield.motion_paused = false

func _start_configured_run(map_preset: String, diff_mode: String = "NORMAL", seed_val: int = 0) -> void:
	_restart_run(seed_val, "res://logs", false, map_preset, diff_mode)

func _setup_demo_battle() -> void:
	run.wave = 5
	run.pigments["red"] = 12
	run.pigments["yellow"] = 15
	run.pigments["sky_blue"] = 8
	run.pigments["orange"] = 4
	run.pigments["green"] = 3
	run.pigments["purple"] = 3
	run.discovered_colors["orange"] = true
	run.discovered_colors["green"] = true
	run.discovered_colors["purple"] = true
	run.unlocked_towers["t06_orange"] = true
	run.unlocked_towers["t07_green"] = true
	run.unlocked_towers["t08_purple"] = true
	run.unlocked_barracks["b01_infantry"] = true
	run.unlocked_barracks["b02_archery"] = true
	run.unlocked_barracks["b03_stable"] = true
	run.unlocked_barracks["b04_sanctuary"] = true
	run.battle.place_tower("P1", "t01_red", {"red": 2})
	run.battle.place_tower("P4", "t06_orange", {"orange": 2, "red": 1})
	run.battle.place_tower("P3", "t07_green", {"green": 2, "sky_blue": 1})
	run.battle.place_tower("P2", "t08_purple", {"purple": 2, "red": 1})
	# Showcase all 4 newly imported 3D barracks models!
	run.battle.place_barracks("B1", "b01_infantry", {"red": 1, "orange": 1})
	run.battle.place_barracks("B2", "b02_archery", {"sky_blue": 1, "green": 1})
	run.battle.place_barracks("B3", "b03_stable", {"yellow": 1, "red": 1})
	run.battle.place_barracks("B4", "b04_sanctuary", {"white": 1, "sky_blue": 1})
	run.battle.recruit_soldier_from_barracks("b01_infantry")
	run.battle.recruit_soldier_from_barracks("b01_infantry")
	run.battle.recruit_soldier_from_barracks("b02_archery")
	run.battle.recruit_soldier_from_barracks("b03_stable")
	run.battle.recruit_soldier_from_barracks("b04_sanctuary")
	var c_t := BattleEngine.citadel_center_tile()
	run.battle.place_outer_trap(c_t, BattleEngine.CITADEL_MAX + 2, "yellow", "trap_net")
	run.battle.place_outer_trap(c_t - 1, BattleEngine.CITADEL_MAX + 2, "red", "trap_spike")
	run.battle.place_outer_trap(c_t + 1, BattleEngine.CITADEL_MAX + 2, "orange", "trap_oil")
	run.battle.place_outer_barricade(c_t + 2, BattleEngine.CITADEL_MAX + 2, "sky_blue")
	run.add_card_to_bench("tower", "t06_orange")
	run.add_card_to_bench("barracks", "b03_stable")
	run.relics = ["r01", "r02", "r03", "r04", "r05", "r06", "r07", "r08", "r09", "r10", "r11", "r12"]
	run.start_wave()
	var fire_count := 0
	for row in run.battle.grid_tiles:
		for t in row:
			if String(t["terrain"]) == "FOREST" and fire_count < 2:
				run.battle.burning_tiles["%d,%d" % [int(t["gx"]), int(t["gy"])]] = 5.5 - float(fire_count) * 1.3
				fire_count += 1
	for _i in range(95):
		run.step(0.1)
	# Showcase 4-stage wall damage (stage 1 medium cracks, stage 2 heavy cracks + smoke, full-height scaffolding repair!)
	if run.battle.walls.size() >= 12:
		var c_d := BattleEngine.citadel_center_tile()
		var wi_dmg1 := run.battle.get_wall_idx_at_grid(BattleEngine.CITADEL_MAX, c_d + 1)
		if wi_dmg1 >= 0:
			run.battle.walls[wi_dmg1]["hp"] = float(run.battle.walls[wi_dmg1]["max_hp"]) * 0.50
		var wi_dmg2 := run.battle.get_wall_idx_at_grid(c_d - 1, BattleEngine.CITADEL_MAX)
		if wi_dmg2 >= 0:
			run.battle.walls[wi_dmg2]["hp"] = float(run.battle.walls[wi_dmg2]["max_hp"]) * 0.20
		var wi_rep := run.battle.get_wall_idx_at_grid(BattleEngine.CITADEL_MAX, c_d - 1)
		if wi_rep >= 0:
			run.battle.walls[wi_rep]["hp"] = float(run.battle.walls[wi_rep]["max_hp"]) * 0.55
			run.battle.walls[wi_rep]["repair_in_progress"] = true
			run.battle.walls[wi_rep]["repair_pct"] = 0.55
	# Drop gate portcullises closed for visual verification
	for gk in run.battle.gate_open_amount.keys():
		run.battle.gate_open_amount[gk] = 0.0

func _setup_demo_spin() -> void:
	_setup_demo_battle()
	run.phase = "PREP"
	run.battle.wave_active = false
	run.recipes.append({"out_color": "orange", "inputs": {"red": 2, "yellow": 2}, "out_qty": 3, "rate": 0.90, "tier": "U"})
	run.do_spin()
