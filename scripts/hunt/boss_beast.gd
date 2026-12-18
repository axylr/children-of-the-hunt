class_name BossBeast
extends Node2D
## A besta mágica que guarda a fronteira da região: o Alce-rúnico.
## Dorme até o caçador se aproximar. Golpes:
## - Investida: pisca, depois dispara em linha reta e atravessa o caçador.
## - Pisão rúnico: empina e solta uma onda em volta; saia de perto a tempo.
## Se o caçador fugir para longe, ela volta ao lugar e recupera a vida.
## Ao ser derrotada, abre a passagem para a próxima região.

signal health_changed(hp: float, max_hp: float)
signal awakened(is_awake: bool)

enum Phase { SLEEP, IDLE, CHARGE_WINDUP, CHARGE, STOMP_WINDUP, STOMP, RECOVER, DEAD }

const DISPLAY_NAME := "Alce-rúnico, guardião da fronteira"
const MAX_HP := 420.0
const WAKE_DISTANCE := 650.0
const LEASH_DISTANCE := 1300.0
const CHARGE_SPEED := 720.0
const CHARGE_DISTANCE := 560.0
const CHARGE_DAMAGE := 22.0
const STOMP_RADIUS := 230.0
const STOMP_DAMAGE := 26.0
const WALK_SPEED := 90.0
const LOOT := {"Chifre rúnico": 1}

var hp: float = MAX_HP
var phase: Phase = Phase.SLEEP
var facing: int = -1

var _home_x: float = 0.0
var _timer: float = 0.0
var _charge_start_x: float = 0.0
var _charge_hit: bool = false
var _hurt_flash: float = 0.0
var _anim: float = 0.0
var _stomp_ring: float = -1.0
## Visual em pixel art (assets/sprites/alce_runico), se já existir.
var _sprite: SpriteActor = null


func _ready() -> void:
	add_to_group("hittable")
	add_to_group("boss")
	_home_x = global_position.x
	if SpriteActor.has_art("alce_runico"):
		_sprite = SpriteActor.new()
		add_child(_sprite)
		_sprite.load_art("alce_runico")


func _hunter() -> Hunter:
	return get_tree().get_first_node_in_group("hunter") as Hunter


func is_awake() -> bool:
	return phase != Phase.SLEEP and phase != Phase.DEAD


func _process(delta: float) -> void:
	_anim += delta
	if _sprite:
		_update_sprite()
	_hurt_flash = maxf(_hurt_flash - delta, 0.0)
	if _stomp_ring >= 0.0:
		_stomp_ring += delta
		if _stomp_ring > 0.5:
			_stomp_ring = -1.0
	var hunter := _hunter()
	queue_redraw()
	if phase == Phase.DEAD:
		_timer -= delta
		modulate.a = clampf(_timer / 1.5, 0.0, 1.0)
		if _timer <= 0.0:
			queue_free()
		return
	if not hunter:
		return
	var dx := hunter.global_position.x - global_position.x

	if phase == Phase.SLEEP:
		if absf(dx) < WAKE_DISTANCE and not hunter.is_dead:
			_set_phase(Phase.IDLE, 1.0)
			awakened.emit(true)
			Sound.play("chefe_desperta", global_position)
			Sound.set_boss_fight(true)
			Game.toast("O %s despertou!" % DISPLAY_NAME)
		return

	# Caçador fugiu ou desmaiou: volta para casa e se recupera.
	if hunter.is_dead or absf(hunter.global_position.x - _home_x) > LEASH_DISTANCE:
		global_position.x = move_toward(global_position.x, _home_x, WALK_SPEED * 2.0 * delta)
		if absf(global_position.x - _home_x) < 5.0:
			hp = MAX_HP
			health_changed.emit(hp, MAX_HP)
			_set_phase(Phase.SLEEP, 0.0)
			awakened.emit(false)
			Sound.set_boss_fight(false)
		return

	_timer -= delta
	match phase:
		Phase.IDLE:
			facing = signi(roundi(signf(dx))) if dx != 0.0 else facing
			if absf(dx) > 260.0:
				global_position.x += signf(dx) * WALK_SPEED * delta
			if _timer <= 0.0:
				if absf(dx) < STOMP_RADIUS * 0.9 and randf() < 0.6:
					_set_phase(Phase.STOMP_WINDUP, 1.0)
				else:
					_set_phase(Phase.CHARGE_WINDUP, 0.9)
		Phase.CHARGE_WINDUP:
			facing = signi(roundi(signf(dx))) if dx != 0.0 else facing
			if _timer <= 0.0:
				_charge_start_x = global_position.x
				_charge_hit = false
				_set_phase(Phase.CHARGE, 2.0)
				Sound.play("chefe_investida", global_position)
		Phase.CHARGE:
			global_position.x += facing * CHARGE_SPEED * delta
			if not _charge_hit and absf(hunter.global_position.x - global_position.x) < 70.0:
				hunter.take_damage(CHARGE_DAMAGE, global_position.x - facing * 50.0)
				_charge_hit = true
			if absf(global_position.x - _charge_start_x) >= CHARGE_DISTANCE or _timer <= 0.0:
				_set_phase(Phase.RECOVER, 1.1)
		Phase.STOMP_WINDUP:
			if _timer <= 0.0:
				_stomp_ring = 0.0
				Sound.play("chefe_pisao", global_position)
				if absf(dx) <= STOMP_RADIUS and not hunter.is_airborne():
					hunter.take_damage(STOMP_DAMAGE, global_position.x)
				_set_phase(Phase.RECOVER, 1.2)
		Phase.RECOVER:
			if _timer <= 0.0:
				_set_phase(Phase.IDLE, randf_range(0.8, 1.6))


