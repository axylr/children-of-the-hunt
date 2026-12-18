extends CanvasLayer
## Interface do protótipo: vida, comida, inventário, dica de interação
## e avisos. Montada em código para ser fácil de trocar no passo 4.

@export var hunter: Hunter

var _hp_bar: ProgressBar
var _food_label: Label
var _inventory_label: Label
var _prompt: Label
var _toast: Label
var _toast_time: float = 0.0


func _ready() -> void:
	layer = 6
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var top_left := VBoxContainer.new()
	top_left.position = Vector2(16, 12)
	root.add_child(top_left)
	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(260, 22)
	_hp_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.85, 0.22, 0.2)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	_hp_bar.add_theme_stylebox_override("fill", fill)
	_hp_bar.add_theme_stylebox_override("background", bg)
	top_left.add_child(_hp_bar)
	_food_label = _make_label(20)
	top_left.add_child(_food_label)

	_inventory_label = _make_label(18)
	_inventory_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_inventory_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_inventory_label.offset_left = -420
	_inventory_label.offset_right = -16
	_inventory_label.offset_top = 12
	root.add_child(_inventory_label)

	_prompt = _make_label(24)
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.offset_left = -300
	_prompt.offset_right = 300
	_prompt.offset_top = -250
	_prompt.offset_bottom = -215
	root.add_child(_prompt)

	_toast = _make_label(24)
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.offset_left = -360
	_toast.offset_right = 360
	_toast.offset_top = 90
	root.add_child(_toast)

	Game.inventory_changed.connect(_refresh_inventory)
	Game.message.connect(_show_toast)
	Game.touch_controls_visibility_changed.connect(func(_v: bool) -> void: _refresh_prompt(hunter.interact_target))
	hunter.health_changed.connect(_on_health_changed)
	hunter.interact_target_changed.connect(_refresh_prompt)
	_refresh_inventory()
	_on_health_changed(hunter.hp, hunter.max_hp)
	_refresh_prompt(null)


func _process(delta: float) -> void:
	if _toast_time > 0.0:
		_toast_time -= delta
		_toast.modulate.a = clampf(_toast_time / 0.5, 0.0, 1.0)


func _make_label(font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _on_health_changed(hp: float, max_hp: float) -> void:
	_hp_bar.max_value = max_hp
	_hp_bar.value = hp


func _refresh_inventory() -> void:
	_food_label.text = "%s: %d" % [Game.FOOD, Game.count(Game.FOOD)]
	var lines: PackedStringArray = []
	for item in Game.inventory:
		if item != Game.FOOD:
			lines.append("%s x%d" % [item, Game.inventory[item]])
	_inventory_label.text = "\n".join(lines)


func _refresh_prompt(target: Node) -> void:
	_prompt.visible = target != null
	if target:
		_prompt.text = "%s  %s" % [Game.interact_hint(), target.interact_prompt()]


func _show_toast(text: String) -> void:
	_toast.text = text
	_toast_time = 3.5
	_toast.modulate.a = 1.0
