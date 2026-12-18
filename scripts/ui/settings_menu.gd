class_name SettingsMenu
extends PanelContainer
## Menu de configuração com as abas Sistema, Vídeo, Sons e Controles.
## Usado pela tela inicial e pelo menu de pausa. Tudo é salvo na hora.

signal closed

var _tabs: TabContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_left = 40
	offset_right = -40
	offset_top = 24
	offset_bottom = -24
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.08, 0.07, 0.97)
	style.border_color = Color(0.85, 0.7, 0.4)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(16)
	add_theme_stylebox_override("panel", style)

	var outer := VBoxContainer.new()
	add_child(outer)
	var header := HBoxContainer.new()
	outer.add_child(header)
	var title := UiKit.label("Configurações", 26, Color(1, 0.85, 0.5))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(UiKit.button("Voltar", func() -> void: closed.emit()))

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.add_theme_font_size_override("font_size", 20)
	outer.add_child(_tabs)
	_build()


func _build() -> void:
	var current := _tabs.current_tab
	for child in _tabs.get_children():
		_tabs.remove_child(child)
		child.queue_free()
	_tabs.add_child(_system_tab())
	_tabs.add_child(_video_tab())
	_tabs.add_child(_sound_tab())
	_tabs.add_child(_controls_tab())
	if current >= 0:
		_tabs.current_tab = current


func _page(tab_name: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = tab_name
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	scroll.add_child(box)
	return box


func _system_tab() -> Control:
	var box := _page("Sistema")
	box.add_child(UiKit.check_row("Mostrar FPS e posição", Settings.show_fps,
			func(v: bool) -> void: Settings.set_value("show_fps", v)))
	box.add_child(UiKit.check_row("Botão do painel de desenvolvedor (DEV)", Settings.show_dev_button,
			func(v: bool) -> void: Settings.set_value("show_dev_button", v)))
	box.add_child(UiKit.check_row("Mostrar controles de toque na tela", Game.touch_controls_visible,
			func(v: bool) -> void: Game.touch_controls_visible = v))
	box.add_child(UiKit.button("Restaurar configurações padrão", func() -> void:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
		for key in ["show_fps", "show_dev_button"]:
			Settings.set(key, true)
		Settings.graphics_quality = 2
		Settings.sim_distance = 1
		Settings.max_creatures = 1
		Settings.max_clues = 1
		Settings.fps_limit = 1
		for bus_name in Settings.AUDIO_BUSES:
			Settings.volumes[bus_name] = 0.8
		Settings.move_mode = "buttons"
		Settings.jump_mode = "button"
		Settings.set_value("show_fps", true)
		_build.call_deferred()))
	return box.get_parent()


func _video_tab() -> Control:
	var box := _page("Vídeo")
	box.add_child(UiKit.option_row("Qualidade gráfica", Settings.QUALITY_NAMES, Settings.graphics_quality,
			func(i: int) -> void: Settings.set_value("graphics_quality", i),
			"Baixa tira camadas de fundo e efeitos (números, folhas, brilhos)."))
	box.add_child(UiKit.option_row("Distância de cálculo", Settings.SIM_DISTANCE_NAMES, Settings.sim_distance,
			func(i: int) -> void: Settings.set_value("sim_distance", i),
			"Moitas, nuvens, feras e rastros longe do caçador param de ser calculados e desenhados."))
	box.add_child(UiKit.option_row("Limite de feras ativas", Settings.MAX_CREATURES.map(func(n: int) -> String: return str(n)),
			Settings.max_creatures, func(i: int) -> void: Settings.set_value("max_creatures", i)))
	box.add_child(UiKit.option_row("Limite de rastros no chão", Settings.MAX_CLUES.map(func(n: int) -> String: return str(n)),
			Settings.max_clues, func(i: int) -> void: Settings.set_value("max_clues", i)))
	box.add_child(UiKit.option_row("Limite de FPS", Settings.FPS_NAMES, Settings.fps_limit,
			func(i: int) -> void: Settings.set_value("fps_limit", i), "30 FPS economiza bateria no celular."))
	return box.get_parent()


func _sound_tab() -> Control:
	var box := _page("Sons")
	var labels := {"Música": "Música", "Ambiente": "Ambiente", "Esconderijos": "Esconderijos (moitas, nuvens)",
			"Sistema": "Sistema e interações", "Monstros": "Monstros"}
	for bus_name in Settings.AUDIO_BUSES:
		var b: String = bus_name
		box.add_child(UiKit.slider_row(labels[b], Settings.volumes[b],
				func(v: float) -> void: Settings.set_volume(b, v),
				func() -> void: Settings.play_test_sound(b)))
	box.add_child(UiKit.label("Os sons definitivos chegam com a arte (passo 4). Por enquanto, \"Testar\" toca um bipe no canal.", 15, Color(0.8, 0.8, 0.8)))
	return box.get_parent()


func _controls_tab() -> Control:
	var box := _page("Controles")
	box.add_child(UiKit.option_row("Movimento", ["Setas < >", "Joystick"], 1 if Settings.move_mode == "joystick" else 0,
			func(i: int) -> void:
				Settings.set_value("move_mode", "joystick" if i == 1 else "buttons")
				_build.call_deferred()))
	if Settings.move_mode == "joystick":
		box.add_child(UiKit.option_row("Pulo", ["Botão (perto da esquiva)", "Pelo joystick (empurrar para cima)"],
				1 if Settings.jump_mode == "joystick" else 0,
				func(i: int) -> void: Settings.set_value("jump_mode", "joystick" if i == 1 else "button")))
	else:
		box.add_child(UiKit.label("Pulo: botão \"Pular\" perto da esquiva. Escolha o joystick para poder pular empurrando para cima.", 15, Color(0.8, 0.8, 0.8)))
	box.add_child(UiKit.label("No PC: A/D andar, W pular, Shift correr, K esquivar, J atacar, E usar, Q assoviar, Esc pausar.", 15, Color(0.8, 0.8, 0.8)))
	return box.get_parent()
