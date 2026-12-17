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

## Playback type per kategori (dipakai di web export). Sample = diputar oleh browser, tidak
## membebani thread game, jadi tidak crackling. Stream = dicampur oleh Godot (lebih fleksibel,
## tapi di web tanpa Thread Support bisa crackling).
## Kalau salah satu kategori jadi diam di web, ubah jadi false untuk kategori itu.
const MUSIC_AS_SAMPLE: bool = false
const SFX_AS_SAMPLE: bool = true
const VOICE_AS_SAMPLE: bool = true

## Volume bus (dB). Turunkan angkanya kalau masih terlalu keras, naikkan kalau terlalu pelan.
const MUSIC_BUS_DB: float = -6.0
const SFX_BUS_DB: float = -3.0

## Suara bicara karakter (gaya Undertale): tiap huruf / kata memainkan potongan suara dengan nada
## yang berubah-ubah. Kunci = nama karakter di file dialog. File di assets/audio/voice/ (id_1, id_2, ...).
##   mode "letter": bunyi pendek tiap `every` huruf, memotong bunyi sebelumnya (monyet)
##   mode "word"  : satu kicauan per kata, jarak minimal `min_interval` detik (burung)
## Karakter yang tidak terdaftar memakai sfx "dialogue_blip" (kalau ada).
const VOICE_DIR: String = "res://assets/audio/voice/"
const VOICES: Dictionary = {
	"Monyet": {"id": "monkey", "mode": "letter", "every": 2, "pitch": 1.0, "volume_db": -3.0},
	"Burung": {"id": "kutilang", "mode": "word", "min_interval": 0.3, "pitch": 1.0, "volume_db": -3.0},
}

## Volume dasar tiap efek (dB, 0 = penuh). Semua file sudah disamakan puncaknya, jadi di sini
## kita atur mana yang harus lebih pelan. Efek yang tidak tercantum memakai 0.
const SFX_VOLUME_DB: Dictionary = {
	"axe_swing": -8.0,
	"pour": -4.0,
	"match_hit": -4.0,
	"fire": -6.0,
	"coin": -4.0,
	"shop_open": -4.0,
	"shop_close": -4.0,
	"buy": -3.0,
	"tree_fall": -7.0,
	"tree_burn": 0.0, # lebih keras dari efek lain
	"sleep": 0.0,
	"jump": -4.0,
	"ui_click": -6.0,
}

## Musik otomatis per scene: [awalan path scene, nama file musik]. Yang pertama cocok dipakai.
const SCENE_MUSIC: Array = [
	["res://scenes/SceneStart.tscn", "menu"],                       # lobby / halaman awal
	["res://scenes/SceneIntro.tscn", "menu"],
	["res://scenes/endings/FirstEnding.tscn", "ending_tanam"],      # TEBANG_TUA_TANAM_LAGI
	["res://scenes/endings/SecondEnding.tscn", "ending_bakar"],     # BAKAR_HUTAN
	["res://scenes/endings/ThirdEnding.tscn", "ending_liar"],       # TEBANG_LIAR
	["res://scenes/endings/FourthEnding.tscn", "ending_liar"],      # GAGAL_SURVIVE (belum punya musik sendiri)
	["res://scenes/Forest/", "forest"],
	["res://scenes/SceneSummary.tscn", "forest"],
]

var music_enabled: bool = true

var _music_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _cache: Dictionary = {}
var _last_variant: Dictionary = {}
var _voice_player: AudioStreamPlayer
var _last_voice_time: float = -10.0
var _voice_step: int = 0
var _current_track: String = ""
var _playlist: Array[AudioStream] = []
var _playlist_index: int = 0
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
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), MUSIC_BUS_DB)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), SFX_BUS_DB)
	_load_settings()
	
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	_set_playback_type(_music_player, MUSIC_AS_SAMPLE)
	_music_player.finished.connect(_on_music_finished)
	add_child(_music_player)
	for i in range(SFX_VOICES):
		var voice := AudioStreamPlayer.new()
		voice.bus = "SFX"
		_set_playback_type(voice, SFX_AS_SAMPLE)
		add_child(voice)
		_sfx_players.append(voice)
	
	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = "SFX"
	_set_playback_type(_voice_player, VOICE_AS_SAMPLE)
	add_child(_voice_player)
	_build_toggle_button()
	_apply_music_enabled()
	
	# semua tombol di game otomatis berbunyi "ui_click" saat ditekan
	get_tree().node_added.connect(_on_node_added)
	
	# muat semua audio di awal, supaya tidak ada hitch (dan crackling) saat pertama kali diputar
	_preload_all()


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
	# satu nama boleh punya beberapa lagu: forest_1, forest_2, ... diputar bergantian
	var variants: Array[AudioStream] = []
	if track != "":
		variants = _get_variants(MUSIC_DIR, track)
	var tween := create_tween()
	if _music_player.playing:
		tween.tween_property(_music_player, "volume_db", -40.0, 0.5)
	tween.tween_callback(_start_playlist.bind(variants))


