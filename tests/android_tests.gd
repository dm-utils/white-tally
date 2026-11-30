extends RefCounted
## Android export preset and launcher icons.

const AndroidIcons := preload("res://tools/android_icons.gd")
const PACKAGE := "nl.steefbeest.whitetally"
const LABEL := "White Tally"
const AAB := "build/android/white-tally.aab"
const ICON_DIR := "res://export/android/icons/"
const PORTRAIT := 1
# 66 dp safe circle on the 108 dp canvas of 432 px
const SAFE_RADIUS := 132.0

var _check: Callable


func run(check: Callable, _node: Node) -> void:
	_check = check
	var cfg := ConfigFile.new()
	_check.call(cfg.load("res://export_presets.cfg") == OK, "export_presets.cfg loads (android)")
	_preset_tests(cfg)
	_text_tests()
	_icon_tests()


func _section(cfg: ConfigFile, platform: String) -> Array[String]:
	var out: Array[String] = []
	for s in cfg.get_sections():
		if s.begins_with("preset.") and not s.ends_with(".options") and cfg.get_value(s, "platform", "") == platform:
			out.append(s)
	return out


func _preset_tests(cfg: ConfigFile) -> void:
	var android := _section(cfg, "Android")
	var ios := _section(cfg, "iOS")
	_check.call(android.size() == 1, "exactly one Android preset")
	if android.size() != 1 or ios.size() != 1:
		return
	var p := android[0]
	var o := p + ".options"
	_check.call(cfg.get_value(p, "name") == "Android", "Android preset is named Android")
	_check.call(cfg.get_value(p, "runnable") == true, "Android preset is runnable")
	_check.call(cfg.get_value(p, "export_path") == AAB, "Android export path is %s" % AAB)
	_check.call(cfg.get_value(o, "package/name") == LABEL, "launcher label is %s" % LABEL)
	var same := true
	for key in ["export_filter", "include_filter", "exclude_filter"]:
		same = same and cfg.get_value(p, key) == cfg.get_value(ios[0], key)
	_check.call(same, "Android filters equal the iOS ones")
	_check.call(cfg.get_value(p, "encrypt_pck") == false, "Android pck is not encrypted")
	_check.call(cfg.get_value(o, "gradle_build/use_gradle_build") == true, "gradle build")
	_check.call(cfg.get_value(o, "gradle_build/export_format") == 1, "export format is AAB")
	_check.call(cfg.get_value(o, "gradle_build/target_sdk") == "36", "target SDK 36")
	_check.call(cfg.get_value(o, "package/unique_name") == PACKAGE, "package is %s" % PACKAGE)
	_check.call(cfg.get_value(o, "package/signed") == false, "AAB is unsigned (signing happens outside the repo)")
	_check.call(cfg.get_value(o, "architectures/arm64-v8a") == true and cfg.get_value(o, "architectures/armeabi-v7a") == true,
			"arm64 and armv7 on")
	_check.call(cfg.get_value(o, "architectures/x86", false) == false and cfg.get_value(o, "architectures/x86_64", false) == false,
			"x86 and x86_64 off")
	_check.call(cfg.get_value(o, "version/name") == "", "no hand-written version name in git")
	_check.call(cfg.get_value(o, "version/code") == 1, "version code placeholder is 1")
	var granted: Array[String] = []
	for key in cfg.get_section_keys(o):
		if key.begins_with("permissions/") and key != "permissions/custom_permissions" and cfg.get_value(o, key) == true:
			granted.append(key)
	_check.call(granted.is_empty(), "no Android permissions (the game uses no network): %s" % ", ".join(granted))
	_check.call((cfg.get_value(o, "permissions/custom_permissions", PackedStringArray()) as PackedStringArray).is_empty(),
			"no custom Android permissions")
	var keystore := false
	for key in cfg.get_section_keys(o):
		keystore = keystore or (key.begins_with("keystore/") and str(cfg.get_value(o, key)) != "")
	_check.call(not keystore, "no keystore in the preset")
	_check.call(ProjectSettings.get_setting("display/window/handheld/orientation") == PORTRAIT, "handheld orientation is portrait")
	var icons_ok := true
	for key in ["launcher_icons/main_192x192", "launcher_icons/adaptive_foreground_432x432",
			"launcher_icons/adaptive_background_432x432"]:
		var path := str(cfg.get_value(o, key, ""))
		icons_ok = icons_ok and path.begins_with(ICON_DIR) and FileAccess.file_exists(path)
	_check.call(icons_ok, "launcher icon options point to existing files below export/android/icons")


# release job and CI debug step rewrite these lines with sed, so each must occur exactly once
func _text_tests() -> void:
	var text := FileAccess.get_file_as_string("res://export_presets.cfg")
	var once := true
	for key in ["version/code", "version/name", "package/unique_name", "package/name", "package/signed",
			"gradle_build/use_gradle_build", "gradle_build/export_format"]:
		once = once and text.count("\n%s=" % key) == 1
	_check.call(once, "every key rewritten by the release route or CI occurs exactly once")
	_check.call(not text.contains(".debug\""), "debug package is never committed")
	var ci := FileAccess.get_file_as_string("res://.github/workflows/ci.yml")
	# package only; CI's own error message names the old prefix
	var old := RegEx.create_from_string("com\\.st33f\\.[a-z]")
	_check.call(not ci.is_empty() and old.search(text) == null and old.search(ci) == null,
			"no com.st33f package left in the presets or CI")


func _icon_tests() -> void:
	var main := Image.load_from_file(AndroidIcons.MAIN)
	_check.call(main != null and main.get_size() == Vector2i(192, 192) and main.detect_alpha() == Image.ALPHA_NONE,
			"legacy icon is an opaque 192 px square")
	_check.call(main != null and main.get_data() == AndroidIcons.legacy().get_data(), "legacy icon is up to date with icon.svg")
	var bg := Image.load_from_file(AndroidIcons.BACKGROUND)
	var bg_ok := bg != null and bg.get_size() == Vector2i(432, 432) and bg.detect_alpha() == Image.ALPHA_NONE
	_check.call(bg_ok and bg.get_data() == AndroidIcons.background().get_data(),
			"adaptive background is a plain 432 px #1B1F26 square")
	var fg := Image.load_from_file(AndroidIcons.FOREGROUND)
	_check.call(fg != null and fg.get_size() == Vector2i(432, 432) and fg.get_pixel(0, 0).a == 0.0,
			"adaptive foreground is 432 px with a transparent edge")
	_check.call(fg != null and fg.get_data() == AndroidIcons.foreground().get_data(),
			"adaptive foreground is up to date with icon.svg")
	if fg != null:
		_check.call(_inside_safe_circle(fg), "adaptive foreground art stays inside the 66 dp safe circle")
		_check.call(_drawn_share(fg) > 0.02, "adaptive foreground is not empty")


func _drawn_share(img: Image) -> float:
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.0:
				n += 1
	return float(n) / (img.get_width() * img.get_height())


func _inside_safe_circle(img: Image) -> bool:
	var c := Vector2(img.get_width(), img.get_height()) / 2.0
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.0 and Vector2(x + 0.5, y + 0.5).distance_to(c) > SAFE_RADIUS:
				return false
	return true
