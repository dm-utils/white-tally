class_name ArtBackdrop
extends Control
## Backdrop (kit design 16.2 layer 1): dark wooden table with planks and grain, linen runner behind the board frame,
## cup and saucer on the table. Never takes input. Anchors come from the screen through two callables.

const PLANKS := [0.206, 0.417, 0.633, 0.833] ## x as part of the width (design: 74, 150, 228, 300 of 360)
const GRAIN := [0.056, 0.306, 0.528, 0.728, 0.928]
const RUNNER_TOP := 24.0 ## runner edge outside the frame, base units
const RUNNER_BOTTOM := 16.0
const CUP_SIZE := Vector2(152, 147) ## deco_cup drawn at 0.8 of its file size

var frame_rect := Callable() ## -> Rect2 in local coords, empty when no board
var cup_rect := Callable() ## -> Rect2 in local coords, empty when there is no room
var steam: ArtSteam


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)
	steam = ArtSteam.new()
	steam.cup_rect = func() -> Rect2: return cup_rect.call() if cup_rect.is_valid() else Rect2()
	add_child(steam)
	steam.refresh()


func _draw() -> void:
	steam.queue_redraw() # the cup may have moved
	var s := size
	var top := Art.color("bg_top")
	var bottom := Art.color("bg_bottom")
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]),
			PackedColorArray([top, top, bottom, bottom]))
	var plank := Art.color("plank")
	plank.a = 0.55
	for f in PLANKS:
		draw_line(Vector2(s.x * f, 0), Vector2(s.x * f, s.y), plank, 2.4)
	var grain := Art.color("grain")
	grain.a = 0.5
	for i in GRAIN.size():
		var x: float = s.x * GRAIN[i]
		var bend := 22.0 if i % 2 == 0 else -22.0
		var pts := PackedVector2Array()
		for k in 17:
			var t := k / 16.0
			pts.append(Vector2(x + bend * sin(t * PI) + bend * 0.3 * sin(t * TAU * 2.0), s.y * t))
		draw_polyline(pts, grain, 1.4, true)
	var fr: Rect2 = frame_rect.call() if frame_rect.is_valid() else Rect2()
	if fr.has_area():
		var r := Rect2(0, fr.position.y - RUNNER_TOP, s.x, fr.size.y + RUNNER_TOP + RUNNER_BOTTOM)
		draw_rect(Rect2(r.position + Vector2(0, 5), r.size), Color(0, 0, 0, 0.18))
		draw_rect(r, Art.color("linen"))
		var stitch := Art.color("stitch")
		for y in [r.position.y + 14.0, r.end.y - 14.0]:
			draw_dashed_line(Vector2(0, y), Vector2(s.x, y), stitch, 2.0, 10.0)
	var cr: Rect2 = cup_rect.call() if cup_rect.is_valid() else Rect2()
	var cup := Art.tex("deco_cup")
	if cr.has_area() and cup != null:
		draw_texture_rect(cup, cr, false)
