extends Node
## Climas pragmáticos (seção 11 do documento): além do dia e noite, o clima
## muda a cada troca de período e fortalece feras de certos elementos.
## - Chuva: elemento Água mais forte.
## - Tempestade: elemento Elétrico com mais dano e velocidade.
## - Ventania: elemento Vento mais rápido.
## - Climas regionais (tempestade de areia, erupção) só sorteiam nas
##   regiões que os listam em Region.regional_weathers.
## A caçadora pode se proteger com o Manto encerado (buff "weather" do Camp).

signal changed(weather_id: String)

## id: nome, peso no sorteio, bônus por elemento {elemento: [dano, velocidade]},
## regional (só sorteia onde a região permitir).
const WEATHERS := {
	"limpo": {"name": "Céu limpo", "weight": 5.0, "boosts": {}, "regional": false},
	"chuva": {"name": "Chuva", "weight": 2.0, "boosts": {"agua": [1.3, 1.1]}, "regional": false},
	"tempestade": {"name": "Tempestade", "weight": 1.0, "boosts": {"eletrico": [1.3, 1.25]}, "regional": false},
	"ventania": {"name": "Ventania", "weight": 1.5, "boosts": {"vento": [1.0, 1.3]}, "regional": false},
	"tempestade_areia": {"name": "Tempestade de areia", "weight": 1.5,
			"boosts": {"terra": [1.25, 1.1], "areia": [1.25, 1.1]}, "regional": true},
	"erupcao": {"name": "Erupção vulcânica", "weight": 1.0, "boosts": {"fogo": [1.35, 1.1]}, "regional": true},
}

var current: String = "limpo"
## Climas regionais permitidos na região atual (a Region preenche).
var regional_allowed: PackedStringArray = []
## Painel DEV: trava o clima (vazio = sorteio normal).
var debug_lock: String = ""


func _ready() -> void:
	Game.period_changed.connect(func(_night: bool) -> void: roll())


func reset() -> void:
	set_weather("limpo")


## Sorteia o clima do novo período.
func roll() -> void:
	if debug_lock != "":
		set_weather(debug_lock)
		return
	var total := 0.0
	var pool: Array[String] = []
	for id in WEATHERS:
		if WEATHERS[id].regional and not regional_allowed.has(id):
			continue
		pool.append(id)
		total += WEATHERS[id].weight
	var r := randf() * total
	for id in pool:
		r -= WEATHERS[id].weight
		if r <= 0.0:
			set_weather(id)
			return
	set_weather("limpo")


func set_weather(id: String) -> void:
	if not WEATHERS.has(id):
		id = "limpo"
	var was := current
	current = id
	if was != id:
		changed.emit(id)
		if id != "limpo":
			Game.toast("O clima mudou: %s." % display_name())


func display_name() -> String:
	return WEATHERS[current].name


## Multiplicador de dano de uma fera deste elemento com o clima atual.
func damage_mult(element: String) -> float:
	var b: Array = WEATHERS[current].boosts.get(element, [1.0, 1.0])
	return b[0]


func speed_mult(element: String) -> float:
	var b: Array = WEATHERS[current].boosts.get(element, [1.0, 1.0])
	return b[1]


## O clima atual fortalece este elemento?
func boosts(element: String) -> bool:
	return WEATHERS[current].boosts.has(element)


func save_data() -> Dictionary:
	return {"current": current}


func load_data(data: Dictionary) -> void:
	current = str(data.get("current", "limpo"))
	if not WEATHERS.has(current):
		current = "limpo"
	changed.emit(current)
