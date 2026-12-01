class_name Art
extends RefCounted
## Art layer of the active theme (kit design 16.8): theme table, settings, textures and the depth, badge and button
## helpers. Static only; same names as the later kit version so the code can move by renaming.

const THEMES := { # first key is the default
	"delft_blue": {"name": {"nl": "Delfts blauw", "en": "Delft blue"},
		"colors": {
			"bg_top": Color("7A5230"), "bg_bottom": Color("553519"), "plank": Color("3E2610"), "grain": Color("9A6E42"),
			"linen": Color("EEE7D9"), "stitch": Color("B9AE96"),
			"board": Color("B7AE9C"), "frame": Color("A87842"), "frame_top": Color("C39459"),
			"frame_bottom": Color("8A5E30"), "facet_light": Color("E0B983"), "facet_dark": Color("5E3D1C"),
			"shadow": Color(0, 0, 0, 0.28), "shadow_deep": Color(0, 0, 0, 0.45),
			"side": Color("8C9DB5"), "side_hot": Color("C9783A"), "glow": Color("F08A2E"),
			"gloss": Color(1, 1, 1, 0.7), "glaze": Color("F4F7FA"), "edge": Color("AEBBCB"), "mark": Color("1F4E9E"),
			"outline": Color("4A5A74"), "text": Color("F6EBD6"), "dim": Color("E8D3AE"), "accent": Color("F08A2E"),
			"button": Color("F7F9FC"), "button_pressed": Color("1F4E9E"), "button_text": Color("1B3A6B"),
			"button_pressed_text": Color("FFFFFF"), "button_edge": Color("1F4E9E"),
			"badge": Color("1F4E9E"), "badge_text": Color("FFFFFF"), "panel": Color("EEE7D9"), "boot": Color("7A5230")},
		"assets": ["piece_tile_2", "piece_tile_3", "piece_tile_4", "piece_tile_2_hot", "piece_tile_3_hot",
			"piece_tile_4_hot", "deco_cup"]},
}
const LIFT := WhiteArt.LIFT ## in cells

static var theme := "" ## active theme id; "" until init
static var numbers := false ## numbers option
static var motion := true ## ambient animation option
static var still := false ## true under --shot: no ambient animation
static var _cache := {}


## Settings file (unless debug.shot), then --theme, --numbers and --no-motion.
static func init(debug: Dictionary) -> void:
	still = debug.has("shot")
	var s := WhiteSettings.defaults(ids()) if still else WhiteSettings.read(ids())
	theme = str(s.theme)
	numbers = bool(s.numbers)
	motion = bool(s.motion)
	if debug.has("theme") and THEMES.has(str(debug.theme)):
		theme = str(debug.theme)
	elif debug.has("theme"):
		theme = ids()[0]
	if debug.has("numbers"):
		numbers = true
	if debug.has("no-motion"):
		motion = false
	_cache.clear()


static func ids() -> PackedStringArray:
	return PackedStringArray(THEMES.keys())


static func _active() -> String:
	return theme if THEMES.has(theme) else ids()[0]


static func colors() -> Dictionary:
	return THEMES[_active()].colors


static func color(key: String) -> Color:
	return WhiteArt.color(colors(), key)


static func tex(name: String) -> Texture2D:
	var key := _active() + "/" + name
	if _cache.has(key):
		return _cache[key]
	var path := "res://art/%s.svg" % key
	if not ResourceLoader.exists(path):
		path = "res://art/shared/%s.svg" % name
	var t: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_cache[key] = t
	return t


static func theme_name(id: String) -> String:
	var names: Dictionary = THEMES.get(id, THEMES[ids()[0]]).name
	return str(names.get(WhiteText.lang, names.en))


static func set_theme(id: String) -> void:
	if not THEMES.has(id):
		return
	theme = id
	_cache.clear()
	_store("theme", id)


static func set_numbers(on: bool) -> void:
	numbers = on
	_store("numbers", on)


static func set_motion(on: bool) -> void:
	motion = on
	_store("motion", on)


static func _store(key: String, value: Variant) -> void:
	if still:
		return
	var s := WhiteSettings.read(ids())
	s[key] = value
	WhiteSettings.write(s, ids())


## Shadow and side face for a rounded piece in rect (16.4); returns the top-face rect to draw on.
static func draw_depth(ci: CanvasItem, rect: Rect2, radius: float, cell: float, lifted: bool,
		side_key := "side", shadow_key := "shadow", alpha := 1.0) -> Rect2:
	return WhiteArt.draw_depth(ci, rect, radius, cell, lifted, colors(), side_key, shadow_key, alpha)


## Square top face of a piece in rect: narrower by the side face, up by the lift.
static func top_rect(rect: Rect2, cell: float, lifted: bool) -> Rect2:
	return WhiteArt.top_rect(rect, cell, lifted)


## Numbers option (16.6): value as a numeral in a badge at the bottom-right of the top face.
static func draw_badge(ci: CanvasItem, rect: Rect2, value: int, cell: float, alpha := 1.0) -> void:
	WhiteArt.draw_badge(ci, rect, value, cell, colors(), alpha)


## Glazed tile with a cobalt edge and a blue-grey side.
static func style_button(b: Button) -> void:
	WhiteArt.style_button(b, colors())


static func style_label(l: Label, key: String) -> void:
	WhiteArt.style_label(l, colors(), key)
