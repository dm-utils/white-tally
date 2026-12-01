class_name ArtOptions
extends PanelContainer
## Options panel (kit design 16.5): theme (only with two or more themes), numbers, close. A dimmer behind it blocks
## the board; keys stay in the panel while it is open.

signal changed()

var dimmer: ColorRect
var theme_btn: Button
var numbers_btn: Button
var close_btn: Button


func _init() -> void:
	dimmer = ColorRect.new()
	dimmer.color = Color(0, 0, 0, 0.4)
	dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.visible = false
	var box := StyleBoxFlat.new()
	box.bg_color = Art.color("linen")
	box.set_corner_radius_all(WhiteTheme.BUTTON_RADIUS)
	box.set_border_width_all(6)
	box.border_color = Art.color("frame")
	box.set_content_margin_all(24)
	add_theme_stylebox_override("panel", box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", WhiteTheme.SPACING)
	add_child(col)
	theme_btn = WhiteUi.button("", _next_theme)
	numbers_btn = WhiteUi.button("", _toggle_numbers)
	close_btn = WhiteUi.button("", close)
	for b in [theme_btn, numbers_btn, close_btn]:
		b.focus_mode = Control.FOCUS_ALL
		b.custom_minimum_size.x = 360
		Art.style_button(b)
		col.add_child(b)
	theme_btn.visible = Art.ids().size() > 1
	visible = false


func open() -> void:
	_texts()
	dimmer.visible = true
	visible = true
	reset_size()
	var vp := get_viewport_rect().size
	position = ((vp - size) / 2.0).round()
	(theme_btn if theme_btn.visible else numbers_btn).grab_focus()


func close() -> void:
	visible = false
	dimmer.visible = false


func _texts() -> void:
	if theme_btn.visible:
		theme_btn.text = WhiteText.t("theme") % Art.theme_name(Art.theme)
	numbers_btn.text = WhiteText.t("numbers_on" if Art.numbers else "numbers_off")
	close_btn.text = WhiteText.t("close")


func _next_theme() -> void:
	var ids := Art.ids()
	Art.set_theme(ids[(ids.find(Art.theme) + 1) % ids.size()])
	_texts()
	changed.emit()


func _toggle_numbers() -> void:
	Art.set_numbers(not Art.numbers)
	_texts()
	changed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey:
		return
	if event.is_action_pressed("ui_cancel"):
		close()
	get_viewport().set_input_as_handled()
