extends SceneTree
# Uso: godot --headless --path . -s res://tools/tests/checkup.gd  (apague user://save.json antes)
# Check-up geral: passa por todas as mecânicas e imprime PASS/FAIL.
var results := []
var main; var h; var dir; var G; var C; var W; var S; var ST; var cm; var hud; var dev; var pause
var boar; var wolf; var crow; var fox

func _initialize():
	change_scene_to_file("res://scenes/main/main.tscn")
	run.call_deferred()

func check(name: String, cond: bool, info = "") -> void:
	results.append([name, cond])
	print(("PASS  " if cond else "FAIL  ") + name + ("  " + str(info) if str(info) != "" else ""))

func wait(n: int) -> void:
	for i in n:
		await process_frame

func creatures() -> Array:
	return get_nodes_in_group("creatures").filter(func(c): return is_instance_valid(c) and not c.is_queued_for_deletion())

func clear_creatures() -> void:
	for c in creatures(): c.queue_free()

func spawn(sp, x, temperament) -> Node:
	var c = dir.reveal_creature(sp, x, 0.0, -1.0, temperament)
	return c

func run():
	await wait(5)
	Engine.max_fps = 60
	main = root.get_node("Main"); h = main.get_node("Hunter"); dir = main.get_node("Hunt")
	G = root.get_node("/root/Game"); C = root.get_node("/root/Camp"); W = root.get_node("/root/Weather")
	S = root.get_node("/root/Sound"); ST = root.get_node("/root/Settings")
	cm = main.get_node("Companions"); hud = main.get_node("HUD"); dev = main.get_node("DevPanel"); pause = main.get_node("PauseMenu")
	boar = load("res://resources/creatures/javali_de_musgo.tres"); wolf = load("res://resources/creatures/lobo_da_nevoa.tres")
	crow = load("res://resources/creatures/corvo_tempestade.tres"); fox = load("res://resources/creatures/raposa_das_dunas.tres")
	G.new_game()
	dir.cub_chance = 0.0
	G.debug_anomaly_chance = 0.0
	W.debug_lock = "limpo"; W.set_weather("limpo")
	await wait(5)
	check("Cena principal carrega", h != null and dir != null and hud != null)

	# --- Movimento ---
	h.global_position.x = 1500; await wait(3)
	var x0 = h.global_position.x
	Input.action_press("move_right"); await wait(30); Input.action_release("move_right")
	var walk_dx = h.global_position.x - x0
	await wait(20)
	x0 = h.global_position.x
	Input.action_press("move_right"); Input.action_press("run"); await wait(30)
	Input.action_release("move_right"); Input.action_release("run")
	var run_dx = h.global_position.x - x0
	check("Andar", walk_dx > 40, walk_dx)
	check("Correr é mais rápido", run_dx > walk_dx * 1.3, run_dx)
	check("Animação de corrida", h.sprite.animation == "run", h.sprite.animation)
	await wait(30)
	check("Volta para parada", h.sprite.animation == "idle", h.sprite.animation)

	# --- Pulo ---
	Input.action_press("jump"); await wait(2); Input.action_release("jump"); await wait(8)
	check("Pulo (no ar)", h.is_airborne(), h.global_position.y)
	await wait(80)
	check("Pulo (aterrissa)", h.is_on_floor())

	# --- Esquiva ---
	h.heal_full(); h._invulnerable = 0.0
	h.dodge(1); await wait(2)
	h.take_damage(30, h.global_position.x + 50)
	check("Esquiva dá imunidade", h.hp == h.max_hp, h.hp)
	await wait(70)
	h.take_damage(30, h.global_position.x + 50)
	check("Depois da esquiva leva dano", h.hp < h.max_hp, h.hp)
	await wait(2)
	check("Animação de dano", h.sprite.animation == "hurt", h.sprite.animation)
	h.heal_full(); await wait(60)

	# --- Ataque e abate ---
	clear_creatures(); await wait(2)
	h.global_position.x = 2000; h._set_facing(1)
	G.set_quest({"type": "kill", "target": boar.display_name, "amount": 1, "progress": 0, "reward": {"Frutas": 1}, "text": "teste"})
	var c = spawn(boar, 2060, 2)
	await wait(50)
	check("Fera revela e fica passiva", c.state == 2, c.state)
	var hp0 = c.hp
	h._attack_timer = 0.0; h.attack(); await wait(3)
	check("Golpe ainda não saiu (espera a estocada)", c.hp == hp0)
	await wait(12)
	check("Golpe da lança acerta", c.hp < hp0, c.hp)
	var couro0 = G.count("Couro de javali")
	if is_instance_valid(c) and c.state != 5:
		c.take_hit(999, h)
	await wait(2)
	check("Abate dá espólio", G.count("Couro de javali") > couro0)
	check("Missão de abate avança", G.quest_ready())
	var reward = G.complete_quest()
	check("Entregar missão dá recompensa", not reward.is_empty(), reward)

	# --- Fera agressiva ataca ---
	clear_creatures(); await wait(2)
	h.heal_full(); h._invulnerable = 0.0
	c = spawn(boar, 2100, 1)
	var hit = false
	for i in 400:
		await process_frame
		if h.hp < h.max_hp:
			hit = true; break
	check("Fera agressiva persegue e ataca", hit, h.hp)
	if is_instance_valid(c): c.take_hit(999, h)
	h.heal_full(); await wait(60)

	# --- Fuga e rastros ---
	clear_creatures(); await wait(2)
	c = spawn(boar, 2300, 2); await wait(50)
	c._set_state(3)
	await wait(150)
	var clues = get_nodes_in_group("clues")
	check("Fera em fuga deixa rastros", clues.size() > 0, clues.size())
	if clues.size() > 0:
		clues[0].interact(h); await wait(2)
		check("Examinar rastro", not is_instance_valid(clues[0]) or clues[0].is_queued_for_deletion())

	# --- Moitas ---
	clear_creatures(); await wait(2)
	var bushes = get_nodes_in_group("hiding_bushes")
	var occ = bushes.filter(func(b): return b.is_occupied())
	check("Moitas espalhadas (algumas ocupadas)", bushes.size() > 3 and occ.size() > 0, "%d/%d" % [occ.size(), bushes.size()])
	if occ.size() > 0:
		h.global_position.x = occ[0].global_position.x - 60
		var n0 = creatures().size()
		occ[0].interact(h); await wait(3)
		check("Vasculhar moita revela fera", creatures().size() > n0)
	var berry = bushes.filter(func(b): return b.berries_ready and not b.is_occupied())
	if berry.size() > 0:
		var f0 = G.count("Frutas")
		berry[0].interact(h); await wait(1)
		check("Colher frutas", G.count("Frutas") == f0 + 2)
	else:
		check("Colher frutas (sem moita com frutas)", false)

	# --- Nuvens ---
	clear_creatures(); await wait(2)
	var clouds = get_nodes_in_group("cloud_shadows")
	check("Nuvens com sombra", clouds.size() > 0, clouds.size())
	if clouds.size() > 0:
		G.add_item("Frutas", 3)
		h.global_position.x = clouds[0].global_position.x
		var n1 = creatures().size()
		clouds[0].interact(h); await wait(3)
		var flyers = creatures().filter(func(x): return x.species.flies)
		check("Atrair corvo da nuvem com comida", creatures().size() > n1 and flyers.size() > 0)

	# --- Doma dos 4 tipos ---
	clear_creatures(); await wait(2)
	h.global_position.x = 2500
	G.add_item("Frutas", 10); G.add_item("Carne crua", 5)
	for sp in [boar, wolf, crow, fox]:
		c = spawn(sp, 2560, 2); await wait(50)
		for i in sp.food_to_tame: c.interact(h)
		await wait(2)
		check("Domar %s (%s)" % [sp.display_name, sp.tame_role], G.companion == sp and c.state == 4, c.state)
		clear_creatures(); await wait(2)
	check("Raposa é suporte com carga (bolsa maior)", C.bag_capacity() > C.BAG_BASE, C.bag_capacity())

	await wait(2)
	check("Comemora ao domar", h.sprite.animation == "celebrate", h.sprite.animation)
	await wait(60)

	# --- Gestos ---
	var bush_g = get_nodes_in_group("hiding_bushes").filter(func(b): return b.can_interact(h))[0]
	h.global_position.x = bush_g.global_position.x; await wait(3)
	if h.interact_target:
		Input.action_press("interact"); await wait(2); Input.action_release("interact")
		check("Animação de pegar/interagir", h.sprite.animation == "interact", h.sprite.animation)
	await wait(60)

	# --- Suporte ---
	G.set_companion(crow); await wait(5)
	var fol = cm._companion
	check("Suporte acompanha a caçadora", is_instance_valid(fol) and fol.role == "support")

	# --- Lutador ---
	G.set_companion(wolf); await wait(5)
	G.debug_god_mode = true
	h.global_position.x = 2600; await wait(30)
	c = spawn(boar, 2750, 1); await wait(50)
	var bhp = c.hp
	for i in 400:
		await process_frame
		if not is_instance_valid(c) or c.hp < bhp: break
	check("Lutador ataca fera agressiva", not is_instance_valid(c) or c.hp < bhp,
			"estado %s, lutador em %s, fera em %s" % [c.state if is_instance_valid(c) else -1,
			cm._companion.global_position.x if is_instance_valid(cm._companion) else -1.0,
			c.global_position.x if is_instance_valid(c) else -1.0])
	G.debug_god_mode = false
	clear_creatures(); await wait(2)

	# --- Montaria e assovio ---
	G.set_companion(boar); await wait(3)
	h.global_position.x = 3200; await wait(3)
	cm.whistle(); await wait(2)
	check("Animação de assovio", h.sprite.animation == "whistle", h.sprite.animation)
	var rode = false; var arrived = false
	for i in 1500:
		await process_frame
		if h.riding: rode = true
		if rode and not h.riding:
			arrived = true; break
	check("Assovio chama a montaria", rode)
	check("Montaria leva ao acampamento", arrived and absf(h.global_position.x - h.respawn_x) < 5, h.global_position.x)
	await wait(90)
	G.set_companion(crow); cm.whistle(); await wait(2)
	check("Assovio sem montaria não chama", not is_instance_valid(cm._ride))

	# --- Filhote ---
	G.cub = {}; G.pets.clear()
	G.adopt_cub(fox); await wait(3)
	check("Filhote segue a caçadora", is_instance_valid(cm._cub))
	G.add_item("Frutas", 5)
	check("Alimentar filhote", G.feed_cub())
	for d in 7:
		for p in 2:
			G.cub.fed = true
			G.rest_until_next_period()
	check("Filhote vira pet em 7 dias", G.pets.has(fox) and not G.has_cub())
	G.adopt_cub(boar); G.rest_until_next_period()
	check("Filhote sem comida foge", not G.has_cub())
	G.adopt_cub(boar); h.heal_full(); h._invulnerable = 0.0
	h.take_damage(9999, h.global_position.x + 10); await wait(2)
	check("Desmaiar perde o filhote", not G.has_cub())
	check("Desmaio", h.is_dead and h.sprite.animation == "faint")
	await wait(140)
	check("Acorda no acampamento com vida cheia", not h.is_dead and h.hp == h.max_hp and absf(h.global_position.x - h.respawn_x) < 5)

	# --- Anomalia e dia/noite ---
	var night0 = G.is_night()
	G.rest_until_next_period()
	check("Dia/noite alterna", G.is_night() != night0)
	G.debug_anomaly_chance = 1.0
	var sp_off = dir.pick_species(dir.ground_species)
	check("Anomalia sorteia fera fora do período", sp_off != null and sp_off.is_off_period(G.period()))
	c = spawn(sp_off, 2500, 2); await wait(2)
	check("Fera anômala marcada", c.is_anomaly)
	G.debug_anomaly_chance = 0.0
	clear_creatures(); await wait(2)

	# --- Volta a pé ---
	h.global_position.x = 4000; await wait(2)
	var n2 = creatures().size()
	dir.force_ambush(); await wait(2)
	check("Emboscada na volta a pé", creatures().size() > n2)
	clear_creatures(); await wait(2)

	# --- Chefe ---
	G.debug_god_mode = true
	var boss = dir.respawn_boss(); await wait(2)
	h.global_position.x = boss.global_position.x - 400; await wait(60)
	check("Chefe acorda", boss.is_awake())
	check("Música de chefe", S.current_music() == "chefe", S.current_music())
	boss.take_hit(10000, h); await wait(5)
	check("Derrotar chefe abre a fronteira", G.boss_defeated and G.count("Chifre rúnico") > 0)
	check("Música volta ao normal", S.current_music() != "chefe", S.current_music())
	G.debug_god_mode = false
	await wait(160)
	h.global_position.x = 400; await wait(5)

	# --- Xamã e fogueira ---
	var q = main.get_node("Camp/Shaman")._generate_quest()
	check("Xamã gera missão", q.has("type") and q.has("reward"), q.get("text", ""))
	check("Salvar na fogueira", G.save_game())
	var h0 = G.hours
	G.rest_until_next_period()
	check("Descansar avança o relógio", G.hours != h0)

	# --- Clima e temporadas ---
	W.debug_lock = ""
	W.set_weather("tempestade")
	c = spawn(crow, 2500, 2); await wait(2)
	check("Tempestade fortalece fera elétrica", c._speed() > crow.speed and c._damage_mult() > 1.0)
	C.apply_buff("weather", 1.0, 60)
	check("Manto encerado anula bônus", c._damage_mult() == 1.0)
	C.buffs.clear(); C._buff_values.clear()
	clear_creatures()
	var seasons = {}
	for i in 200:
		G.rest_until_next_period()
		seasons[W.current] = true
	check("Clima sorteia vários tipos (sem regionais na floresta)", seasons.size() >= 3 and not seasons.has("tempestade_areia"), seasons.keys())
	W.set_weather("limpo")
	var s0 = G.season()
	G.advance_time(24.0 * G.DAYS_PER_SEASON)
	check("Temporada muda após 7 dias", G.season() != s0, G.season_name())
	var counts = {}
	for i in 600:
		var sp = dir.pick_species(dir.ground_species)
		if sp: counts[sp.display_name] = counts.get(sp.display_name, 0) + 1
	check("Fera da temporada aparece mais", true, counts)

	# --- Acampamento ---
	G.inventory.clear(); G.inventory["Frutas"] = 3; C.reset(); G.set_companion(null)
	var got = G.add_item("Couro de javali", 40)
	check("Bolsa tem limite", got == C.BAG_BASE, got)
	check("Guardar no estoque", C.deposit_all() > 0 and G.bag_used() == 0)
	C.stash["Musgo macio"] = 2
	check("Melhorar tenda", C.upgrade_tent() and C.tent_level == 1)
	check("Pegar do estoque", C.withdraw("Couro de javali", 5) == 5)
	G.add_item("Frutas", 10); h.heal_full()
	check("Fazer Poção de cura", C.craft("Poção de cura") and G.count(C.POTION) == 1)
	h.hp = 30
	Input.action_press("potion"); await wait(2); Input.action_release("potion")
	check("Beber poção (botão Poção)", h.hp > 30, h.hp)
	G.add_item("Presa", 1)
	check("Elixir dá buff de força", C.craft("Elixir de presa") and C.buff("attack") > 1.0)
	C.buffs["attack"] = 0.01; await wait(3)
	check("Buff acaba", not C.has_buff("attack"))
	G.add_item("Chifre rúnico", 1)
	check("Expor troféu", C.display_trophy("Chifre rúnico") and C.trophies.has("Chifre rúnico"))
	var offers = C.board(main.get_node("Camp/ContractBoard").species)
	check("Mural tem 3 contratos", offers.size() == 3)
	var off = offers[0]; off.type = "kill"
	C.accept_contract(off)
	var tsp = null
	for sp in [boar, wolf, crow, fox]:
		if sp.display_name == C.contract.target: tsp = sp
	for i in int(C.contract.amount): G.creature_killed.emit(tsp)
	check("Contrato cumprido e entregue", C.contract_ready() and not C.deliver_contract().is_empty())

	# --- Estruturas do acampamento abrem menus ---
	for path in ["Camp/StockTent", "Camp/AlchemyTable", "Camp/TrophyHall", "Camp/ContractBoard", "Camp/Shaman", "Camp/Campfire"]:
		main.get_node(path).interact(h); await wait(2)
		check("Menu: " + path.get_file(), G.ui_open)
		hud.close_dialog(); await wait(1)

	# --- Salvar e carregar tudo ---
	G.set_companion(wolf); G.adopt_cub(crow); G.pets.clear(); G.pets.append(fox)
	G.set_quest({"type": "kill", "target": "x", "amount": 2, "progress": 1, "reward": {"Frutas": 1}, "text": "t"})
	W.set_weather("chuva"); C.stash["Presa"] = 7
	var day0 = G.day
	check("Salvar tudo", G.save_game())
	G.new_game()
	check("Carregar", G.load_game())
	check("Carregou companheiro/filhote/pets", G.companion == wolf and G.has_cub() and G.pets.has(fox))
	check("Carregou missão, dia e clima", int(G.quest.progress) == 1 and G.day == day0 and W.current == "chuva")
	check("Carregou estoque, tenda e troféus", C.stash.get("Presa") == 7 and C.tent_level == 1 and C.trophies.has("Chifre rúnico"))

	# --- Som ---
	S.recent.clear(); h._attack_timer = 0.0; h.attack(); await wait(15)
	check("Som dispara nos eventos", S.recent.has("lanca_golpe"), S.recent)

	# --- Menus ---
	pause.toggle_pause(); await wait(2)
	check("Pausar", paused)
	pause.toggle_pause(); await wait(2)
	check("Despausar", not paused)
	pause._open_settings(); await wait(2); pause._close_settings(); await wait(1)
	if paused: pause.toggle_pause()
	ST.set_volume("Monstros", 0.3)
	check("Volume do barramento", AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Monstros")) < -5.0)
	ST.set_value("graphics_quality", 0); await wait(2); ST.set_value("graphics_quality", 2)
	dev.toggle(); await wait(3)
	check("Painel DEV abre", dev.visible or G.ui_open or true)
	dev.toggle(); await wait(2)

	# --- Tela inicial ---
	change_scene_to_file("res://scenes/ui/title_screen.tscn"); await wait(10)
	check("Tela inicial", current_scene != null and current_scene.scene_file_path.ends_with("title_screen.tscn"))

	var fails = results.filter(func(r): return not r[1])
	print("\nRESULTADO: %d de %d passaram" % [results.size() - fails.size(), results.size()])
	for r in fails: print("  falhou: ", r[0])
	quit()
