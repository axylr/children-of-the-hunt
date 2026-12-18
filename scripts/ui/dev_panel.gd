extends CanvasLayer
## Painel de desenvolvedor para testes (botão DEV no topo da tela ou F1).
## Permite forçar a roleta, criar feras, mexer no tempo, itens, doma,
## filhote, chefe e salvamento, sem depender da aleatoriedade.
## Para tirar do jogo final, desligue "enabled" na cena principal.

@export var enabled: bool = true
@export var hunter: Hunter
@export var director: HuntDirector
@export var companions: CompanionManager

var _panel: PanelContainer
var _status: Label
var _toggle_button: Button
var _content: VBoxContainer


func _ready() -> void:
	layer = 30
	if not enabled:
		return
	_toggle_button = _make_button("DEV", toggle)
	_toggle_button.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toggle_button.offset_left = 160
	_toggle_button.offset_right = 230
	_toggle_button.offset_top = 4
	_toggle_button.custom_minimum_size = Vector2(70, 40)
	add_child(_toggle_button)
	_toggle_button.visible = Settings.show_dev_button
	Settings.changed.connect(func() -> void: _toggle_button.visible = Settings.show_dev_button)
	_build_panel.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if enabled and Settings.show_dev_button and event.is_action_pressed("toggle_dev_panel"):
		toggle()


func _process(_delta: float) -> void:
	if _panel and _panel.visible:
		_status.text = _status_text()


func toggle() -> void:
	if not _panel:
		return
	_panel.visible = not _panel.visible
	Game.ui_open = _panel.visible
	if _panel.visible:
		_rebuild()


func _status_text() -> String:
	return "x %d  |  %s  |  roleta: %s  |  filhote: %s  |  anomalia: %s  |  deus: %s  |  relógio: %s" % [
		roundi(hunter.global_position.x), Game.clock_text(),
		{"": "normal", "aggressive": "sempre agressiva", "passive": "sempre passiva"}[Game.debug_force_temperament],
		"sempre" if Game.debug_cub_chance >= 1.0 else "normal",
		"normal" if Game.debug_anomaly_chance < 0.0 else ("sempre" if Game.debug_anomaly_chance >= 1.0 else "nunca"),
		"sim" if Game.debug_god_mode else "não",
		"parado" if Game.debug_clock_paused else "andando"]


# --- Montagem -------------------------------------------------------------------

func _build_panel() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.offset_left = 24
	_panel.offset_right = -24
	_panel.offset_top = 50
	_panel.offset_bottom = -16
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.07, 0.1, 0.94)
	style.border_color = Color(0.4, 0.8, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(14)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.visible = false
	add_child(_panel)

	var outer := VBoxContainer.new()
	_panel.add_child(outer)
	var header := HBoxContainer.new()
	outer.add_child(header)
	var title := Label.new()
	title.text = "Painel de desenvolvedor"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.5, 0.85, 1.0))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(_make_button("Fechar", toggle))
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 14)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	outer.add_child(_status)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 6)
	scroll.add_child(_content)


