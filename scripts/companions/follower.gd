class_name Follower
extends Creature
## Fera que acompanha o caçador. Reaproveita o desenho de Creature.
## Papéis:
## - "support": ajuda com coleta, rastreio e isca (support_functions).
## - "fighter": ataca feras agressivas e o chefe perto do caçador.
## - "pet": pet definitivo; acompanha e luta, um pouco mais fraco.
## - "cub": filhote; tem vida própria e fome (alimente uma vez por período).

const FOLLOW_GAP := 80.0
const THREAT_RANGE := 420.0
const SUPPORT_INTERVAL := 22.0

var role: String = "support"
## Posição na fila atrás do caçador (para vários seguidores não se sobreporem).
var slot: int = 0

var _target: Node2D
var _cooldown: float = 0.0
var _support_timer: float = 8.0
var _track_dir: int = 0
var _track_time: float = 0.0


static func create(follower_species: CreatureSpecies, follower_role: String, follower_slot: int) -> Follower:
	var f := Follower.new()
	f.register_groups = false
	f.role = follower_role
	f.slot = follower_slot
	f.species = follower_species
	f.is_cub = follower_role == "cub"
	f.hp = follower_species.max_hp
	f.state = Creature.State.PASSIVE
	return f


func _ready() -> void:
	super._ready()
	if role == "cub":
		add_to_group("cubs")
		add_to_group("interactable")


func _hunter_node() -> Hunter:
	return get_tree().get_first_node_in_group("hunter") as Hunter


func _process(delta: float) -> void:
	_anim += delta
	_update_sprite(delta)
	_cooldown = maxf(_cooldown - delta, 0.0)
	_track_time = maxf(_track_time - delta, 0.0)
	var hunter := _hunter_node()
	if not hunter:
		return
	queue_redraw()
	if hunter.riding:
		# Durante a viagem de montaria, os seguidores vão junto.
		global_position.x = hunter.global_position.x + FOLLOW_GAP * (slot + 1)
		return

	if role == "fighter" or role == "pet":
		_target = _find_threat(hunter)
		if _target:
			_fight(delta)
			return
	if role == "support":
		_support(delta, hunter)
	if role == "cub" and hunter.global_position.x < hunter.camp_end_x and Game.has_cub():
		Game.cub.hp = minf(float(Game.cub.hp) + 5.0 * delta, 40.0)

	var desired := hunter.global_position.x - hunter.facing * FOLLOW_GAP * (slot + 1)
	var dx := desired - global_position.x
	var speed := species.speed * (1.6 if absf(dx) > 300.0 else 1.0)
	if absf(dx) > 12.0:
		global_position.x += signf(dx) * minf(speed * delta, absf(dx))
		_face_toward(desired)
	else:
		facing = hunter.facing
	height = move_toward(height, 110.0 if species.flies else 0.0, 200.0 * delta)


func _find_threat(hunter: Hunter) -> Node2D:
	var best: Node2D = null
	var best_d := THREAT_RANGE
	for c in get_tree().get_nodes_in_group("creatures"):
		if c.state != Creature.State.AGGRESSIVE:
			continue
		var d: float = absf(c.global_position.x - hunter.global_position.x)
		if d < best_d:
			best_d = d
			best = c
	var boss := get_tree().get_first_node_in_group("boss") as BossBeast
	if boss and boss.is_awake() and absf(boss.global_position.x - hunter.global_position.x) < THREAT_RANGE:
		best = boss
	return best


func _fight(delta: float) -> void:
	var dx := _target.global_position.x - global_position.x
	_face_toward(_target.global_position.x)
	height = move_toward(height, 30.0 if species.flies else 0.0, 300.0 * delta)
	if absf(dx) > species.attack_range:
		global_position.x += signf(dx) * species.speed * 1.3 * delta
	elif _cooldown <= 0.0 and _target.can_be_hit():
		_cooldown = 1.0
		var dmg := species.damage * (0.7 if role == "pet" else 1.0)
		_target.take_hit(dmg, self)


