extends SceneTree
# Aperta todos os botões do painel DEV procurando erros de script.
# Uso: godot --headless --path . -s res://tools/tests/dev_buttons.gd
func _initialize():
	change_scene_to_file("res://scenes/main/main.tscn")
	run.call_deferred()
func run():
	for i in 5: await process_frame
	Engine.max_fps = 60
	var main = root.get_node("Main"); var dev = main.get_node("DevPanel")
	root.get_node("/root/Game").debug_god_mode = true
	dev.toggle()
	for i in 3: await process_frame
	var done := {}
	var pressed := 0
	var hud = main.get_node("HUD")
	for it in 300:
		var target = null
		for b in dev.find_children("*", "Button", true, false):
			if b.is_queued_for_deletion() or not b.is_visible_in_tree(): continue
			var t: String = b.text
			if done.has(t) or t.begins_with("Carregar save") or t.begins_with("Apagar save") or t == "DEV" or t == "Fechar" or t.begins_with("Tela inicial"): continue
			target = b; break
		if target == null: break
		done[target.text] = true
		print("> ", target.text)
		target.pressed.emit()
		pressed += 1
		for i in 3: await process_frame
		if hud._dialog.visible: hud.close_dialog()
	print("DEV buttons pressed: ", pressed)
	quit()
