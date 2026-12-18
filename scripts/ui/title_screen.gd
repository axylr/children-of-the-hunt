extends Control
## Tela de início temporária: Continuar, Novo jogo e Configurações.

const GAME_SCENE := "res://scenes/main/main.tscn"

var _buttons: VBoxContainer
var _settings: SettingsMenu
var _t: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = false
	Game.ui_open = false
	Sound.stop_world_audio()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)
	var title := UiKit.label("Children of the Hunt", 56, Color(1, 0.9, 0.65))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.03))
	title.add_theme_constant_override("outline_size", 10)
	box.add_child(title)
	var sub := UiKit.label("protótipo", 20, Color(0.95, 0.9, 0.8))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	box.add_child(Control.new())
	_buttons = VBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 12)
	box.add_child(_buttons)
	if Game.has_save():
		_buttons.add_child(UiKit.button("Continuar", _continue, 320))
	_buttons.add_child(UiKit.button("Novo jogo", _new_game, 320))
	_buttons.add_child(UiKit.button("Configurações", _open_settings, 320))


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	# Fundo provisório: céu ao entardecer, montanhas e chão.
	var s := size
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.36, 0.5, 0.7))
	draw_rect(Rect2(Vector2(0, s.y * 0.45), Vector2(s.x, s.y * 0.3)), Color(0.85, 0.66, 0.5, 0.6))
	var drift := fmod(_t * 10.0, 400.0)
	for i in 6:
		var x := i * 400.0 - drift
		draw_colored_polygon(PackedVector2Array([Vector2(x - 260, s.y * 0.78), Vector2(x, s.y * 0.38), Vector2(x + 260, s.y * 0.78)]), Color(0.17, 0.22, 0.33))
	draw_rect(Rect2(Vector2(0, s.y * 0.78), Vector2(s.x, s.y * 0.22)), Color(0.24, 0.2, 0.14))


func _continue() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)


func _new_game() -> void:
	if Game.has_save() and _buttons.get_child(0).text == "Continuar":
		# Primeiro toque pede confirmação, pois apaga o jogo salvo.
		var b := _buttons.get_child(1) as Button
		if b.text != "Confirmar: apagar save e começar":
			b.text = "Confirmar: apagar save e começar"
			return
	Game.delete_save()
	Game.new_game()
	get_tree().change_scene_to_file(GAME_SCENE)


func _open_settings() -> void:
	_buttons.visible = false
	_settings = SettingsMenu.new()
	_settings.closed.connect(func() -> void:
		_settings.queue_free()
		_settings = null
		_buttons.visible = true)
	add_child(_settings)