func _start_playlist(variants: Array[AudioStream]) -> void:
	_music_player.stop()
	_playlist = variants
	if _playlist.is_empty():
		return
	_playlist_index = randi() % _playlist.size() # mulai dari lagu acak
	_play_playlist_item(true)


func _play_playlist_item(fade_in: bool) -> void:
	var stream: AudioStream = _playlist[_playlist_index]
	if "loop" in stream:
		stream.set("loop", _playlist.size() == 1) # satu lagu: diulang terus; beberapa lagu: ganti ke lagu berikutnya
	_music_player.stream = stream
	_music_player.volume_db = -30.0 if fade_in else 0.0
	_music_player.play()
	if fade_in:
		create_tween().tween_property(_music_player, "volume_db", 0.0, 0.8)


func _on_music_finished() -> void:
	if _playlist.size() > 1:
		_playlist_index = (_playlist_index + 1) % _playlist.size()
		_play_playlist_item(false)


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
## Satu nama bisa punya beberapa variasi: chop_1.wav, chop_2.wav, ... dipilih acak (tidak sama dua kali berturut-turut).
func play_sfx(sfx_name: String, pitch_jitter: float = 0.0, volume_db: float = 0.0) -> void:
	var variants: Array[AudioStream] = _get_variants(SFX_DIR, sfx_name)
	if variants.is_empty():
		return
	var pick: int = randi() % variants.size()
	if variants.size() > 1 and pick == int(_last_variant.get(sfx_name, -1)):
		pick = (pick + 1 + randi() % (variants.size() - 1)) % variants.size()
	_last_variant[sfx_name] = pick
	var stream: AudioStream = variants[pick]
	volume_db += float(SFX_VOLUME_DB.get(sfx_name, 0.0))
	var voice: AudioStreamPlayer = _free_sfx_player()
	voice.stream = stream
	voice.volume_db = volume_db
	voice.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	voice.play()


## Suara berulang yang menempel pada sebuah node 2D (mis. api yang membakar pohon). Suaranya
## berasal dari posisi node itu dan hilang bersama node-nya. Panggil stop_loop() untuk menghentikan.
func play_loop_2d(owner_node: Node2D, sfx_name: String, volume_db: float = 0.0, max_distance: float = 1200.0) -> AudioStreamPlayer2D:
	var variants: Array[AudioStream] = _get_variants(SFX_DIR, sfx_name)
	if variants.is_empty():
		return null
	var stream: AudioStream = variants[0]
	if "loop" in stream:
		stream.set("loop", true)
	var loop_player := AudioStreamPlayer2D.new()
	loop_player.stream = stream
	loop_player.bus = "SFX"
	loop_player.max_distance = max_distance
	loop_player.volume_db = volume_db + float(SFX_VOLUME_DB.get(sfx_name, 0.0))
	_set_playback_type(loop_player, SFX_AS_SAMPLE)
	owner_node.add_child(loop_player)
	if OS.has_feature("web") and SFX_AS_SAMPLE:
		# di web, memulai sample dari titik acak (seek) tidak andal, jadi mulai dari awal
		loop_player.play()
	else:
		loop_player.play(randf() * maxf(stream.get_length() - 5.0, 0.0)) # mulai dari titik acak
	return loop_player


func stop_loop(loop_player: AudioStreamPlayer2D, fade_seconds: float = 0.4) -> void:
	if loop_player == null or not is_instance_valid(loop_player):
		return
	var tween := loop_player.create_tween()
	tween.tween_property(loop_player, "volume_db", -40.0, fade_seconds)
	tween.tween_callback(loop_player.queue_free)


# ---------------------------------------------------------------- suara bicara

