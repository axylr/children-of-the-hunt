extends CanvasLayer
## Botão de pausa (canto superior direito, ou Esc/P) e menu de pausa com
## acesso às configurações e à tela inicial.

const TITLE_SCENE := "res://scenes/ui/title_screen.tscn"

var _pause_button: Button
var _menu: PanelContainer
var _settings: SettingsMenu


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_pause_button = UiKit.button("II", toggle_pause, 56)
	_pause_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_pause_button.offset_left = -72
	_pause_button.offset_right = -12
	_pause_button.offset_top = 8
	_pause_button.offset_bottom = 60
	add_child(_pause_button)

	_menu = PanelContainer.new()
	_menu.set_anchors_preset(Control.PRESET_CENTER)
	_menu.custom_minimum_size = Vector2(380, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.08, 0.07, 0.95)
	style.border_color = Color(0.85, 0.7, 0.4)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(24)
	_menu.add_theme_stylebox_override("panel", style)
	_menu.visible = false
	add_child(_menu)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	_menu.add_child(box)
	var title := UiKit.label("Pausado", 30, Color(1, 0.85, 0.5))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	box.add_child(UiKit.button("Continuar", toggle_pause))
	box.add_child(UiKit.button("Configurações", _open_settings))
	box.add_child(UiKit.button("Tela inicial", func() -> void:
		get_tree().paused = false
		Game.ui_open = false
		get_tree().change_scene_to_file(TITLE_SCENE)))
	var note := UiKit.label("O jogo salva na fogueira e ao voltar ao acampamento.", 14, Color(0.75, 0.75, 0.75))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(note)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not (Game.ui_open and not get_tree().paused):
		if _settings:
			_close_settings()
		else:
			toggle_pause()
		get_viewport().set_input_as_handled()


func toggle_pause() -> void:
	var paused := not get_tree().paused
	get_tree().paused = paused
	_menu.visible = paused
	_pause_button.visible = not paused
	if paused:
		_center_menu.call_deferred()
	elif _settings:
		_close_settings()


func _center_menu() -> void:
	_menu.reset_size()
	_menu.position = (get_viewport().get_visible_rect().size - _menu.size) / 2.0


func _open_settings() -> void:
	_menu.visible = false
	_settings = SettingsMenu.new()
	_settings.closed.connect(_close_settings)
	add_child(_settings)


func _close_settings() -> void:
	if _settings:
		_settings.queue_free()
		_settings = null
	_menu.visible = get_tree().paused
	if _menu.visible:
		_center_menu.call_deferred()
