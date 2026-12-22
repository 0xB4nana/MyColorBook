class_name UITheme
extends RefCounted

const COL_DESK := Color("#b88452")
const COL_BOOK_COVER := Color("#5b7a8c")
const COL_PAPER := Color("#faf3e1")
const COL_PAPER_DEEP := Color("#efe4cc")
const COL_CARD := Color("#fcf7ea")
const COL_INK := Color("#26211e")
const COL_INK_SOFT := Color("#57534e")
const COL_BEVEL := Color("#d8cfc0")
const COL_SHADOW := Color(0.11, 0.09, 0.07, 0.24)
const COL_GOLD := Color("#eab308")
const COL_RED := Color("#e11d48")
const COL_BLUE := Color("#0284c7")
const COL_GREEN := Color("#16a34a")
const COL_ORANGE := Color("#f97316")
const COL_PURPLE := Color("#9333ea")

static var _body_font: Font = null
static var _display_font: Font = null
static var _fonts_loaded: bool = false
static var _icon_rules: Array = []

static func _ensure_icon_rules() -> void:
	if not _icon_rules.is_empty():
		return
	var specs: Array = [
		["\\bBuild Plans?\\b", "res://assets_zine/symbols/sym_tower_c.png"],
		["\\bPaint Chests?\\b", "res://assets_zine/symbols/s43_paint_chest.png"],
		["\\bPaint Keys?\\b|\\bKey\\b", "res://assets_zine/symbols/s15_key.png"],
		["\\bPaint Buckets?\\b|\\bBuckets?\\b", "res://assets_zine/symbols/s24_bucket.png"],
		["\\bPaint Rollers?\\b", "res://assets_zine/symbols/s28_roller.png"],
		["\\bLockbox(?:es)?\\b", "res://assets_zine/symbols/s16_lockbox.png"],
		["\\bSatchels?\\b", "res://assets_zine/symbols/s23_satchel.png"],
		["\\bPainters?\\b", "res://assets_zine/symbols/s13_painter.png"],
		["\\bPalettes?\\b", "res://assets_zine/symbols/s14_palette.png"],
		["\\bBuilders?\\b", "res://assets_zine/symbols/s37_builder.png"],
		["\\bResearchers?\\b", "res://assets_zine/symbols/s38_researcher.png"],
		["\\bBlueprints?\\b", "res://assets_zine/symbols/s39_blueprint.png"],
		["\\bCrayon Box\\b|\\bCrayon\\b", "res://assets_zine/symbols/s21_crayon_box.png"],
		["\\bDesk Lamp\\b", "res://assets_zine/symbols/s22_lamp.png"],
		["\\bInk Pouch(?:es)?\\b|\\bPouch\\b", "res://assets_zine/symbols/s25_pouch.png"],
		["\\bColor Soap\\b|\\bSoap\\b", "res://assets_zine/symbols/s26_soap.png"],
		["\\bErasers?\\b", "res://assets_zine/symbols/s27_eraser.png"],
		["\\bGoldfish\\b", "res://assets_zine/symbols/s30_goldfish.png"],
		["\\bMilk Bottle\\b|\\bMilk\\b", "res://assets_zine/symbols/s31_milk.png"],
		["\\bInk Bee\\b|\\bBee\\b", "res://assets_zine/symbols/s32_bee.png"],
		["\\bTeal Oyster\\b|\\bOyster\\b", "res://assets_zine/symbols/s33_oyster.png"],
		["\\bColor Wand\\b|\\bWand\\b", "res://assets_zine/symbols/s35_wand.png"],
		["\\bCrystal Prism\\b|\\bPrism Spire\\b|\\bPrism\\b", "res://assets_zine/symbols/s36_crystal_prism.png"],
		["\\bInk Cat\\b|\\bCat\\b", "res://assets_zine/symbols/s42_cat.png"],
		["\\bInk Seeds?\\b|\\bSeeds?\\b", "res://assets_zine/symbols/s20_seed.png"],
		["\\bColor Flowers?\\b|\\bFlowers?\\b", "res://assets_zine/symbols/tok_flower.png"],
		["\\bInk Bubbles?\\b|\\bBubbles?\\b", "res://assets_zine/symbols/tok_bubble.png"],
		["\\bSketchbook\\b", "res://assets_zine/symbols/s19_sketchbook.png"],
		["\\bArchery\\b", "res://assets_zine/barracks/b02_archery.png"],
		["\\bCavalry\\b", "res://assets_zine/barracks/b03_stable.png"],
		["\\bNami\\b", "res://assets_zine/units/nami.png"],
		["\\bAri\\b", "res://assets_zine/units/ari.png"],
		["\\bThieves\\b|\\bThief\\b", "res://assets_zine/units/e06_thief.png"],
		["\\bSky Blue\\b|\\bBlue\\b", "res://assets_zine/symbols/s03_sky_blue.png"],
		["\\bRed\\b", "res://assets_zine/symbols/s01_red.png"],
		["\\bYellow\\b|\\bYel\\b", "res://assets_zine/symbols/s02_yellow.png"],
		["\\bBlack\\b|\\bBlk\\b", "res://assets_zine/symbols/s04_black.png"],
		["\\bWhite\\b|\\bWht\\b", "res://assets_zine/symbols/s05_white.png"],
		["\\bOrange\\b|\\bOrg\\b", "res://assets_zine/ui/ink_orange.png"],
		["\\bGreen\\b|\\bGrn\\b", "res://assets_zine/ui/ink_green.png"],
		["\\bPurple\\b|\\bPrp\\b", "res://assets_zine/ui/ink_purple.png"],
		["\\bBrown\\b", "res://assets_zine/ui/ink_brown.png"],
		["\\bTurquoise\\b|\\bTeal\\b|\\bTrq\\b", "res://assets_zine/ui/ink_turquoise.png"],
		["\\bMagenta\\b", "res://assets_zine/ui/ink_magenta.png"],
	]
	for sp in specs:
		var pat := String(sp[0])
		var path := String(sp[1])
		if not ResourceLoader.exists(path):
			continue
		var rx := RegEx.new()
		if rx.compile("(?i)" + pat) == OK:
			_icon_rules.append({"rx": rx, "path": path})

