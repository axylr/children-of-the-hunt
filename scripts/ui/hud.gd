extends CanvasLayer
## Interface do protótipo: vida, comida, inventário, relógio, missão,
## vida do chefe, dica de interação, avisos e janelas de diálogo.
## Montada em código para ser fácil de trocar no passo 4.

@export var hunter: Hunter

var _hp_bar: ProgressBar
var _food_label: Label
var _inventory_label: Label
var _prompt: Label
var _toast: Label
var _toast_time: float = 0.0
var _clock: Label
## Clima e efeitos ativos (buffs).
var _status_label: Label
var _quest_label: Label
var _companion_label: Label
var _boss_box: VBoxContainer
var _boss_bar: ProgressBar
var _dialog: PanelContainer
var _dialog_title: Label
var _dialog_text: Label
var _dialog_buttons: HFlowContainer


func _ready() -> void:
	add_to_group("hud")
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
	_clock = _make_label(18)
	top_left.add_child(_clock)
	_status_label = _make_label(15)
	_status_label.add_theme_color_override("font_color", Color(0.8, 0.9, 1.0))
	top_left.add_child(_status_label)
	_quest_label = _make_label(17)
	_quest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_label.custom_minimum_size = Vector2(340, 0)
	_quest_label.add_theme_color_override("font_color", Color(1, 0.88, 0.5))
	top_left.add_child(_quest_label)
	_companion_label = _make_label(15)
	_companion_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_companion_label.custom_minimum_size = Vector2(340, 0)
	_companion_label.add_theme_color_override("font_color", Color(0.75, 0.95, 1.0))
	top_left.add_child(_companion_label)

	_boss_box = VBoxContainer.new()
	_boss_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_box.offset_left = -260
	_boss_box.offset_right = 260
	_boss_box.offset_top = 40
	_boss_box.visible = false
	root.add_child(_boss_box)
	var boss_name := _make_label(18)
	boss_name.text = BossBeast.DISPLAY_NAME
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_box.add_child(boss_name)
	_boss_bar = ProgressBar.new()
	_boss_bar.custom_minimum_size = Vector2(520, 16)
	_boss_bar.show_percentage = false
	var boss_fill := StyleBoxFlat.new()
	boss_fill.bg_color = Color(0.45, 0.8, 1.0)
	_boss_bar.add_theme_stylebox_override("fill", boss_fill)
	_boss_bar.add_theme_stylebox_override("background", bg)
	_boss_box.add_child(_boss_bar)

	_inventory_label = _make_label(18)
	_inventory_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_inventory_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_inventory_label.offset_left = -420
	_inventory_label.offset_right = -16
	_inventory_label.offset_top = 66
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
	_toast.offset_left = -270
	_toast.offset_right = 270
	_toast.offset_top = 96
	root.add_child(_toast)

	_build_dialog(root)

	Game.inventory_changed.connect(_refresh_inventory)
	Game.quest_changed.connect(_refresh_quest)
	Game.inventory_changed.connect(_refresh_quest)
	Camp.contracts_changed.connect(_refresh_quest)
	Weather.changed.connect(func(_id: String) -> void: _refresh_status())
	Camp.buffs_changed.connect(_refresh_status)
	_refresh_status()
	Game.time_changed.connect(func(_d: int, _h: float) -> void: _clock.text = Game.clock_text())
	watch_boss.call_deferred()
	Game.companion_changed.connect(func(_s: CreatureSpecies) -> void: _refresh_companions())
	Game.cub_changed.connect(_refresh_companions)
	Game.pets_changed.connect(_refresh_companions)
	Game.period_changed.connect(func(_n: bool) -> void: _refresh_companions())
	_refresh_companions()
	Game.message.connect(_show_toast)
	Game.touch_controls_visibility_changed.connect(func(_v: bool) -> void: _refresh_prompt(hunter.interact_target))
	hunter.health_changed.connect(_on_health_changed)
	hunter.interact_target_changed.connect(_refresh_prompt)
	_refresh_inventory()
	_on_health_changed(hunter.hp, hunter.max_hp)
	_refresh_prompt(null)
	_refresh_quest()
	_clock.text = Game.clock_text()


func _process(delta: float) -> void:
	if not Camp.buffs.is_empty() and Engine.get_process_frames() % 30 == 0:
		_refresh_status()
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
	lines.append("Bolsa %d/%d" % [Game.bag_used(), Camp.bag_capacity()])
	_inventory_label.text = "\n".join(lines)


func _refresh_status() -> void:
	var parts: PackedStringArray = []
	if Weather.current != "limpo":
		parts.append(Weather.display_name())
	if not Camp.buffs.is_empty():
		parts.append("Efeitos: " + Camp.buffs_text())
	_status_label.text = "  |  ".join(parts)
	_status_label.visible = not parts.is_empty()


func _refresh_prompt(target: Node) -> void:
	_prompt.visible = target != null and not Game.ui_open
	if target:
		_prompt.text = "%s  %s" % [Game.interact_hint(), target.interact_prompt()]


func _show_toast(text: String) -> void:
	_toast.text = text
	_toast_time = 3.5
	_toast.modulate.a = 1.0


