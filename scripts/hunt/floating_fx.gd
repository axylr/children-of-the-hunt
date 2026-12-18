class_name FloatingFx
extends Node2D
## Efeito que sobe e some: corações (domesticação) ou números de dano.

enum Kind { HEART, TEXT }

var kind: Kind = Kind.TEXT
var text: String = ""
var color: Color = Color.WHITE
var _life: float = 0.0
const DURATION := 1.0


static func spawn(parent: Node, at: Vector2, fx_kind: Kind, fx_text: String = "", fx_color: Color = Color.WHITE) -> FloatingFx:
	var fx := FloatingFx.new()
	if not Settings.effects_enabled():
		fx.visible = false
		fx.set_process(false)
		fx.queue_free()
		return fx
	fx.kind = fx_kind
	fx.text = fx_text
	fx.color = fx_color
	fx.global_position = at
	fx.z_index = 20
	parent.add_child(fx)
	fx.global_position = at
	return fx


func _process(delta: float) -> void:
	_life += delta
	position.y -= 60.0 * delta
	modulate.a = 1.0 - _life / DURATION
	if _life >= DURATION:
		queue_free()


func _draw() -> void:
	if kind == Kind.HEART:
		var c := Color(0.95, 0.3, 0.45)
		draw_circle(Vector2(-6, 0), 7, c)
		draw_circle(Vector2(6, 0), 7, c)
		draw_colored_polygon(PackedVector2Array([Vector2(-12.5, 3), Vector2(12.5, 3), Vector2(0, 16)]), c)
	else:
		var font := ThemeDB.fallback_font
		draw_string_outline(font, Vector2(-20, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 40, 22, 4, Color.BLACK)
		draw_string(font, Vector2(-20, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 40, 22, color)
