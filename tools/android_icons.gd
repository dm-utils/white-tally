extends SceneTree
## Android launcher icons from icon.svg: godot --headless --path . -s res://tools/android_icons.gd
## Legacy 192 px icon is the opaque iOS render; adaptive 432 px layers are a plain #1B1F26 background and a
## transparent foreground with the svg art (w/o its bg rect) inside the 66 dp safe circle, so no launcher mask clips it.

const IosIcons := preload("res://tools/ios_icons.gd")

const BG := Color("#1B1F26")
const DIR := "res://export/android/icons"
const MAIN := "res://export/android/icons/icon_192.png"
const FOREGROUND := "res://export/android/icons/adaptive_foreground_432.png"
const BACKGROUND := "res://export/android/icons/adaptive_background_432.png"
const MAIN_SIZE := 192
const ADAPTIVE_SIZE := 432
# 108 dp canvas, safe circle 66 dp = r 132 px; outer frame corner (15..113 of 128, round 13) sits at r ~128
const FOREGROUND_ART := 256


static func legacy() -> Image:
	return IosIcons.render(MAIN_SIZE)


static func foreground() -> Image:
	var svg := FileAccess.get_file_as_string("res://icon.svg")
	# drop full-canvas bg rect: background layer supplies it, its corners would leave the safe circle
	var bg_rect := RegEx.create_from_string("<rect width=\"128\" height=\"128\"[^>]*/>")
	svg = bg_rect.sub(svg, "")
	var src := Image.new()
	src.load_svg_from_string(svg, FOREGROUND_ART / 128.0)
	src.convert(Image.FORMAT_RGBA8)
	var img := Image.create(ADAPTIVE_SIZE, ADAPTIVE_SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var off := (ADAPTIVE_SIZE - FOREGROUND_ART) / 2
	img.blit_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), Vector2i(off, off))
	return img


static func background() -> Image:
	var img := Image.create(ADAPTIVE_SIZE, ADAPTIVE_SIZE, false, Image.FORMAT_RGB8)
	img.fill(BG)
	return img


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var out := {MAIN: legacy(), FOREGROUND: foreground(), BACKGROUND: background()}
	for path: String in out:
		var err: Error = out[path].save_png(path)
		print("%s %s" % [path, "ok" if err == OK else "error %d" % err])
		if err != OK:
			quit(1)
			return
	quit(0)