func _refresh_quest() -> void:
	var lines: PackedStringArray = []
	if not Game.quest.is_empty():
		var progress: int = Game.count(Game.quest.target) if Game.quest.type == "collect" else int(Game.quest.progress)
		var done := " (volte ao Xamã)" if Game.quest_ready() else ""
		lines.append("Missão: %s %d/%d%s" % [Game.quest.text, mini(progress, int(Game.quest.amount)), int(Game.quest.amount), done])
	var c := Camp.contract
	if not c.is_empty():
		var done := " (entregue no mural)" if Camp.contract_ready() else ""
		lines.append("Contrato: %s %d/%d%s" % [c.text, mini(int(c.progress), int(c.amount)), int(c.amount), done])
	_quest_label.text = "\n".join(lines)


func watch_boss() -> void:
	var boss := get_tree().get_first_node_in_group("boss") as BossBeast
	_boss_box.visible = false
	if not boss or boss.is_queued_for_deletion():
		var director := get_tree().get_first_node_in_group("hunt_director") as HuntDirector
		boss = director.get_boss() if director else null
	if not boss:
		return
	boss.awakened.connect(func(awake: bool) -> void: _boss_box.visible = awake)
	boss.health_changed.connect(func(hp: float, max_hp: float) -> void:
		_boss_bar.max_value = max_hp
		_boss_bar.value = hp)
	_boss_bar.max_value = BossBeast.MAX_HP
	_boss_bar.value = boss.hp


# --- Janela de diálogo ---------------------------------------------------------

func _build_dialog(root: Control) -> void:
	_dialog = PanelContainer.new()
	_dialog.set_anchors_preset(Control.PRESET_CENTER)
	_dialog.custom_minimum_size = Vector2(640, 0)
	_dialog.offset_left = -320
	_dialog.offset_right = 320
	_dialog.offset_top = -200
	_dialog.offset_bottom = 120
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.09, 0.08, 0.92)
	style.border_color = Color(0.85, 0.7, 0.4)
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(20)
	_dialog.add_theme_stylebox_override("panel", style)
	_dialog.visible = false
	root.add_child(_dialog)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	_dialog.add_child(box)
	_dialog_title = _make_label(26)
	_dialog_title.add_theme_color_override("font_color", Color(1, 0.85, 0.5))
	box.add_child(_dialog_title)
	_dialog_text = _make_label(19)
	_dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialog_text.custom_minimum_size = Vector2(600, 0)
	box.add_child(_dialog_text)
	# Vários botões quebram em linhas (menus de estoque, alquimia, mural).
	_dialog_buttons = HFlowContainer.new()
	_dialog_buttons.alignment = FlowContainer.ALIGNMENT_CENTER
	_dialog_buttons.custom_minimum_size = Vector2(600, 0)
	_dialog_buttons.add_theme_constant_override("h_separation", 12)
	_dialog_buttons.add_theme_constant_override("v_separation", 10)
	box.add_child(_dialog_buttons)


## Abre uma janela com título, texto e botões ([rótulo, Callable], ...).
## Qualquer botão fecha a janela antes de chamar sua ação.
func show_dialog(title: String, text: String, buttons: Array) -> void:
	_dialog_title.text = title
	_dialog_text.text = text
	for child in _dialog_buttons.get_children():
		child.queue_free()
	for entry in buttons:
		var button := Button.new()
		button.text = entry[0]
		button.custom_minimum_size = Vector2(0, 56)
		button.add_theme_font_size_override("font_size", 20)
		for state_name in ["normal", "hover", "pressed", "focus"]:
			var bs := StyleBoxFlat.new()
			bs.bg_color = Color(0.55, 0.4, 0.2) if state_name != "pressed" else Color(0.75, 0.55, 0.25)
			if state_name == "hover":
				bs.bg_color = Color(0.65, 0.48, 0.24)
			bs.set_corner_radius_all(8)
			bs.content_margin_left = 18
			bs.content_margin_right = 18
			button.add_theme_stylebox_override(state_name, bs)
		var action: Callable = entry[1]
		button.pressed.connect(func() -> void:
			close_dialog()
			action.call())
		_dialog_buttons.add_child(button)
	_dialog.visible = true
	_dialog.reset_size()
	_center_dialog.call_deferred()
	Game.ui_open = true
	_refresh_prompt(null)


func _center_dialog() -> void:
	_dialog.reset_size()
	var screen := get_viewport().get_visible_rect().size
	_dialog.position = Vector2((screen.x - _dialog.size.x) / 2.0, maxf((screen.y - _dialog.size.y) / 2.0 - 60.0, 10.0))


func close_dialog() -> void:
	_dialog.visible = false
	Game.ui_open = false
	_refresh_prompt(hunter.interact_target)


func _unhandled_input(event: InputEvent) -> void:
	if _dialog.visible and event.is_action_pressed("ui_cancel"):
		close_dialog()
		get_viewport().set_input_as_handled()


func _refresh_companions() -> void:
	var lines: PackedStringArray = []
	var c := Game.companion
	if c:
		var extra := ""
		if c.tame_role == "mount":
			extra = " - %s para voltar" % ("Assoviar" if Game.touch_controls_visible else "[Q] assoviar")
		elif c.tame_role == "support":
			extra = " (%s)" % c.support_description()
		lines.append("Companheiro: %s, %s%s" % [c.display_name, c.role_name(), extra])
	if Game.has_cub():
		var sp: CreatureSpecies = Game.cub.species
		lines.append("Filhote de %s: dia %d/%d, %s" % [sp.display_name, Game.cub_days(), Game.CUB_DAYS_TO_PET,
				"alimentado" if Game.cub.fed else "com fome (%s)" % sp.cub_food])
	for p in Game.pets:
		lines.append("Pet: %s" % p.display_name)
	_companion_label.text = "\n".join(lines)
