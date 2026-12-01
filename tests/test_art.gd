extends RefCounted
## Art layer (White Kit design 16.9): assets, SVG cleaning rules, icon, theme table, settings file, Art.init, the
## options panel, exact-group bloom and the backdrop behind the board.

const AppIcons := preload("res://addons/potion/tools/app_icons.gd")
const BANNED := ["<filter", "filter=", "<use", "href=", "<text", "<style", "class=", "<image"]
const TEST_FILE := "user://white_tally_test_settings.json"

var _check: Callable
var _node: Node


func run(check: Callable, node: Node) -> void:
	_check = check
	_node = node
	_assets()
	_svg_rules()
	_palette()
	_settings()
	_init_args()
	_bloom()
	_frame()
	_steam()
	await _screen()


func _assets() -> void:
	for id in Art.ids():
		Art.theme = id
		for name in Art.THEMES[id].assets:
			var path := "res://art/%s/%s.svg" % [id, name]
			if not ResourceLoader.exists(path):
				path = "res://art/shared/%s.svg" % name
			var t: Variant = load(path) if ResourceLoader.exists(path) else null
			var ok: bool = t is Texture2D and t.get_width() > 0 and t.get_height() > 0
			ok = ok and t.get_width() <= 2048 and t.get_height() <= 2048
			_check.call(ok, "asset %s/%s loads as a texture of at most 2048 px" % [id, name])
			_check.call(Art.tex(name) == t, "Art.tex finds %s" % name)
	Art.theme = Art.ids()[0]


func _svg_files(dir: String, out: Array) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".svg"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_svg_files(dir.path_join(d), out)


func _svg_rules() -> void:
	var files: Array = ["res://icon.svg"]
	_svg_files("res://art", files)
	_check.call(files.size() > Art.THEMES[Art.ids()[0]].assets.size(), "art folder and icon are scanned")
	for f in files:
		var text := FileAccess.get_file_as_string(f)
		var bad: Array = BANNED.filter(func(b: String) -> bool: return text.contains(b))
		_check.call(text.begins_with("<svg") and bad.is_empty(), "%s keeps the cleaning rules %s" % [f, bad])
	var icon := FileAccess.get_file_as_string("res://icon.svg")
	_check.call(icon.contains('viewBox="0 0 128 128"'), "icon.svg has a 128x128 viewBox")
	var layers: Dictionary = AppIcons.layers(icon)
	_check.call(icon.count(AppIcons.MARKER) == 1 and not layers.is_empty(), "icon.svg has the foreground marker once")
	_check.call(not layers.is_empty() and AppIcons.opaque(layers.background, 128),
			"icon.svg background layer renders opaque at 128")
	_check.call(not FileAccess.file_exists("res://art/delft_blue/icon_candidate.svg"), "no icon candidate left")


func _palette() -> void:
	var keys: Array = Art.THEMES[Art.ids()[0]].colors.keys()
	for id in Art.ids():
		var cols: Dictionary = Art.THEMES[id].colors
		_check.call(keys.all(func(k: String) -> bool: return cols.has(k)), "theme %s has every colour key" % id)
	for k in ["badge", "badge_text", "button", "button_text", "shadow", "side", "gloss", "boot", "panel"]:
		_check.call(keys.has(k), "default theme defines %s" % k)


func _settings() -> void:
	var first := Art.ids()[0]
	var ids := Art.ids()
	var defaults := {"theme": first, "numbers": false, "motion": true}
	for bad in [null, "x", [], {"theme": 3}, {"theme": "nope"}, {"numbers": "yes"}, {"motion": "x"}]:
		_check.call(WhiteSettings.sanitize(bad, ids) == defaults, "settings: %s gives the defaults" % [bad])
	var keep := WhiteSettings.sanitize({"theme": first, "numbers": true, "k": 1}, ids)
	_check.call(keep.theme == first and keep.numbers == true and keep.k == 1, "settings: valid values and unknown keys are kept")
	_check.call(WhiteSettings.write({"theme": first, "numbers": true, "k": 1}, ids, TEST_FILE), "settings: write")
	var back := WhiteSettings.read(ids, TEST_FILE)
	_check.call(back.numbers == true and int(back.k) == 1, "settings: write and read round-trip")
	var f := FileAccess.open(TEST_FILE, FileAccess.WRITE)
	f.store_string("{broken")
	f.close()
	_check.call(WhiteSettings.read(ids, TEST_FILE) == defaults, "settings: damaged file gives the defaults")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_FILE))
	_check.call(WhiteSettings.read(ids, TEST_FILE) == defaults, "settings: missing file gives the defaults")


