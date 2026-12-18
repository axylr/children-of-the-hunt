class_name Hunter
extends CharacterBody2D
## A caçadora. Anda para os lados numa linha contínua horizontal (com pulo
## curto e esquiva). Ataca com a lança à frente e interage com o que estiver
## mais perto (moitas, criaturas, rastros). O visual é pixel art animada
## (SpriteActor em $Body/Sprite); _update_animation escolhe a animação.

signal facing_changed(direction: int)
signal health_changed(hp: float, max_hp: float)
signal interact_target_changed(target: Node)
signal died

@export var walk_speed: float = 180.0
@export var run_speed: float = 320.0
@export var acceleration: float = 1400.0
@export var friction: float = 1800.0

@export_group("Combate")
## Vida base; talismãs somam a isso (veja Game.max_hp_bonus).
@export var base_max_hp: float = 100.0
@export var attack_damage: float = 20.0
@export var attack_reach: float = 120.0
@export var attack_cooldown: float = 0.45
@export var invulnerable_time: float = 0.8
@export var knockback: float = 380.0
@export_group("Pulo")
## Velocidade inicial do pulo (altura ~ v² / 2g).
@export var jump_speed: float = 560.0

@export_group("Esquiva")
## Velocidade do impulso da esquiva.
@export var dodge_speed: float = 620.0
## Duração do impulso.
@export var dodge_time: float = 0.25
## Janela de imunidade (começa junto com a esquiva).
@export var dodge_invulnerable_time: float = 0.4
@export var dodge_cooldown: float = 0.8

@export_group("Interação")
## Distância (no eixo X) para interagir com algo.
@export var interact_range: float = 90.0
## Cura por segundo dentro do acampamento.
@export var camp_heal_rate: float = 10.0

## 1 = olhando para a direita, -1 = para a esquerda.
var facing: int = 1
var max_hp: float = 100.0
var hp: float = 100.0
var is_dead: bool = false
## Montado na montaria: o controle fica com ela até chegar ao acampamento.
var riding: bool = false
var interact_target: Node = null
## Posição de volta quando desmaia (definida pela cena principal).
var respawn_x: float = 400.0
## Até onde vai o acampamento (cura).
var camp_end_x: float = 600.0

@onready var body: Node2D = $Body
@onready var sprite = $Body/Sprite

var _gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")
var _attack_timer: float = 0.0
var _invulnerable: float = 0.0
var _knockback_velocity: float = 0.0
var _respawn_timer: float = 0.0
var _dodge_timer: float = 0.0
var _dodge_cooldown_timer: float = 0.0
var _dodge_direction: int = 1
## Tempo mostrando a animação de dano.
var _hurt_timer: float = 0.0
## Golpe da lança agendado para o quadro da estocada (< 0 = nenhum).
var _pending_hit: float = -1.0
var _was_on_floor: bool = true

@export_group("Ataque")
## Atraso do golpe: o dano sai no quadro em que a lança estica.
@export var attack_hit_delay: float = 0.15


func _ready() -> void:
	add_to_group("hunter")
	sprite.frame_changed.connect(_on_sprite_frame)
	Game.celebration.connect(func() -> void: play_action("celebrate"))
	Game.creature_tamed.connect(func(_sp: CreatureSpecies) -> void: play_action("celebrate"))
	max_hp = base_max_hp + Game.max_hp_bonus()
	hp = max_hp
	Game.inventory_changed.connect(_refresh_max_hp)
	health_changed.emit.call_deferred(hp, max_hp)