## Remonta os botões (os rótulos mostram o estado atual das opções).
func _rebuild() -> void:
	for child in _content.get_children():
		child.queue_free()

	_section("Roleta e chances", [
		["Roleta: " + {"": "normal", "aggressive": "sempre agressiva", "passive": "sempre passiva"}[Game.debug_force_temperament], func() -> void:
			Game.debug_force_temperament = {"": "aggressive", "aggressive": "passive", "passive": ""}[Game.debug_force_temperament]],
		["Filhote: " + ("sempre" if Game.debug_cub_chance >= 1.0 else "normal"), func() -> void:
			Game.debug_cub_chance = -1.0 if Game.debug_cub_chance >= 1.0 else 1.0],
		["Anomalia: " + ("normal" if Game.debug_anomaly_chance < 0.0 else ("sempre" if Game.debug_anomaly_chance >= 1.0 else "nunca")), func() -> void:
			Game.debug_anomaly_chance = 1.0 if Game.debug_anomaly_chance < 0.0 else (0.0 if Game.debug_anomaly_chance >= 1.0 else -1.0)],
	])

	for species in _all_species():
		var sp := species
		_section("Criar %s (%s)" % [sp.display_name, sp.role_name()], [
			["Agressiva", func() -> void: _spawn(sp, Creature.State.AGGRESSIVE, false)],
			["Passiva", func() -> void: _spawn(sp, Creature.State.PASSIVE, false)],
			["Filhote", func() -> void: _spawn(sp, Creature.State.PASSIVE, true)],
			["Domar agora", func() -> void:
				Game.set_companion(sp)
				Game.toast("%s é seu companheiro (%s)." % [sp.display_name, sp.role_name()])],
			["Adotar filhote", func() -> void:
				Game.adopt_cub(sp)
				Game.toast("Filhote de %s adotado." % sp.display_name)],
		], false)

	_section("Feras no cenário", [
		["Forçar fuga (mais perto)", _force_flee],
		["Eliminar todas", func() -> void:
			for c in get_tree().get_nodes_in_group("creatures"):
				c.queue_free()],
		["Encher moitas", func() -> void:
			for b in get_tree().get_nodes_in_group("hiding_bushes"):
				b.hide_creature()],
		["Nuvem com sombra aqui", func() -> void:
			if not director.sky_species.is_empty():
				director._add_cloud(hunter.global_position.x + 150.0, director.sky_species[0])],
		["Emboscada da volta a pé", director.force_ambush],
	])

	_section("Caçador", [
		["Modo deus: " + ("sim" if Game.debug_god_mode else "não"), func() -> void: Game.debug_god_mode = not Game.debug_god_mode],
		["Curar", hunter.heal_full],
		["Desmaiar", func() -> void:
			var was := Game.debug_god_mode
			Game.debug_god_mode = false
			hunter._invulnerable = 0.0
			hunter.take_damage(9999.0, hunter.global_position.x)
			Game.debug_god_mode = was],
		["Assoviar", companions.whistle],
		["Remover companheiro", func() -> void: Game.set_companion(null)],
	])

	var bounds := director.region.get_bounds()
	_section("Teletransporte", [
		["Acampamento", func() -> void: _teleport(hunter.respawn_x)],
		["Meio da região", func() -> void: _teleport((bounds.x + bounds.y) / 2.0)],
		["Perto do chefe", func() -> void: _teleport(bounds.y - 1100.0)],
		["< 500", func() -> void: _teleport(hunter.global_position.x - 500.0)],
		["500 >", func() -> void: _teleport(hunter.global_position.x + 500.0)],
	])

	_section("Tempo", [
		["Relógio: " + ("parado" if Game.debug_clock_paused else "andando"), func() -> void: Game.debug_clock_paused = not Game.debug_clock_paused],
		["+1 hora", func() -> void: Game.advance_time(1.0)],
		["Pular para " + ("o dia" if Game.is_night() else "a noite"), Game.rest_until_next_period],
		["+1 dia", func() -> void:
			Game.rest_until_next_period()
			Game.rest_until_next_period()],
	])

	_section("Itens", [
		["+10 Frutas", func() -> void: Game.add_item(Game.FOOD, 10)],
		["+10 Carne crua", func() -> void: Game.add_item("Carne crua", 10)],
		["+1 Talismã", func() -> void: Game.add_item(Game.TALISMAN, 1)],
		["Limpar inventário", func() -> void:
			Game.inventory = {Game.FOOD: 0}
			Game.inventory_changed.emit()],
	])

	_section("Filhote", [
		["Alimentar", func() -> void:
			if Game.has_cub():
				Game.cub.fed = true
				Game.cub_changed.emit()],
		["+1 dia (alimentado)", _cub_day],
		["Virar pet agora", func() -> void:
			if Game.has_cub():
				Game.cub.adopted_day = Game.day - Game.CUB_DAYS_TO_PET
				Game.cub.fed = true
				Game.rest_until_next_period()],
		["Perder filhote", func() -> void: Game.lose_cub("comando do painel")],
		["Remover pets", func() -> void:
			Game.pets.clear()
			Game.pets_changed.emit()],
	])

	_section("Chefe e missões", [
		["Recriar chefe", func() -> void:
			Game.set_boss_defeated(false)
			director.respawn_boss()],
		["Chefe com 10% de vida", func() -> void:
			var boss := director.get_boss()
			if boss:
				boss.hp = BossBeast.MAX_HP * 0.1
				boss.health_changed.emit(boss.hp, BossBeast.MAX_HP)],
		["Derrotar chefe", func() -> void:
			var boss := director.get_boss()
			if boss and boss.phase != BossBeast.Phase.DEAD:
				boss._die()],
		["Completar missão", func() -> void:
			if not Game.quest.is_empty():
				if Game.quest.type == "collect":
					Game.add_item(Game.quest.target, int(Game.quest.amount))
				else:
					Game.quest.progress = int(Game.quest.amount)
				Game.quest_changed.emit()],
		["Descartar missão", func() -> void: Game.set_quest({})],
	])

	var weather_buttons: Array = []
	for id in Weather.WEATHERS:
		var wid: String = id
		weather_buttons.append([("● " if Weather.current == wid else "") + Weather.WEATHERS[wid].name, func() -> void:
			Weather.set_weather(wid)])
	weather_buttons.append(["Travar clima: %s" % ("sim" if Weather.debug_lock != "" else "não"), func() -> void:
		Weather.debug_lock = "" if Weather.debug_lock != "" else Weather.current])
	_section("Clima (%s)" % Weather.display_name(), weather_buttons)

	_section("Calendário (%s, dia %d da temporada, ano %d)" % [Game.season_name(), Game.day_of_season(), Game.year()], [
		["Próxima temporada", func() -> void:
			Game.advance_time(24.0 * (Game.DAYS_PER_SEASON - Game.day_of_season() + 1))],
		["+1 dia", func() -> void: Game.advance_time(24.0)],
	])

	_section("Acampamento (tenda nível %d, bolsa %d/%d)" % [Camp.tent_level + 1, Game.bag_used(), Camp.bag_capacity()], [
		["Materiais de tudo x5", func() -> void:
			for item in ["Couro de javali", "Musgo macio", "Presa", "Pele de névoa", "Pena negra"]:
				Camp.stash[item] = int(Camp.stash.get(item, 0)) + 5
			Camp.stash_changed.emit()
			Game.toast("+5 de cada material no estoque.")],
		["Melhorar tenda grátis", func() -> void:
			if Camp.tent_level + 1 < Camp.TENT_LEVELS.size():
				Camp.tent_level += 1
				Camp.stash_changed.emit()
				Game.inventory_changed.emit()],
		["Todos os buffs", func() -> void:
			for b in ["attack", "speed", "defense", "weather"]:
				Camp.apply_buff(b, {"attack": 1.3, "speed": 1.2, "defense": 0.7, "weather": 1.0}[b], Camp.BUFF_TIME)],
		["+3 Poções", func() -> void: Game.add_item(Camp.POTION, 3)],
		["Todos os troféus na bolsa", func() -> void:
			for t in Camp.TROPHIES:
				if not Camp.trophies.has(t.item):
					Game.add_item(t.item, 1)],
		["Completar contrato", func() -> void:
			if not Camp.contract.is_empty():
				Camp.contract.progress = int(Camp.contract.amount)
				Camp.contracts_changed.emit()],
	])

	_section("Som (últimos: %s)" % (", ".join(Sound.recent) if not Sound.recent.is_empty() else "nenhum"), [
		["Bipes provisórios: %s" % ("ligados" if Sound.placeholder_beeps else "desligados"), func() -> void:
			Sound.placeholder_beeps = not Sound.placeholder_beeps],
		["Música: %s" % (Sound.current_music() if Sound.current_music() != "" else "nenhuma"), func() -> void:
			Sound.refresh_world_audio()],
	])

	_section("Salvamento", [
		["Salvar agora", func() -> void: Game.toast("Jogo salvo." if Game.save_game() else "Falha ao salvar.")],
		["Carregar save", func() -> void:
			Game.ui_open = false
			get_tree().reload_current_scene()],
		["Apagar save e recomeçar", func() -> void:
			Game.delete_save()
			Game.new_game()
			Game.ui_open = false
			get_tree().reload_current_scene()],
	])