func _init_args() -> void:
	var first := Art.ids()[0]
	Art.init({"theme": first, "shot": "x"})
	_check.call(Art.theme == first and Art.still and not Art.numbers, "Art.init: theme from args, still under --shot")
	Art.init({"theme": "nope", "shot": "x", "numbers": "1"})
	_check.call(Art.theme == first and Art.numbers, "Art.init: unknown theme gives the default, --numbers turns numbers on")
	_check.call(Art.color("no_such_key") == Color.MAGENTA, "Art.color: missing key is magenta")
	_check.call(Art.theme_name(first) != "" and Art.theme_name("nope") == Art.theme_name(first), "theme names resolve")
	Art.numbers = false


func _bloom() -> void:
	var tiles := {Vector2i(0, 0): 3, Vector2i(1, 0): 3, Vector2i(2, 0): 3, Vector2i(3, 0): 2, Vector2i(3, 1): 2,
		Vector2i(0, 1): 4, Vector2i(1, 2): 4}
	var hot := TallyBoardView.exact_cells(tiles)
	_check.call(hot.size() == 5 and hot.has(Vector2i(2, 0)) and hot.has(Vector2i(3, 1)), "bloom: exact groups of 3 and 2")
	_check.call(not hot.has(Vector2i(0, 1)) and not hot.has(Vector2i(1, 2)), "bloom: short and diagonal 4s do not bloom")
	tiles[Vector2i(0, 1)] = 3
	_check.call(not TallyBoardView.exact_cells(tiles).has(Vector2i(0, 0)), "bloom: an overfull group does not bloom")


func _frame() -> void:
	var v := TallyBoardView.new()
	v.size = Vector2(672, 760)
	var b := preload("res://tests/rules_tests.gd").mk(["3..", "42.", "233"])
	v.show_attempt(WhiteAttempt.new(b, WhiteAttempt.CountMode.FINAL_ONLY))
	var lay := WhiteTileView.layout(v.size, 3, 3, v.fit)
	var old := WhiteTileView.layout(v.size, 3, 3, 0.3)
	var grid := Rect2(lay.origin, Vector2(3, 3) * float(lay.cell))
	var fr := v.frame_rect()
	_check.call(fr.encloses(grid) and Rect2(Vector2.ZERO, v.size).encloses(fr), "frame encloses the cells and fits the view")
	_check.call(float(lay.cell) >= float(old.cell) * 0.85, "cells shrink by at most 15 % for the frame")
	_check.call(v.board_color.a == 0.0 and v.grid_color.a == 0.0, "kit board and grid are hidden under the art")
	v.free()


