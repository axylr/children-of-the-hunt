extends Node
## Estado global do jogo (autoload "Game"): controles de toque, inventário,
## avisos, relógio do mundo (dia e noite), missão do Xamã, progresso da
## região e salvamento.

signal touch_controls_visibility_changed(visible: bool)
signal inventory_changed
signal message(text: String)
signal time_changed(day: int, hours: float)
signal period_changed(is_night: bool)
signal quest_changed
signal creature_killed(species: CreatureSpecies)
signal creature_tamed(species: CreatureSpecies)
signal boss_defeated_changed(defeated: bool)

## Item usado para domesticar criaturas.
const FOOD := "Frutas"
## Item de equipamento que aumenta a vida máxima (progressão por itens).
const TALISMAN := "Talismã de osso"
const TALISMAN_HP := 15.0
const MAX_TALISMANS := 3
## Duração de um dia inteiro (24 h do jogo) em segundos reais.
const DAY_LENGTH_SECONDS := 360.0
const NIGHT_START := 19.0
const NIGHT_END := 6.0
const SAVE_PATH := "user://save.json"

## Mostrar os botões de toque. Liga sozinho em celular/tablet;
## no PC dá para alternar com F2 para testar o layout mobile.
var touch_controls_visible: bool = false:
	set(value):
		if touch_controls_visible == value:
			return
		touch_controls_visible = value
		touch_controls_visibility_changed.emit(value)

## Nome do item -> quantidade.
var inventory: Dictionary[String, int] = {}
var day: int = 1
var hours: float = 8.0
var boss_defeated: bool = false
## Missão ativa do Xamã (vazio = nenhuma). Chaves: type ("kill", "tame",
## "collect"), target, amount, progress, reward (Dictionary), text.
var quest: Dictionary = {}
var quests_done: int = 0
## Há uma janela de diálogo aberta (o caçador para de receber comandos).
var ui_open: bool = false

var _was_night: bool = false


func _ready() -> void:
	touch_controls_visible = is_mobile() or DisplayServer.is_touchscreen_available()
	creature_killed.connect(_on_creature_event.bind("kill"))
	creature_tamed.connect(_on_creature_event.bind("tame"))
	new_game()


func _process(delta: float) -> void:
	advance_time(delta / DAY_LENGTH_SECONDS * 24.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_touch_controls"):
		touch_controls_visible = not touch_controls_visible


func is_mobile() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


func new_game() -> void:
	inventory = {FOOD: 3}
	day = 1
	hours = 8.0
	boss_defeated = false
	quest = {}
	quests_done = 0
	_was_night = is_night()
	inventory_changed.emit()
	quest_changed.emit()


# --- Relógio do mundo ---------------------------------------------------------

func advance_time(delta_hours: float) -> void:
	hours += delta_hours
	while hours >= 24.0:
		hours -= 24.0
		day += 1
	time_changed.emit(day, hours)
	var night := is_night()
	if night != _was_night:
		_was_night = night
		period_changed.emit(night)


func is_night() -> bool:
	return hours >= NIGHT_START or hours < NIGHT_END


## "day" ou "night": usado para escolher as feras ativas.
func period() -> String:
	return "night" if is_night() else "day"


## Avança o relógio até o próximo amanhecer (6 h) ou anoitecer (19 h).
func rest_until_next_period() -> void:
	var target := NIGHT_END if is_night() else NIGHT_START
	var delta := fposmod(target - hours, 24.0)
	advance_time(delta)


func clock_text() -> String:
	return "Dia %d  %02d:%02d" % [day, int(hours), int(fmod(hours, 1.0) * 60.0)]


# --- Inventário --------------------------------------------------------------

func count(item: String) -> int:
	return inventory.get(item, 0)


func add_item(item: String, amount: int = 1) -> void:
	inventory[item] = count(item) + amount
	inventory_changed.emit()


func add_items(items: Dictionary) -> void:
	for item in items:
		inventory[item] = count(item) + int(items[item])
	inventory_changed.emit()


## Tira itens do inventário. Retorna false (e não tira nada) se faltar.
func remove_item(item: String, amount: int = 1) -> bool:
	if count(item) < amount:
		return false
	inventory[item] = count(item) - amount
	if inventory[item] == 0 and item != FOOD:
		inventory.erase(item)
	inventory_changed.emit()
	return true


func max_hp_bonus() -> float:
	return mini(count(TALISMAN), MAX_TALISMANS) * TALISMAN_HP


func toast(text: String) -> void:
	message.emit(text)


## "2x Couro, 1x Presa"
static func describe_items(items: Dictionary) -> String:
	var parts: PackedStringArray = []
	for item in items:
		parts.append("%dx %s" % [items[item], item])
	return ", ".join(parts)


## Texto do botão de interação conforme o dispositivo.
func interact_hint() -> String:
	return "Usar" if touch_controls_visible else "[E]"


# --- Missões do Xamã -----------------------------------------------------------

func set_quest(new_quest: Dictionary) -> void:
	quest = new_quest
	quest_changed.emit()


func quest_ready() -> bool:
	if quest.is_empty():
		return false
	if quest.type == "collect":
		return count(quest.target) >= int(quest.amount)
	return int(quest.progress) >= int(quest.amount)


## Entrega a missão: tira os itens (se for de coleta) e dá a recompensa.
func complete_quest() -> Dictionary:
	if not quest_ready():
		return {}
	if quest.type == "collect":
		remove_item(quest.target, int(quest.amount))
	var reward: Dictionary = quest.reward
	add_items(reward)
	quests_done += 1
	quest = {}
	quest_changed.emit()
	return reward


func _on_creature_event(species: CreatureSpecies, kind: String) -> void:
	if quest.is_empty() or quest.type != kind or quest.target != species.display_name:
		return
	quest.progress = int(quest.progress) + 1
	quest_changed.emit()
	if quest_ready():
		toast("Missão cumprida! Volte ao Xamã.")


func set_boss_defeated(value: bool) -> void:
	boss_defeated = value
	boss_defeated_changed.emit(value)


# --- Salvamento ----------------------------------------------------------------

func save_game() -> bool:
	var data := {
		"version": 1,
		"inventory": inventory,
		"day": day,
		"hours": hours,
		"boss_defeated": boss_defeated,
		"quest": quest,
		"quests_done": quests_done,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(data))
	return true


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func load_game() -> bool:
	if not has_save():
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = parsed
	inventory.clear()
	var saved_inventory: Dictionary = data.get("inventory", {})
	for item in saved_inventory:
		inventory[str(item)] = int(saved_inventory[item])
	day = int(data.get("day", 1))
	hours = float(data.get("hours", 8.0))
	boss_defeated = bool(data.get("boss_defeated", false))
	quest = data.get("quest", {})
	quests_done = int(data.get("quests_done", 0))
	_was_night = is_night()
	inventory_changed.emit()
	quest_changed.emit()
	boss_defeated_changed.emit(boss_defeated)
	time_changed.emit(day, hours)
	return true