func _physics_process(delta: float) -> void:
	if is_dead:
		_process_dead(delta)
		return
	if riding:
		_set_interact_target(null)
		sprite.show_anim("ride")
		return

	_attack_timer = maxf(_attack_timer - delta, 0.0)
	_invulnerable = maxf(_invulnerable - delta, 0.0)
	body.modulate.a = 0.4 if _invulnerable > 0.0 and int(_invulnerable * 20.0) % 2 == 0 else 1.0
	_hurt_timer = maxf(_hurt_timer - delta, 0.0)
	if _pending_hit >= 0.0:
		_pending_hit -= delta
		if _pending_hit < 0.0:
			_strike()

	var direction := 0.0 if Game.ui_open else Input.get_axis("move_left", "move_right")
	var target_speed := (run_speed if Input.is_action_pressed("run") else walk_speed) * Camp.buff("speed")
	_dodge_cooldown_timer = maxf(_dodge_cooldown_timer - delta, 0.0)
	if not Game.ui_open and Input.is_action_just_pressed("dodge"):
		dodge(direction)
	if _dodge_timer > 0.0:
		_dodge_timer -= delta
		velocity.x = _dodge_direction * dodge_speed
	elif not is_zero_approx(direction):
		velocity.x = move_toward(velocity.x, direction * target_speed, acceleration * delta)
		_set_facing(signi(roundi(signf(direction))))
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
	velocity.x += _knockback_velocity
	_knockback_velocity = move_toward(_knockback_velocity, 0.0, 2000.0 * delta)

	if not is_on_floor():
		velocity.y += _gravity * delta
	else:
		velocity.y = 0.0
		if not Game.ui_open and Input.is_action_just_pressed("jump"):
			velocity.y = -jump_speed
			Sound.play("pulo", global_position)
	move_and_slide()
	if is_on_floor() and not _was_on_floor:
		Sound.play("aterrissar", global_position)
	_was_on_floor = is_on_floor()
	velocity.x -= _knockback_velocity

	if global_position.x < camp_end_x and hp < max_hp:
		_set_hp(minf(hp + camp_heal_rate * delta, max_hp))

	_update_interact_target()
	_update_animation()
	if Game.ui_open:
		return
	if Input.is_action_just_pressed("attack"):
		attack()
	if Input.is_action_just_pressed("potion"):
		drink_potion()
	if Input.is_action_just_pressed("interact") and interact_target:
		play_action("interact")
		interact_target.interact(self)
		_update_interact_target()


## Esquiva: impulso rápido (na direção apertada, ou para onde olha) com
## uma janela de imunidade a dano.
func dodge(direction: float = 0.0) -> void:
	if _dodge_cooldown_timer > 0.0 or _dodge_timer > 0.0:
		return
	_dodge_direction = signi(roundi(signf(direction))) if not is_zero_approx(direction) else facing
	_set_facing(_dodge_direction)
	sprite.show_anim("dodge", true)
	Sound.play("esquiva", global_position)
	_dodge_timer = dodge_time
	_dodge_cooldown_timer = dodge_cooldown
	_invulnerable = maxf(_invulnerable, dodge_invulnerable_time)
	_knockback_velocity = 0.0


## No ar (pulando): golpes rasteiros de feras terrestres não acertam.
func is_airborne() -> bool:
	return global_position.y < -40.0


func is_dodging() -> bool:
	return _dodge_timer > 0.0


func attack() -> void:
	if _attack_timer > 0.0:
		return
	_attack_timer = attack_cooldown
	sprite.show_anim("attack", true)
	_pending_hit = attack_hit_delay


## O golpe de fato (no quadro da estocada).
func _strike() -> void:
	Sound.play("lanca_golpe", global_position)
	var hit_any := false
	for target in get_tree().get_nodes_in_group("hittable"):
		if not target.can_be_hit():
			continue
		var dx: float = (target.global_position.x - global_position.x) * facing
		if dx >= -20.0 and dx <= attack_reach:
			target.take_hit(attack_damage * Camp.buff("attack"), self)
			hit_any = true
	if hit_any:
		Sound.play("lanca_acerto", global_position)


func take_damage(amount: float, from_x: float) -> void:
	if is_dead or riding or _invulnerable > 0.0 or Game.debug_god_mode:
		return
	amount *= Camp.buff("defense")
	_invulnerable = invulnerable_time
	_hurt_timer = 0.3
	_pending_hit = -1.0
	Sound.play("dano_jogador", global_position)
	var away := signf(global_position.x - from_x)
	_knockback_velocity = (away if away != 0.0 else -float(facing)) * knockback
	FloatingFx.spawn(get_parent(), global_position + Vector2(0, -130), FloatingFx.Kind.TEXT,
			"-%d" % roundi(amount), Color(1, 0.4, 0.35))
	_set_hp(hp - amount)
	if hp <= 0.0:
		_die()


func _die() -> void:
	is_dead = true
	_respawn_timer = 2.0
	velocity = Vector2.ZERO
	body.modulate.a = 1.0
	sprite.show_anim("faint", true)
	Sound.play("desmaio", global_position)
	_set_interact_target(null)
	Game.toast("Você desmaiou...")
	died.emit()


