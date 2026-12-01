extends WhiteDayScreen
## White Tally screen: the kit day screen in practice mode with the tile board and the best route.
## Debug (screenshots, nothing saved): -- --shot=<png> --practice [--level=N] [--keys=RB1zLD1] [--lang=en] [--best]
## [--sel=<cell index>] [--safe=l,t,r,b] [--theme=<id>] [--numbers]

var best_btn: Button
var options_btn: Button
var options: WhiteOptionsPanel ## null until first opened


func _game_id() -> String:
	return TallyGame.GAME_ID


func _game_title() -> String:
	return "WHITE TALLY"


func _first_day() -> String:
	return WhiteDaily.today() # kit needs a value; no daily puzzle in phase 1


func _texts() -> Dictionary:
	return TallyStrings.TEXT


func _practice_only() -> bool:
	return true


func _load_practice(index: int) -> Array:
	return TallyGame.store().practice_set(index)


func _practice_count() -> int:
	return TallyGame.store().practice_count()


func _load_day(_d: String) -> Array:
	return []


func _count_mode(_is_practice: bool) -> int:
	return WhiteAttempt.CountMode.FINAL_ONLY


func _new_attempt(puzzle: Dictionary, mode: int) -> WhiteAttempt:
	return WhiteAttempt.new(puzzle.board, mode)


func _make_view() -> Control:
	var v := TallyBoardView.new()
	v.move_chosen.connect(_on_move)
	v.finished.connect(_on_view_finished)
	return v


func _use_safe_area() -> bool:
	return true


func _max_content_width() -> int:
	return 720


func _view_show(a: WhiteAttempt) -> void:
	view.show_attempt(a)


func _view_clear() -> void:
	view.clear()


func _view_update(a: WhiteAttempt) -> void:
	view.update_attempt(a)


func _extra_buttons() -> Array[Button]:
	best_btn = WhiteUi.button("", _show_best)
	refreshed.connect(func() -> void: best_btn.text = WhiteText.t("best_route"))
	options_btn = WhiteUi.button("", _open_options)
	lang_btn.get_parent().add_child(options_btn)
	view.resized.connect(backdrop.queue_redraw)
	refreshed.connect(_on_art_refreshed)
	return [best_btn]


# --- art layer (kit design 16.2) ---------------------------------------------------------------------------------

## Theme from settings and debug args; backdrop behind the column.
func _make_backdrop() -> Control:
	Art.init(_debug)
	var bd := ArtBackdrop.new()
	bd.frame_rect = _frame_rect
	bd.cup_rect = _cup_rect
	return bd


func _style_screen() -> void:
	Art.style_label(title, "text")
	Art.style_label(subtitle, "dim")
	Art.style_label(counter, "text")
	Art.style_label(par_label, "dim")
	Art.style_label(clock_label, "dim")
	Art.style_label(message, "text")
	var all: Array[Button] = [mode_btn, lang_btn, options_btn, undo_btn, restart_btn, share_btn, next_btn, best_btn]
	all.append_array(tabs)
	for b in all:
		Art.style_button(b)


func _open_options() -> void:
	var state := {"themes": Art.ids(), "theme": Art.theme, "numbers": Art.numbers, "motion": Art.motion}
	options = WhiteOptionsPanel.open(self, state, Art.colors(), Art.theme_name)
	options.changed.connect(_on_option)


func _on_option(key: String, value: Variant) -> void:
	match key:
		"theme":
			Art.set_theme(str(value))
		"numbers":
			Art.set_numbers(bool(value))
		"motion":
			Art.set_motion(bool(value))
	restyle()
	backdrop.queue_redraw()
	(backdrop as ArtBackdrop).steam.refresh()


func _on_art_refreshed() -> void:
	options_btn.text = WhiteText.t("options")
	backdrop.queue_redraw()


func _frame_rect() -> Rect2:
	var r: Rect2 = view.frame_rect()
	if not r.has_area():
		return r
	return Rect2(r.position + view.global_position - backdrop.global_position, r.size)


## Cup beside the column when there is room (wide screens), else in the title row between title and buttons.
func _cup_rect() -> Rect2:
	var at := backdrop.global_position
	var sz := ArtBackdrop.CUP_SIZE
	var col := view.get_global_rect()
	var right := backdrop.size.x - (col.end.x - at.x)
	var fr := _frame_rect()
	if right >= sz.x + 48.0 and fr.has_area():
		return Rect2(Vector2(col.end.x - at.x + (right - sz.x) / 2.0, fr.position.y), sz)
	var small := sz * 0.82
	var x_end := lang_btn.global_position.x - at.x - 12.0
	var x_title := title.global_position.x - at.x + title.get_minimum_size().x + 12.0
	if x_end - small.x < x_title:
		return Rect2()
	return Rect2(Vector2(x_end - small.x, title.global_position.y - at.y - 18.0), small)


func _hint_text() -> String:
	return WhiteText.t("hint")


## Dead end notice (design 2.8), shown when the animation is done.
func _play_message(a: WhiteAttempt) -> String:
	if view.busy():
		return ""
	var b := a.rules as TallyBoard
	if a.moves_made > 0 and b.is_dead_end(a.state):
		return WhiteText.t("dead_end")
	return ""


func _key_move(event: InputEventKey) -> Variant:
	return view.key_move(event)


func _on_view_finished() -> void:
	if not puzzles.is_empty() and not _replaying:
		_refresh()


func _on_debug_extra() -> void:
	if _debug.has("sel"):
		view.debug_select(int(_debug.sel))
	if _debug.has("best"):
		for m in puzzles[level].path:
			_on_move(m)


## Plays the stored solution from the start; the attempt itself is not changed.
func _show_best() -> void:
	if _replaying:
		return
	_replaying = true
	view.input_enabled = false
	var p: Dictionary = puzzles[level]
	view.show_state((p.board as TallyBoard).start)
	await get_tree().create_timer(0.6).timeout
	for m in p.path:
		if not _replaying:
			break
		view.play_move(m)
		while view.busy() and _replaying:
			await get_tree().process_frame
		await get_tree().create_timer(0.35).timeout
	view.input_enabled = true
	if _replaying:
		_replaying = false
		view.show_state(attempts[level].state)
