extends Node
## Som do jogo: efeitos, ambiente e música, cada um no seu barramento de
## volume (os 5 do menu de Sons, criados em Settings).
##
## Para colocar um som, basta soltar o arquivo na pasta certa com o nome do
## evento (sem mexer em código):
##   assets/audio/sfx/<evento>.ogg  (ou .wav). Variações: <evento>_1.ogg,
##   <evento>_2.ogg... (sorteia uma). Som próprio de uma espécie:
##   <id_da_espécie>_<evento>.ogg (ex.: lobo_da_nevoa_fera_alerta.ogg).
##   assets/audio/music/<faixa>.ogg     (dia, noite, chefe)
##   assets/audio/ambience/<faixa>.ogg  (floresta_dia, floresta_noite)
## A lista de eventos e onde cada um toca está em EVENTS e no AGENTS.md.
## Sem arquivo, o evento fica mudo; no painel DEV dá para ligar bipes
## provisórios para conferir que os gatilhos funcionam.

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"
const AMBIENCE_DIR := "res://assets/audio/ambience/"
const EXTENSIONS := ["ogg", "wav", "mp3"]
const MAX_VARIATIONS := 6
const MUSIC_FADE := 1.5

## evento: [barramento, tom do bipe provisório (Hz), descrição]
const EVENTS := {
	# Caçadora e interações (Sistema)
	"passo": ["Sistema", 180, "Passo da caçadora (quadros de contato do andar/correr)"],
	"lanca_golpe": ["Sistema", 520, "Estocada da lança (no quadro do golpe)"],
	"lanca_acerto": ["Sistema", 700, "A lança acertou algo"],
	"esquiva": ["Sistema", 440, "Esquiva"],
	"pulo": ["Sistema", 600, "Pulo"],
	"aterrissar": ["Sistema", 200, "Pés de volta no chão"],
	"dano_jogador": ["Sistema", 150, "A caçadora levou dano"],
	"desmaio": ["Sistema", 110, "A caçadora desmaiou"],
	"assovio": ["Sistema", 1200, "Assovio para a montaria"],
	"item": ["Sistema", 900, "Item ganho"],
	"missao_nova": ["Sistema", 760, "Missão aceita"],
	"missao_concluida": ["Sistema", 980, "Missão entregue"],
	"salvar": ["Sistema", 660, "Jogo salvo na fogueira"],
	"ui_clique": ["Sistema", 820, "Clique em botão de menu"],
	# Esconderijos
	"moita_mexe": ["Esconderijos", 300, "Revistar moita"],
	"moita_revela": ["Esconderijos", 360, "Uma fera sai da moita"],
	"nuvem_revela": ["Esconderijos", 380, "Uma fera desce da nuvem"],
	"rastro": ["Esconderijos", 480, "Rastro examinado"],
	# Monstros (aceitam versão por espécie)
	"fera_alerta": ["Monstros", 250, "Fera revelada agressiva (!)"],
	"fera_curiosa": ["Monstros", 420, "Fera revelada passiva (?)"],
	"fera_ataque": ["Monstros", 230, "Fera prepara o golpe"],
	"fera_dano": ["Monstros", 320, "Fera ferida"],
	"fera_morte": ["Monstros", 140, "Fera abatida"],
	"fera_doma": ["Monstros", 880, "Fera domada"],
	"fera_foge": ["Monstros", 500, "Fera fugindo"],
	"chefe_desperta": ["Monstros", 90, "O chefe acorda"],
	"chefe_investida": ["Monstros", 120, "Investida do chefe"],
	"chefe_pisao": ["Monstros", 70, "Pisão rúnico"],
	"chefe_morte": ["Monstros", 60, "Chefe derrotado"],
}

## Liga bipes provisórios para eventos sem arquivo (painel DEV).
var placeholder_beeps: bool = false
## Últimos eventos tocados (painel DEV).
var recent: Array[String] = []

var _cache: Dictionary = {}
var _beeps: Dictionary = {}
var _music: AudioStreamPlayer
var _music_old: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _music_name: String = ""
var _ambience_name: String = ""


var _boss_fight: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music = _make_player("Música")
	_music_old = _make_player("Música")
	_ambience = _make_player("Ambiente")
	Game.period_changed.connect(func(_night: bool) -> void: refresh_world_audio())