static func iconize_bbcode(raw: String, icon_px: int = 16) -> String:
	_ensure_icon_rules()
	var s := raw.replace("[", "[lb]").replace("]", "[rb]")
	var tokens: Array[String] = []
	for rule in _icon_rules:
		var rx: RegEx = rule["rx"]
		var path := String(rule["path"])
		var matches := rx.search_all(s)
		if matches.is_empty():
			continue
		for mi in range(matches.size() - 1, -1, -1):
			var m: RegExMatch = matches[mi]
			var tok_idx := tokens.size()
			tokens.append("[img=%dx%d]%s[/img]" % [icon_px, icon_px, path])
			s = s.substr(0, m.get_start()) + ("@@IC_%d@@" % tok_idx) + s.substr(m.get_end())
	for ti in range(tokens.size()):
		s = s.replace("@@IC_%d@@" % ti, tokens[ti])
	return s

static func _ensure_fonts() -> void:
	if _fonts_loaded:
		return
	_fonts_loaded = true
	var bp := "res://assets_zine/fonts/zine_body.ttf"
	var dp := "res://assets_zine/fonts/zine_display.ttf"
	_body_font = load(bp) if ResourceLoader.exists(bp) else ThemeDB.fallback_font
	_display_font = load(dp) if ResourceLoader.exists(dp) else _body_font

static func get_body_font() -> Font:
	_ensure_fonts()
	return _body_font if _body_font != null else ThemeDB.fallback_font

static func get_display_font() -> Font:
	_ensure_fonts()
	return _display_font if _display_font != null else get_body_font()

static func get_rarity_color(rarity: String) -> Color:
	match rarity:
		"U": return Color("#16a34a")
		"R": return Color("#0284c7")
		"RAINBOW": return Color("#db2777")
		_: return Color("#57534e")

static func make_transparent_panel(pad_h: int = 4, pad_v: int = 4) -> StyleBoxEmpty:
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb

