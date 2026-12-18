class_name CloudShadow
extends Node2D
## Nuvem com uma sombra de criatura voadora. Quando o caçador passa
## por baixo, a roleta decide: agressiva (mergulha para atacar) ou
## passiva (fica escondida observando, mas pode ser atraída com comida).

const CLOUD_HEIGHT := 430.0
const NOTICE_TIME := 1.2
const UNDER_RANGE := 130.0

var species: CreatureSpecies
var hidden_hp: float = -1.0

var _under_time: float = 0.0
var _rolled: bool = false
var _shy: bool = false
var _drift_origin: float = 0.0
var _t: float = 0.0


func _ready() -> void:
	add_to_group("cloud_shadows")
	add_to_group("interactable")
	_drift_origin = global_position.x
	_t = randf() * 10.0
	z_index = -5


func setup(creature_species: CreatureSpecies, current_hp: float = -1.0) -> void:
	species = creature_species
	hidden_hp = current_hp


func _process(delta: float) -> void:
	_t += delta
	global_position.x = _drift_origin + sin(_t * 0.25) * 60.0
	var hunter := get_tree().get_first_node_in_group("hunter") as Hunter
	if hunter and not _rolled and not hunter.is_dead and absf(hunter.global_position.x - global_position.x) < UNDER_RANGE:
		_under_time += delta
		if _under_time >= NOTICE_TIME:
			_roll()
	queue_redraw()


func _roll() -> void:
	_rolled = true
	var director := get_tree().get_first_node_in_group("hunt_director") as HuntDirector
	if director.roll_temperament(species) == Creature.State.AGGRESSIVE:
		Game.toast("Uma sombra mergulha das nuvens!")
		_release(Creature.State.AGGRESSIVE)
	else:
		_shy = true
		Game.toast("Algo observa você das nuvens... (atraia com comida)")


func _release(temperament: Creature.State) -> void:
	var director := get_tree().get_first_node_in_group("hunt_director") as HuntDirector
	director.reveal_creature(species, global_position.x, CLOUD_HEIGHT - 40.0, hidden_hp, temperament)
	queue_free()


func can_interact(_hunter: Hunter) -> bool:
	return _shy


func interact_prompt() -> String:
	return "Atrair com comida"


func interact(_hunter: Hunter) -> void:
	if not Game.remove_item(Game.FOOD):
		Game.toast("Sem comida! Colha frutas nas moitas.")
		return
	Sound.play("nuvem_revela", global_position)
	_release(Creature.State.PASSIVE)


func interact_position() -> Vector2:
	return Vector2(global_position.x, 0.0)


func _draw() -> void:
	var base := Vector2(0, -CLOUD_HEIGHT)
	var white := Color(0.97, 0.95, 0.92, 0.95)
	for p in [Vector2(-70, 6), Vector2(-25, -14), Vector2(25, -10), Vector2(70, 8), Vector2(0, 10)]:
		draw_circle(base + p, 42, white)
	# Silhueta da criatura atrás da nuvem, se mexendo.
	var sx := sin(_t * 1.3) * 30.0
	var alpha := 0.35 + 0.15 * sin(_t * 2.0)
	if _shy:
		alpha += 0.15
	var shadow := Color(0.1, 0.1, 0.15, alpha)
	var c := base + Vector2(sx, 0)
	var flap := sin(_t * 6.0) * 10.0
	draw_colored_polygon(PackedVector2Array([c + Vector2(-50, -6 - flap), c + Vector2(0, 4), c + Vector2(50, -6 - flap), c + Vector2(0, 14)]), shadow)
