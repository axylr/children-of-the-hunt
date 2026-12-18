extends CanvasLayer
## HUD de desenvolvimento: posição do caçador e FPS. Remover quando o HUD real existir.

@export var hunter: Node2D

@onready var _label: Label = $Label


func _process(_delta: float) -> void:
	_label.visible = Settings.show_fps
	if not hunter or not _label.visible:
		return
	_label.text = "x: %d  |  FPS: %d" % [
		roundi(hunter.global_position.x), Engine.get_frames_per_second()]
