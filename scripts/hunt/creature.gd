class_name Creature
extends Node2D
## Uma criatura revelada no cenário. Anda só no eixo X (linha contínua);
## as voadoras têm uma altura extra para pairar e dar rasantes.
##
## Estados:
## - REVEAL: acabou de aparecer; mostra "!" (agressiva) ou "?" (passiva).
## - AGGRESSIVE: persegue e ataca o caçador.
## - PASSIVE: vaga por perto; aceita comida (domesticação). Se atacada,
##   revida ou foge, conforme a ficha da espécie.
## - FLEEING: corre para um novo esconderijo deixando rastros.
## - TAMED / DEAD: entrega o espólio e some.

enum State { REVEAL, AGGRESSIVE, PASSIVE, FLEEING, TAMED, DEAD }

signal state_changed(state: State)

const HOVER_HEIGHT := 230.0
const FLEE_HEIGHT := 320.0
const CLUE_SPACING := 320.0
const HITTABLE_HEIGHT := 130.0

var species: CreatureSpecies
## Fera fora do seu período (dia/noite): dá espólio raro.
var is_anomaly: bool = false
## Filhote: não pode ser caçado; pode ser adotado (vira pet em 7 dias).
var is_cub: bool = false
var hp: float = 1.0
var state: State = State.REVEAL
var tame_progress: int = 0
var facing: int = 1
## Altura acima do chão (só voadoras).
var height: float = 0.0

var _next_state: State = State.PASSIVE
var _timer: float = 0.0
var _attack_cooldown: float = 0.0
var _windup: float = -1.0
var _diving: bool = false
var _dive_hit_done: bool = false
var _hurt_flash: float = 0.0
var _home_x: float = 0.0
var _wander_target: float = 0.0
var _wander_pause: float = 0.0
var _flee_target: float = 0.0
var _last_clue_x: float = 0.0
var _anim: float = 0.0
## Visual em pixel art (null enquanto a espécie não tem arte).
var _sprite: SpriteActor = null
var _sprite_checked: bool = false
var _last_x: float = 0.0


## temperament: State.AGGRESSIVE ou State.PASSIVE (resultado da roleta).
func setup(creature_species: CreatureSpecies, temperament: State, start_height: float = 0.0, current_hp: float = -1.0, cub: bool = false) -> void:
	species = creature_species
	is_cub = cub
	if is_cub:
		temperament = State.PASSIVE
	hp = species.max_hp if current_hp <= 0.0 else current_hp
	_next_state = temperament
	height = start_height
	is_anomaly = species.is_off_period(Game.period())
	_set_state(State.REVEAL)


## Falso para companheiros/montarias que reaproveitam o desenho da criatura.
var register_groups: bool = true


func _ready() -> void:
	if register_groups:
		add_to_group("creatures")
		add_to_group("hittable")
		add_to_group("interactable")
	_home_x = global_position.x
	_wander_target = _home_x


func _hunter() -> Hunter:
	return get_tree().get_first_node_in_group("hunter") as Hunter


func _director() -> HuntDirector:
	return get_tree().get_first_node_in_group("hunt_director") as HuntDirector


func _set_state(new_state: State) -> void:
	state = new_state
	_timer = 0.0
	_windup = -1.0
	_diving = false
	match state:
		State.REVEAL:
			_timer = 0.7
			_sound("fera_alerta" if _next_state == State.AGGRESSIVE else "fera_curiosa")
		State.FLEEING:
			_sound("fera_foge")
			_flee_target = _director().pick_flee_target(self)
			_last_clue_x = global_position.x
			Game.toast("%s fugiu! Procure os rastros." % species.display_name)
		State.TAMED, State.DEAD:
			_timer = 1.6
		State.PASSIVE:
			_home_x = global_position.x
	state_changed.emit(state)
	queue_redraw()


func _process(delta: float) -> void:
	_anim += delta
	_hurt_flash = maxf(_hurt_flash - delta, 0.0)
	_attack_cooldown = maxf(_attack_cooldown - delta, 0.0)
	var hunter := _hunter()

	match state:
		State.REVEAL:
			_timer -= delta
			if hunter:
				_face_toward(hunter.global_position.x)
			if _timer <= 0.0:
				_set_state(_next_state)
		State.AGGRESSIVE:
			_process_aggressive(delta, hunter)
		State.PASSIVE:
			_process_passive(delta)
		State.FLEEING:
			_process_fleeing(delta)
		State.TAMED, State.DEAD:
			_timer -= delta
			if state == State.TAMED:
				global_position.x += facing * _speed() * 0.4 * delta
			modulate.a = clampf(_timer / 0.6, 0.0, 1.0)
			if _timer <= 0.0:
				queue_free()
	_update_sprite(delta)
	queue_redraw()


