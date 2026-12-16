@tool
class_name TouchActionButton
extends Control
## Botão de toque que "aperta" uma ação do InputMap enquanto um dedo
## estiver sobre ele. Suporta multitoque (andar e atacar ao mesmo tempo).
## Com "emulate_touch_from_mouse" ligado, também funciona com o mouse no PC.

@export var action: StringName = &""
@export var label: String = "":
	set(value):
		label = value
		queue_redraw()
@export var radius: float = 64.0:
	set(value):
		radius = value
		custom_minimum_size = Vector2.ONE * radius * 2.0
		queue_redraw()
@export var color_idle: Color = Color(1, 1, 1, 0.22)
@export var color_pressed: Color = Color(1, 1, 1, 0.5)

var _finger: int = -1


func _ready() -> void:
	custom_minimum_size = Vector2.ONE * radius * 2.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1 and _contains(event.position):
			_press(event.index)
		elif not event.pressed and event.index == _finger:
			_release()
	elif event is InputEventScreenDrag:
		# Deslizar o dedo para fora do botão solta a ação; para dentro, aperta.
		if event.index == _finger and not _contains(event.position):
			_release()
		elif _finger == -1 and _contains(event.position):
			_press(event.index)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_release()


func _draw() -> void:
	var center := size / 2.0
	draw_circle(center, radius, color_pressed if _finger != -1 else color_idle)
	draw_arc(center, radius, 0.0, TAU, 48, Color(1, 1, 1, 0.6), 3.0, true)
	if label != "":
		var font := get_theme_default_font()
		var font_size := int(radius * 0.6)
		var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
		# Diminui a fonte até o texto caber dentro do círculo.
		while text_size.x > radius * 1.5 and font_size > 8:
			font_size -= 2
			text_size = font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
		draw_string(font, center + Vector2(-text_size.x / 2.0, text_size.y / 3.0), label,
				HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, Color(1, 1, 1, 0.9))


func _contains(screen_position: Vector2) -> bool:
	var local := get_global_transform_with_canvas().affine_inverse() * screen_position
	return local.distance_to(size / 2.0) <= radius


func _press(finger: int) -> void:
	_finger = finger
	if action != &"":
		Input.action_press(action)
	queue_redraw()


func _release() -> void:
	if _finger == -1:
		return
	_finger = -1
	if action != &"":
		Input.action_release(action)
	queue_redraw()
