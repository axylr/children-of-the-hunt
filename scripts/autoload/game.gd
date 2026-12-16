extends Node
## Estado global do jogo (autoload "Game").
## Por enquanto só decide se os controles de toque aparecem.
## Nos próximos passos vai guardar dia/região/inventário etc.

signal touch_controls_visibility_changed(visible: bool)

## Mostrar os botões de toque. Liga sozinho em celular/tablet;
## no PC dá para alternar com F2 para testar o layout mobile.
var touch_controls_visible: bool = false:
	set(value):
		if touch_controls_visible == value:
			return
		touch_controls_visible = value
		touch_controls_visibility_changed.emit(value)


func _ready() -> void:
	touch_controls_visible = is_mobile() or DisplayServer.is_touchscreen_available()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_touch_controls"):
		touch_controls_visible = not touch_controls_visible


func is_mobile() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
