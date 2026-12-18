class_name StockTent
extends Node2D
## Tenda de inventário e estoque. Mostra tudo o que o caçador carrega.
## (As melhorias com materiais da região entram depois.)


func _ready() -> void:
	add_to_group("interactable")


func can_interact(_hunter: Hunter) -> bool:
	return true


func interact_prompt() -> String:
	return "Tenda de estoque"


func interact_position() -> Vector2:
	return global_position


func interact(_hunter: Hunter) -> void:
	var lines: PackedStringArray = []
	for item in Game.inventory:
		lines.append("%s: %d" % [item, Game.inventory[item]])
	var text := "\n".join(lines) if not lines.is_empty() else "Vazio."
	if Game.count(Game.TALISMAN) > 0:
		text += "\n\nTalismãs equipados: +%d de vida máxima." % roundi(Game.max_hp_bonus())
	text += "\n\n(Melhorias da tenda com materiais da região: em breve.)"
	get_tree().get_first_node_in_group("hud").show_dialog("Tenda de estoque", text, [["Fechar", func() -> void: pass]])
