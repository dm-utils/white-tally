class_name TallyBoardView
extends WhiteTileView
## Draws the board and animates moves (design 10). Mechanics, input and animation come from WhiteTileView;
## this class holds the look of the tiles and turns TallyBoard.step_traced into view steps. Look: Delft blue art layer
## (design 10.9): oak frame with a sunken floor, glazed tiles with 2 to 4 tulips, an exact group blooms orange.

const JOIN_WIDTH := 0.4 ## join bar, in cells
const SWAP_TIME := 0.12
const SLIDE_TIME := 0.10
const FALL_SPEED := 16.0 ## cells per second
const FIT := 0.6 ## board margin in cells: room for the frame
const SURFACE := 0.05 ## sunken floor beyond the cells, in cells
const FRAME := 0.19 ## oak frame width, in cells

var board: TallyBoard
var _hot := {} ## Vector2i cell -> true for tiles of an exact group on screen
var _o := Vector2.ZERO
var _cell := 0.0


func _init() -> void:
	fit = FIT
	board_color = Color.TRANSPARENT
	grid_color = Color.TRANSPARENT
	tile_radius = 0.06
	mark_color = Art.color("mark")
	mark_px = 5.0
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## Frame rect (outer oak edge) in local px for the current board; empty without a board.
func frame_rect() -> Rect2:
	if not has_board():
		return Rect2()
	var lay := layout(size, grid_w, grid_h, fit)
	var grid := Rect2(lay.origin, Vector2(grid_w, grid_h) * float(lay.cell))
	return grid.grow(float(lay.cell) * (SURFACE + FRAME))


## Cells of exact groups among resting tiles (design 2.3): tiles maps Vector2i -> value.
static func exact_cells(tiles: Dictionary) -> Dictionary:
	var out := {}
	var seen := {}
	for start in tiles:
		if seen.has(start):
			continue
		var v: int = tiles[start]
		var group: Array = [start]
		seen[start] = true
		var k := 0
		while k < group.size():
			for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
				var n: Vector2i = group[k] + d
				if not seen.has(n) and tiles.get(n, 0) == v:
					seen[n] = true
					group.append(n)
			k += 1
		if group.size() == v:
			for c in group:
				out[c] = true
	return out


func _resting_tiles() -> Dictionary:
	var out := {}
	for id in _alive.size():
		var p := _pos[id]
		if _alive[id] == 1 and p.is_equal_approx(p.round()):
			out[Vector2i(p.round())] = int(_val[id])
	return out


func _cell_of(rect: Rect2) -> Vector2i:
	var q := (rect.get_center() - _o) / _cell
	return Vector2i(floori(q.x), grid_h - 1 - floori(q.y))


func _draw() -> void:
	if has_board():
		var lay := layout(size, grid_w, grid_h, fit)
		_cell = lay.cell
		_o = lay.origin + _nudge_offset()
		_hot = exact_cells(_resting_tiles())
		_draw_frame(Rect2(_o, Vector2(grid_w, grid_h) * _cell), _cell)
	super()


## Oak frame with facets and a deep shadow, sunken linen-grey floor with an inner shadow (top and left).
func _draw_frame(grid: Rect2, cell: float) -> void:
	var floor_r := grid.grow(cell * SURFACE)
	var outer := floor_r.grow(cell * FRAME)
	var rad := cell * 0.12
	for k in 4:
		var sh := Art.color("shadow_deep")
		sh.a *= 0.3 - 0.06 * k
		_round(outer.grow(cell * 0.025 * k), rad + cell * 0.025 * k, sh, Vector2(0, cell * 0.1))
	var pts := _round_points(outer, rad)
	var cols := PackedColorArray()
	for p in pts:
		var t := (p.y - outer.position.y) / outer.size.y
		cols.append(Art.color("frame_top").lerp(Art.color("frame"), t * 2.0) if t < 0.5
				else Art.color("frame").lerp(Art.color("frame_bottom"), t * 2.0 - 1.0))
	draw_polygon(pts, cols)
	var f := cell * FRAME
	var light := Art.color("facet_light")
	light.a = 0.8
	var dark := Art.color("facet_dark")
	dark.a = 0.8
	draw_colored_polygon(PackedVector2Array([outer.position + Vector2(rad, 0), Vector2(outer.end.x - rad, outer.position.y),
			Vector2(floor_r.end.x, floor_r.position.y), floor_r.position]), light)
	draw_colored_polygon(PackedVector2Array([Vector2(outer.position.x + rad, outer.end.y), outer.end - Vector2(rad, 0),
			floor_r.end, Vector2(floor_r.position.x, floor_r.end.y)]), dark)
	var side_l := light
	side_l.a = 0.35
	var side_r := dark
	side_r.a = 0.35
	draw_colored_polygon(PackedVector2Array([outer.position + Vector2(0, rad), floor_r.position,
			Vector2(floor_r.position.x, floor_r.end.y), Vector2(outer.position.x, outer.end.y - rad)]), side_l)
	draw_colored_polygon(PackedVector2Array([Vector2(outer.end.x, outer.position.y + rad), Vector2(floor_r.end.x, floor_r.position.y),
			floor_r.end, outer.end - Vector2(0, rad)]), side_r)
	draw_rect(floor_r, Art.color("board"))
	draw_rect(Rect2(floor_r.position, Vector2(floor_r.size.x, f * 0.65)), Color(0, 0, 0, 0.22))
	draw_rect(Rect2(floor_r.position, Vector2(f * 0.45, floor_r.size.y)), Color(0, 0, 0, 0.12))


