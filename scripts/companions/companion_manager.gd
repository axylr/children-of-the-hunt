class_name CompanionManager
extends Node2D
## Cuida das feras que andam com o caçador:
## - a última fera domada (companheira): suporte e lutador seguem o caçador;
##   montaria não segue, mas atende ao assovio;
## - o filhote em criação;
## - os pets definitivos.

@export var hunter: Hunter

var _companion: Follower
var _cub: Follower
var _pets: Array[Follower] = []
var _ride: MountRide


func _ready() -> void:
	Game.companion_changed.connect(func(_s: CreatureSpecies) -> void: _refresh_companion())
	Game.cub_changed.connect(_refresh_cub)
	Game.pets_changed.connect(_refresh_pets)
	hunter.died.connect(func() -> void: Game.lose_cub("você desmaiou em combate"))
	_refresh_all.call_deferred()


func _refresh_all() -> void:
	_refresh_companion()
	_refresh_cub()
	_refresh_pets()


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("whistle"):
		whistle()


func whistle() -> void:
	if Game.ui_open or hunter.is_dead or hunter.riding or is_instance_valid(_ride):
		return
	Sound.play("assovio", hunter.global_position)
	hunter.play_action("whistle")
	var c := Game.companion
	if not c:
		Game.toast("Você assovia... mas ainda não domou nenhuma fera.")
	elif c.tame_role != "mount":
		Game.toast("Você assovia, mas %s não é montaria. Só a última fera domada atende, e ela precisa ser montaria." % c.display_name)
	elif hunter.global_position.x < hunter.camp_end_x:
		Game.toast("Você já está no acampamento.")
	else:
		Game.toast("Você assovia para %s!" % c.display_name)
		_ride = MountRide.create(c)
		_ride.position = Vector2(hunter.global_position.x + 800.0, 0.0)
		add_child(_ride)


func _refresh_companion() -> void:
	if is_instance_valid(_companion):
		_companion.queue_free()
	_companion = null
	var c := Game.companion
	if c and c.tame_role != "mount":
		_companion = _spawn(c, c.tame_role, 0)


func _refresh_cub() -> void:
	var species: CreatureSpecies = Game.cub.get("species") if Game.has_cub() else null
	if is_instance_valid(_cub) and (not species or _cub.species != species):
		_cub.queue_free()
		_cub = null
	if species and not is_instance_valid(_cub):
		_cub = _spawn(species, "cub", 1)


func _refresh_pets() -> void:
	for p in _pets:
		if is_instance_valid(p):
			p.queue_free()
	_pets.clear()
	for i in Game.pets.size():
		_pets.append(_spawn(Game.pets[i], "pet", 2 + i))


func _spawn(species: CreatureSpecies, role: String, slot: int) -> Follower:
	var f := Follower.create(species, role, slot)
	f.position = Vector2(hunter.global_position.x - 80.0 * (slot + 1), 0.0)
	add_child(f)
	return f
