class_name HunterSprite
extends AnimatedSprite2D
## Animações da caçadora (pixel art). As folhas saem de
## tools/sprites/build_hunter_sprites.py: todas com a mesma célula e os pés
## na mesma linha. Se gerar de novo e a célula/âncora mudar, atualize aqui
## (os valores ficam em assets/sprites/hunter/hunter_frames.json).

const DIR := "res://assets/sprites/hunter/"
const CELL := Vector2i(149, 120)
## Ponto da célula onde ficam os pés (origem do caçador).
const ANCHOR := Vector2(59, 116)
## nome: [quadros, fps, repete]
const ANIMATIONS := {
	"idle": [6, 7.0, true],
	"walk": [8, 10.0, true],
	"run": [8, 13.0, true],
	"attack": [7, 18.0, false],
	"jump": [6, 10.0, false],
	"dodge": [6, 24.0, false],
	"hurt": [3, 10.0, false],
	"faint": [6, 8.0, false],
}


func _ready() -> void:
	centered = false
	offset = -ANCHOR
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for anim_name in ANIMATIONS:
		var cfg: Array = ANIMATIONS[anim_name]
		var sheet: Texture2D = load(DIR + anim_name + ".png")
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, cfg[1])
		frames.set_animation_loop(anim_name, cfg[2])
		for i in cfg[0]:
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(i * CELL.x, 0, CELL.x, CELL.y)
			frames.add_frame(anim_name, atlas)
	sprite_frames = frames
	play("idle")


## Toca a animação se ainda não estiver nela (ou recomeça se restart).
func show_anim(anim_name: String, restart: bool = false) -> void:
	if restart or animation != anim_name:
		play(anim_name)
	elif not is_playing() and sprite_frames.get_animation_loop(anim_name):
		play(anim_name)


## Mostra um quadro fixo (usado no pulo, que segue a velocidade).
func hold_frame(anim_name: String, index: int) -> void:
	if animation != anim_name:
		animation = anim_name
	stop()
	frame = index


func is_one_shot_running(anim_name: String) -> bool:
	return animation == anim_name and is_playing()
