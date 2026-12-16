class_name SideScrollCamera
extends Camera2D
## Câmera side-scroller horizontal, no estilo de "olhar para onde se anda":
## segue o alvo só no eixo X, com um avanço (look-ahead) na direção em que
## o caçador está virado. A altura fica fixa.

@export var target: Node2D
## Quanto a câmera se adianta na direção em que o caçador olha.
@export var look_ahead: float = 220.0
## Velocidade com que o avanço troca de lado ao virar.
@export var look_ahead_speed: float = 2.5
## Suavidade do seguimento horizontal (maior = mais rápido).
@export var follow_speed: float = 6.0
## Altura fixa do centro da câmera no mundo.
@export var fixed_y: float = 0.0

var _current_ahead: float = 0.0


func _ready() -> void:
	if target:
		global_position = Vector2(target.global_position.x, fixed_y)


func _process(delta: float) -> void:
	if not target:
		return
	var facing := 1
	if "facing" in target:
		facing = target.facing
	_current_ahead = lerpf(_current_ahead, look_ahead * facing, 1.0 - exp(-look_ahead_speed * delta))
	var desired_x := target.global_position.x + _current_ahead
	global_position.x = lerpf(global_position.x, desired_x, 1.0 - exp(-follow_speed * delta))
	global_position.y = fixed_y
