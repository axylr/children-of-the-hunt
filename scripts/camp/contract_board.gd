class_name ContractBoard
extends Node2D
## Mural de contratos (seção 14): três caçadas/domas por dia, renovadas a
## cada dia e puxadas para as feras da temporada (recompensa maior).
## Um contrato ativo por vez, separado das missões do Xamã. Regras em Camp.

## Espécies que podem aparecer no mural (a cena principal preenche).
@export var species: Array[CreatureSpecies] = []


func _ready() -> void:
	add_to_group("interactable")
	Camp.contracts_changed.connect(queue_redraw)


func can_interact(_hunter: Hunter) -> bool:
	return true


func interact_prompt() -> String:
	return "Mural de contratos"


func interact_position() -> Vector2:
	return global_position


func interact(_hunter: Hunter) -> void:
	var lines: PackedStringArray = ["Dia %d de %s (ano %d). Destaque da temporada: %s." % [
			Game.day_of_season(), Game.season_name(), Game.year(), _season_species()]]
	var buttons: Array = []
	if not Camp.contract.is_empty():
		var c := Camp.contract
		lines.append("\nContrato ativo: %s (%d/%d). Recompensa: %s" % [c.text, int(c.progress), int(c.amount),
				Game.describe_items(c.reward)])
		if Camp.contract_ready():
			buttons.append(["Entregar contrato", func() -> void:
				var reward := Camp.deliver_contract()
				Game.toast("Contrato entregue! Recebeu %s." % Game.describe_items(reward))
				interact.call_deferred(null)])
		else:
			buttons.append(["Desistir do contrato", func() -> void:
				Camp.contract = {}
				Camp.contracts_changed.emit()
				interact.call_deferred(null)])
	else:
		lines.append("\nContratos de hoje:")
		for offer in Camp.board(species):
			lines.append("%s %s — %s" % ["★" if offer.season else "·", offer.text, Game.describe_items(offer.reward)])
			var o: Dictionary = offer
			buttons.append(["Aceitar: %s" % o.text, func() -> void:
				Camp.accept_contract(o)
				Game.toast("Contrato aceito: %s." % o.text)])
	buttons.append(["Fechar", func() -> void: pass])
	get_tree().get_first_node_in_group("hud").show_dialog("Mural de contratos", "\n".join(lines), buttons)


func _season_species() -> String:
	var names: PackedStringArray = []
	for sp in species:
		if Game.in_season(sp):
			names.append(sp.display_name)
	return ", ".join(names) if not names.is_empty() else "nenhuma fera"


func _draw() -> void:
	draw_line(Vector2(-34, 0), Vector2(-34, -100), Color(0.4, 0.28, 0.18), 6)
	draw_line(Vector2(34, 0), Vector2(34, -100), Color(0.4, 0.28, 0.18), 6)
	draw_rect(Rect2(-46, -110, 92, 56), Color(0.5, 0.36, 0.22))
	for i in 3:
		draw_rect(Rect2(-38 + i * 27, -102, 20, 26), Color(0.92, 0.88, 0.75))
	if Camp.contract_ready():
		var font := ThemeDB.fallback_font
		draw_string_outline(font, Vector2(-8, -122), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, 6, Color.BLACK)
		draw_string(font, Vector2(-8, -122), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(1, 0.85, 0.3))