static func make_paper_card_3d(bg: Color = COL_CARD, border: Color = COL_INK, pad_h: int = 8, pad_v: int = 6, radius: int = 7, shadow_sz: int = 4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 4
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	sb.shadow_color = COL_SHADOW
	sb.shadow_size = shadow_sz
	sb.shadow_offset = Vector2(2, 3)
	return sb

static func make_inset_paper(bg: Color = COL_PAPER_DEEP, border: Color = COL_INK, pad_h: int = 6, pad_v: int = 5) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 2
	sb.border_width_top = 3
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb

static func style_button(btn: Button, bg: Color = COL_CARD, hover_bg: Color = Color("#fef3c7"), border: Color = COL_INK, text_col: Color = COL_INK, font_sz: int = 12) -> void:
	btn.add_theme_stylebox_override("normal", make_paper_card_3d(bg, border, 10, 5, 6, 3))
	btn.add_theme_stylebox_override("hover", make_paper_card_3d(hover_bg, border, 10, 5, 6, 4))
	var pressed := make_inset_paper(bg.darkened(0.08), border, 10, 6)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", make_paper_card_3d(hover_bg, border, 10, 5, 6, 4))
	btn.add_theme_stylebox_override("disabled", make_inset_paper(Color("#e7e2d8"), Color("#a8a29e"), 10, 5))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color("#78716c"))
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_font_override("font", get_body_font())

static func style_bookmark_tab(btn: Button, accent: Color, active: bool) -> void:
	var bg := accent.lerp(COL_CARD, 0.58) if active else Color("#ece6d9")
	var border := COL_INK
	var sb := make_paper_card_3d(bg, border, 6, 4, 5, 4 if active else 2)
	if active:
		sb.border_width_top = 3
		sb.border_color = border
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", make_paper_card_3d(accent.lerp(COL_CARD, 0.48), border, 6, 4, 5, 4))
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_stylebox_override("focus", sb)
	btn.add_theme_color_override("font_color", COL_INK)
	btn.add_theme_color_override("font_hover_color", COL_INK)

static func style_side_tab(btn: Button, accent: Color, active: bool) -> void:
	style_sticky_note_tab(btn, accent, active)

static func style_image_button(btn: Button) -> void:
	var emp := StyleBoxEmpty.new()
	btn.add_theme_stylebox_override("normal", emp)
	btn.add_theme_stylebox_override("hover", emp)
	btn.add_theme_stylebox_override("pressed", emp)
	btn.add_theme_stylebox_override("focus", emp)
	btn.add_theme_stylebox_override("disabled", emp)
	btn.flat = true

static func style_sticky_note_tab(btn: Button, accent: Color, active: bool) -> void:
	var bg := accent.lerp(Color("#fffef9"), 0.34) if active else accent.lerp(Color("#f4efe4"), 0.68)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = COL_INK
	sb.border_width_left = 3 if active else 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.border_width_right = 2
	sb.corner_radius_top_left = 9
	sb.corner_radius_bottom_left = 9
	sb.corner_radius_top_right = 0
	sb.corner_radius_bottom_right = 0
	sb.shadow_color = Color(0.10, 0.08, 0.06, 0.28 if active else 0.16)
	sb.shadow_size = 3 if active else 2
	sb.shadow_offset = Vector2(-2, 2)
	sb.content_margin_left = 5
	sb.content_margin_right = 4
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	btn.add_theme_stylebox_override("normal", sb)
	var hsb := sb.duplicate() as StyleBoxFlat
	hsb.bg_color = accent.lerp(Color("#fffef9"), 0.22)
	btn.add_theme_stylebox_override("hover", hsb)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_stylebox_override("focus", sb)
	btn.add_theme_color_override("font_color", COL_INK)
	btn.add_theme_color_override("font_hover_color", COL_INK)
	btn.add_theme_font_size_override("font_size", 11)
	btn.add_theme_font_override("font", get_body_font())

static func style_folder_tab(btn: Button, accent: Color, active: bool) -> void:
	var bg := accent.lerp(Color("#faf6ec"), 0.72) if active else Color("#e8e1d2")
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = COL_INK
	sb.border_width_left = 2
	sb.border_width_top = 3 if active else 2
	sb.border_width_right = 2
	sb.border_width_bottom = 0 if active else 2
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 0
	sb.corner_radius_bottom_right = 0
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 2 if active else 2
	sb.content_margin_bottom = 3 if active else 2
	btn.add_theme_stylebox_override("normal", sb)
	var hsb := sb.duplicate() as StyleBoxFlat
	hsb.bg_color = accent.lerp(Color("#faf6ec"), 0.56)
	btn.add_theme_stylebox_override("hover", hsb)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_stylebox_override("focus", sb)
	btn.add_theme_color_override("font_color", COL_INK)
	btn.add_theme_color_override("font_hover_color", COL_INK)