func _round(r: Rect2, rad: float, col: Color, offset := Vector2.ZERO) -> void:
	draw_colored_polygon(_round_points(Rect2(r.position + offset, r.size), rad), col)


static func _round_points(r: Rect2, rad: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var corners := [[r.end - Vector2(rad, rad), 0.0], [Vector2(r.position.x + rad, r.end.y - rad), 0.5],
			[r.position + Vector2(rad, rad), 1.0], [Vector2(r.end.x - rad, r.position.y + rad), 1.5]]
	for c in corners:
		for k in 5:
			var a: float = (c[1] + k / 8.0) * PI
			pts.append(c[0] + Vector2(cos(a), sin(a)) * rad)
	return pts


# --- steps -------------------------------------------------------------------------------------------------------

## View steps for the steps of TallyBoard.step_traced.
static func to_steps(traced: Array) -> Array:
	var out: Array = []
	for s in traced:
		match str(s.kind):
			"swap":
				out.append({"kind": "move", "moves": [[s.a, s.b], [s.b, s.a]], "time": SWAP_TIME, "ease": true})
			"slide":
				out.append({"kind": "move", "moves": [[s.from, s.to]], "time": SLIDE_TIME, "ease": true})
			"fall":
				out.append({"kind": "move", "moves": s.moves, "speed": FALL_SPEED})
			"vanish":
				out.append({"kind": "vanish", "cells": s.cells})
	return out


# --- state -------------------------------------------------------------------------------------------------------

## Shows the attempt's state at once (no animation).
func show_attempt(a: WhiteAttempt) -> void:
	board = a.rules as TallyBoard
	show_cells(board.w, board.h, a.state)


func clear() -> void:
	board = null
	super.clear()


## After a move: animates it; after undo or restart: shows the state at once.
func update_attempt(a: WhiteAttempt) -> void:
	var rec := a.record
	var is_move := rec.length() >= 3 and rec.right(1).is_valid_int() and not a.history.is_empty()
	var code: Variant = board.decode_move(rec.right(3)) if is_move else null
	finish_animation()
	if code == null:
		show_values(a.state)
		return
	var before: PackedByteArray = a.history.back()
	if before != shown():
		show_values(before)
	play_move(code)


## Animates a canonical move from the shown state (also used by Best route).
func play_move(code: int) -> void:
	finish_animation()
	animate(to_steps(board.step_traced(shown(), code).steps))


func show_state(s: PackedByteArray) -> void:
	finish_animation()
	show_values(s)


func state() -> PackedByteArray:
	return shown()


# --- hooks -------------------------------------------------------------------------------------------------------

func _resolve_cell_move(cell: int, dir: int) -> int:
	return board.canonical(shown(), cell * 4 + dir)


func _draw_tile_body(rect: Rect2, _value: int, alpha: float) -> void:
	var hot := _hot.has(_cell_of(rect))
	var rad := cell_px * tile_radius
	if hot:
		var glow := Art.color("glow")
		glow.a = 0.35 * alpha
		var g := rect.grow(cell_px * 0.03)
		_box.bg_color = glow
		_box.set_corner_radius_all(int(rad * 1.8))
		draw_style_box(_box, Rect2(g.position - Vector2(0, cell_px * Art.LIFT), g.size + Vector2(0, cell_px * Art.LIFT)))
	Art.draw_depth(self, rect, rad, cell_px, hot, "side_hot" if hot else "side",
			"shadow_deep" if hot else "shadow", alpha)


## Join bars in glaze colour across the gap, so a group reads as one piece and diagonal contact does not join.
func _draw_links(tiles: Array) -> void:
	for ai in tiles.size():
		for bi in range(ai + 1, tiles.size()):
			var a: Dictionary = tiles[ai]
			var b: Dictionary = tiles[bi]
			if a.value != b.value:
				continue
			var d: Vector2 = b.pos - a.pos
			var horizontal := absf(absf(d.x) - 1.0) < 0.02 and absf(d.y) < 0.02
			var vertical := absf(absf(d.y) - 1.0) < 0.02 and absf(d.x) < 0.02
			if not (horizontal or vertical):
				continue
			var ta := Art.top_rect(a.rect, cell_px, _hot.has(_cell_of(a.rect)))
			var tb := Art.top_rect(b.rect, cell_px, _hot.has(_cell_of(b.rect)))
			var ca := ta.get_center()
			var cb := tb.get_center()
			var thick: float = cell_px * JOIN_WIDTH * minf(a.scale, b.scale)
			var r := Rect2(ca.min(cb) - Vector2(thick, thick) / 2.0, (ca - cb).abs() + Vector2(thick, thick))
			var alpha := minf(a.alpha, b.alpha)
			var edge := Art.color("edge")
			edge.a = alpha
			var fill := Art.color("glaze")
			fill.a = alpha
			draw_rect(r.grow(1.5), edge)
			draw_rect(r, fill)


func _draw_tile_face(rect: Rect2, value: int, alpha: float, scale_f: float) -> void:
	var hot := _hot.has(_cell_of(rect))
	var top := Art.top_rect(rect, cell_px, hot)
	var tex := Art.tex("piece_tile_%d%s" % [value, "_hot" if hot else ""])
	if tex != null:
		draw_texture_rect(tex, top, false, Color(1, 1, 1, alpha))
	if Art.numbers:
		Art.draw_badge(self, top, value, cell_px * scale_f, alpha)
