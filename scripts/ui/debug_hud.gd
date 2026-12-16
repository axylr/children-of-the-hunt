extends CanvasLayer
## HUD de desenvolvimento: posição do caçador e FPS. Remover quando o HUD real existir.

@export var hunter: Node2D

@onready var _label: Label = $Label


func _process(_delta: float) -> void:
	if not hunter:
		return
	_label.text = "x: %d  |  FPS: %d  |  F2: controles de toque" % [
		roundi(hunter.global_position.x), Engine.get_frames_per_second()]
