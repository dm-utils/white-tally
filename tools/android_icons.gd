extends SceneTree
## Android launcher icons from icon.svg: godot --headless --path . -s res://tools/android_icons.gd
## Potion design 16.7: main 192 as iOS; adaptive background layer 432; foreground layer fit inside the safe circle.

const AppIcons := preload("res://addons/potion/tools/app_icons.gd")
const IosIcons := preload("res://tools/ios_icons.gd")
const DIR := "res://export/android/icons"
const MAIN := DIR + "/icon_192.png"
const FOREGROUND := DIR + "/adaptive_foreground_432.png"
const BACKGROUND := DIR + "/adaptive_background_432.png"


static func main_icon() -> Image:
	return IosIcons.render(192)


static func background() -> Image:
	return AppIcons.background(FileAccess.get_file_as_string("res://icon.svg"))


static func foreground() -> Image:
	return AppIcons.foreground(FileAccess.get_file_as_string("res://icon.svg"))


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var out := {MAIN: main_icon(), FOREGROUND: foreground(), BACKGROUND: background()}
	for path in out:
		var err: int = out[path].save_png(path)
		print("%s %s" % [path, "ok" if err == OK else "error %d" % err])
		if err != OK:
			quit(1)
			return
	quit(0)
