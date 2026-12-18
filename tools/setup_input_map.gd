# Ferramenta de manutenção: recria o mapa de entradas do projeto.
# Uso: godot --headless --path . --script res://tools/setup_input_map.gd
extends SceneTree


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e


func _joy_button(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e


func _joy_axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	return e


func _init() -> void:
	var actions := {
		"move_left": [_key(KEY_A), _key(KEY_LEFT), _joy_button(JOY_BUTTON_DPAD_LEFT), _joy_axis(JOY_AXIS_LEFT_X, -1.0)],
		"move_right": [_key(KEY_D), _key(KEY_RIGHT), _joy_button(JOY_BUTTON_DPAD_RIGHT), _joy_axis(JOY_AXIS_LEFT_X, 1.0)],
		"run": [_key(KEY_SHIFT), _joy_button(JOY_BUTTON_RIGHT_SHOULDER)],
		"interact": [_key(KEY_E), _joy_button(JOY_BUTTON_Y)],
		"attack": [_key(KEY_J), _key(KEY_SPACE), _joy_button(JOY_BUTTON_X)],
		"whistle": [_key(KEY_Q), _joy_button(JOY_BUTTON_B)],
		"jump": [_key(KEY_W), _key(KEY_UP), _joy_button(JOY_BUTTON_LEFT_SHOULDER)],
		"pause": [_key(KEY_ESCAPE), _key(KEY_P), _joy_button(JOY_BUTTON_START)],
		"dodge": [_key(KEY_K), _key(KEY_CTRL), _joy_button(JOY_BUTTON_A)],
		"potion": [_key(KEY_R), _joy_button(JOY_BUTTON_BACK)],
		"toggle_touch_controls": [_key(KEY_F2)],
		"toggle_dev_panel": [_key(KEY_F1)],
	}
	for action in actions:
		ProjectSettings.set_setting("input/" + action, {"deadzone": 0.25, "events": actions[action]})
	ProjectSettings.save()
	print("Mapa de entradas salvo em project.godot")
	quit()
