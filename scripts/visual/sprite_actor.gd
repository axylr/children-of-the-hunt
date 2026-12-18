class_name SpriteActor
extends AnimatedSprite2D
## Visual em pixel art de qualquer personagem ou criatura.
##
## As animações vêm de assets/sprites/<sprite_id>/frames.tres, gerado por
## tools/sprites/build_sprites.py a partir das tiras em art_source/<id>/.
## A origem do nó fica nos pés (convenção do gerador: pés a FOOT_PAD px do
## fundo da célula, centralizados). Animação que ainda não existe cai numa
## parecida (FALLBACK), então dá para colocar a arte aos poucos.

const SPRITES_DIR := "res://assets/sprites/"
const FOOT_PAD := 4.0
const FALLBACK := {
	"run": ["walk"], "walk": ["idle"], "charge": ["run", "walk"],
	"fly": ["idle"], "dive": ["fly", "attack"], "stomp": ["attack"],
	"attack": ["idle"], "hurt": ["idle"], "faint": ["death", "hurt"],
	"death": ["faint", "hurt"], "jump": ["idle"], "dodge": ["run", "walk"],
	"talk": ["idle"], "whistle": ["idle"], "interact": ["idle"], "ride": ["idle"],
	"celebrate": ["idle"],
}

## Pasta em assets/sprites/. Se preenchido no Inspetor, carrega sozinho.
@export var sprite_id: String = ""
## Chance de trocar para uma variação (idle_2, idle_3...) a cada volta.
@export_range(0.0, 1.0) var variation_chance: float = 0.35

## Animação pedida (sem o sufixo da variação que está tocando).
var _base: String = ""


## Existe arte para este id?
static func has_art(id: String) -> bool:
	return id != "" and ResourceLoader.exists(SPRITES_DIR + id + "/frames.tres")


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	animation_looped.connect(_on_looped)
	if sprite_id != "" and sprite_frames == null:
		load_art(sprite_id)


func load_art(id: String) -> bool:
	if not has_art(id):
		return false
	var frames := load(SPRITES_DIR + id + "/frames.tres") as SpriteFrames
	if frames == null or frames.get_animation_names().is_empty():
		return false
	sprite_id = id
	sprite_frames = frames
	var size := sprite_frames.get_frame_texture(sprite_frames.get_animation_names()[0], 0).get_size()
	centered = false
	offset = Vector2(-floorf(size.x / 2.0), -(size.y - FOOT_PAD))
	_base = resolve("idle")
	play(_base)
	return true


## Nome real a tocar: o pedido, ou o substituto mais próximo que existe.
func resolve(anim_name: String) -> String:
	if sprite_frames == null:
		return anim_name
	if sprite_frames.has_animation(anim_name):
		return anim_name
	for alt in FALLBACK.get(anim_name, []):
		if sprite_frames.has_animation(alt):
			return alt
	return "idle" if sprite_frames.has_animation("idle") else sprite_frames.get_animation_names()[0]


func has_anim(anim_name: String) -> bool:
	return sprite_frames != null and sprite_frames.has_animation(anim_name)


## Toca a animação se ainda não estiver nela (ou recomeça se restart).
func show_anim(anim_name: String, restart: bool = false) -> void:
	if sprite_frames == null:
		return
	var real := resolve(anim_name)
	if not restart and real == _base and is_playing():
		return  # já está nela (talvez numa variação)
	if restart or animation != real:
		speed_scale = 1.0
		_base = real
		play(real)
	elif not is_playing() and sprite_frames.get_animation_loop(real):
		play(real)


## Variações (idle_2, idle_3...) da animação base, se a arte tiver.
func variations(anim_name: String) -> PackedStringArray:
	var found: PackedStringArray = []
	if sprite_frames == null:
		return found
	for n in sprite_frames.get_animation_names():
		if n.begins_with(anim_name + "_") and n.substr(anim_name.length() + 1).is_valid_int():
			found.append(n)
	return found


func _on_looped() -> void:
	var vars := variations(_base)
	if vars.is_empty():
		return
	if animation != _base:
		play(_base)  # depois de uma variação, volta para a base
	elif randf() < variation_chance:
		play(vars[randi() % vars.size()])


## Mostra um quadro fixo (ex.: pulo, que segue a velocidade vertical).
func hold_frame(anim_name: String, index: int) -> void:
	if sprite_frames == null:
		return
	var real := resolve(anim_name)
	_base = real
	if animation != real:
		animation = real
	stop()
	frame = clampi(index, 0, sprite_frames.get_frame_count(real) - 1)


## Uma animação sem repetição (ataque, esquiva) ainda está tocando?
func is_one_shot_running(anim_name: String) -> bool:
	return sprite_frames != null and animation == resolve(anim_name) and is_playing() \
			and not sprite_frames.get_animation_loop(animation)