func _process_aggressive(delta: float, hunter: Hunter) -> void:
	if not hunter or hunter.is_dead:
		_set_state(State.PASSIVE)
		return
	var dx := hunter.global_position.x - global_position.x

	if species.flies:
		_process_flying_attack(delta, hunter, dx)
		return

	if _windup >= 0.0:
		_windup -= delta
		if _windup < 0.0:
			if absf(dx) <= species.attack_range + 25.0:
				_hit_hunter(hunter)
			_attack_cooldown = species.attack_cooldown
		return

	_face_toward(hunter.global_position.x)
	if absf(dx) > species.attack_range * 0.8:
		global_position.x += signf(dx) * _speed() * delta
	elif _attack_cooldown <= 0.0:
		_windup = species.attack_windup
		_sound("fera_ataque")


func _process_flying_attack(delta: float, hunter: Hunter, dx: float) -> void:
	_face_toward(hunter.global_position.x)
	if _diving:
		# Rasante: desce rápido, acerta uma vez, e sobe de novo.
		height = move_toward(height, 20.0, 600.0 * delta)
		global_position.x += facing * _speed() * 0.5 * delta
		if not _dive_hit_done and height < 60.0 and absf(dx) <= species.attack_range:
			_hit_hunter(hunter)
			_dive_hit_done = true
		if height <= 20.0:
			_diving = false
			_attack_cooldown = species.attack_cooldown
		return

	height = move_toward(height, HOVER_HEIGHT, 300.0 * delta)
	if _windup >= 0.0:
		_windup -= delta
		if _windup < 0.0:
			_diving = true
			_dive_hit_done = false
		return
	# Paira um pouco atrás do caçador e mergulha quando pode.
	var desired := hunter.global_position.x - signf(dx) * 30.0
	global_position.x = move_toward(global_position.x, desired, _speed() * delta)
	if absf(dx) < 80.0 and _attack_cooldown <= 0.0 and height >= HOVER_HEIGHT - 10.0:
		_windup = species.attack_windup
		_sound("fera_ataque")


## Golpe no caçador; um filhote colado nele também se machuca.
func _hit_hunter(hunter: Hunter) -> void:
	if not species.flies and hunter.is_airborne():
		return
	hunter.take_damage(species.damage * _damage_mult(), global_position.x)
	for cub_node in get_tree().get_nodes_in_group("cubs"):
		if absf(cub_node.global_position.x - global_position.x) <= species.attack_range + 40.0:
			cub_node.take_damage(species.damage * 0.6)


func _process_passive(delta: float) -> void:
	height = move_toward(height, 0.0, 250.0 * delta)
	if height > 0.0:
		return
	if _wander_pause > 0.0:
		_wander_pause -= delta
		return
	var dx := _wander_target - global_position.x
	if absf(dx) < 4.0:
		_wander_pause = randf_range(1.0, 3.0)
		_wander_target = _home_x + randf_range(-140.0, 140.0)
		return
	_face_toward(_wander_target)
	global_position.x += signf(dx) * _speed() * 0.3 * delta


func _process_fleeing(delta: float) -> void:
	if species.flies:
		height = move_toward(height, FLEE_HEIGHT, 250.0 * delta)
	var dx := _flee_target - global_position.x
	_face_toward(_flee_target)
	global_position.x += signf(dx) * _speed() * 1.6 * delta
	if absf(global_position.x - _last_clue_x) >= CLUE_SPACING:
		_last_clue_x = global_position.x
		_director().drop_clue(self, global_position.x, facing)
	if absf(dx) < 10.0:
		_director().hide_creature(self)
		queue_free()


func _face_toward(x: float) -> void:
	var d := signi(roundi(signf(x - global_position.x)))
	if d != 0:
		facing = d


# --- Golpes do caçador -----------------------------------------------------

func can_be_hit() -> bool:
	if is_cub:
		return false
	if state == State.TAMED or state == State.DEAD or state == State.REVEAL:
		return false
	return height < HITTABLE_HEIGHT


