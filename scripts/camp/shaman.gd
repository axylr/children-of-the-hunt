class_name Shaman
extends Node2D
## O Xamã do acampamento: conta a situação da história e oferece missões
## com geração procedural leve, que guiam o caçador até os monstros e
## materiais certos antes de enfrentar a besta da fronteira.

var _t: float = 0.0
## Visual em pixel art (assets/sprites/xama), se já existir.
var _sprite: SpriteActor = null
var _talk_time: float = 0.0


func _ready() -> void:
	add_to_group("interactable")
	Game.quest_changed.connect(queue_redraw)
	if SpriteActor.has_art("xama"):
		_sprite = SpriteActor.new()
		add_child(_sprite)
		_sprite.load_art("xama")


func _process(delta: float) -> void:
	_t += delta
	_talk_time = maxf(_talk_time - delta, 0.0)
	if _sprite:
		_sprite.show_anim("talk" if _talk_time > 0.0 else "idle")
	queue_redraw()


func can_interact(_hunter: Hunter) -> bool:
	return true


func interact_prompt() -> String:
	return "Falar com o Xamã"


func interact_position() -> Vector2:
	return global_position


func interact(_hunter: Hunter) -> void:
	_talk_time = 3.0
	var hud := get_tree().get_first_node_in_group("hud")
	var text := _story_text()
	var buttons: Array = []
	if Game.quest.is_empty():
		var offer := _generate_quest()
		text += "\n\n[Missão] %s\nRecompensa: %s" % [offer.text, Game.describe_items(offer.reward)]
		buttons.append(["Aceitar missão", func() -> void:
			Game.set_quest(offer)
			Game.toast("Missão aceita: %s" % offer.text)])
	elif Game.quest_ready():
		text += "\n\nVocê cumpriu: %s" % Game.quest.text
		buttons.append(["Entregar", func() -> void:
			var reward := Game.complete_quest()
			Game.toast("Recompensa: %s" % Game.describe_items(reward))])
	else:
		text += "\n\nMissão atual: %s (%s)" % [Game.quest.text, _progress_text()]
	buttons.append(["Até logo", func() -> void: pass])
	hud.show_dialog("Xamã", text, buttons)


func _story_text() -> String:
	if Game.boss_defeated:
		return "O Alce-rúnico caiu e a passagem para o leste está aberta. Os espíritos da próxima região já sussurram seu nome... (próxima região em breve)"
	var hint := "Cada missão concluída rende um Talismã de osso, que fortalece seu corpo." if Game.count(Game.TALISMAN) < Game.MAX_TALISMANS \
			else "Você já carrega todos os talismãs que posso fazer. Está pronto."
	var night := " A noite traz os Lobos-da-névoa; o dia, os javalis." if Game.quests_done == 0 else ""
	return "Caçador, o Alce-rúnico guarda a fronteira no fim desta região. Não vá sem se preparar. %s%s" % [hint, night]


func _progress_text() -> String:
	if Game.quest.type == "collect":
		return "%d/%d" % [mini(Game.count(Game.quest.target), int(Game.quest.amount)), int(Game.quest.amount)]
	return "%d/%d" % [int(Game.quest.progress), int(Game.quest.amount)]


## Missão procedural: escolhe uma espécie ativa agora e um tipo de tarefa.
func _generate_quest() -> Dictionary:
	var director := get_tree().get_first_node_in_group("hunt_director") as HuntDirector
	var pool: Array[CreatureSpecies] = []
	pool.append_array(director.ground_species)
	pool.append_array(director.sky_species)
	var current := pool.filter(func(sp: CreatureSpecies) -> bool: return not sp.is_off_period(Game.period()))
	var species: CreatureSpecies = (current if not current.is_empty() else pool).pick_random()
	var reward := {Game.FOOD: 3}
	if Game.count(Game.TALISMAN) < Game.MAX_TALISMANS:
		reward[Game.TALISMAN] = 1
	var kind: String = ["kill", "tame", "collect"].pick_random()
	match kind:
		"kill":
			var amount := randi_range(1, 2)
			return {"type": "kill", "target": species.display_name, "amount": amount, "progress": 0,
					"reward": reward, "text": "Abata %d %s" % [amount, species.display_name]}
		"tame":
			return {"type": "tame", "target": species.display_name, "amount": 1, "progress": 0,
					"reward": reward, "text": "Domestique 1 %s" % species.display_name}
		_:
			var item: String = species.hunt_loot.keys().pick_random()
			var amount := randi_range(1, 2)
			return {"type": "collect", "target": item, "amount": amount, "progress": 0,
					"reward": reward, "text": "Traga %d %s" % [amount, item]}


func _draw() -> void:
	if not _sprite:
		_draw_placeholder()
	_draw_quest_mark()


func _draw_placeholder() -> void:
	var robe := Color(0.35, 0.45, 0.6)
	draw_colored_polygon(PackedVector2Array([Vector2(-22, 0), Vector2(22, 0), Vector2(12, -80), Vector2(-12, -80)]), robe)
	draw_circle(Vector2(0, -92), 13, Color(0.8, 0.63, 0.5))
	# Cocar de penas.
	for i in 5:
		var a := -PI / 2 + (i - 2) * 0.35
		draw_line(Vector2(0, -100), Vector2(0, -100) + Vector2(cos(a), sin(a)) * 30, Color(0.9, 0.85, 0.7), 4)
	# Cajado com brilho.
	draw_line(Vector2(28, 0), Vector2(28, -120), Color(0.5, 0.38, 0.25), 5)
	draw_circle(Vector2(28, -126), 7 + sin(_t * 3.0) * 1.5, Color(0.5, 0.9, 1.0, 0.9))


func _draw_quest_mark() -> void:
	# Indicador de missão: "!" (nova) ou "?" (pronta para entregar).
	var mark := ""
	if Game.quest.is_empty():
		mark = "!"
	elif Game.quest_ready():
		mark = "?"
	if mark != "":
		var font := ThemeDB.fallback_font
		var pos := Vector2(-8, -150 + sin(_t * 3.0) * 5.0)
		draw_string_outline(font, pos, mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, 6, Color.BLACK)
		draw_string(font, pos, mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(1, 0.85, 0.3))