## Música e ambiente do mundo: chefe > noite > dia. A cena principal chama
## ao começar; troca sozinha quando o período muda ou o chefe acorda.
func refresh_world_audio() -> void:
	if not get_tree().get_first_node_in_group("hunter"):
		return
	play_music("chefe" if _boss_fight else ("noite" if Game.is_night() else "dia"))
	set_ambience("floresta_noite" if Game.is_night() else "floresta_dia")


func set_boss_fight(active: bool) -> void:
	_boss_fight = active
	refresh_world_audio()


## Sai do mundo (tela inicial): silencia música e ambiente.
func stop_world_audio() -> void:
	_boss_fight = false
	play_music("")
	set_ambience("")


func _make_player(bus_name: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus_name
	add_child(p)
	return p


## Toca um efeito. at: posição no mundo (som 2D) ou null (som da interface).
## species_id: tenta antes o arquivo próprio da espécie.
func play(event: String, at: Variant = null, species_id: String = "") -> void:
	var info: Array = EVENTS.get(event, ["Sistema", 440, ""])
	var stream: AudioStream = null
	if species_id != "":
		stream = _pick(SFX_DIR, species_id + "_" + event)
	if stream == null:
		stream = _pick(SFX_DIR, event)
	recent.push_front(event)
	if recent.size() > 6:
		recent.resize(6)
	if stream == null:
		if not placeholder_beeps:
			return
		stream = _beep(event, info[1])
	var player: Node
	if at is Vector2 and get_tree().current_scene:
		var p2 := AudioStreamPlayer2D.new()
		p2.max_distance = 1800.0
		p2.stream = stream
		p2.bus = info[0]
		get_tree().current_scene.add_child(p2)
		p2.global_position = at
		p2.play()
		player = p2
	else:
		var p := AudioStreamPlayer.new()
		p.stream = stream
		p.bus = info[0]
		add_child(p)
		p.play()
		player = p
	player.finished.connect(player.queue_free)


## Troca a música com fade. "" para silêncio. Sem arquivo, só para a atual.
func play_music(track: String) -> void:
	if track == _music_name:
		return
	_music_name = track
	var stream := _pick(MUSIC_DIR, track) if track != "" else null
	var swap := _music_old
	_music_old = _music
	_music = swap
	if _music_old.playing:
		var old := _music_old
		var tween := create_tween()
		tween.tween_property(old, "volume_db", -40.0, MUSIC_FADE)
		tween.tween_callback(old.stop)
	if stream:
		_music.stream = stream
		_music.volume_db = -40.0
		_music.play()
		create_tween().tween_property(_music, "volume_db", 0.0, MUSIC_FADE)


func set_ambience(track: String) -> void:
	if track == _ambience_name:
		return
	_ambience_name = track
	var stream := _pick(AMBIENCE_DIR, track) if track != "" else null
	_ambience.stop()
	if stream:
		_ambience.stream = stream
		_ambience.play()


func current_music() -> String:
	return _music_name


## Arquivo do evento (com variações), ou null se ainda não existe.
func _pick(dir: String, base: String) -> AudioStream:
	var key := dir + base
	if not _cache.has(key):
		var found: Array[AudioStream] = []
		for ext in EXTENSIONS:
			if ResourceLoader.exists(dir + base + "." + ext):
				found.append(load(dir + base + "." + ext))
			for i in range(1, MAX_VARIATIONS + 1):
				var path := "%s%s_%d.%s" % [dir, base, i, ext]
				if ResourceLoader.exists(path):
					found.append(load(path))
		_cache[key] = found
	var list: Array = _cache[key]
	if list.is_empty():
		return null
	var stream: AudioStream = list.pick_random()
	if dir != SFX_DIR and stream is AudioStreamOggVorbis:
		stream.loop = true
	elif dir != SFX_DIR and stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	return stream


func _beep(event: String, freq: float) -> AudioStreamWAV:
	if _beeps.has(event):
		return _beeps[event]
	var rate := 22050
	var samples := int(rate * 0.09)
	var data := PackedByteArray()
	data.resize(samples * 2)
	for i in samples:
		var env := 1.0 - float(i) / samples
		data.encode_s16(i * 2, int(sin(TAU * freq * i / rate) * env * 7000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	_beeps[event] = wav
	return wav