static func make_folder_body_card() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#faf6ec")
	sb.border_color = COL_INK
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 4
	sb.corner_radius_top_left = 0
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	sb.shadow_color = COL_SHADOW
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(2, 3)
	return sb

static func make_tooltip_card() -> StyleBoxFlat:
	return make_paper_card_3d(Color("#fffef9"), COL_INK, 10, 8, 7, 6)

static func build_theme() -> Theme:
	var t := Theme.new()
	var bf := get_body_font()
	t.default_font = bf
	t.default_font_size = 12
	t.set_font("font", "Label", bf)
	t.set_font("font", "Button", bf)
	t.set_font("font", "RichTextLabel", bf)
	t.set_color("font_color", "Label", COL_INK)
	t.set_color("font_color", "RichTextLabel", COL_INK)
	t.set_font_size("font_size", "Label", 12)
	t.set_stylebox("panel", "PanelContainer", make_paper_card_3d(COL_PAPER, COL_INK, 8, 6, 8, 4))
	var tip_sb := StyleBoxFlat.new()
	tip_sb.bg_color = Color("#fcf7ea")
	tip_sb.border_color = COL_INK
	tip_sb.set_border_width_all(2)
	tip_sb.set_corner_radius_all(6)
	tip_sb.content_margin_left = 8
	tip_sb.content_margin_right = 8
	tip_sb.content_margin_top = 4
	tip_sb.content_margin_bottom = 4
	tip_sb.shadow_color = COL_SHADOW
	tip_sb.shadow_size = 3
	tip_sb.shadow_offset = Vector2(2, 2)
	t.set_stylebox("panel", "TooltipPanel", tip_sb)
	t.set_color("font_color", "TooltipLabel", COL_INK)
	t.set_color("font_outline_color", "TooltipLabel", Color(0, 0, 0, 0))
	t.set_font("font", "TooltipLabel", bf)
	t.set_font_size("font_size", "TooltipLabel", 11)

	# Storybook Parchment & Wood ScrollBars (VScrollBar & HScrollBar)
	var empty_arrow := PlaceholderTexture2D.new()
	empty_arrow.size = Vector2(0, 0)

	var v_track := StyleBoxFlat.new()
	v_track.bg_color = Color("#e6dac1")
	v_track.border_color = Color("#a69072")
	v_track.set_border_width_all(1)
	v_track.set_corner_radius_all(5)
	v_track.content_margin_left = 4
	v_track.content_margin_right = 4
	v_track.content_margin_top = 2
	v_track.content_margin_bottom = 2

	var h_track := StyleBoxFlat.new()
	h_track.bg_color = Color("#e6dac1")
	h_track.border_color = Color("#a69072")
	h_track.set_border_width_all(1)
	h_track.set_corner_radius_all(5)
	h_track.content_margin_left = 2
	h_track.content_margin_right = 2
	h_track.content_margin_top = 4
	h_track.content_margin_bottom = 4

	var sb_grab := StyleBoxFlat.new()
	sb_grab.bg_color = Color("#c0955c")
	sb_grab.border_color = COL_INK
	sb_grab.set_border_width_all(1)
	sb_grab.set_corner_radius_all(5)

	var sb_grab_hi := sb_grab.duplicate() as StyleBoxFlat
	sb_grab_hi.bg_color = Color("#d8ac6e")

	var sb_grab_pr := sb_grab.duplicate() as StyleBoxFlat
	sb_grab_pr.bg_color = Color("#9b703d")

	for sb_type in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", sb_type, v_track if sb_type == "VScrollBar" else h_track)
		t.set_stylebox("scroll_focus", sb_type, v_track if sb_type == "VScrollBar" else h_track)
		t.set_stylebox("grabber", sb_type, sb_grab)
		t.set_stylebox("grabber_highlight", sb_type, sb_grab_hi)
		t.set_stylebox("grabber_pressed", sb_type, sb_grab_pr)
		for icon_k in ["increment", "increment_highlight", "increment_pressed", "decrement", "decrement_highlight", "decrement_pressed"]:
			t.set_icon(icon_k, sb_type, empty_arrow)

	return t
