class_name TrophyHall
extends Node2D
## Ala de Troféus (seção 10): expõe os troféus regionais. Cada troféu
## exposto ganha um pedestal aqui e um estandarte no acampamento (o
## acampamento muda de cara conforme o progresso). Lista em Camp.TROPHIES.


func _ready() -> void:
	add_to_group("interactable")
	Camp.trophies_changed.connect(queue_redraw)


func can_interact(_hunter: Hunter) -> bool:
	return true


func interact_prompt() -> String:
	return "Ala de troféus"


func interact_position() -> Vector2:
	return global_position


func interact(_hunter: Hunter) -> void:
	var lines: PackedStringArray = ["Troféus expostos: %d/%d" % [Camp.trophies.size(), Camp.TROPHIES.size()]]
	var buttons: Array = []
	for t in Camp.TROPHIES:
		var item: String = t.item
		if Camp.trophies.has(item):
			lines.append("★ %s — exposto" % item)
		elif Game.count(item) > 0:
			lines.append("☆ %s — na bolsa! (%s)" % [item, t.from])
			buttons.append(["Expor %s" % item, func() -> void:
				if Camp.display_trophy(item):
					Game.toast("%s exposto na Ala de Troféus!" % item)
				interact.call_deferred(null)])
		else:
			lines.append("· ??? — %s" % t.from)
	buttons.append(["Fechar", func() -> void: pass])
	get_tree().get_first_node_in_group("hud").show_dialog("Ala de troféus", "\n".join(lines), buttons)


func _draw() -> void:
	# Arco de madeira com crânio estilizado.
	draw_line(Vector2(-60, 0), Vector2(-60, -130), Color(0.4, 0.28, 0.18), 8)
	draw_line(Vector2(60, 0), Vector2(60, -130), Color(0.4, 0.28, 0.18), 8)
	draw_line(Vector2(-70, -130), Vector2(70, -130), Color(0.45, 0.32, 0.2), 10)
	draw_circle(Vector2(0, -140), 12, Color(0.9, 0.88, 0.8))
	# Um pedestal por troféu exposto.
	for i in Camp.trophies.size():
		var x := -45.0 + i * 22.0
		draw_rect(Rect2(x - 7, -24, 14, 24), Color(0.5, 0.48, 0.45))
		draw_circle(Vector2(x, -32), 7, Camp.trophy_color(Camp.trophies[i]))