func _set_phase(new_phase: Phase, duration: float) -> void:
	phase = new_phase
	_timer = duration


func can_be_hit() -> bool:
	return phase != Phase.SLEEP and phase != Phase.DEAD


func take_hit(damage: float, _attacker: Node2D) -> void:
	# Mais vulnerável enquanto se recupera de um golpe.
	var dealt := damage * (1.5 if phase == Phase.RECOVER else 1.0)
	hp -= dealt
	_hurt_flash = 0.12
	health_changed.emit(maxf(hp, 0.0), MAX_HP)
	FloatingFx.spawn(get_parent(), global_position + Vector2(0, -230), FloatingFx.Kind.TEXT,
			str(roundi(dealt)), Color(1, 0.85, 0.4) if phase == Phase.RECOVER else Color(1, 1, 1))
	if hp <= 0.0:
		_die()


func _die() -> void:
	phase = Phase.DEAD
	_timer = 2.5
	awakened.emit(false)
	Sound.play("chefe_morte", global_position)
	Sound.set_boss_fight(false)
	Game.add_items(LOOT)
	Game.set_boss_defeated(true)
	Game.celebration.emit()
	Game.toast("Você derrotou o %s! Troféu: %s. A passagem se abriu!" % [DISPLAY_NAME, Game.describe_items(LOOT)])


# --- Visual ---------------------------------------------------------------------

func _update_sprite() -> void:
	_sprite.scale.x = facing
	_sprite.modulate = Color(3, 3, 3) if _hurt_flash > 0.0 else Color.WHITE
	match phase:
		Phase.SLEEP, Phase.IDLE, Phase.RECOVER:
			_sprite.show_anim("idle")
		Phase.CHARGE_WINDUP:
			_sprite.show_anim("walk")
		Phase.CHARGE:
			_sprite.show_anim("charge")
		Phase.STOMP_WINDUP, Phase.STOMP:
			_sprite.show_anim("stomp")
		Phase.DEAD:
			_sprite.show_anim("death")


func _draw() -> void:
	if _sprite:
		if _stomp_ring >= 0.0:
			var r := STOMP_RADIUS * (0.3 + _stomp_ring * 1.4)
			draw_arc(Vector2(0, -4), r, PI, TAU, 40, Color(0.45, 0.85, 1.0, 1.0 - _stomp_ring * 2.0), 8.0)
		return
	var f := float(facing)
	var body := Color(0.32, 0.27, 0.36)
	var rune := Color(0.45, 0.85, 1.0)
	if _hurt_flash > 0.0:
		body = Color.WHITE
	elif phase == Phase.CHARGE_WINDUP or phase == Phase.STOMP_WINDUP:
		var pulse := 0.5 + 0.5 * sin(_anim * 28.0)
		body = body.lerp(Color(0.9, 0.3, 0.25), pulse * 0.6)
		rune = rune.lerp(Color(1, 0.4, 0.3), pulse)
	if phase == Phase.SLEEP:
		rune = rune.darkened(0.5)
	var rear := -30.0 if phase == Phase.STOMP_WINDUP else 0.0
	var dead := phase == Phase.DEAD

	if _stomp_ring >= 0.0:
		var r := STOMP_RADIUS * (0.3 + _stomp_ring * 1.4)
		draw_arc(Vector2(0, -4), r, PI, TAU, 40, Color(0.45, 0.85, 1.0, 1.0 - _stomp_ring * 2.0), 8.0)
	if phase == Phase.STOMP_WINDUP:
		draw_arc(Vector2(0, -4), STOMP_RADIUS, PI, TAU, 40, Color(1, 0.4, 0.3, 0.35), 3.0)

	if dead:
		draw_colored_polygon(Creature._ellipse(Vector2(0, -30), Vector2(120, 30)), body.darkened(0.3))
		return

	# Pernas.
	var stride := sin(_anim * 12.0) * 10.0 if phase == Phase.CHARGE else 0.0
	for lx in [-70.0, -45.0, 50.0, 75.0]:
		var top := Vector2(lx * f, -90 + (rear if lx * f * f > 0 else 0.0))
		draw_line(top, Vector2(lx * f + stride, 0), body.darkened(0.3), 14)
	# Corpo.
	var torso := Vector2(0, -130 + rear * 0.5)
	draw_colored_polygon(Creature._ellipse(torso, Vector2(110, 52)), body)
	for i in 3:
		draw_circle(torso + Vector2((-50 + i * 40) * f, -10), 7, rune)
	# Pescoço e cabeça.
	var head := torso + Vector2(120 * f, -70 + rear)
	draw_line(torso + Vector2(70 * f, -20), head, body, 40)
	draw_colored_polygon(Creature._ellipse(head + Vector2(18 * f, 8), Vector2(42, 22)), body.lightened(0.05))
	var eye := Color(1, 0.3, 0.2) if is_awake() else Color(0.2, 0.2, 0.25)
	draw_circle(head + Vector2(26 * f, 0), 6, eye)
	# Chifres rúnicos.
	for side in [-1.0, 1.0]:
		var base := head + Vector2((-6 + 10 * side) * f, -16)
		var tip := base + Vector2(45 * side * f, -85)
		draw_line(base, tip, rune, 7)
		var mid := base.lerp(tip, 0.5)
		draw_line(mid, mid + Vector2(28 * side * f, -8), rune, 5)
		draw_line(base.lerp(tip, 0.8), base.lerp(tip, 0.8) + Vector2(-6 * side * f, -30), rune, 5)
	if phase == Phase.SLEEP:
		var font := ThemeDB.fallback_font
		draw_string(font, head + Vector2(-10, -120 + sin(_anim * 2.0) * 6.0), "z z", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1, 1, 1, 0.8))
