class_name HidingBush
extends Node2D
## Moita do cenário vivo. Pode esconder uma criatura (e então se mexe
## de vez em quando) e/ou ter frutas para colher (comida para domesticar).
## Interagir ou atacar uma moita ocupada revela a criatura.

const BERRY_REGROW := 35.0

## Tem uma criatura escondida. A espécie pode ficar em aberto (null) e ser
## sorteada só na hora de revelar, conforme o período (dia/noite).
var occupied: bool = false
var hidden_species: CreatureSpecies
var hidden_hp: float = -1.0
var berries_ready: bool = true

var _berry_timer: float = 0.0
var _shake_timer: float = 0.0
var _shake_wait: float = 1.0
var _seed: int = 0


func _ready() -> void:
	add_to_group("hiding_bushes")
	add_to_group("interactable")
	add_to_group("hittable")
	_seed = int(global_position.x) * 13
	_shake_wait = randf_range(0.5, 2.5)


func hide_creature(species: CreatureSpecies = null, current_hp: float = -1.0) -> void:
	occupied = true
	hidden_species = species
	hidden_hp = current_hp
	_shake_wait = randf_range(0.3, 1.0)


func is_occupied() -> bool:
	return occupied


func _process(delta: float) -> void:
	if not berries_ready:
		_berry_timer -= delta
		if _berry_timer <= 0.0:
			berries_ready = true
			queue_redraw()
	if occupied:
		if _shake_timer > 0.0:
			_shake_timer -= delta
			queue_redraw()
		else:
			_shake_wait -= delta
			if _shake_wait <= 0.0:
				_shake_timer = 0.7
				_shake_wait = randf_range(1.5, 3.5)
	elif _shake_timer > 0.0:
		_shake_timer = 0.0
		queue_redraw()


func reveal() -> void:
	if not occupied:
		return
	var director := get_tree().get_first_node_in_group("hunt_director") as HuntDirector
	var species := hidden_species if hidden_species else director.pick_species(director.ground_species)
	if species:
		Sound.play("moita_revela", global_position)
		director.reveal_creature(species, global_position.x, 0.0, hidden_hp)
	occupied = false
	hidden_species = null
	hidden_hp = -1.0
	_shake_timer = 0.0
	queue_redraw()


# --- Interação --------------------------------------------------------------

func can_interact(_hunter: Hunter) -> bool:
	return occupied or berries_ready


func interact_prompt() -> String:
	return "Vasculhar a moita" if occupied else "Colher frutas"


func interact(_hunter: Hunter) -> void:
	Sound.play("moita_mexe", global_position)
	if occupied:
		reveal()
		return
	if berries_ready:
		berries_ready = false
		_berry_timer = BERRY_REGROW
		Game.add_item(Game.FOOD, 2)
		Game.toast("+2 %s" % Game.FOOD)
		queue_redraw()


func interact_position() -> Vector2:
	return global_position


func can_be_hit() -> bool:
	return occupied


func take_hit(_damage: float, _attacker: Node2D) -> void:
	reveal()


# --- Desenho provisório -------------------------------------------------------

func _draw() -> void:
	var wobble := 0.0
	if _shake_timer > 0.0:
		wobble = sin(_shake_timer * 40.0) * 6.0
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	var green := Color(0.22, 0.42, 0.2)
	for i in 6:
		var x := rng.randf_range(-50, 50)
		var r := rng.randf_range(26, 38)
		var y := -r * 0.8 - rng.randf_range(0, 18)
		var sway := wobble * (-y / 50.0)
		draw_circle(Vector2(x + sway, y), r, green.lightened(rng.randf_range(-0.1, 0.12)))
	if berries_ready:
		for i in 5:
			var bx := rng.randf_range(-40, 40)
			var by := rng.randf_range(-60, -15)
			draw_circle(Vector2(bx + wobble * (-by / 50.0), by), 5, Color(0.85, 0.15, 0.25))
	if _shake_timer > 0.0:
		# Folhas soltas quando a moita se mexe.
		for i in 3:
			var t := _shake_timer + i * 0.2
			draw_circle(Vector2(sin(t * 9.0 + i) * 40.0, -70 - (0.7 - _shake_timer) * 50.0 - i * 6), 4, green.lightened(0.2))
