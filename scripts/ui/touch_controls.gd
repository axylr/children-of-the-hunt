extends CanvasLayer
## Camada com os controles de toque. Esquerda: andar. Direita: ações.
## Aparece sozinha em dispositivos de toque (veja o autoload Game).


func _ready() -> void:
	visible = Game.touch_controls_visible
	Game.touch_controls_visibility_changed.connect(func(v: bool) -> void: visible = v)
