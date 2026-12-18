extends Node
## Progresso do acampamento (base): bolsa e estoque, melhorias da tenda,
## alquimia (poções e buffs), ala de troféus e mural de contratos.
## As estruturas em scripts/camp/ só mostram menus; as regras ficam aqui.

signal stash_changed
signal buffs_changed
signal trophies_changed
signal contracts_changed

# --- Bolsa e tenda de estoque ---------------------------------------------------

## Espaço da bolsa no nível 0 da tenda (itens, sem contar Frutas e talismãs).
const BAG_BASE := 24
## Por nível da tenda: [espaço extra na bolsa, capacidade do estoque, custo].
const TENT_LEVELS := [
	{"bag": 0, "stash": 60, "cost": {}},
	{"bag": 8, "stash": 120, "cost": {"Couro de javali": 3, "Musgo macio": 2}},
	{"bag": 16, "stash": 240, "cost": {"Pele de névoa": 2, "Pena negra": 3, "Presa": 2}},
]
## Fera de suporte com a função "carry" aumenta a bolsa.
const CARRY_BONUS := 12

var tent_level: int = 0
var stash: Dictionary = {}


func bag_capacity() -> int:
	var cap: int = BAG_BASE + TENT_LEVELS[tent_level].bag
	var c := Game.companion
	if c and c.tame_role == "support" and c.support_functions.has("carry"):
		cap += CARRY_BONUS
	return cap


func stash_capacity() -> int:
	return TENT_LEVELS[tent_level].stash


func stash_used() -> int:
	var total := 0
	for item in stash:
		total += stash[item]
	return total


## Guarda tudo o que ocupa a bolsa (Frutas e talismãs ficam com a caçadora).
func deposit_all() -> int:
	var moved := 0
	for item in Game.inventory.keys():
		if Game.FREE_ITEMS.has(item):
			continue
		var n := mini(Game.count(item), stash_capacity() - stash_used())
		if n <= 0:
			break
		Game.remove_item(item, n)
		stash[item] = stash.get(item, 0) + n
		moved += n
	stash_changed.emit()
	return moved


## Tira um item do estoque para a bolsa (o quanto couber).
func withdraw(item: String, amount: int) -> int:
	var n := mini(amount, stash.get(item, 0))
	if n <= 0:
		return 0
	var got := Game.add_item(item, n)
	stash[item] -= got
	if stash[item] <= 0:
		stash.erase(item)
	stash_changed.emit()
	return got


## Quantos existem somando bolsa e estoque (receitas e melhorias usam os dois).
func owned(item: String) -> int:
	return Game.count(item) + int(stash.get(item, 0))


func can_afford(cost: Dictionary) -> bool:
	for item in cost:
		if owned(item) < int(cost[item]):
			return false
	return true


## Gasta da bolsa primeiro, depois do estoque.
func spend(cost: Dictionary) -> bool:
	if not can_afford(cost):
		return false
	for item in cost:
		var need := int(cost[item])
		var from_bag := mini(need, Game.count(item))
		if from_bag > 0:
			Game.remove_item(item, from_bag)
		need -= from_bag
		if need > 0:
			stash[item] -= need
			if stash[item] <= 0:
				stash.erase(item)
	stash_changed.emit()
	return true


func next_tent_cost() -> Dictionary:
	return TENT_LEVELS[tent_level + 1].cost if tent_level + 1 < TENT_LEVELS.size() else {}


func upgrade_tent() -> bool:
	if tent_level + 1 >= TENT_LEVELS.size() or not spend(next_tent_cost()):
		return false
	tent_level += 1
	stash_changed.emit()
	Game.inventory_changed.emit()
	return true


# --- Alquimia: poções e buffs ------------------------------------------------------

