class_name DayNight
extends CanvasModulate
## Ciclo de dia e noite: tinge o mundo e o céu conforme a hora do Game.

@export var sky: CanvasItem

## Hora -> cor do mundo.
const WORLD_KEYS := [
	[0.0, Color(0.32, 0.36, 0.55)],
	[5.0, Color(0.38, 0.4, 0.58)],
	[6.5, Color(1.0, 0.8, 0.7)],
	[8.0, Color(1, 1, 1)],
	[17.0, Color(1, 1, 1)],
	[18.5, Color(1.0, 0.72, 0.55)],
	[20.0, Color(0.36, 0.38, 0.58)],
	[24.0, Color(0.32, 0.36, 0.55)],
]


func _process(_delta: float) -> void:
	var c := _sample(Game.hours)
	color = c
	if sky:
		sky.modulate = c


func _sample(h: float) -> Color:
	for i in range(1, WORLD_KEYS.size()):
		if h <= WORLD_KEYS[i][0]:
			var a: Array = WORLD_KEYS[i - 1]
			var b: Array = WORLD_KEYS[i]
			return (a[1] as Color).lerp(b[1], (h - a[0]) / (b[0] - a[0]))
	return WORLD_KEYS[0][1]
