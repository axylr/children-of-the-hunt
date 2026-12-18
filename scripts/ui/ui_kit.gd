class_name UiKit
extends RefCounted
## Peças de interface reaproveitadas pelos menus (tamanhos pensados para toque).


static func label(text: String, font_size: int = 18, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func button(text: String, action: Callable, min_width: float = 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(func() -> void: Sound.play("ui_clique"))
	b.custom_minimum_size = Vector2(min_width, 52)
	b.add_theme_font_size_override("font_size", 20)
	b.focus_mode = Control.FOCUS_NONE
	for state_name in ["normal", "hover", "pressed", "disabled"]:
		var bs := StyleBoxFlat.new()
		bs.bg_color = {"normal": Color(0.5, 0.36, 0.18), "hover": Color(0.6, 0.44, 0.22),
				"pressed": Color(0.72, 0.53, 0.26), "disabled": Color(0.3, 0.28, 0.25)}[state_name]
		bs.set_corner_radius_all(8)
		bs.content_margin_left = 18
		bs.content_margin_right = 18
		b.add_theme_stylebox_override(state_name, bs)
	b.pressed.connect(action)
	return b


static func _row(title: String, hint: String = "") -> Array:
	var box := VBoxContainer.new()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var l := label(title, 19)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	if hint != "":
		box.add_child(label(hint, 14, Color(0.75, 0.75, 0.75)))
	return [box, row]


static func option_row(title: String, options: Array, selected: int, on_select: Callable, hint: String = "") -> Control:
	var parts := _row(title, hint)
	var opt := OptionButton.new()
	opt.custom_minimum_size = Vector2(300, 48)
	opt.add_theme_font_size_override("font_size", 18)
	opt.focus_mode = Control.FOCUS_NONE
	for o in options:
		opt.add_item(str(o))
	opt.get_popup().add_theme_font_size_override("font_size", 22)
	opt.selected = selected
	opt.item_selected.connect(on_select)
	parts[1].add_child(opt)
	return parts[0]


static func check_row(title: String, value: bool, on_toggle: Callable) -> Control:
	var parts := _row(title)
	var check := CheckButton.new()
	check.button_pressed = value
	check.focus_mode = Control.FOCUS_NONE
	check.custom_minimum_size = Vector2(80, 48)
	check.toggled.connect(on_toggle)
	parts[1].add_child(check)
	return parts[0]


static func slider_row(title: String, value: float, on_change: Callable, on_test: Callable) -> Control:
	var parts := _row(title)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(300, 48)
	slider.focus_mode = Control.FOCUS_NONE
	var pct := label("%d%%" % roundi(value * 100), 18)
	pct.custom_minimum_size = Vector2(60, 0)
	slider.value_changed.connect(func(v: float) -> void:
		pct.text = "%d%%" % roundi(v * 100)
		on_change.call(v))
	parts[1].add_child(slider)
	parts[1].add_child(pct)
	parts[1].add_child(button("Testar", on_test))
	return parts[0]
