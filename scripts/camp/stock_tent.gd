class_name StockTent
extends Node2D
## Tenda de inventário e estoque: guardar e pegar itens, e melhorar a tenda
## com materiais da região (mais espaço na bolsa e no estoque).
## Regras em Camp (autoload).


func _ready() -> void:
	add_to_group("interactable")
	Camp.stash_changed.connect(queue_redraw)


func can_interact(_hunter: Hunter) -> bool:
	return true


func interact_prompt() -> String:
	return "Tenda de estoque"


func interact_position() -> Vector2:
	return global_position


func _hud() -> Node:
	return get_tree().get_first_node_in_group("hud")


func interact(_hunter: Hunter) -> void:
	var lines: PackedStringArray = []
	lines.append("Bolsa: %d/%d   |   Estoque: %d/%d   |   Tenda nível %d" % [
			Game.bag_used(), Camp.bag_capacity(), Camp.stash_used(), Camp.stash_capacity(), Camp.tent_level + 1])
	var bag: PackedStringArray = []
	for item in Game.inventory:
		bag.append("%s %d" % [item, Game.inventory[item]])
	lines.append("\nNa bolsa: " + (", ".join(bag) if not bag.is_empty() else "nada"))
	var stored: PackedStringArray = []
	for item in Camp.stash:
		stored.append("%s %d" % [item, Camp.stash[item]])
	lines.append("No estoque: " + (", ".join(stored) if not stored.is_empty() else "nada"))
	if Game.count(Game.TALISMAN) > 0:
		lines.append("Talismãs equipados: +%d de vida máxima." % roundi(Game.max_hp_bonus()))
	var cost := Camp.next_tent_cost()
	if not cost.is_empty():
		lines.append("\nMelhoria (nível %d): %s" % [Camp.tent_level + 2, Game.describe_items(cost)])
	var buttons: Array = [
		["Guardar tudo", func() -> void:
			var n := Camp.deposit_all()
			Game.toast("Guardou %d itens." % n if n > 0 else "Nada para guardar (ou estoque cheio).")
			interact.call_deferred(null)],
	]
	if not Camp.stash.is_empty():
		buttons.append(["Pegar itens", func() -> void: _withdraw_menu.call_deferred()])
	if not cost.is_empty():
		buttons.append(["Melhorar tenda", func() -> void:
			if Camp.upgrade_tent():
				Game.toast("Tenda melhorada! Bolsa %d, estoque %d." % [Camp.bag_capacity(), Camp.stash_capacity()])
			else:
				Game.toast("Faltam materiais: %s" % Game.describe_items(cost))
			interact.call_deferred(null)])
	buttons.append(["Fechar", func() -> void: pass])
	_hud().show_dialog("Tenda de estoque", "\n".join(lines), buttons)


func _withdraw_menu() -> void:
	var buttons: Array = []
	for item in Camp.stash:
		var it: String = item
		buttons.append(["%s (%d)" % [it, Camp.stash[it]], func() -> void:
			Camp.withdraw(it, Camp.stash.get(it, 0))
			if not Camp.stash.is_empty():
				_withdraw_menu.call_deferred()])
	buttons.append(["Voltar", func() -> void: interact.call_deferred(null)])
	_hud().show_dialog("Pegar do estoque", "Toque num item para levar tudo o que couber na bolsa (%d/%d)." % [
			Game.bag_used(), Camp.bag_capacity()], buttons)


## A lona da tenda é desenhada pela região; aqui só as faixas de couro
## que aparecem a cada melhoria.
func _draw() -> void:
	for i in Camp.tent_level:
		var y := -40.0 - i * 26.0
		var half := 110.0 * (1.0 + y / 140.0)
		draw_line(Vector2(-half, y), Vector2(half, y), Color(0.5, 0.33, 0.18), 6)
