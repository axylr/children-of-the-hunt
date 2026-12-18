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
## Feras de outras regiões que só cruzam o caminho na volta a pé.
@export var migratory_species: Array[CreatureSpecies] = []
## Chance de aparecer uma fera fora do seu período (anomalia).
@export_range(0.0, 1.0) var anomaly_chance: float = 0.12
## Chance de uma fera recém-revelada ser um filhote.
@export_range(0.0, 1.0) var cub_chance: float = 0.07

@export_group("Volta a pé")
## A partir de que fração da região a volta conta como "longa".
@export_range(0.0, 1.0) var far_fraction: float = 0.45
## Intervalo entre emboscadas na volta a pé.
@export var ambush_interval: float = 9.0
@export_range(0.0, 1.0) var migratory_chance: float = 0.35

@export_group("Chefe")
@export var spawn_boss: bool = true
## Distância entre moitas ao longo da região.
@export var bush_spacing: float = 650.0
## Chance de cada moita começar com uma criatura.
@export_range(0.0, 1.0) var occupied_chance: float = 0.6
@export var cloud_count: int = 2
## Quantos encontros (criaturas escondidas ou soltas) manter ativos.
@export var max_active_encounters: int = 5
@export var respawn_interval: float = 15.0

var _respawn_timer: float = 0.0
var _cull_timer: float = 0.0
var _far_from_camp: bool = false
var _returning: bool = false
var _farthest_x: float = 0.0
var _ambush_timer: float = 0.0
var _boss: BossBeast
var _outside_camp: bool = false


func _ready() -> void:
	add_to_group("hunt_director")
	_populate.call_deferred()


func _populate() -> void:
	var bounds := region.get_bounds()
	var x := bounds.x + 900.0
	while x < bounds.y - 1000.0:
		var bush := _add_bush(x + randf_range(-120.0, 120.0))
		if not ground_species.is_empty() and randf() < occupied_chance:
			bush.hide_creature()
		x += bush_spacing
	for i in cloud_count:
		if sky_species.is_empty():
			break
		_add_cloud(randf_range(bounds.x + 1400.0, bounds.y - 1200.0), sky_species.pick_random())
	if spawn_boss and not Game.boss_defeated:
		respawn_boss()


## Cria (ou recria) a besta da fronteira no seu lugar, dormindo.
func respawn_boss() -> BossBeast:
	if is_instance_valid(_boss):
		_boss.queue_free()
	_boss = BossBeast.new()
	_boss.position = Vector2(region.get_bounds().y - 450.0, 0.0)
	add_child(_boss)
	var hud := get_tree().get_first_node_in_group("hud")
	if hud:
		hud.watch_boss.call_deferred()
	return _boss


func get_boss() -> BossBeast:
	return _boss if is_instance_valid(_boss) else null


## Força uma emboscada da volta a pé agora (painel DEV).
func force_ambush() -> void:
	var hunter := get_tree().get_first_node_in_group("hunter") as Hunter
	if hunter:
		_ambush(hunter)


func _process(delta: float) -> void:
	max_active_encounters = Settings.max_creatures_value()
	_cull_timer -= delta
	if _cull_timer <= 0.0:
		_cull_timer = 0.25
		_cull_far_nodes()
	_respawn_timer += delta
	if _respawn_timer >= respawn_interval:
		_respawn_timer = 0.0
		_respawn()
	_process_return_journey(delta)


## Sorteia uma espécie ativa no período atual; às vezes, uma anomalia.
func pick_species(list: Array[CreatureSpecies]) -> CreatureSpecies:
	var current := Game.period()
	var active := list.filter(func(sp: CreatureSpecies) -> bool: return not sp.is_off_period(current))
	var off := list.filter(func(sp: CreatureSpecies) -> bool: return sp.is_off_period(current))
	var chance := Game.debug_anomaly_chance if Game.debug_anomaly_chance >= 0.0 else anomaly_chance
	if not off.is_empty() and (active.is_empty() or randf() < chance):
		return off.pick_random()
	if active.is_empty():
		return null
	# Temporada de pico: a espécie conta 3x no sorteio.
	var weighted: Array = []
	for sp in active:
		weighted.append(sp)
		if Game.in_season(sp):
			weighted.append(sp)
			weighted.append(sp)
	return weighted.pick_random()


