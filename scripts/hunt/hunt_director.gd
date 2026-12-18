class_name HuntDirector
extends Node2D
## Coordena o loop de caça da região: espalha moitas e nuvens,
## gira a roleta de comportamento, cria criaturas, rastros de fuga
## e repõe encontros com o tempo.

@export var region: Region
## Espécies que se escondem em moitas.
@export var ground_species: Array[CreatureSpecies] = []
## Espécies que se escondem nas nuvens.
@export var sky_species: Array[CreatureSpecies] = []
## Distância entre moitas ao longo da região.
@export var bush_spacing: float = 650.0
## Chance de cada moita começar com uma criatura.
@export_range(0.0, 1.0) var occupied_chance: float = 0.6
@export var cloud_count: int = 2
## Quantos encontros (criaturas escondidas ou soltas) manter ativos.
@export var max_active_encounters: int = 5
@export var respawn_interval: float = 15.0

var _respawn_timer: float = 0.0


func _ready() -> void:
	add_to_group("hunt_director")
	_populate.call_deferred()


func _populate() -> void:
	var bounds := region.get_bounds()
	var x := bounds.x + 900.0
	while x < bounds.y - 300.0:
		var bush := _add_bush(x + randf_range(-120.0, 120.0))
		if not ground_species.is_empty() and randf() < occupied_chance:
			bush.hide_creature(ground_species.pick_random())
		x += bush_spacing
	for i in cloud_count:
		if sky_species.is_empty():
			break
		_add_cloud(randf_range(bounds.x + 1400.0, bounds.y - 400.0), sky_species.pick_random())


func _process(delta: float) -> void:
	_respawn_timer += delta
	if _respawn_timer >= respawn_interval:
		_respawn_timer = 0.0
		_respawn()


## A roleta interna: decide se a criatura chega agressiva ou passiva.
func roll_temperament(species: CreatureSpecies) -> Creature.State:
	return Creature.State.AGGRESSIVE if randf() < species.aggressive_chance else Creature.State.PASSIVE


## Faz uma criatura aparecer. Se temperament for REVEAL, gira a roleta.
func reveal_creature(species: CreatureSpecies, x: float, start_height: float = 0.0,
		current_hp: float = -1.0, temperament: Creature.State = Creature.State.REVEAL) -> Creature:
	if temperament == Creature.State.REVEAL:
		temperament = roll_temperament(species)
	var creature := Creature.new()
	creature.position = Vector2(x, 0.0)
	add_child(creature)
	creature.setup(species, temperament, start_height, current_hp)
	return creature


## Escolhe para onde uma criatura foge: longe do caçador, dentro da região.
func pick_flee_target(creature: Creature) -> float:
	var bounds := region.get_bounds()
	var hunter := get_tree().get_first_node_in_group("hunter") as Node2D
	var away := signf(creature.global_position.x - hunter.global_position.x) if hunter else 1.0
	if away == 0.0:
		away = 1.0
	var distance := randf_range(1100.0, 1600.0)
	var target := creature.global_position.x + away * distance
	if target < bounds.x + 700.0 or target > bounds.y - 200.0:
		target = creature.global_position.x - away * distance
	return clampf(target, bounds.x + 700.0, bounds.y - 200.0)


func drop_clue(creature: Creature, x: float, direction: int) -> void:
	var clue := TrackClue.new()
	clue.species_name = creature.species.display_name
	clue.direction = direction
	clue.feather = creature.species.flies
	clue.position = Vector2(x, 0.0)
	add_child(clue)


## A criatura chegou ao novo esconderijo: guarda-a numa moita ou nuvem.
func hide_creature(creature: Creature) -> void:
	var x := creature.global_position.x
	if creature.species.flies:
		_add_cloud(x, creature.species, creature.hp)
		return
	var bush := _free_bush_near(x, 200.0)
	if not bush:
		bush = _add_bush(x)
	bush.hide_creature(creature.species, creature.hp)


func _respawn() -> void:
	var active := get_tree().get_nodes_in_group("creatures").size()
	active += get_tree().get_nodes_in_group("cloud_shadows").size()
	for bush in get_tree().get_nodes_in_group("hiding_bushes"):
		if bush.is_occupied():
			active += 1
	if active >= max_active_encounters:
		return
	var hunter := get_tree().get_first_node_in_group("hunter") as Node2D
	var hunter_x := hunter.global_position.x if hunter else 0.0
	# Repõe sempre fora da tela, para o jogador não ver surgir do nada.
	if not sky_species.is_empty() and get_tree().get_nodes_in_group("cloud_shadows").is_empty():
		var bounds := region.get_bounds()
		var cx := randf_range(bounds.x + 1400.0, bounds.y - 400.0)
		if absf(cx - hunter_x) > 900.0:
			_add_cloud(cx, sky_species.pick_random())
			return
	var candidates: Array = get_tree().get_nodes_in_group("hiding_bushes").filter(
			func(b: HidingBush) -> bool: return not b.is_occupied() and absf(b.global_position.x - hunter_x) > 900.0)
	if candidates.is_empty() or ground_species.is_empty():
		return
	(candidates.pick_random() as HidingBush).hide_creature(ground_species.pick_random())


func _add_bush(x: float) -> HidingBush:
	var bush := HidingBush.new()
	bush.position = Vector2(x, 0.0)
	add_child(bush)
	return bush


func _add_cloud(x: float, species: CreatureSpecies, current_hp: float = -1.0) -> CloudShadow:
	var cloud := CloudShadow.new()
	cloud.position = Vector2(x, 0.0)
	cloud.setup(species, current_hp)
	add_child(cloud)
	return cloud


func _free_bush_near(x: float, max_distance: float) -> HidingBush:
	for bush: HidingBush in get_tree().get_nodes_in_group("hiding_bushes"):
		if not bush.is_occupied() and absf(bush.global_position.x - x) <= max_distance:
			return bush
	return null
