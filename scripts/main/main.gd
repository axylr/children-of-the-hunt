extends Node2D
## Cena principal: monta região + caçador + câmera + caça + interface.

@onready var region: Region = $Region
@onready var hunter: Hunter = $Hunter
@onready var camera: SideScrollCamera = $Camera


func _ready() -> void:
	var bounds := region.get_bounds()
	camera.limit_left = int(bounds.x - 300.0)
	camera.limit_right = int(bounds.y + 300.0)
	hunter.global_position = Vector2(bounds.x + 400.0, -1.0)
	hunter.respawn_x = bounds.x + 400.0
	hunter.camp_end_x = bounds.x + 600.0
	Game.reset_inventory()


func _physics_process(_delta: float) -> void:
	# Mantém o caçador dentro da região. A passagem para a próxima região
	# só abre quando a besta da fronteira for derrotada (passo 3).
	var bounds := region.get_bounds()
	hunter.global_position.x = clampf(hunter.global_position.x, bounds.x, bounds.y - 40.0)
