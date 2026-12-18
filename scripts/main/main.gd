extends Node2D
## Cena principal: monta região + caçador + câmera + caça + interface.

@onready var region: Region = $Region
@onready var hunter: Hunter = $Hunter
@onready var camera: SideScrollCamera = $Camera

var _told_next_region: bool = false


func _ready() -> void:
	Sound.refresh_world_audio.call_deferred()
	var bounds := region.get_bounds()
	camera.limit_left = int(bounds.x - 300.0)
	camera.limit_right = int(bounds.y + 500.0)
	hunter.global_position = Vector2(bounds.x + 400.0, -1.0)
	hunter.respawn_x = bounds.x + 400.0
	hunter.camp_end_x = bounds.x + 600.0
	# Continua de onde parou, se houver jogo salvo na fogueira.
	if Game.load_game():
		Game.toast("Jogo carregado. (Salve na fogueira do acampamento.)")
	else:
		Game.new_game()


func _physics_process(_delta: float) -> void:
	# Mantém o caçador dentro da região. A passagem para a próxima região
	# só abre quando a besta da fronteira for derrotada (passo 3).
	var bounds := region.get_bounds()
	var limit := bounds.y + 150.0 if Game.boss_defeated else bounds.y - 40.0
	hunter.global_position.x = clampf(hunter.global_position.x, bounds.x, limit)
	if Game.boss_defeated and hunter.global_position.x >= limit and not _told_next_region:
		_told_next_region = true
		Game.toast("A próxima região chega num próximo passo. Por enquanto, a caçada continua aqui!")
	elif hunter.global_position.x < limit - 300.0:
		_told_next_region = false
