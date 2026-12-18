extends Node2D
## Efeito visual do clima (Weather), desenhado na tela: chuva, relâmpagos,
## vento e areia. Quantidade de partículas segue a qualidade gráfica.

const COUNTS := [40, 90, 160]

var _drops: Array[Vector2] = []
var _t: float = 0.0
var _flash: float = 0.0
var _next_flash: float = 4.0


func _ready() -> void:
	Weather.changed.connect(func(_id: String) -> void: _reset())
	Settings.changed.connect(_reset)
	_reset()


func _reset() -> void:
	_drops.clear()
	var screen := get_viewport_rect().size
	var n: int = COUNTS[clampi(Settings.graphics_quality, 0, 2)]
	for i in n:
		_drops.append(Vector2(randf() * screen.x, randf() * screen.y))
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	var id := Weather.current
	visible = id != "limpo"
	if not visible:
		return
	var screen := get_viewport_rect().size
	var vel := Vector2.ZERO
	match id:
		"chuva":
			vel = Vector2(-60, 900)
		"tempestade":
			vel = Vector2(-220, 1100)
			_next_flash -= delta
			if _next_flash <= 0.0:
				_flash = 0.25
				_next_flash = randf_range(4.0, 9.0)
		"ventania", "tempestade_areia":
			vel = Vector2(-900, 60 + sin(_t * 2.0) * 40.0)
		"erupcao":
			vel = Vector2(-30, 120)
	_flash = maxf(_flash - delta, 0.0)
	for i in _drops.size():
		var p := _drops[i] + vel * delta
		if p.y > screen.y:
			p = Vector2(randf() * (screen.x + 300.0), -10.0)
		if p.x < -20.0:
			p = Vector2(screen.x + randf() * 100.0, randf() * screen.y)
		_drops[i] = p
	queue_redraw()


func _draw() -> void:
	var screen := get_viewport_rect().size
	match Weather.current:
		"chuva", "tempestade":
			var slant := Vector2(-0.07, 1.0) if Weather.current == "chuva" else Vector2(-0.2, 1.0)
			for p in _drops:
				draw_line(p, p + slant * 18.0, Color(0.7, 0.8, 1.0, 0.45), 2.0)
			if _flash > 0.0:
				draw_rect(Rect2(Vector2.ZERO, screen), Color(1, 1, 1, _flash * 1.6))
		"ventania":
			for i in _drops.size():
				var p := _drops[i]
				if i % 4 == 0:
					draw_circle(p, 3.0, Color(0.45, 0.6, 0.3, 0.8))
				else:
					draw_line(p, p + Vector2(40, 0), Color(1, 1, 1, 0.18), 2.0)
		"tempestade_areia":
			draw_rect(Rect2(Vector2.ZERO, screen), Color(0.85, 0.65, 0.35, 0.25))
			for p in _drops:
				draw_line(p, p + Vector2(30, 2), Color(0.95, 0.8, 0.5, 0.5), 2.0)
		"erupcao":
			draw_rect(Rect2(Vector2.ZERO, screen), Color(0.6, 0.2, 0.1, 0.18))
			for p in _drops:
				draw_circle(p, 2.0, Color(0.4, 0.4, 0.4, 0.7))