func take_hit(damage: float, attacker: Node2D) -> void:
	hp -= damage
	_hurt_flash = 0.15
	_sound("fera_dano")
	global_position.x += signf(global_position.x - attacker.global_position.x) * 18.0
	FloatingFx.spawn(get_parent(), global_position + Vector2(0, -height - 70), FloatingFx.Kind.TEXT,
			str(roundi(damage)), Color(1, 0.9, 0.5))
	if hp <= 0.0:
		_die()
		return
	match state:
		State.PASSIVE:
			# Passiva só luta se for atacada primeiro, e às vezes foge.
			_set_state(State.AGGRESSIVE if randf() < species.fight_back_chance else State.FLEEING)
		State.AGGRESSIVE:
			if hp < species.max_hp * 0.35 and randf() < species.flee_chance:
				_set_state(State.FLEEING)


func _die() -> void:
	_set_state(State.DEAD)
	_sound("fera_morte")
	var loot := _loot(species.hunt_loot)
	Game.add_items(loot)
	Game.toast("Você abateu %s! Espólio: %s" % [species.display_name, Game.describe_items(loot)])
	Game.creature_killed.emit(species)


## Junta o espólio raro quando a fera está fora do seu período.
func _loot(base: Dictionary) -> Dictionary:
	var loot := base.duplicate()
	if is_anomaly:
		for item in species.anomaly_loot:
			loot[item] = loot.get(item, 0) + species.anomaly_loot[item]
	return loot


# --- Domesticação ----------------------------------------------------------

func can_interact(_hunter_node: Hunter) -> bool:
	return state == State.PASSIVE and height < 10.0


func interact_prompt() -> String:
	if is_cub:
		return "Adotar filhote de %s" % species.display_name
	if species.tame_method == "affection":
		return "Fazer carinho (%d/%d)" % [tame_progress, species.food_to_tame]
	return "Oferecer %s (%d/%d)" % [species.tame_item, tame_progress, species.food_to_tame]


func interact(hunter_node: Hunter) -> void:
	if is_cub:
		if Game.has_cub():
			Game.toast("Você já está cuidando de um filhote.")
			return
		Game.adopt_cub(species)
		Game.toast("Você adotou um filhote de %s! Alimente-o com %s uma vez por período e proteja-o por %d dias." % [
				species.display_name, species.cub_food, Game.CUB_DAYS_TO_PET])
		queue_free()
		return
	if species.tame_method == "food" and not Game.remove_item(species.tame_item):
		Game.toast("Você precisa de %s para domar %s." % [species.tame_item, species.display_name])
		return
	tame_progress += 1
	_face_toward(hunter_node.global_position.x)
	_wander_pause = 2.0
	for i in tame_progress:
		FloatingFx.spawn(get_parent(), global_position + Vector2(randf_range(-30, 30), -60 - i * 10),
				FloatingFx.Kind.HEART)
	if tame_progress >= species.food_to_tame:
		_set_state(State.TAMED)
		_sound("fera_doma")
		var loot := _loot(species.tame_loot)
		Game.add_items(loot)
		Game.toast("%s confia em você! Presente: %s. Agora ele é seu companheiro (%s)." % [
				species.display_name, Game.describe_items(loot), species.role_name()])
		Game.creature_tamed.emit(species)
		Game.set_companion(species)


func interact_position() -> Vector2:
	return global_position


## Velocidade com o bônus de clima do elemento (Weather).
func _speed() -> float:
	return species.speed * Weather.speed_mult(species.element)


## Bônus de clima no dano; o Manto encerado da caçadora anula.
func _damage_mult() -> float:
	return 1.0 if Camp.has_buff("weather") else Weather.damage_mult(species.element)


func _sound(event: String) -> void:
	if register_groups and species:
		Sound.play(event, global_position + Vector2(0, -height), species.art_id())


# --- Visual ----------------------------------------------------------------

## Cria o SpriteActor na primeira vez, se a espécie tiver arte, e escolhe a
## animação pelo estado. Subclasses (companheiros) chamam isto também.
func _update_sprite(delta: float) -> void:
	if not _sprite_checked and species:
		_sprite_checked = true
		_last_x = global_position.x
		if SpriteActor.has_art(species.art_id()):
			_sprite = SpriteActor.new()
			add_child(_sprite)
			if not _sprite.load_art(species.art_id()):
				_sprite.queue_free()
				_sprite = null
	if _sprite == null:
		return
	var s := 0.55 if is_cub else 1.0
	_sprite.position = Vector2(0, -height)
	_sprite.scale = Vector2(facing * s, s)
	_sprite.modulate = Color(3, 3, 3) if _hurt_flash > 0.0 else Color.WHITE
	var speed := absf(global_position.x - _last_x) / maxf(delta, 0.0001)
	_last_x = global_position.x
	_sprite.show_anim(_pick_animation(speed))