## Volta a pé: depois de ir longe, voltar andando traz mais encontros,
## inclusive feras migratórias de outras regiões.
func _process_return_journey(delta: float) -> void:
	var hunter := get_tree().get_first_node_in_group("hunter") as Hunter
	if not hunter or hunter.is_dead:
		return
	var bounds := region.get_bounds()
	var x := hunter.global_position.x
	if x < hunter.camp_end_x:
		if _outside_camp:
			_outside_camp = false
			if Game.save_game():
				Game.toast("De volta ao acampamento. Jogo salvo automaticamente." if not _returning else "De volta ao acampamento, são e salvo. Jogo salvo.")
		_far_from_camp = false
		_returning = false
		_farthest_x = x
		return
	if x > hunter.camp_end_x + 300.0:
		_outside_camp = true
	_farthest_x = maxf(_farthest_x, x)
	if not _far_from_camp and x > bounds.x + (bounds.y - bounds.x) * far_fraction:
		_far_from_camp = true
	if _far_from_camp and not _returning and x < _farthest_x - 400.0:
		_returning = true
		_ambush_timer = ambush_interval * 0.5
		Game.toast("Voltar a pé é arriscado: mais feras cruzam o caminho.")
	if _returning:
		_ambush_timer += delta
		if _ambush_timer >= ambush_interval:
			_ambush_timer = 0.0
			_ambush(hunter)


func is_returning_on_foot() -> bool:
	return _returning


## Cancela a volta a pé (por exemplo, voltando de montaria).
func cancel_return_journey() -> void:
	_far_from_camp = false
	_returning = false


func _ambush(hunter: Hunter) -> void:
	if get_tree().get_nodes_in_group("creatures").size() >= 4:
		return
	var x := hunter.global_position.x - 750.0
	if x < hunter.camp_end_x + 200.0:
		return
	var species: CreatureSpecies
	if not migratory_species.is_empty() and randf() < migratory_chance:
		species = migratory_species.pick_random()
		Game.toast("Uma %s migrando de outra região cruza seu caminho!" % species.display_name)
	else:
		species = pick_species(ground_species)
	if not species:
		return
	var temperament := Creature.State.AGGRESSIVE if randf() < 0.5 else roll_temperament(species)
	reveal_creature(species, x, 0.0, -1.0, temperament)


## A roleta interna: decide se a criatura chega agressiva ou passiva.
func roll_temperament(species: CreatureSpecies) -> Creature.State:
	if Game.debug_force_temperament == "aggressive":
		return Creature.State.AGGRESSIVE
	if Game.debug_force_temperament == "passive":
		return Creature.State.PASSIVE
	return Creature.State.AGGRESSIVE if randf() < species.aggressive_chance else Creature.State.PASSIVE


## Faz uma criatura aparecer. Se temperament for REVEAL, gira a roleta.
func reveal_creature(species: CreatureSpecies, x: float, start_height: float = 0.0,
		current_hp: float = -1.0, temperament: Creature.State = Creature.State.REVEAL) -> Creature:
	if temperament == Creature.State.REVEAL:
		temperament = roll_temperament(species)
	var chance := Game.debug_cub_chance if Game.debug_cub_chance >= 0.0 else cub_chance
	var cub := current_hp < 0.0 and not Game.has_cub() and randf() < chance
	var creature := Creature.new()
	creature.position = Vector2(x, 0.0)
	add_child(creature)
	creature.setup(species, temperament, start_height, current_hp, cub)
	if cub:
		Game.toast("Um filhote de %s! Chegue perto para adotar." % species.display_name)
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
	if target < bounds.x + 700.0 or target > bounds.y - 900.0:
		target = creature.global_position.x - away * distance
	return clampf(target, bounds.x + 700.0, bounds.y - 900.0)


## Distância de cálculo (Vídeo): moitas, nuvens, feras e rastros longe do
## caçador param de ser processados e desenhados.
func _cull_far_nodes() -> void:
	var hunter := get_tree().get_first_node_in_group("hunter") as Node2D
	if not hunter:
		return
	var max_d := Settings.sim_distance_value()
	for group in ["creatures", "hiding_bushes", "cloud_shadows", "clues"]:
		for node in get_tree().get_nodes_in_group(group):
			var active: bool = absf(node.global_position.x - hunter.global_position.x) <= max_d
			node.visible = active
			node.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED


func drop_clue(creature: Creature, x: float, direction: int) -> void:
	var clues := get_tree().get_nodes_in_group("clues")
	while clues.size() >= Settings.max_clues_value():
		clues.pop_front().queue_free()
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
		var cx := randf_range(bounds.x + 1400.0, bounds.y - 1200.0)
		if absf(cx - hunter_x) > 900.0:
			_add_cloud(cx, sky_species.pick_random())
			return
	var candidates: Array = get_tree().get_nodes_in_group("hiding_bushes").filter(
			func(b: HidingBush) -> bool: return not b.is_occupied() and absf(b.global_position.x - hunter_x) > 900.0)
	if candidates.is_empty() or ground_species.is_empty():
		return
	(candidates.pick_random() as HidingBush).hide_creature()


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