func _process_dead(delta: float) -> void:
	_respawn_timer -= delta
	if _respawn_timer <= 0.0:
		is_dead = false
		sprite.show_anim("idle", true)
		# Sem herdar o empurrão do golpe que derrubou.
		_knockback_velocity = 0.0
		velocity = Vector2.ZERO
		_pending_hit = -1.0
		global_position.x = respawn_x
		_invulnerable = 1.5
		_set_hp(max_hp)
		Game.toast("Você acordou no acampamento.")


## seat_height: altura do lombo da montaria (onde ela senta).
func set_riding(value: bool, seat_height: float = 42.0) -> void:
	riding = value
	velocity = Vector2.ZERO
	_knockback_velocity = 0.0
	body.position.y = -seat_height if value else 0.0
	sprite.show_anim("ride" if value else "idle", true)


const GESTURES := ["interact", "whistle", "celebrate"]


## Toca um gesto da caçadora (interact, whistle, celebrate).
func play_action(anim_name: String) -> void:
	if is_dead or riding:
		return
	sprite.show_anim(anim_name, true)


## Bebe uma Poção de cura da bolsa (feita na mesa de alquimia).
func drink_potion() -> bool:
	if is_dead or hp >= max_hp:
		return false
	if not Game.remove_item(Camp.POTION):
		Game.toast("Sem poções. Prepare na mesa de alquimia do acampamento.")
		return false
	_set_hp(minf(hp + Camp.POTION_HEAL, max_hp))
	FloatingFx.spawn(get_parent(), global_position + Vector2(0, -130), FloatingFx.Kind.TEXT,
			"+%d" % roundi(Camp.POTION_HEAL), Color(0.5, 1, 0.5))
	Sound.play("item", global_position)
	return true


func heal_full() -> void:
	_set_hp(max_hp)


func _refresh_max_hp() -> void:
	var new_max := base_max_hp + Game.max_hp_bonus()
	if not is_equal_approx(new_max, max_hp):
		hp += maxf(new_max - max_hp, 0.0)
		max_hp = new_max
		_set_hp(hp)


func _set_hp(value: float) -> void:
	hp = clampf(value, 0.0, max_hp)
	health_changed.emit(hp, max_hp)


func _update_interact_target() -> void:
	var best: Node = null
	var best_distance := interact_range
	for node in get_tree().get_nodes_in_group("interactable"):
		if not node.can_interact(self):
			continue
		var d: float = absf(node.interact_position().x - global_position.x)
		if d <= best_distance:
			best_distance = d
			best = node
	_set_interact_target(best)


func _set_interact_target(target: Node) -> void:
	if target == interact_target:
		return
	interact_target = target
	interact_target_changed.emit(target)


## Escolhe a animação pelo estado: ações (ataque, esquiva, dano) têm
## prioridade; no ar o quadro do pulo segue a velocidade vertical.
func _update_animation() -> void:
	if sprite.is_one_shot_running("dodge") or _dodge_timer > 0.0:
		return
	if sprite.is_one_shot_running("attack"):
		return
	# Gestos (pegar, assoviar, comemorar): tocam até o fim, a não ser que ela
	# ande, pule ou leve dano.
	for gesture in GESTURES:
		if sprite.is_one_shot_running(gesture):
			if _hurt_timer <= 0.0 and is_on_floor() and absf(velocity.x) < 15.0:
				return
			break
	if _hurt_timer > 0.0:
		sprite.show_anim("hurt")
		return
	if not is_on_floor():
		var frame_index := 2
		if velocity.y > 150.0:
			frame_index = 4
		elif velocity.y > -150.0:
			frame_index = 3
		sprite.hold_frame("jump", frame_index)
		return
	var speed := absf(velocity.x)
	sprite.speed_scale = 1.0
	if speed > walk_speed + 20.0:
		sprite.show_anim("run")
		sprite.speed_scale = clampf(speed / run_speed, 0.6, 1.3)
	elif speed > 15.0:
		sprite.show_anim("walk")
		sprite.speed_scale = clampf(speed / walk_speed, 0.5, 1.3)
	else:
		sprite.show_anim("idle")


## Passos nos quadros em que o pé toca o chão (0 e metade do ciclo).
func _on_sprite_frame() -> void:
	if sprite.animation != "walk" and sprite.animation != "run":
		return
	var half: int = sprite.sprite_frames.get_frame_count(sprite.animation) / 2
	if sprite.frame == 0 or sprite.frame == half:
		Sound.play("passo", global_position)


func _set_facing(direction: int) -> void:
	if direction == 0 or direction == facing:
		return
	facing = direction
	body.scale.x = facing
	facing_changed.emit(facing)
