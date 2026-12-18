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


## Existe arte para este id?
static func has_art(id: String) -> bool:
	return id != "" and ResourceLoader.exists(SPRITES_DIR + id + "/frames.tres")


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if sprite_id != "" and sprite_frames == null:
		load_art(sprite_id)


func load_art(id: String) -> bool:
	if not has_art(id):
		return false
	sprite_id = id
	sprite_frames = load(SPRITES_DIR + id + "/frames.tres")
	var size := sprite_frames.get_frame_texture(sprite_frames.get_animation_names()[0], 0).get_size()
	centered = false
	offset = Vector2(-floorf(size.x / 2.0), -(size.y - FOOT_PAD))
	play(resolve("idle"))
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
	if restart or animation != real:
		speed_scale = 1.0
		play(real)
	elif not is_playing() and sprite_frames.get_animation_loop(real):
		play(real)


## Mostra um quadro fixo (ex.: pulo, que segue a velocidade vertical).
func hold_frame(anim_name: String, index: int) -> void:
	if sprite_frames == null:
		return
	var real := resolve(anim_name)
	if animation != real:
		animation = real
	stop()
	frame = clampi(index, 0, sprite_frames.get_frame_count(real) - 1)


## Uma animação sem repetição (ataque, esquiva) ainda está tocando?
func is_one_shot_running(anim_name: String) -> bool:
	return sprite_frames != null and animation == resolve(anim_name) and is_playing() \
			and not sprite_frames.get_animation_loop(animation)
