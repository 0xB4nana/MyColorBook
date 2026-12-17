extends RefCounted

# Cutouts are registered at the feet, not the center of the image. The brush,
# scarf and wings can travel across a frame without moving the character's feet.
const SISTERS := preload("res://assets_zine/units/sisters_motion.png")
const INK := preload("res://assets_zine/units/ink_motion.png")
const FABLE := preload("res://assets_zine/units/fable_motion.png")
const FRAMES := {
	"ari": [SISTERS, 0, 0.0047],
	"nami": [SISTERS, 2, 0.0047],
	"e02_frog": [INK, 0, 0.0041],
	"e03_bird": [INK, 1, 0.0040],
	"e05_hippo": [INK, 2, 0.0053],
	"e06_thief": [INK, 3, 0.0044],
	"e01_bug": [FABLE, 0, 0.0034],
	"e04_cat_mage": [FABLE, 1, 0.0042],
	"boss_ink_tyrant": [FABLE, 2, 0.0064],
}
const ARI_FEET := [158, 463, 774, 1080, 152, 449, 746, 1060]
const BRUSH_TIPS := [
	Vector2(250, 49), Vector2(553, 47), Vector2(867, 51), Vector2(1174, 53),
	Vector2(48, 447), Vector2(539, 351), Vector2(914, 472), Vector2(1202, 590),
]

static func _frame(sp: Sprite3D, kind: String, pose: int, anchor: Vector2) -> void:
	var spec: Array = FRAMES[kind]
	var atlas: Texture2D = spec[0]
	var side := atlas.get_width() / 4.0
	var col := pose % 4
	var row := int(spec[1]) + (pose >> 2)
	# The frog's feet extend slightly beyond the nominal first row.
	var y0 := 336.0 if atlas == INK and row == 1 else roundf(row * side)
	var y1 := 336.0 if atlas == INK and row == 0 else roundf((row + 1) * side)
	var x0 := roundf(col * side)
	var x1 := roundf((col + 1) * side)
	sp.texture = atlas
	sp.region_enabled = true
	sp.region_rect = Rect2(x0, y0, x1 - x0, y1 - y0)
	sp.pixel_size = spec[2]
	var center := sp.region_rect.get_center()
	sp.offset = Vector2((center.x - anchor.x) * (-1.0 if sp.flip_h else 1.0), anchor.y - center.y)

static func ari(sp: Sprite3D, state: Dictionary, clock: float) -> Vector2:
	var remaining := clampf(float(state.attack_anim) / 0.28, 0.0, 1.0)
	var pose := int(clock * 3.0) % 4
	if remaining > 0.0:
		pose = 4 + mini(3, int((1.0 - remaining) * 4.0))
	var foot := Vector2(ARI_FEET[pose], 302 if pose < 4 else 608)
	_frame(sp, "ari", pose, foot)
	var tip: Vector2 = BRUSH_TIPS[pose] - foot
	if sp.flip_h:
		tip.x *= -1.0
	return tip * sp.pixel_size

# Return vertical travel in world units. Simulation positions are read-only.
static func actor(sp: Sprite3D, kind: String, obj: Dictionary, moving: bool, clock: float) -> float:
	var attack := clampf(float(obj.get("attack_anim", 0.0)) / (0.26 if kind == "nami" else 0.24), 0.0, 1.0)
	var phase := float(obj.walk_phase)
	var stride := absf(sin(phase)) if moving else 0.0
	var pose := (1 if sin(phase) > 0.0 else 2) if moving else 0
	var lift := 0.0
	var anchor := Vector2(157, 280)
	var col_pitch := 313.5
	var frozen := float(obj.get("freeze_timer", 0.0)) > 0.0 or float(obj.get("stun_timer", 0.0)) > 0.0
	if frozen:
		attack = 0.0
		moving = false
		stride = 0.0
		pose = 0
	match kind:
		"nami":
			pose = int(phase * 2.0 / PI) % 4 if moving else 4
			if attack > 0.0:
				pose = 5 if attack > 0.78 else (6 if attack > 0.32 else 7)
			elif float(obj.hit_flash) > 0.0:
				pose = 5
			lift = stride * 0.09 if pose < 4 else 0.0
			anchor = Vector2(156 if pose != 6 else 136, 906 if pose < 4 else 1215)
		"e02_frog":
			var leap := fposmod(phase, TAU) / TAU
			if moving:
				pose = 1 if leap < 0.18 or leap > 0.82 else 2
				var airtime := clampf((leap - 0.18) / 0.64, 0.0, 1.0)
				lift = 0.14 * sin(PI * airtime)
			if attack > 0.0:
				pose = 3
			anchor.y = 309
		"e03_bird":
			var wing := clock * 10.0 + float(obj.uid)
			pose = 3 if attack > 0.0 else (0 if frozen else [0, 1, 0, 2][int(wing) % 4])
			lift = 0.72 if frozen else 0.72 + 0.10 * sin(wing * 0.5) - 0.35 * sin(attack * PI)
			anchor.y = [478, 490, 473, 498][pose]
		"e05_hippo":
			if attack > 0.0:
				pose = 3
			elif stride < 0.47:
				pose = 0
			lift = stride * 0.045
			anchor.y = 902
		"e06_thief":
			var carrying := not String(obj.stolen_color).is_empty()
			var step := sin(clock * (21.0 if carrying else 12.0)) if moving else 0.0
			pose = (2 if carrying else 0) + int(step > 0.0)
			lift = absf(step) * 0.10
			anchor.y = 1206
		"e01_bug":
			col_pitch = 362
			pose = 3 if attack > 0.0 else (int(phase * 2.6) % 3 if moving else 0)
			anchor = Vector2([216, 187, 184, 161][pose], 306)
			lift = absf(sin(phase * 2.6)) * 0.055 if moving else 0.0
		"e04_cat_mage":
			col_pitch = 362
			pose = 3 if attack > 0.0 else (0 if frozen else [0, 0, 1, 2, 1, 0][int(clock * 4.0 + float(obj.uid)) % 6])
			anchor = Vector2([212, 190, 175, 151][pose], 665)
			lift = stride * 0.06
		"boss_ink_tyrant":
			col_pitch = 362
			if attack > 0.0:
				pose = 3
			anchor = Vector2(183, 1024)
			lift = stride * 0.07
	anchor.x += roundf((pose % 4) * col_pitch)
	_frame(sp, kind, pose, anchor)
	if kind == "boss_ink_tyrant" and obj.kind == "mini_boss":
		sp.pixel_size *= 0.78
	return lift