## Receitas da mesa de alquimia. kind "potion" vira item na bolsa (beber com
## o botão Poção); kind "buff" é bebido na hora e dura BUFF_TIME segundos.
## buff: attack (dano x), speed (velocidade x), defense (dano recebido x),
## weather (anula o bônus de clima das feras contra a caçadora).
const BUFF_TIME := 240.0
const POTION := "Poção de cura"
const POTION_HEAL := 45.0
const RECIPES := {
	"Poção de cura": {"cost": {"Frutas": 3}, "kind": "potion",
			"text": "Cura %d de vida. Use no botão Poção (tecla R)." % 45},
	"Elixir de presa": {"cost": {"Presa": 1, "Frutas": 2}, "kind": "buff", "buff": "attack", "value": 1.3,
			"text": "+30% de dano da lança."},
	"Tônico de pena": {"cost": {"Pena negra": 2}, "kind": "buff", "buff": "speed", "value": 1.2,
			"text": "+20% de velocidade."},
	"Unguento de musgo": {"cost": {"Musgo macio": 1, "Couro de javali": 1}, "kind": "buff", "buff": "defense", "value": 0.7,
			"text": "-30% de dano recebido."},
	"Manto encerado": {"cost": {"Pele de névoa": 1, "Musgo macio": 1}, "kind": "buff", "buff": "weather", "value": 1.0,
			"text": "Protege do clima: feras não ganham bônus de clima contra você."},
}

## buff: segundos restantes
var buffs: Dictionary = {}
var _buff_values: Dictionary = {}


func _process(delta: float) -> void:
	if buffs.is_empty() or get_tree().paused:
		return
	var ended: Array = []
	for b in buffs:
		buffs[b] -= delta
		if buffs[b] <= 0.0:
			ended.append(b)
	for b in ended:
		buffs.erase(b)
		_buff_values.erase(b)
		Game.toast("O efeito de %s acabou." % BUFF_NAMES.get(b, b))
	if not ended.is_empty():
		buffs_changed.emit()


const BUFF_NAMES := {"attack": "força", "speed": "velocidade", "defense": "defesa", "weather": "proteção do clima"}


func craft(recipe_name: String) -> bool:
	var r: Dictionary = RECIPES[recipe_name]
	if not spend(r.cost):
		return false
	if r.kind == "potion":
		Game.add_item(recipe_name, 1)
	else:
		apply_buff(r.buff, r.value, BUFF_TIME)
	return true


func apply_buff(buff: String, value: float, seconds: float) -> void:
	buffs[buff] = seconds
	_buff_values[buff] = value
	buffs_changed.emit()


## Multiplicador do buff (1.0 se não ativo).
func buff(buff_name: String) -> float:
	return _buff_values.get(buff_name, 1.0) if buffs.has(buff_name) else 1.0


func has_buff(buff_name: String) -> bool:
	return buffs.has(buff_name)


func buffs_text() -> String:
	var parts: PackedStringArray = []
	for b in buffs:
		parts.append("%s %ds" % [BUFF_NAMES.get(b, b), ceili(buffs[b])])
	return ", ".join(parts)


# --- Troféus ----------------------------------------------------------------------

## Troféus regionais: item, de onde vem. Expostos na Ala de Troféus, mudam a
## decoração do acampamento (estandartes e pedestais).
const TROPHIES := [
	{"item": "Chifre rúnico", "from": "Alce-rúnico (chefe)", "color": Color(0.45, 0.85, 1.0)},
	{"item": "Presa ao luar", "from": "Javali-de-musgo caçado à noite", "color": Color(0.85, 0.85, 1.0)},
	{"item": "Olho solar", "from": "Lobo-da-névoa caçado de dia", "color": Color(1.0, 0.8, 0.3)},
	{"item": "Pena de tempestade", "from": "Corvo-tempestade domado", "color": Color(0.5, 0.6, 1.0)},
	{"item": "Cauda dourada", "from": "Raposa-das-dunas domada (volta a pé)", "color": Color(1.0, 0.7, 0.25)},
]

var trophies: Array[String] = []


func display_trophy(item: String) -> bool:
	if trophies.has(item) or not Game.remove_item(item):
		return false
	trophies.append(item)
	trophies_changed.emit()
	return true


func trophy_color(item: String) -> Color:
	for t in TROPHIES:
		if t.item == item:
			return t.color
	return Color.WHITE


