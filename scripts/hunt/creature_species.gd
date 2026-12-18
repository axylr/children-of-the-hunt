class_name CreatureSpecies
extends Resource
## Ficha de uma espécie de criatura. Crie novas espécies em
## resources/creatures/ (Inspetor do Godot) sem mexer em código.

@export var display_name: String = "Criatura"
## Forma provisória usada no desenho até a arte chegar.
@export_enum("boar", "bird", "wolf") var shape: String = "boar"
@export var color: Color = Color(0.45, 0.32, 0.2)
@export var size: float = 1.0
## Pasta da arte em assets/sprites/ (vazio = nome do arquivo .tres, ex.:
## javali_de_musgo). Sem arte, a criatura usa o desenho provisório.
@export var sprite_id: String = ""
## Criaturas voadoras se escondem nas nuvens em vez de moitas.
@export var flies: bool = false
## Período em que a fera é ativa. Fora dele, aparece raramente (anomalia)
## e dá o espólio raro de anomalia.
@export_enum("day", "night", "both") var active_period: String = "both"
## Fera migratória de outra região: só aparece na volta a pé.
@export var migratory: bool = false
## Elemento: certos climas fortalecem feras de certos elementos (Weather).
@export_enum("nenhum", "agua", "eletrico", "vento", "terra", "areia", "fogo") var element: String = "nenhum"
## Temporadas de pico (0 Brotação, 1 Sol alto, 2 Folhas caídas, 3 Geada):
## aparece mais e é destaque no mural de contratos.
@export var peak_seasons: Array[int] = []

@export_group("Combate")
@export var max_hp: float = 60.0
@export var speed: float = 140.0
@export var damage: float = 15.0
@export var attack_range: float = 70.0
@export var attack_cooldown: float = 1.4
## Tempo de "preparo" antes do golpe, para o jogador poder desviar.
@export var attack_windup: float = 0.45

@export_group("Roleta de comportamento")
## Chance de a roleta sortear "agressiva" no encontro.
@export_range(0.0, 1.0) var aggressive_chance: float = 0.5
## Passiva atacada: chance de revidar (senão foge).
@export_range(0.0, 1.0) var fight_back_chance: float = 0.4
## Agressiva com pouca vida: chance de fugir.
@export_range(0.0, 1.0) var flee_chance: float = 0.5

@export_group("Domesticação e espólios")
## Forma de doma: "food" (oferecer o item de doma) ou "affection" (carinho).
@export_enum("food", "affection") var tame_method: String = "food"
## Item oferecido na doma por comida (ex.: Frutas, Carne crua).
@export var tame_item: String = "Frutas"
## Quantas vezes oferecer comida/carinho até domar.
@export var food_to_tame: int = 3
## Papel da fera depois de domada:
## - mount: assovie para ela te levar de volta ao acampamento.
## - support: acompanha e ajuda (veja support_functions).
## - fighter: acompanha e ataca o que ameaça o caçador.
@export_enum("mount", "support", "fighter") var tame_role: String = "support"
## Funções de suporte: "collect" (coleta frutas), "track" (fareja feras
## escondidas), "lure" (isca viva: atrai feras para fora do esconderijo),
## "carry" (carrega itens, ainda sem efeito no protótipo).
@export var support_functions: PackedStringArray = []
## Alimento que o filhote desta espécie precisa uma vez por período.
@export var cub_food: String = "Frutas"
## Espólio ao abater.
@export var hunt_loot: Dictionary[String, int] = {}
## Espólio ao domesticar (nunca cai no abate, e vice-versa).
@export var tame_loot: Dictionary[String, int] = {}
## Espólio extra quando abatida ou domesticada fora do seu período.
@export var anomaly_loot: Dictionary[String, int] = {}


const ROLE_NAMES := {"mount": "Montaria", "support": "Suporte", "fighter": "Lutador"}
const SUPPORT_NAMES := {"collect": "coleta", "track": "rastreio", "lure": "isca", "carry": "carga"}


func art_id() -> String:
	if sprite_id != "":
		return sprite_id
	return resource_path.get_file().get_basename()


func role_name() -> String:
	return ROLE_NAMES.get(tame_role, tame_role)


func support_description() -> String:
	var parts: PackedStringArray = []
	for fn in support_functions:
		parts.append(SUPPORT_NAMES.get(fn, fn))
	return ", ".join(parts)


func is_off_period(current_period: String) -> bool:
	return active_period != "both" and active_period != current_period
