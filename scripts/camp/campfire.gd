class_name Campfire
extends Node2D
## Fogueira do acampamento: ponto de save territorial e descanso
## (pula até o próximo amanhecer ou anoitecer).

var _t: float = 0.0


func _ready() -> void:
	add_to_group("interactable")


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func can_interact(_hunter: Hunter) -> bool:
	return true


func interact_prompt() -> String:
	return "Fogueira (salvar e descansar)"


func interact_position() -> Vector2:
	return global_position


func interact(hunter: Hunter) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	var rest_label := "Descansar até o amanhecer" if Game.is_night() else "Descansar até a noite"
	hud.show_dialog("Fogueira", "Um lugar seguro para salvar e recuperar as forças.\n%s" % Game.clock_text(), [
		["Salvar jogo", func() -> void:
			Sound.play("salvar")
			Game.toast("Jogo salvo." if Game.save_game() else "Não foi possível salvar.")],
		[rest_label, func() -> void:
			Game.rest_until_next_period()
			hunter.heal_full()
			Game.toast("Você descansou. %s" % Game.clock_text())],
		["Fechar", func() -> void: pass],
	])


func _draw() -> void:
	for i in 3:
		draw_line(Vector2(-22 + i * 6, 0), Vector2(18 - i * 6, -10), Color(0.4, 0.28, 0.18), 6)
	var flicker := sin(_t * 12.0) * 3.0
	draw_colored_polygon(PackedVector2Array([Vector2(-16, -4), Vector2(16, -4), Vector2(flicker, -46)]), Color(1, 0.55, 0.15))
	draw_colored_polygon(PackedVector2Array([Vector2(-8, -4), Vector2(8, -4), Vector2(-flicker * 0.5, -28)]), Color(1, 0.9, 0.4))
	draw_circle(Vector2(0, -20), 70, Color(1, 0.6, 0.2, 0.08))
