extends Node
## Pusat audio: musik latar per scene, efek suara, dan tombol musik on/off di kiri atas.
##
## Cara pakai: masukkan file ke  assets/audio/music/  dan  assets/audio/sfx/  dengan nama yang
## tercantum di assets/audio/README.txt (format .ogg, .mp3 atau .wav). Selama file belum ada,
## semua pemanggilan diam saja dan tidak menimbulkan error.
## Dari script lain: AudioManager.play_sfx("buy")  /  AudioManager.play_music("forest")

const MUSIC_DIR: String = "res://assets/audio/music/"
const SFX_DIR: String = "res://assets/audio/sfx/"
const EXTENSIONS: Array[String] = ["ogg", "mp3", "wav"]
const SETTINGS_PATH: String = "user://settings.cfg"
const SFX_VOICES: int = 8

## Musik otomatis per scene: [awalan path scene, nama file musik]. Yang pertama cocok dipakai.
const SCENE_MUSIC: Array = [
	["res://scenes/SceneStart.tscn", "menu"],
	["res://scenes/SceneIntro.tscn", "menu"],
	["res://scenes/endings/", "ending"],
	["res://scenes/Forest/", "forest"],
	["res://scenes/SceneSummary.tscn", "forest"],
]

var music_enabled: bool = true

var _music_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _cache: Dictionary = {}
var _current_track: String = ""
var _last_scene: String = ""
var _scene_check: float = 0.0
var _toggle_button: Button
var _icon_on: Texture2D = null
var _icon_off: Texture2D = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# ikon dimuat saat jalan (bukan preload) supaya autoload tetap aktif walau file ikon belum ada
	_icon_on = _load_icon("music_on")
	_icon_off = _load_icon("music_off")
	_ensure_bus("Music")
	_ensure_bus("SFX")
	_load_settings()
	
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	add_child(_music_player)
	for i in range(SFX_VOICES):
		var voice := AudioStreamPlayer.new()
		voice.bus = "SFX"
		add_child(voice)
		_sfx_players.append(voice)
	
	_build_toggle_button()
	_apply_music_enabled()
	
	# semua tombol di game otomatis berbunyi "ui_click" saat ditekan
	get_tree().node_added.connect(_on_node_added)


func _process(delta: float) -> void:
	_scene_check -= delta
	if _scene_check > 0.0:
		return
	_scene_check = 0.25
	var scene: Node = get_tree().current_scene
	if scene == null or scene.scene_file_path == _last_scene:
		return
	_last_scene = scene.scene_file_path
	for entry in SCENE_MUSIC:
		if _last_scene.begins_with(entry[0]):
			play_music(entry[1])
			return
	play_music("")


# ---------------------------------------------------------------- musik

func play_music(track: String) -> void:
	if track == _current_track:
		return
	_current_track = track
	var stream: AudioStream = _get_stream(MUSIC_DIR, track) if track != "" else null
	var tween := create_tween()
	if _music_player.playing:
		tween.tween_property(_music_player, "volume_db", -40.0, 0.5)
	tween.tween_callback(_start_music.bind(stream))


func _start_music(stream: AudioStream) -> void:
	_music_player.stop()
	if stream == null:
		return
	if "loop" in stream:
		stream.set("loop", true) # ogg / mp3 diulang terus
	_music_player.stream = stream
	_music_player.volume_db = -30.0
	_music_player.play()
	create_tween().tween_property(_music_player, "volume_db", 0.0, 0.8)


func set_music_enabled(enabled: bool) -> void:
	music_enabled = enabled
	_apply_music_enabled()
	_save_settings()


func _apply_music_enabled() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), not music_enabled)
	if _toggle_button:
		_toggle_button.icon = _icon_on if music_enabled else _icon_off
		if _icon_on == null:
			_toggle_button.text = "ON" if music_enabled else "OFF" # cadangan kalau ikon belum ada
		_toggle_button.tooltip_text = "Musik: " + ("nyala" if music_enabled else "mati")


# ---------------------------------------------------------------- efek suara

## pitch_jitter: variasi nada acak (mis. 0.08) supaya suara berulang tidak monoton
func play_sfx(sfx_name: String, pitch_jitter: float = 0.0, volume_db: float = 0.0) -> void:
	var stream: AudioStream = _get_stream(SFX_DIR, sfx_name)
	if stream == null:
		return
	var voice: AudioStreamPlayer = _sfx_players[0]
	for candidate in _sfx_players:
		if not candidate.playing:
			voice = candidate
			break
	voice.stream = stream
	voice.volume_db = volume_db
	voice.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	voice.play()


func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node.has_meta("no_click_sound"):
		if not node.pressed.is_connected(_on_any_button_pressed):
			node.pressed.connect(_on_any_button_pressed)


func _on_any_button_pressed() -> void:
	play_sfx("ui_click")


# ---------------------------------------------------------------- internal

func _load_icon(icon_name: String) -> Texture2D:
	var path: String = "res://assets/images/icons/%s.png" % icon_name
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _get_stream(dir: String, file_name: String) -> AudioStream:
	var key: String = dir + file_name
	if _cache.has(key):
		return _cache[key]
	var found: AudioStream = null
	for extension in EXTENSIONS:
		var path: String = "%s%s.%s" % [dir, file_name, extension]
		if ResourceLoader.exists(path):
			found = load(path) as AudioStream
			break
	_cache[key] = found
	return found


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var index: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, "Master")


# Tombol musik on/off di kiri atas (muncul di semua scene)
func _build_toggle_button() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 110
	add_child(layer)
	
	_toggle_button = Button.new()
	_toggle_button.set_meta("no_click_sound", true)
	_toggle_button.focus_mode = Control.FOCUS_NONE
	_toggle_button.custom_minimum_size = Vector2(44, 44)
	_toggle_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.1, 0.12, 0.16, 0.93)
		if state == "hover":
			style.bg_color = Color(0.17, 0.2, 0.27, 0.97)
		style.border_color = Color(0.55, 0.65, 0.85)
		style.set_border_width_all(2)
		style.set_corner_radius_all(6)
		_toggle_button.add_theme_stylebox_override(state, style)
	_toggle_button.pressed.connect(func(): set_music_enabled(not music_enabled))
	layer.add_child(_toggle_button)
	_toggle_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_toggle_button.position = Vector2(24, 24)


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		music_enabled = bool(config.get_value("audio", "music_enabled", true))


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("audio", "music_enabled", music_enabled)
	config.save(SETTINGS_PATH)
