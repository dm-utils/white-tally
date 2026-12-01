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
			"badge": Color("1F4E9E"), "badge_text": Color("FFFFFF")},
		"assets": ["piece_tile_2", "piece_tile_3", "piece_tile_4", "piece_tile_2_hot", "piece_tile_3_hot",
			"piece_tile_4_hot", "deco_cup"]},
}
const DEPTH := 0.06 ## side face, in cells (16.4)
const SHADOW_DY := 0.05 ## in cells
const LIFT := 0.04 ## in cells

static var theme := "" ## active theme id; "" until init
static var numbers := false ## numbers option
static var still := false ## true under --shot: no ambient animation
static var _cache := {}
static var _bold: FontVariation


## Settings file (unless debug.shot), then --theme and --numbers.
static func init(debug: Dictionary) -> void:
	still = debug.has("shot")
	var s := ArtSettings.sanitize(null) if still else ArtSettings.read()
	theme = str(s.theme)
	numbers = bool(s.numbers)
	if debug.has("theme") and THEMES.has(str(debug.theme)):
		theme = str(debug.theme)
	elif debug.has("theme"):
		theme = ids()[0]
	if debug.has("numbers"):
		numbers = true
	_cache.clear()


static func ids() -> PackedStringArray:
	return PackedStringArray(THEMES.keys())


static func _active() -> String:
	return theme if THEMES.has(theme) else ids()[0]


static func color(key: String) -> Color:
	var cols: Dictionary = THEMES[_active()].colors
	if not cols.has(key):
		push_error("art: no colour %s in theme %s" % [key, _active()])
		return Color.MAGENTA
	return cols[key]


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


static func _store(key: String, value: Variant) -> void:
	if still:
		return
	var s := ArtSettings.read()
	s[key] = value
	ArtSettings.write(s)


## Shadow and side face for a rounded piece in rect (16.4); returns the top-face rect to draw on.
static func draw_depth(ci: CanvasItem, rect: Rect2, radius: float, cell: float, lifted: bool,
		side_key := "side", shadow_key := "shadow", alpha := 1.0) -> Rect2:
	var t := rect.size.x * DEPTH
	var lift := cell * LIFT if lifted else 0.0
	var top := top_rect(rect, cell, lifted)
	var body := Rect2(top.position, top.size + Vector2(0, t))
	var dy := cell * SHADOW_DY * (2.0 if lifted else 1.0) + lift
	var sh := color(shadow_key)
	sh.a *= alpha
	var soft := sh
	soft.a *= 0.5
	var cast := Rect2(body.position + Vector2(0, dy), body.size)
	_rrect(ci, cast.grow(body.size.x * 0.015), radius * 1.3, soft)
	_rrect(ci, cast, radius, sh)
	# dark outline: piece against the floor at least 3:1 (16.6)
	var line := color("outline")
	line.a *= alpha
	_rrect(ci, body.grow(maxf(1.5, cell * 0.015)), radius + 1.5, line)
	var side := color(side_key)
	side.a *= alpha
	_rrect(ci, Rect2(top.position + Vector2(0, t), top.size), radius, side)
	return top


## Square top face of a piece in rect: narrower by the side face, up by the lift.
static func top_rect(rect: Rect2, cell: float, lifted: bool) -> Rect2:
	var t := rect.size.x * DEPTH
	var lift := cell * LIFT if lifted else 0.0
	return Rect2(rect.position + Vector2(t / 2.0, -lift), Vector2(rect.size.x - t, rect.size.x - t))


static func _rrect(ci: CanvasItem, r: Rect2, radius: float, col: Color) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = col
	box.set_corner_radius_all(int(radius))
	box.anti_aliasing = true
	ci.draw_style_box(box, r)


## Numbers option (16.6): value as a numeral in a badge at the bottom-right of the top face.
static func draw_badge(ci: CanvasItem, rect: Rect2, value: int, cell: float, alpha := 1.0) -> void:
	var r := cell * 0.18
	var c := rect.end - Vector2(r, r) - Vector2(cell, cell) * 0.02
	var bg := color("badge")
	bg.a *= alpha
	ci.draw_circle(c, r, bg)
	var fg := color("badge_text")
	fg.a *= alpha
	if _bold == null:
		_bold = FontVariation.new()
		_bold.base_font = ThemeDB.fallback_font
		_bold.variation_embolden = 0.9
	var fs := int(cell * 0.26)
	var txt := str(value)
	var w := _bold.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var asc := _bold.get_ascent(fs) - _bold.get_descent(fs)
	ci.draw_string(_bold, c + Vector2(-w / 2.0, asc / 2.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, fg)


## Style boxes and font colours from the active theme: glazed tile with a cobalt edge and a blue-grey side.
static func style_button(b: Button) -> void:
	var states := {"normal": color("button"), "hover": Color.WHITE, "pressed": color("button_pressed"),
		"hover_pressed": color("button_pressed"), "disabled": color("button").darkened(0.18)}
	for state in states:
		var box := StyleBoxFlat.new()
		box.bg_color = states[state]
		box.set_corner_radius_all(WhiteTheme.BUTTON_RADIUS / 2)
		box.set_border_width_all(2)
		box.border_color = color("button_edge") if state != "disabled" else color("side")
		box.shadow_color = color("side") if state != "disabled" else Color(0, 0, 0, 0.2)
		box.shadow_size = 1
		box.shadow_offset = Vector2(0, 5)
		box.content_margin_left = WhiteTheme.BUTTON_PADDING
		box.content_margin_right = WhiteTheme.BUTTON_PADDING
		b.add_theme_stylebox_override(state, box)
	b.add_theme_color_override("font_color", color("button_text"))
	b.add_theme_color_override("font_hover_color", color("button_text"))
	b.add_theme_color_override("font_pressed_color", color("button_pressed_text"))
	b.add_theme_color_override("font_hover_pressed_color", color("button_pressed_text"))
	b.add_theme_color_override("font_focus_color", color("button_text"))
	b.add_theme_color_override("font_disabled_color", color("button_text").lerp(color("side"), 0.55))


static func style_label(l: Label, key: String) -> void:
	l.add_theme_color_override("font_color", color(key))
