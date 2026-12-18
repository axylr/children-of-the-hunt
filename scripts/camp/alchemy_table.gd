class_name AlchemyTable
extends Node2D
## Mesa de alquimia (seção 12): transforma espólios em poções (vão para a
## bolsa) e elixires de buff temporário (bebidos na hora). Usa materiais da
## bolsa e do estoque. Receitas em Camp.RECIPES.

var _t: float = 0.0


func _ready() -> void:
	add_to_group("interactable")


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func can_interact(_hunter: Hunter) -> bool:
	return true


func interact_prompt() -> String:
	return "Mesa de alquimia"


func interact_position() -> Vector2:
	return global_position


func interact(_hunter: Hunter) -> void:
	var lines: PackedStringArray = ["Prepare poções e elixires com o que você caçou (bolsa + estoque)."]
	var buttons: Array = []
	for recipe in Camp.RECIPES:
		var r: Dictionary = Camp.RECIPES[recipe]
		var ok := Camp.can_afford(r.cost)
		lines.append("%s %s: %s  (%s)" % ["●" if ok else "○", recipe, r.text, Game.describe_items(r.cost)])
		var rname: String = recipe
		buttons.append([rname, func() -> void:
			if Camp.craft(rname):
				Game.toast("%s pronto!" % rname if Camp.RECIPES[rname].kind == "potion" else "Você bebeu %s." % rname)
			else:
				Game.toast("Faltam materiais para %s." % rname)
			interact.call_deferred(null)])
	if not Camp.buffs.is_empty():
		lines.append("\nEfeitos ativos: " + Camp.buffs_text())
	lines.append("Poções na bolsa: %d" % Game.count(Camp.POTION))
	buttons.append(["Fechar", func() -> void: pass])
	get_tree().get_first_node_in_group("hud").show_dialog("Mesa de alquimia", "\n".join(lines), buttons)


func _draw() -> void:
	draw_rect(Rect2(-40, -46, 80, 10), Color(0.45, 0.32, 0.2))
	draw_line(Vector2(-32, -36), Vector2(-32, 0), Color(0.35, 0.25, 0.15), 6)
	draw_line(Vector2(32, -36), Vector2(32, 0), Color(0.35, 0.25, 0.15), 6)
	# Frascos borbulhando.
	var colors := [Color(0.9, 0.3, 0.3), Color(0.4, 0.8, 0.5), Color(0.5, 0.6, 1.0)]
	for i in 3:
		var x := -22.0 + i * 22.0
		draw_circle(Vector2(x, -56), 8, colors[i])
		draw_rect(Rect2(x - 3, -70, 6, 8), colors[i].darkened(0.3))
		var bubble := fmod(_t * 0.8 + i * 0.33, 1.0)
		draw_circle(Vector2(x + sin(_t * 3.0 + i) * 2.0, -72 - bubble * 18.0), 2.5 * (1.0 - bubble), Color(1, 1, 1, 0.6))
