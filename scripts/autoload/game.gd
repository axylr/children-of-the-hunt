extends Node
## Estado global do jogo (autoload "Game"): controles de toque,
## inventário e avisos na tela. Nos próximos passos vai guardar
## dia, região, acampamento etc.

signal touch_controls_visibility_changed(visible: bool)
signal inventory_changed
signal message(text: String)

## Item usado para domesticar criaturas.
const FOOD := "Frutas"

## Mostrar os botões de toque. Liga sozinho em celular/tablet;
## no PC dá para alternar com F2 para testar o layout mobile.
var touch_controls_visible: bool = false:
	set(value):
		if touch_controls_visible == value:
			return
		touch_controls_visible = value
		touch_controls_visibility_changed.emit(value)

## Nome do item -> quantidade.
var inventory: Dictionary[String, int] = {}


func _ready() -> void:
	touch_controls_visible = is_mobile() or DisplayServer.is_touchscreen_available()
	reset_inventory()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_touch_controls"):
		touch_controls_visible = not touch_controls_visible


func is_mobile() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


func reset_inventory() -> void:
	inventory = {FOOD: 3}
	inventory_changed.emit()


func count(item: String) -> int:
	return inventory.get(item, 0)


func add_item(item: String, amount: int = 1) -> void:
	inventory[item] = count(item) + amount
	inventory_changed.emit()


func add_items(items: Dictionary) -> void:
	for item in items:
		inventory[item] = count(item) + int(items[item])
	inventory_changed.emit()


## Tira itens do inventário. Retorna false (e não tira nada) se faltar.
func remove_item(item: String, amount: int = 1) -> bool:
	if count(item) < amount:
		return false
	inventory[item] = count(item) - amount
	if inventory[item] == 0 and item != FOOD:
		inventory.erase(item)
	inventory_changed.emit()
	return true


func toast(text: String) -> void:
	message.emit(text)


## "2x Couro, 1x Presa"
static func describe_items(items: Dictionary) -> String:
	var parts: PackedStringArray = []
	for item in items:
		parts.append("%dx %s" % [items[item], item])
	return ", ".join(parts)


## Texto do botão de interação conforme o dispositivo.
func interact_hint() -> String:
	return "Usar" if touch_controls_visible else "[E]"
