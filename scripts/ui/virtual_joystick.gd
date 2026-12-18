class_name VirtualJoystick
extends Control
## Joystick virtual de toque. Empurrar para os lados anda (com intensidade);
## empurrar para cima pula, se o pulo estiver configurado "pelo joystick".

@export var radius: float = 90.0
@export var deadzone: float = 0.2
## Quanto para cima (0..1) é preciso empurrar para pular.
@export var jump_threshold: float = 0.6

var _finger: int = -1
var _knob: Vector2 = Vector2.ZERO
var _jump_held: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2.ONE * radius * 2.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _center_screen() -> Vector2:
	return get_global_transform_with_canvas() * (size / 2.0)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1 and event.position.distance_to(_center_screen()) <= radius * 1.3:
			_finger = event.index
			_update(event.position)
		elif not event.pressed and event.index == _finger:
			_release()
	elif event is InputEventScreenDrag and event.index == _finger:
		_update(event.position)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_release()


func _update(screen_pos: Vector2) -> void:
	var offset := (screen_pos - _center_screen()) / get_global_transform_with_canvas().get_scale()
	_knob = offset.limit_length(radius)
	var v := _knob / radius
	_set_action("move_left", -v.x if v.x < -deadzone else 0.0)
	_set_action("move_right", v.x if v.x > deadzone else 0.0)
	var want_jump := Settings.jump_uses_joystick() and -v.y >= jump_threshold
	if want_jump != _jump_held:
		_jump_held = want_jump
		if want_jump:
			Input.action_press("jump")
		else:
			Input.action_release("jump")
	queue_redraw()


func _set_action(action: String, strength: float) -> void:
	if strength > 0.0:
		Input.action_press(action, clampf(strength, 0.0, 1.0))
	else:
		Input.action_release(action)


func _release() -> void:
	_finger = -1
	_knob = Vector2.ZERO
	Input.action_release("move_left")
	Input.action_release("move_right")
	if _jump_held:
		_jump_held = false
		Input.action_release("jump")
	queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	draw_circle(c, radius, Color(1, 1, 1, 0.15))
	draw_arc(c, radius, 0, TAU, 48, Color(1, 1, 1, 0.5), 3.0, true)
	if Settings.jump_uses_joystick():
		# Marca de "para cima = pular".
		draw_colored_polygon(PackedVector2Array([c + Vector2(-10, -radius + 22), c + Vector2(10, -radius + 22), c + Vector2(0, -radius + 8)]), Color(1, 1, 1, 0.6))
	draw_circle(c + _knob, radius * 0.42, Color(1, 1, 1, 0.45 if _finger != -1 else 0.3))