func _support(delta: float, hunter: Hunter) -> void:
	_support_timer -= delta
	if _support_timer > 0.0:
		return
	_support_timer = SUPPORT_INTERVAL
	var fns := species.support_functions
	if "lure" in fns:
		var bush := _nearest_bush(hunter, 700.0, func(b: HidingBush) -> bool: return b.is_occupied())
		if bush:
			Game.toast("%s serviu de isca e atraiu uma fera da moita!" % species.display_name)
			bush.reveal()
			return
	if "track" in fns:
		var bush := _nearest_bush(hunter, 2000.0, func(b: HidingBush) -> bool: return b.is_occupied())
		if bush:
			_track_dir = signi(roundi(signf(bush.global_position.x - hunter.global_position.x)))
			_track_time = 6.0
			Game.toast("%s farejou uma fera escondida à %s." % [species.display_name, "direita" if _track_dir > 0 else "esquerda"])
			return
	if "collect" in fns:
		var bush := _nearest_bush(hunter, 500.0, func(b: HidingBush) -> bool: return b.berries_ready and not b.is_occupied())
		if bush:
			bush.berries_ready = false
			bush.queue_redraw()
			Game.add_item(Game.FOOD, 2)
			Game.toast("%s coletou 2 %s para você." % [species.display_name, Game.FOOD])


func _nearest_bush(hunter: Hunter, max_d: float, filter: Callable) -> HidingBush:
	var best: HidingBush = null
	var best_d := max_d
	for b: HidingBush in get_tree().get_nodes_in_group("hiding_bushes"):
		if not filter.call(b):
			continue
		var d := absf(b.global_position.x - hunter.global_position.x)
		if d < best_d:
			best_d = d
			best = b
	return best


# --- Filhote ---------------------------------------------------------------------

func take_damage(amount: float) -> void:
	if role != "cub" or not Game.has_cub():
		return
	Game.cub.hp = float(Game.cub.hp) - amount
	_hurt_flash = 0.15
	FloatingFx.spawn(get_parent(), global_position + Vector2(0, -60), FloatingFx.Kind.TEXT, "-%d" % roundi(amount), Color(1, 0.5, 0.5))
	if float(Game.cub.hp) <= 0.0:
		Game.lose_cub("ele se feriu demais")


func can_be_hit() -> bool:
	return false


func can_interact(_h: Hunter) -> bool:
	return role == "cub" and Game.has_cub() and not Game.cub.fed


func interact_prompt() -> String:
	return "Alimentar filhote (%s)" % species.cub_food


func interact(_h: Hunter) -> void:
	if Game.feed_cub():
		for i in 3:
			FloatingFx.spawn(get_parent(), global_position + Vector2(randf_range(-20, 20), -50 - i * 10), FloatingFx.Kind.HEART)
		Game.toast("Filhote alimentado. Volte a alimentá-lo no próximo período.")
	else:
		Game.toast("Você precisa de %s para alimentar o filhote." % species.cub_food)


func _draw() -> void:
	super._draw()
	var top := Vector2(0, -height - 80 * species.size * (0.55 if is_cub else 1.0))
	if role == "cub" and Game.has_cub():
		var w := 50.0
		draw_rect(Rect2(top + Vector2(-w / 2, -6), Vector2(w, 5)), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(top + Vector2(-w / 2, -6), Vector2(w * clampf(float(Game.cub.hp) / 40.0, 0, 1), 5)), Color(0.9, 0.3, 0.3))
		var hunger := 1.0 if Game.cub.fed else _period_left()
		draw_rect(Rect2(top + Vector2(-w / 2, 2), Vector2(w, 5)), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(top + Vector2(-w / 2, 2), Vector2(w * hunger, 5)), Color(0.95, 0.75, 0.3))
	if _track_time > 0.0 and _track_dir != 0:
		var tip := top + Vector2(30 * _track_dir, -20)
		draw_line(top + Vector2(-10 * _track_dir, -20), tip, Color(1, 0.92, 0.45), 4)
		draw_colored_polygon(PackedVector2Array([tip + Vector2(8 * _track_dir, 0), tip + Vector2(-4 * _track_dir, -8), tip + Vector2(-4 * _track_dir, 8)]), Color(1, 0.92, 0.45))


## Fração do período atual (dia ou noite) que ainda resta: medidor de fome.
func _period_left() -> float:
	var h := Game.hours
	if Game.is_night():
		var elapsed := fposmod(h - Game.NIGHT_START, 24.0)
		var total := 24.0 - Game.NIGHT_START + Game.NIGHT_END
		return clampf(1.0 - elapsed / total, 0.0, 1.0)
	return clampf(1.0 - (h - Game.NIGHT_END) / (Game.NIGHT_START - Game.NIGHT_END), 0.0, 1.0)