## Dipanggil balon dialog tiap huruf diketik. text = teks baris yang tampil, index = huruf ke-berapa.
func play_dialogue_voice(speaker: String, text: String, index: int) -> void:
	if index < 0 or index >= text.length():
		return
	var letter: String = text[index]
	var voice: Dictionary = VOICES.get(speaker, {})
	if voice.is_empty():
		if index % 2 == 0 and letter != " ":
			play_sfx("dialogue_blip", 0.1) # suara umum untuk karakter lain
		return
	
	var clips: Array[AudioStream] = _get_variants(VOICE_DIR, str(voice["id"]))
	if clips.is_empty():
		return
	var pitch: float = _voice_pitch(text, index, letter, float(voice.get("pitch", 1.0)))
	var volume_db: float = float(voice.get("volume_db", 0.0))
	
	if str(voice["mode"]) == "letter":
		if letter in [" ", ",", ".", "!", "?", "-", "\n"] or index % int(voice.get("every", 2)) != 0:
			return
		# huruf yang sama selalu memilih bunyi yang sama, jadi terdengar seperti "bahasa" sendiri
		var clip: AudioStream = clips[letter.unicode_at(0) % clips.size()]
		_voice_player.stream = clip
		_voice_player.pitch_scale = pitch
		_voice_player.volume_db = volume_db
		_voice_player.play() # memotong bunyi sebelumnya
	else:
		var starts_word: bool = index == 0 or text[index - 1] == " "
		var now: float = Time.get_ticks_msec() / 1000.0
		if not starts_word or now - _last_voice_time < float(voice.get("min_interval", 0.3)):
			return
		_last_voice_time = now
		var chirp: AudioStream = clips[_voice_step % clips.size()]
		_voice_step += 1
		var player: AudioStreamPlayer = _free_sfx_player()
		player.stream = chirp
		player.pitch_scale = pitch + randf_range(-0.05, 0.05)
		player.volume_db = volume_db
		player.play()


# Intonasi: tiap huruf sedikit berbeda nadanya; akhir kalimat tanya naik, seru makin semangat, titik turun
func _voice_pitch(text: String, index: int, letter: String, base: float) -> float:
	var progress: float = float(index) / float(maxi(text.length(), 1))
	var tail: String = text.strip_edges().right(1)
	var pitch: float = base + float((letter.unicode_at(0) % 7) - 3) * 0.025
	if tail == "?":
		pitch += 0.30 * pow(progress, 3.0)
	elif tail == "!":
		pitch += 0.12 * progress
	elif text.strip_edges().ends_with("..."):
		pitch -= 0.18 * progress
	elif tail == ".":
		pitch -= 0.08 * pow(progress, 3.0)
	return clampf(pitch, 0.5, 2.0)


func _free_sfx_player() -> AudioStreamPlayer:
	for candidate in _sfx_players:
		if not candidate.playing:
			return candidate
	return _sfx_players[0]


func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node.has_meta("no_click_sound"):
		if not node.pressed.is_connected(_on_any_button_pressed):
			node.pressed.connect(_on_any_button_pressed)


func _on_any_button_pressed() -> void:
	play_sfx("ui_click")


# ---------------------------------------------------------------- internal

## Pilih playback type sebelum play() pertama. Hanya berpengaruh di web export;
## di platform lain Godot tetap memakai Stream seperti biasa.
func _set_playback_type(player: Node, as_sample: bool) -> void:
	if not OS.has_feature("web"):
		return # di desktop / editor biarkan Godot memakai Stream biasa
	var type: int = AudioServer.PLAYBACK_TYPE_SAMPLE if as_sample else AudioServer.PLAYBACK_TYPE_STREAM
	player.set("playback_type", type)


## Muat semua audio yang terdaftar ke cache di awal game.
func _preload_all() -> void:
	for sfx_name in SFX_VOLUME_DB.keys():
		_get_variants(SFX_DIR, str(sfx_name))
	_get_variants(SFX_DIR, "dialogue_blip")
	for voice in VOICES.values():
		_get_variants(VOICE_DIR, str(voice["id"]))
	for entry in SCENE_MUSIC:
		_get_variants(MUSIC_DIR, str(entry[1]))


func _load_icon(icon_name: String) -> Texture2D:
	var path: String = "res://assets/images/icons/%s.png" % icon_name
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


# Kumpulkan "nama" lalu "nama_1", "nama_2", ... sampai tidak ada lagi
func _get_variants(dir: String, base_name: String) -> Array[AudioStream]:
	var key: String = "variants:" + dir + base_name
	if _cache.has(key):
		return _cache[key]
	var result: Array[AudioStream] = []
	var single: AudioStream = _get_stream(dir, base_name)
	if single != null:
		result.append(single)
	var index: int = 1
	while true:
		var numbered: AudioStream = _get_stream(dir, "%s_%d" % [base_name, index])
		if numbered == null:
			break
		result.append(numbered)
		index += 1
	_cache[key] = result
	return result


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
