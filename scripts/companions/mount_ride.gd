class_name MountRide
extends Creature
## A montaria atendendo ao assovio: chega correndo, o caçador monta e ela
## leva os dois de volta ao acampamento. Depois vai embora até o próximo assovio.

enum Step { ARRIVING, RIDING, LEAVING }

const ARRIVE_SPEED := 700.0
const RIDE_SPEED := 950.0

var step: Step = Step.ARRIVING
var _leave_time: float = 0.0


static func create(mount_species: CreatureSpecies) -> MountRide:
	var m := MountRide.new()
	m.register_groups = false
	m.species = mount_species
	m.hp = mount_species.max_hp
	m.state = Creature.State.FLEEING  # pernas correndo no desenho
	return m


func _process(delta: float) -> void:
	_anim += delta
	_update_sprite(delta)
	queue_redraw()
	var hunter := get_tree().get_first_node_in_group("hunter") as Hunter
	if not hunter:
		queue_free()
		return
	match step:
		Step.ARRIVING:
			var dx := hunter.global_position.x - global_position.x
			_face_toward(hunter.global_position.x)
			global_position.x += signf(dx) * minf(ARRIVE_SPEED * delta, absf(dx))
			if hunter.is_dead:
				_leave()
			elif absf(dx) < 6.0:
				step = Step.RIDING
				hunter.set_riding(true, _seat_height())
				Game.toast("Segure firme! A montaria vai para o acampamento.")
		Step.RIDING:
			facing = -1
			hunter._set_facing(-1)
			var target := hunter.respawn_x
			global_position.x = move_toward(global_position.x, target, RIDE_SPEED * delta)
			hunter.global_position.x = global_position.x
			if is_equal_approx(global_position.x, target):
				hunter.set_riding(false)
				var director := get_tree().get_first_node_in_group("hunt_director") as HuntDirector
				if director:
					director.cancel_return_journey()
				Game.toast("A montaria te trouxe de volta ao acampamento.")
				_leave()
		Step.LEAVING:
			_leave_time -= delta
			global_position.x += facing * ARRIVE_SPEED * 0.5 * delta
			modulate.a = clampf(_leave_time, 0.0, 1.0)
			if _leave_time <= 0.0:
				queue_free()


## Altura do lombo: com arte, ~2/3 da altura da célula; sem arte, a do desenho.
func _seat_height() -> float:
	if _sprite and _sprite.sprite_frames:
		var h := _sprite.sprite_frames.get_frame_texture(_sprite.animation, 0).get_size().y
		return (h - SpriteActor.FOOT_PAD) * 0.62
	return 42.0


func _leave() -> void:
	step = Step.LEAVING
	_leave_time = 1.0
	facing = 1
