extends CanvasLayer
## Camada com os controles de toque. Esquerda: andar (setas ou joystick).
## Direita: ações. Aparece sozinha em dispositivos de toque (veja Game)
## e segue as opções da aba Controles (veja Settings).

@onready var _left: Control = $Root/Left
@onready var _right: Control = $Root/Right
@onready var _joystick: Control = $Root/Joystick
@onready var _jump: Control = $Root/Jump


func _ready() -> void:
	visible = Game.touch_controls_visible
	Game.touch_controls_visibility_changed.connect(func(v: bool) -> void: visible = v)
	Settings.changed.connect(_apply_settings)
	_apply_settings()


## Some enquanto um menu/diálogo está aberto, para não cobrir os botões dele.
func _process(_delta: float) -> void:
	var want := Game.touch_controls_visible and not Game.ui_open
	if visible != want:
		visible = want


func _apply_settings() -> void:
	var joystick := Settings.move_mode == "joystick"
	_left.visible = not joystick
	_right.visible = not joystick
	_joystick.visible = joystick
	_joystick.queue_redraw()
	_jump.visible = not Settings.jump_uses_joystick()