func _pick_animation(speed: float) -> String:
	if state == State.DEAD:
		return "death"
	if _hurt_flash > 0.0 or _sprite.is_one_shot_running("hurt"):
		return "hurt"
	if _diving:
		return "dive"
	if _windup >= 0.0 or _sprite.is_one_shot_running("attack"):
		return "attack"
	if species.flies and height > 5.0:
		return "fly"
	if speed > species.speed * 0.9:
		return "run"
	if speed > 5.0:
		return "walk"
	return "idle"


func _draw() -> void:
	if _sprite != null:
		var k := 0.55 if is_cub else 1.0
		var cell_h := _sprite.sprite_frames.get_frame_texture(_sprite.animation, 0).get_size().y
		if is_anomaly and state != State.DEAD and state != State.TAMED:
			draw_circle(Vector2(0, -height - cell_h * 0.4 * k), cell_h * 0.5 * k,
					Color(1, 0.9, 0.4, 0.12 + 0.06 * sin(_anim * 4.0)))
		_draw_overlay(Vector2(0, -height), k, -(cell_h - SpriteActor.FOOT_PAD) * k + 6.0)
		return
	var s := species.size * (0.55 if is_cub else 1.0)
	var base := species.color
	if _hurt_flash > 0.0:
		base = Color.WHITE
	elif _windup >= 0.0:
		base = base.lerp(Color(1, 0.3, 0.2), 0.5 + 0.5 * sin(_anim * 30.0))
	var origin := Vector2(0, -height)

	if is_anomaly and state != State.DEAD and state != State.TAMED:
		# Brilho de anomalia: fera fora do seu período.
		draw_circle(origin + Vector2(0, -34 * s), 58 * s, Color(1, 0.9, 0.4, 0.12 + 0.06 * sin(_anim * 4.0)))
	if species.shape == "bird":
		_draw_bird(origin, s, base)
	elif species.shape == "wolf":
		_draw_wolf(origin, s, base)
	else:
		_draw_boar(origin, s, base)
	_draw_overlay(origin, s)


## Ícones de estado, contador de doma e barra de vida (com ou sem arte).
func _draw_overlay(origin: Vector2, s: float, top_y: float = NAN) -> void:
	var top := origin + Vector2(0, -80 * s if is_nan(top_y) else top_y)
	if state == State.REVEAL:
		var icon := "!" if _next_state == State.AGGRESSIVE else "?"
		var icon_color := Color(1, 0.35, 0.3) if _next_state == State.AGGRESSIVE else Color(0.6, 0.9, 1)
		_draw_label(top + Vector2(0, -10), icon, icon_color, 40)
	elif state == State.AGGRESSIVE:
		_draw_label(top, "!", Color(1, 0.35, 0.3), 26)
	elif is_cub and state == State.PASSIVE:
		_draw_label(top + Vector2(0, 30), "filhote", Color(1, 0.85, 0.6), 16)
	elif state == State.PASSIVE and tame_progress > 0:
		_draw_label(top, "%d/%d" % [tame_progress, species.food_to_tame], Color(1, 0.6, 0.7), 18)

	if hp < species.max_hp and state != State.DEAD and state != State.TAMED:
		var w := 60.0
		var bar_pos := top + Vector2(-w / 2, 8)
		draw_rect(Rect2(bar_pos, Vector2(w, 6)), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(bar_pos, Vector2(w * hp / species.max_hp, 6)), Color(0.9, 0.25, 0.2))


func _draw_boar(o: Vector2, s: float, c: Color) -> void:
	var f := float(facing)
	var dead := state == State.DEAD
	var leg_swing := sin(_anim * 14.0) * 4.0 if state in [State.AGGRESSIVE, State.FLEEING] else 0.0
	if dead:
		draw_colored_polygon(_ellipse(o + Vector2(0, -16 * s), Vector2(44, 16) * s), c.darkened(0.2))
		return
	for lx in [-24.0, -10.0, 12.0, 26.0]:
		var swing := leg_swing if int(lx) % 2 == 0 else -leg_swing
		draw_line(o + Vector2(lx * f, -18 * s), o + Vector2(lx * f + swing, 0), c.darkened(0.35), 6 * s)
	draw_colored_polygon(_ellipse(o + Vector2(0, -34 * s), Vector2(42, 22) * s), c)
	# Musgo nas costas.
	draw_colored_polygon(_ellipse(o + Vector2(-6 * f, -52 * s), Vector2(26, 8) * s), Color(0.35, 0.55, 0.25))
	var head := o + Vector2(40 * f, -34 * s) * Vector2(1, 1)
	draw_colored_polygon(_ellipse(head, Vector2(18, 15) * s), c.darkened(0.1))
	draw_colored_polygon(PackedVector2Array([head + Vector2(12 * f, 2), head + Vector2(24 * f, -10), head + Vector2(16 * f, 8)]),
			Color(0.95, 0.92, 0.8))
	var eye_color := Color(1, 0.2, 0.15) if state == State.AGGRESSIVE else Color(0.1, 0.08, 0.05)
	draw_circle(head + Vector2(6 * f, -6 * s), 3 * s, eye_color)