# --- Mural de contratos -------------------------------------------------------------

## Contratos do mural: renovam a cada dia, favorecendo as feras da temporada.
## Um ativo por vez, separado das missões do Xamã.
const BOARD_SIZE := 3
const CONTRACT_REWARDS := [
	{"Frutas": 4}, {"Carne crua": 2}, {"Talismã de osso": 1}, {"Musgo macio": 1, "Frutas": 2},
	{"Pena negra": 2}, {"Couro de javali": 1, "Carne crua": 1},
]

var contract: Dictionary = {}
var _board_day: int = -1
var _board: Array = []


func _ready() -> void:
	Game.creature_killed.connect(func(sp: CreatureSpecies) -> void: _on_creature(sp, "kill"))
	Game.creature_tamed.connect(func(sp: CreatureSpecies) -> void: _on_creature(sp, "tame"))


## Ofertas de hoje (determinísticas pelo dia: todo mundo vê o mesmo mural).
func board(species_list: Array) -> Array:
	if _board_day == Game.day and not _board.is_empty():
		return _board
	_board_day = Game.day
	_board = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("mural-%d" % Game.day)
	var weighted: Array = []
	for sp in species_list:
		weighted.append(sp)
		if Game.in_season(sp):
			weighted.append(sp)
			weighted.append(sp)
	for i in BOARD_SIZE:
		if weighted.is_empty():
			break
		var sp: CreatureSpecies = weighted[rng.randi_range(0, weighted.size() - 1)]
		var kind := "tame" if rng.randf() < 0.35 else "kill"
		var amount := rng.randi_range(1, 2 if kind == "tame" else 3)
		var reward: Dictionary = CONTRACT_REWARDS[rng.randi_range(0, CONTRACT_REWARDS.size() - 1)].duplicate()
		if Game.in_season(sp):
			for item in reward:
				reward[item] = int(reward[item]) + 1
		_board.append({"type": kind, "target": sp.display_name, "amount": amount, "progress": 0,
				"reward": reward, "season": Game.in_season(sp),
				"text": "%s %d %s" % ["Domar" if kind == "tame" else "Caçar", amount, sp.display_name]})
	return _board


func accept_contract(offer: Dictionary) -> void:
	contract = offer.duplicate(true)
	contract.progress = 0
	_board.erase(offer)
	contracts_changed.emit()


func contract_ready() -> bool:
	return not contract.is_empty() and int(contract.progress) >= int(contract.amount)


func deliver_contract() -> Dictionary:
	if not contract_ready():
		return {}
	var reward: Dictionary = contract.reward
	Game.add_items(reward)
	Game.celebration.emit()
	contract = {}
	contracts_changed.emit()
	return reward


func _on_creature(species: CreatureSpecies, kind: String) -> void:
	if contract.is_empty() or contract.type != kind or contract.target != species.display_name:
		return
	contract.progress = int(contract.progress) + 1
	contracts_changed.emit()
	if contract_ready():
		Game.toast("Contrato cumprido! Entregue no mural do acampamento.")


# --- Salvamento ----------------------------------------------------------------------

func reset() -> void:
	tent_level = 0
	stash = {}
	buffs = {}
	_buff_values = {}
	trophies = []
	contract = {}
	_board_day = -1
	stash_changed.emit()
	buffs_changed.emit()
	trophies_changed.emit()
	contracts_changed.emit()


func save_data() -> Dictionary:
	return {"tent_level": tent_level, "stash": stash, "trophies": trophies, "contract": contract}


func load_data(data: Dictionary) -> void:
	reset()
	tent_level = clampi(int(data.get("tent_level", 0)), 0, TENT_LEVELS.size() - 1)
	var saved_stash: Dictionary = data.get("stash", {})
	for item in saved_stash:
		stash[str(item)] = int(saved_stash[item])
	for t in data.get("trophies", []):
		trophies.append(str(t))
	contract = data.get("contract", {})
	stash_changed.emit()
	trophies_changed.emit()
	contracts_changed.emit()
