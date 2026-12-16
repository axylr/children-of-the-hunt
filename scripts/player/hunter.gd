class_name Hunter
extends CharacterBody2D
## O caçador. Só anda para os lados: o jogo é uma linha contínua horizontal,
## sem pulo nem foco em verticalidade.

signal facing_changed(direction: int)

@export var walk_speed: float = 180.0
@export var run_speed: float = 320.0
@export var acceleration: float = 1400.0
@export var friction: float = 1800.0

## 1 = olhando para a direita, -1 = para a esquerda.
var facing: int = 1

@onready var body: Node2D = $Body

var _gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")


func _physics_process(delta: float) -> void:
	var direction := Input.get_axis("move_left", "move_right")
	var target_speed := run_speed if Input.is_action_pressed("run") else walk_speed

	if not is_zero_approx(direction):
		velocity.x = move_toward(velocity.x, direction * target_speed, acceleration * delta)
		_set_facing(signi(roundi(signf(direction))))
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)

	if not is_on_floor():
		velocity.y += _gravity * delta
	else:
		velocity.y = 0.0

	move_and_slide()


func _set_facing(direction: int) -> void:
	if direction == 0 or direction == facing:
		return
	facing = direction
	body.scale.x = facing
	facing_changed.emit(facing)
