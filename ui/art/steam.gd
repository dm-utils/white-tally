class_name ArtSteam
extends Control
## Steam wisps above the cup (design 16.15 A). Drawn only; the pose is a pure function of time and index, so nothing
## here reads game state or random numbers. Process runs only with the motion option on and outside --shot.

const WISPS := [ # start, then (control, end) pairs of quadratic curves, cup file units (190 x 184), old static steam
	[Vector2(76, 62), Vector2(66, 46), Vector2(78, 32), Vector2(88, 18), Vector2(78, 4)],
	[Vector2(104, 58), Vector2(114, 42), Vector2(102, 30)],
]
const STEPS := 8 ## segments per curve
const PHASE := [0.0, 0.5] ## cycle offset per wisp
const PERIOD := 3.0 ## s per rise
const RISE := 12.0 ## base units
const ALPHA := 0.35
const FADE_IN := 0.12 ## share of the cycle, hides the loop restart
const FILE_W := 190.0
const WIDTH := 4.4 ## file units

var cup_rect := Callable() ## -> Rect2 in local coords, empty when no cup
var t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)


## {"dy": offset in base units (negative is up), "alpha"}; t 0 is the still pose.
static func pose(time: float, i: int) -> Dictionary:
	if time == 0.0:
		return {"dy": 0.0, "alpha": ALPHA}
	var p := fposmod(time / PERIOD + float(PHASE[i % PHASE.size()]), 1.0)
	var fade_in := smoothstep(0.0, FADE_IN, p)
	return {"dy": -RISE * p, "alpha": ALPHA * (1.0 - p) * fade_in}


static func wants_process() -> bool:
	return Art.motion and not Art.still


func _ready() -> void:
	refresh() # the engine switches process on for a node with _process when it is ready


## Call after the motion option or --shot state changed.
func refresh() -> void:
	t = 0.0
	set_process(wants_process())
	queue_redraw()


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	var cr: Rect2 = cup_rect.call() if cup_rect.is_valid() else Rect2()
	if not cr.has_area():
		return
	var k := cr.size.x / FILE_W
	for i in WISPS.size():
		var ps := pose(t, i)
		var col := Color(1, 1, 1, ps.alpha)
		var pts := PackedVector2Array()
		for q: Vector2 in curve(WISPS[i]):
			pts.append(cr.position + q * k + Vector2(0, ps.dy))
		draw_polyline(pts, col, WIDTH * k, true)


## Points along the quadratic curves of a wisp.
static func curve(w: Array) -> PackedVector2Array:
	var out := PackedVector2Array([w[0]])
	for j in range(1, w.size(), 2):
		var a: Vector2 = w[j - 1]
		for n in range(1, STEPS + 1):
			out.append(_quad(a, w[j], w[j + 1], n / float(STEPS)))
	return out


static func _quad(a: Vector2, c: Vector2, e: Vector2, u: float) -> Vector2:
	return a.lerp(c, u).lerp(c.lerp(e, u), u)