func _draw_wolf(o: Vector2, s: float, c: Color) -> void:
	var f := float(facing)
	if state == State.DEAD:
		draw_colored_polygon(_ellipse(o + Vector2(0, -12 * s), Vector2(40, 12) * s), c.darkened(0.2))
		return
	var leg_swing := sin(_anim * 16.0) * 5.0 if state in [State.AGGRESSIVE, State.FLEEING] else 0.0
	for lx in [-22.0, -10.0, 14.0, 26.0]:
		var swing := leg_swing if int(lx) % 2 == 0 else -leg_swing
		draw_line(o + Vector2(lx * f * s, -24 * s), o + Vector2((lx * f + swing) * s, 0), c.darkened(0.3), 5 * s)
	# Cauda.
	draw_colored_polygon(PackedVector2Array([o + Vector2(-30 * f, -40) * s, o + Vector2(-62 * f, -52) * s, o + Vector2(-34 * f, -30) * s]), c.lightened(0.1))
	draw_colored_polygon(_ellipse(o + Vector2(0, -36 * s), Vector2(36, 15) * s), c)
	var head := o + Vector2(38 * f, -46) * s
	draw_colored_polygon(_ellipse(head, Vector2(14, 11) * s), c)
	draw_colored_polygon(PackedVector2Array([head + Vector2(8 * f, -2) * s, head + Vector2(26 * f, 4) * s, head + Vector2(8 * f, 8) * s]), c.darkened(0.1))
	draw_colored_polygon(PackedVector2Array([head + Vector2(-8 * f, -6) * s, head + Vector2(-4 * f, -22) * s, head + Vector2(2 * f, -8) * s]), c.darkened(0.15))
	var eye_color := Color(1, 0.2, 0.15) if state == State.AGGRESSIVE else Color(0.95, 0.9, 0.5)
	draw_circle(head + Vector2(4 * f, -3) * s, 2.5 * s, eye_color)


func _draw_bird(o: Vector2, s: float, c: Color) -> void:
	var f := float(facing)
	if state == State.DEAD:
		draw_colored_polygon(_ellipse(o + Vector2(0, -8), Vector2(24, 8) * s), c)
		return
	var flap := sin(_anim * (18.0 if height > 5.0 else 3.0)) * (22.0 if height > 5.0 else 4.0)
	var body := o + Vector2(0, -30 * s)
	draw_colored_polygon(PackedVector2Array([body + Vector2(-6 * f, -4), body + Vector2(-34 * f, -18 - flap), body + Vector2(10 * f, -2)]), c.lightened(0.1))
	draw_colored_polygon(_ellipse(body, Vector2(24, 12) * s), c)
	draw_colored_polygon(PackedVector2Array([body + Vector2(-20 * f, -2), body + Vector2(-38 * f, -8), body + Vector2(-36 * f, 6)]), c.darkened(0.2))
	var head := body + Vector2(22 * f, -8 * s)
	draw_circle(head, 10 * s, c)
	draw_colored_polygon(PackedVector2Array([head + Vector2(8 * f, -3), head + Vector2(22 * f, 2), head + Vector2(8 * f, 4)]), Color(0.9, 0.75, 0.3))
	var eye_color := Color(1, 0.25, 0.2) if state == State.AGGRESSIVE else Color(0.95, 0.95, 0.6)
	draw_circle(head + Vector2(3 * f, -3), 2.5 * s, eye_color)
	if height <= 5.0:
		draw_line(body + Vector2(-4, 10), o + Vector2(-4, 0), Color(0.9, 0.75, 0.3), 2)
		draw_line(body + Vector2(4, 10), o + Vector2(4, 0), Color(0.9, 0.75, 0.3), 2)


func _draw_label(at: Vector2, text: String, color: Color, font_size: int) -> void:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string_outline(font, at + Vector2(-w / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color.BLACK)
	draw_string(font, at + Vector2(-w / 2, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


static func _ellipse(center: Vector2, radius: Vector2, points: int = 20) -> PackedVector2Array:
	var arr := PackedVector2Array()
	for i in points:
		var a := TAU * i / points
		arr.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	return arr
