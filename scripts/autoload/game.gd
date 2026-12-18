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
signal companion_changed(species: CreatureSpecies)
signal cub_changed
signal pets_changed
## Momento de comemorar (doma, chefe, missão ou contrato entregue).
signal celebration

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
## Dias com o filhote até ele virar pet definitivo.
const CUB_DAYS_TO_PET := 7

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
## Última fera domada (o companheiro). Só ela atende ao assovio, e só se
## for do tipo montaria.
var companion: CreatureSpecies
## Filhote em criação (vazio = nenhum). Chaves: species (CreatureSpecies),
## adopted_day, fed (alimentado neste período), hp.
var cub: Dictionary = {}
## Pets definitivos (espécies), que ficam na vila e acompanham nas caçadas.
var pets: Array[CreatureSpecies] = []
## Há uma janela de diálogo aberta (o caçador para de receber comandos).
var ui_open: bool = false

var _was_night: bool = false

# --- Opções de desenvolvedor (painel DEV) ---------------------------------------
## Força o resultado da roleta: "" (normal), "aggressive" ou "passive".
var debug_force_temperament: String = ""
## Chance de filhote forçada (-1 = usar a do diretor).
var debug_cub_chance: float = -1.0
## Chance de anomalia forçada (-1 = usar a do diretor).
var debug_anomaly_chance: float = -1.0
## O caçador não leva dano.
var debug_god_mode: bool = false
## Relógio do mundo parado.
var debug_clock_paused: bool = false


func _ready() -> void:
	touch_controls_visible = is_mobile() or DisplayServer.is_touchscreen_available()
	creature_killed.connect(_on_creature_event.bind("kill"))
	creature_tamed.connect(_on_creature_event.bind("tame"))
	new_game()


func _process(delta: float) -> void:
	if not debug_clock_paused:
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
	companion = null
	cub = {}
	pets = []
	_was_night = is_night()
	Weather.reset()
	Camp.reset()
	inventory_changed.emit()
	quest_changed.emit()
	companion_changed.emit(null)
	cub_changed.emit()
	pets_changed.emit()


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
		_on_period_passed()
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
	return "Dia %d (%s)  %02d:%02d" % [day, season_name(), int(hours), int(fmod(hours, 1.0) * 60.0)]


# --- Calendário e temporadas ----------------------------------------------------

## O ano tem 4 temporadas de DAYS_PER_SEASON dias. Cada espécie tem
## temporadas de pico (CreatureSpecies.peak_seasons).
const SEASONS := ["Brotação", "Sol alto", "Folhas caídas", "Geada"]
const DAYS_PER_SEASON := 7


func season() -> int:
	return int((day - 1) / DAYS_PER_SEASON) % SEASONS.size()


func season_name() -> String:
	return SEASONS[season()]


func year() -> int:
	return int((day - 1) / (DAYS_PER_SEASON * SEASONS.size())) + 1


func day_of_season() -> int:
	return (day - 1) % DAYS_PER_SEASON + 1


func in_season(species: CreatureSpecies) -> bool:
	return species.peak_seasons.has(season())


# --- Inventário --------------------------------------------------------------

func count(item: String) -> int:
	return inventory.get(item, 0)


## Itens que não ocupam espaço na bolsa (têm bolsa própria).
const FREE_ITEMS := [FOOD, TALISMAN]


## Quanto a bolsa carrega agora (sem contar FREE_ITEMS).
func bag_used() -> int:
	var total := 0
	for item in inventory:
		if not FREE_ITEMS.has(item):
			total += inventory[item]
	return total


## Adiciona respeitando o limite da bolsa (Camp.bag_capacity). Retorna
## quanto realmente entrou; o resto se perde.
func add_item(item: String, amount: int = 1) -> int:
	var fits := amount
	if not FREE_ITEMS.has(item):
		fits = clampi(Camp.bag_capacity() - bag_used(), 0, amount)
	if fits < amount:
		toast("Bolsa cheia! %dx %s ficou para trás. Guarde coisas na tenda de estoque." % [amount - fits, item])
	if fits > 0:
		inventory[item] = count(item) + fits
		inventory_changed.emit()
		Sound.play("item")
	return fits


func add_items(items: Dictionary) -> void:
	for item in items:
		add_item(item, int(items[item]))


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
	if not new_quest.is_empty():
		Sound.play("missao_nova")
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
	Sound.play("missao_concluida")
	if not quest_ready():
		return {}
	if quest.type == "collect":
		remove_item(quest.target, int(quest.amount))
	var reward: Dictionary = quest.reward
	add_items(reward)
	quests_done += 1
	celebration.emit()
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


# --- Companheiros, filhote e pets -----------------------------------------------

func set_companion(species: CreatureSpecies) -> void:
	companion = species
	companion_changed.emit(species)


func adopt_cub(species: CreatureSpecies) -> void:
	cub = {"species": species, "adopted_day": day, "fed": false, "hp": 40.0}
	cub_changed.emit()


func has_cub() -> bool:
	return not cub.is_empty()


func feed_cub() -> bool:
	if not has_cub() or cub.fed:
		return false
	var food: String = (cub.species as CreatureSpecies).cub_food
	if not remove_item(food):
		return false
	cub.fed = true
	cub_changed.emit()
	return true


func cub_days() -> int:
	return day - int(cub.adopted_day) if has_cub() else 0


func lose_cub(reason: String) -> void:
	if not has_cub():
		return
	toast("Você perdeu o filhote de %s: %s" % [(cub.species as CreatureSpecies).display_name, reason])
	cub = {}
	cub_changed.emit()


## A cada troca de período (dia/noite): o filhote precisa ter comido.
func _on_period_passed() -> void:
	if not has_cub():
		return
	if not cub.fed:
		lose_cub("ele fugiu com fome")
		return
	cub.fed = false
	if cub_days() >= CUB_DAYS_TO_PET:
		var species: CreatureSpecies = cub.species
		cub = {}
		pets.append(species)
		toast("O filhote de %s virou seu pet definitivo! Ele vai morar na vila e caçar com você." % species.display_name)
		pets_changed.emit()
	cub_changed.emit()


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
		"companion": companion.resource_path if companion else "",
		"cub": {} if cub.is_empty() else {"species": (cub.species as CreatureSpecies).resource_path,
				"adopted_day": cub.adopted_day, "fed": cub.fed, "hp": cub.hp},
		"pets": pets.map(func(sp: CreatureSpecies) -> String: return sp.resource_path),
		"weather": Weather.save_data(),
		"camp": Camp.save_data(),
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(data))
	return true


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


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
	var companion_path := str(data.get("companion", ""))
	companion = load(companion_path) as CreatureSpecies if companion_path != "" else null
	cub = {}
	var saved_cub: Dictionary = data.get("cub", {})
	if not saved_cub.is_empty():
		cub = {"species": load(str(saved_cub.species)), "adopted_day": int(saved_cub.adopted_day),
				"fed": bool(saved_cub.fed), "hp": float(saved_cub.hp)}
	pets = []
	for path in data.get("pets", []):
		var sp := load(str(path)) as CreatureSpecies
		if sp:
			pets.append(sp)
	_was_night = is_night()
	Weather.load_data(data.get("weather", {}))
	Camp.load_data(data.get("camp", {}))
	inventory_changed.emit()
	quest_changed.emit()
	boss_defeated_changed.emit(boss_defeated)
	time_changed.emit(day, hours)
	companion_changed.emit(companion)
	cub_changed.emit()
	pets_changed.emit()
	return true
