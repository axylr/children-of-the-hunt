class_name TrackClue
extends Node2D
## Pista deixada por uma criatura em fuga: marca no chão com o ícone de
## lupa e seta para baixo (fácil de ler no celular). Examinar mostra a
## espécie e a direção da fuga.

const LIFETIME := 120.0

var species_name: String = ""
var direction: int = 1
var feather: bool = false

var _t: float = 0.0


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("clues")
	z_index = 2


func _process(delta: float) -> void:
	_t += delta
	if _t > LIFETIME:
		queue_free()
	queue_redraw()


func can_interact(_hunter: Hunter) -> bool:
	return true


func interact_prompt() -> String:
	return "Examinar rastro"


func interact(_hunter: Hunter) -> void:
	Sound.play("rastro", global_position)
	Game.toast("Rastro de %s: seguiu para a %s" % [species_name,
			"direita >>" if direction > 0 else "<< esquerda"])
	queue_free()


func interact_position() -> Vector2:
	return global_position


func _draw() -> void:
	# Marca no chão: pegadas ou pena.
	var mark := Color(0.15, 0.1, 0.06, 0.8)
	if feather:
		draw_line(Vector2(-12, -3), Vector2(12, -6), Color(0.15, 0.15, 0.2), 4)
	else:
		for i in 3:
			var x := (i * 16 - 16) * direction
			draw_circle(Vector2(x, -3), 4, mark)
			draw_circle(Vector2(x + 5 * direction, -5), 2.5, mark)
	# Ícone: lupa + seta para baixo, balançando.
	var bob := sin(_t * 4.0) * 5.0
	var icon := Vector2(0, -90 + bob)
	var col := Color(1, 0.92, 0.45)
	draw_circle(icon + Vector2(0, -16), 18, Color(0, 0, 0, 0.35))
	draw_arc(icon + Vector2(-3, -19), 10, 0, TAU, 24, col, 4, true)
	draw_line(icon + Vector2(4, -12), icon + Vector2(13, -3), col, 5, true)
	draw_colored_polygon(PackedVector2Array([icon + Vector2(-10, 10), icon + Vector2(10, 10), icon + Vector2(0, 24)]), col)
