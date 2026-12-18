extends Node
## Configurações do jogador (autoload "Settings"), salvas em user://settings.cfg.
## Abas: Sistema, Vídeo, Sons e Controles.

signal changed

const PATH := "user://settings.cfg"

## Canais de áudio (buses) controlados na aba Sons.
const AUDIO_BUSES := ["Música", "Ambiente", "Esconderijos", "Sistema", "Monstros"]

const QUALITY_NAMES := ["Baixa", "Média", "Alta"]
const SIM_DISTANCE_NAMES := ["Perto", "Médio", "Longe"]
const SIM_DISTANCES := [1300.0, 2200.0, 4000.0]
const MAX_CREATURES := [3, 5, 8]
const MAX_CLUES := [4, 8, 16]
const FPS_NAMES := ["30", "60", "Sem limite"]
const FPS_VALUES := [30, 60, 0]

# Sistema
var show_fps: bool = true
var show_dev_button: bool = true
# Vídeo
var graphics_quality: int = 2
var sim_distance: int = 1
var max_creatures: int = 1
var max_clues: int = 1
var fps_limit: int = 1
# Sons (0..1 por canal)
var volumes: Dictionary = {}
# Controles
## "buttons" (setas < >) ou "joystick".
var move_mode: String = "buttons"
## "button" (botão perto da esquiva) ou "joystick" (empurrar para cima).
var jump_mode: String = "button"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus_name in AUDIO_BUSES:
		volumes[bus_name] = 0.8
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")
	load_settings()
	apply()


func sim_distance_value() -> float:
	return SIM_DISTANCES[sim_distance]


func max_creatures_value() -> int:
	return MAX_CREATURES[max_creatures]


func max_clues_value() -> int:
	return MAX_CLUES[max_clues]


## Efeitos extras (números flutuando, folhas, brilho) só fora da qualidade baixa.
func effects_enabled() -> bool:
	return graphics_quality > 0


## O pulo usa o joystick só quando o movimento também é por joystick.
func jump_uses_joystick() -> bool:
	return move_mode == "joystick" and jump_mode == "joystick"


func set_value(key: String, value: Variant) -> void:
	set(key, value)
	apply()
	save_settings()
	changed.emit()


func set_volume(bus_name: String, value: float) -> void:
	volumes[bus_name] = clampf(value, 0.0, 1.0)
	apply()
	save_settings()
	changed.emit()


func apply() -> void:
	Engine.max_fps = FPS_VALUES[fps_limit]
	for bus_name in AUDIO_BUSES:
		var idx := AudioServer.get_bus_index(bus_name)
		if idx == -1:
			continue
		var v: float = volumes.get(bus_name, 0.8)
		AudioServer.set_bus_mute(idx, v <= 0.001)
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.001)))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("sistema", "show_fps", show_fps)
	cfg.set_value("sistema", "show_dev_button", show_dev_button)
	cfg.set_value("video", "graphics_quality", graphics_quality)
	cfg.set_value("video", "sim_distance", sim_distance)
	cfg.set_value("video", "max_creatures", max_creatures)
	cfg.set_value("video", "max_clues", max_clues)
	cfg.set_value("video", "fps_limit", fps_limit)
	for bus_name in AUDIO_BUSES:
		cfg.set_value("sons", bus_name, volumes[bus_name])
	cfg.set_value("controles", "move_mode", move_mode)
	cfg.set_value("controles", "jump_mode", jump_mode)
	cfg.save(PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	show_fps = cfg.get_value("sistema", "show_fps", show_fps)
	show_dev_button = cfg.get_value("sistema", "show_dev_button", show_dev_button)
	graphics_quality = cfg.get_value("video", "graphics_quality", graphics_quality)
	sim_distance = cfg.get_value("video", "sim_distance", sim_distance)
	max_creatures = cfg.get_value("video", "max_creatures", max_creatures)
	max_clues = cfg.get_value("video", "max_clues", max_clues)
	fps_limit = cfg.get_value("video", "fps_limit", fps_limit)
	for bus_name in AUDIO_BUSES:
		volumes[bus_name] = cfg.get_value("sons", bus_name, volumes[bus_name])
	move_mode = cfg.get_value("controles", "move_mode", move_mode)
	jump_mode = cfg.get_value("controles", "jump_mode", jump_mode)


## Toca um bipe curto no canal, para testar o volume enquanto os sons
## definitivos não chegam (passo 4).
func play_test_sound(bus_name: String) -> void:
	var rate := 22050
	var freq := 330.0 + AUDIO_BUSES.find(bus_name) * 110.0
	var samples := int(rate * 0.25)
	var data := PackedByteArray()
	data.resize(samples * 2)
	for i in samples:
		var env := 1.0 - float(i) / samples
		var v := int(sin(TAU * freq * i / rate) * env * 12000.0)
		data.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	var player := AudioStreamPlayer.new()
	player.stream = wav
	player.bus = bus_name
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)
