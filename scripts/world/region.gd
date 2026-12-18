@tool
class_name Region
extends Node2D
## Uma região do mundo: um trecho da linha contínua horizontal.
## O acampamento fica no começo (x = 0) e a fronteira guardada pela besta
## mágica fica no fim (x = width). O chão está em y = 0.
##
## O cenário de fundo é gerado com formas simples até a arte final chegar
## (passo 4 do plano). Basta trocar os nós gerados por sprites depois.

@export var region_name: String = "Região de teste"
@export var width: float = 6000.0:
	set(value):
		width = value
		if is_node_ready():
			_build()
@export var backdrop_seed: int = 7:
	set(value):
		backdrop_seed = value
		if is_node_ready():
			_build()

const GROUND_DEPTH := 400.0
const GENERATED_GROUP := &"region_generated"

@onready var _ground_shape: CollisionShape2D = $Ground/CollisionShape2D
@onready var _ground_visual: Polygon2D = $Ground/Visual
@onready var _backdrop: Node2D = $Backdrop
## Climas regionais que podem sortear aqui (ex.: "tempestade_areia",
## "erupcao"). A floresta inicial não tem nenhum.
@export var regional_weathers: PackedStringArray = []

@onready var _camp: Node2D = $Camp
@onready var _border: Node2D = $Border


func _ready() -> void:
	_build()
	if not Engine.is_editor_hint():
		Weather.regional_allowed = regional_weathers
		Game.boss_defeated_changed.connect(_update_border)
		_update_border(Game.boss_defeated)
		Settings.changed.connect(_apply_quality)
		_apply_quality()


## Qualidade gráfica: Alta mostra as 3 camadas de fundo, Média 2, Baixa só as árvores.
func _apply_quality() -> void:
	var layers := _backdrop.get_children().filter(func(n: Node) -> bool: return n is Parallax2D)
	for i in layers.size():
		var keep_from := 2 - Settings.graphics_quality
		layers[i].visible = i >= keep_from


## Fronteira fechada (runa azul) ou aberta depois de derrotar a besta (runa dourada).
func _update_border(open: bool) -> void:
	_border.get_node("Rune").color = Color(1, 0.85, 0.35) if open else Color(0.4, 0.8, 0.95)
	_border.get_node("Label").text = "Passagem aberta (próxima região em breve)" if open else "Fronteira (besta mágica)"


## Limites horizontais da região, para a câmera e para o caçador.
func get_bounds() -> Vector2:
	return Vector2(0.0, width)


func _build() -> void:
	# Chão contínuo, com folga nas pontas para a câmera não mostrar o vazio.
	var margin := 2000.0
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width + margin * 2.0, GROUND_DEPTH)
	_ground_shape.shape = rect
	_ground_shape.position = Vector2(width / 2.0, GROUND_DEPTH / 2.0)
	_ground_visual.polygon = PackedVector2Array([
		Vector2(-margin, 0), Vector2(width + margin, 0),
		Vector2(width + margin, GROUND_DEPTH), Vector2(-margin, GROUND_DEPTH)])

	_camp.position = Vector2(200.0, 0.0)
	_border.position = Vector2(width, 0.0)

	for child in _backdrop.get_children():
		if child.is_in_group(GENERATED_GROUP):
			_backdrop.remove_child(child)
			child.queue_free()

	var rng := RandomNumberGenerator.new()
	rng.seed = backdrop_seed
	# Camadas de parallax: quanto menor o scroll, mais longe parece.
	_add_layer(rng, 0.15, 3200.0, Color("2b3a55"), 260.0, 420.0, 5, false)
	_add_layer(rng, 0.4, 2400.0, Color("34513f"), 120.0, 220.0, 7, false)
	_add_layer(rng, 0.7, 1800.0, Color("223628"), 0.0, 0.0, 14, true)


func _add_layer(rng: RandomNumberGenerator, scroll: float, repeat_width: float, color: Color,
		min_height: float, max_height: float, count: int, trees: bool) -> void:
	var layer := Parallax2D.new()
	layer.scroll_scale = Vector2(scroll, 1.0)
	layer.repeat_size = Vector2(repeat_width, 0.0)
	layer.repeat_times = 4
	layer.add_to_group(GENERATED_GROUP)
	_backdrop.add_child(layer)

	if trees:
		for i in count:
			var x := (i + rng.randf()) * repeat_width / count
			layer.add_child(_make_tree(x, rng.randf_range(140.0, 260.0), color))
		return

	# Morros/montanhas como uma silhueta só, que se repete sem emenda.
	var points := PackedVector2Array([Vector2(0, 40)])
	var step := repeat_width / count
	for i in count:
		points.append(Vector2(i * step + step * 0.5, -rng.randf_range(min_height, max_height)))
		points.append(Vector2((i + 1) * step, -min_height * 0.4))
	points[points.size() - 1] = Vector2(repeat_width, 40)
	var hills := Polygon2D.new()
	hills.polygon = points
	hills.color = color
	layer.add_child(hills)


func _make_tree(x: float, height: float, color: Color) -> Node2D:
	var tree := Node2D.new()
	tree.position = Vector2(x, 0)
	var trunk := Polygon2D.new()
	trunk.polygon = PackedVector2Array([Vector2(-8, 0), Vector2(8, 0), Vector2(6, -height * 0.4), Vector2(-6, -height * 0.4)])
	trunk.color = color.darkened(0.3)
	tree.add_child(trunk)
	var crown := Polygon2D.new()
	crown.polygon = PackedVector2Array([Vector2(-height * 0.3, -height * 0.3), Vector2(height * 0.3, -height * 0.3), Vector2(0, -height)])
	crown.color = color
	tree.add_child(crown)
	return tree