func _steam() -> void:
	var still: Variant = ArtSteam.pose(0.0, 0)
	_check.call(still.dy == 0.0 and absf(still.alpha - ArtSteam.ALPHA) < 0.0001, "steam: pose(0) is the still pose")
	var all_still := true
	var same := true
	var inside := true
	for i in ArtSteam.WISPS.size():
		all_still = all_still and ArtSteam.pose(0.0, i) == still
		for k in 40:
			var tm := 0.37 + k * 0.29
			var p: Dictionary = ArtSteam.pose(tm, i)
			same = same and p == ArtSteam.pose(tm, i)
			inside = inside and p.dy <= 0.0 and p.dy >= -ArtSteam.RISE and p.alpha >= 0.0 and p.alpha <= ArtSteam.ALPHA
	_check.call(all_still, "steam: pose(0, i) is the same for every wisp")
	_check.call(same, "steam: the same time gives the same pose")
	_check.call(inside, "steam: rises at most 12 base units and never gets brighter than the still pose")
	var rise: Dictionary = ArtSteam.pose(ArtSteam.PERIOD * 0.99, 0)
	_check.call(rise.dy < -ArtSteam.RISE * 0.9 and rise.alpha < 0.02, "steam: a wisp is at its top and gone at the end of its cycle")
	_check.call(ArtSteam.pose(0.0001, 0).alpha < 0.01, "steam: the loop restarts faded out")
	var pts := ArtSteam.curve(ArtSteam.WISPS[0])
	_check.call(pts.size() == 1 + 2 * ArtSteam.STEPS and pts[0] == ArtSteam.WISPS[0][0]
			and pts[pts.size() - 1].is_equal_approx(ArtSteam.WISPS[0][4]), "steam: curve runs from start to end of the wisp")
	Art.motion = true
	Art.still = true
	var fresh := ArtSteam.new()
	_node.add_child(fresh)
	_check.call(not fresh.is_processing(), "steam: a node added to the tree under --shot does not process")
	fresh.queue_free()
	var steam := ArtSteam.new()
	_node.add_child(steam) # in the tree: the engine's own process switch must not win
	for st in [[true, false, true], [true, true, false], [false, false, false]]:
		Art.motion = st[0]
		Art.still = st[1]
		steam.t = 3.0
		steam.refresh()
		_check.call(steam.is_processing() == st[2] and (st[2] or steam.t == 0.0),
				"steam: processes only with motion on and outside --shot (motion %s, still %s)" % [st[0], st[1]])
	Art.motion = true
	Art.still = false
	steam.queue_free()


func _screen() -> void:
	var m: Node = load("res://ui/main.tscn").instantiate()
	_node.add_child(m)
	await _node.get_tree().process_frame
	var bd: ArtBackdrop = m.backdrop as ArtBackdrop
	_check.call(bd != null and bd.get_parent() == m and bd.get_index() < m.margin.get_index(),
			"backdrop exists and is behind the board view")
	_check.call(bd.mouse_filter == Control.MOUSE_FILTER_IGNORE, "backdrop takes no input")
	_check.call(m.options_btn.get_parent() == m.lang_btn.get_parent()
			and m.options_btn.get_index() == m.lang_btn.get_index() + 1, "options button follows the language button")
	_check.call(m.options_btn.text == WhiteText.t("options"), "options button text")
	Art.still = true # no settings write from the test
	var was := Art.numbers
	m.options_btn.pressed.emit()
	var op: WhiteOptionsPanel = m.options
	_check.call(op != null and op.get_parent() == m and op.dimmer.mouse_filter == Control.MOUSE_FILTER_STOP,
			"options panel opens over a dimmer")
	_check.call(not op.theme_btn.visible, "one theme: no theme button")
	_check.call(op.motion_btn.visible, "motion row is in the panel")
	var steam: ArtSteam = (m.backdrop as ArtBackdrop).steam
	var motion_was := Art.motion
	op.motion_btn.pressed.emit()
	_check.call(Art.motion != motion_was and not steam.is_processing(), "motion option toggles; no steam under still")
	op.motion_btn.pressed.emit()
	_check.call(Art.motion == motion_was, "motion option toggles back")
	op.numbers_btn.pressed.emit()
	_check.call(Art.numbers != was and op.numbers_btn.text == WhiteText.t("numbers_on" if Art.numbers else "numbers_off"),
			"numbers option toggles")
	op.numbers_btn.pressed.emit()
	op.close_btn.pressed.emit()
	await _node.get_tree().process_frame
	_check.call(not is_instance_valid(op) and Art.numbers == was, "options panel closes")
	m.queue_free()
	await _node.get_tree().process_frame