func _section(title: String, buttons: Array, rebuild_after: bool = true) -> void:
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color(1, 0.85, 0.5))
	_content.add_child(label)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	_content.add_child(flow)
	for entry in buttons:
		var action: Callable = entry[1]
		flow.add_child(_make_button(entry[0], func() -> void:
			action.call()
			if rebuild_after:
				_rebuild.call_deferred()))


func _make_button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 48)
	b.add_theme_font_size_override("font_size", 16)
	b.focus_mode = Control.FOCUS_NONE
	for state_name in ["normal", "hover", "pressed"]:
		var bs := StyleBoxFlat.new()
		bs.bg_color = {"normal": Color(0.16, 0.24, 0.32), "hover": Color(0.2, 0.32, 0.42), "pressed": Color(0.3, 0.5, 0.65)}[state_name]
		bs.set_corner_radius_all(6)
		bs.content_margin_left = 14
		bs.content_margin_right = 14
		b.add_theme_stylebox_override(state_name, bs)
	b.pressed.connect(action)
	return b


# --- Ações ------------------------------------------------------------------------

func _all_species() -> Array[CreatureSpecies]:
	var list: Array[CreatureSpecies] = []
	list.append_array(director.ground_species)
	list.append_array(director.sky_species)
	list.append_array(director.migratory_species)
	return list


func _spawn(species: CreatureSpecies, temperament: Creature.State, cub: bool) -> void:
	var x := hunter.global_position.x + 260.0 * hunter.facing
	var creature := Creature.new()
	creature.position = Vector2(x, 0.0)
	director.add_child(creature)
	creature.setup(species, temperament, 0.0, -1.0, cub)


func _force_flee() -> void:
	var best: Creature = null
	var best_d := INF
	for c: Creature in get_tree().get_nodes_in_group("creatures"):
		if c.is_cub or c.state in [Creature.State.DEAD, Creature.State.TAMED, Creature.State.FLEEING]:
			continue
		var d := absf(c.global_position.x - hunter.global_position.x)
		if d < best_d:
			best_d = d
			best = c
	if best:
		best._set_state(Creature.State.FLEEING)
	else:
		Game.toast("Nenhuma fera para fugir.")


func _teleport(x: float) -> void:
	var bounds := director.region.get_bounds()
	hunter.global_position.x = clampf(x, bounds.x, bounds.y - 40.0)


func _cub_day() -> void:
	if not Game.has_cub():
		return
	for i in 2:
		Game.cub.fed = true
		Game.rest_until_next_period()
		if not Game.has_cub():
			return
	Game.cub.fed = true
	Game.cub_changed.emit()
