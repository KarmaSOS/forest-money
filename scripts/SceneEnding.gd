extends Control

const DIALOGUE_RES = preload("res://data/endings.dialogue")

const SIREN_PATH: String = "res://assets/audio/sfx/siren.ogg"

# siren = true: sirine berbunyi saat baris dialog terakhir muncul ("sebelum ending berakhir").
# Untuk menaruhnya di baris lain, set siren = false lalu tulis di endings.dialogue:
#   do AudioManager.play_sfx("siren")
const ENDING_DATA: Dictionary = {
	"TEBANG_TUA_TANAM_LAGI": {
		"title": "first_ending",
		"bg_path": "res://assets/images/endings/Ending1.png",
		"sound_path": "res://assets/audio/music/ending_tanam.ogg",
		"siren": false,
	},
	"BAKAR_HUTAN": {
		"title": "second_ending",
		"bg_path": "res://assets/images/endings/Ending2.png",
		"sound_path": "res://assets/audio/music/ending_bakar.ogg",
		"siren": true,
	},
	"TEBANG_LIAR": {
		"title": "third_ending",
		"bg_path": "res://assets/images/endings/Ending3.png",
		"sound_path": "res://assets/audio/music/ending_liar.ogg",
		"siren": true,
	},
	"GAGAL_SURVIVE": {
		"title": "fourth_ending",
		"bg_path": "res://assets/images/endings/Ending4.png",
		"sound_path": "res://assets/audio/music/ending_liar.ogg",
		"siren": false,
	},
}

# Node lama "Background" (Sprite2D) tidak dipakai lagi untuk gambar; cukup disembunyikan.
# Boleh dibiarkan di scene atau dihapus (kalau dihapus, ubah baris ini jadi get_node_or_null).
@onready var old_bg_node: CanvasItem = get_node_or_null("%Background") as CanvasItem
@onready var audio_node: AudioStreamPlayer2D = %EndingAudio

var _bg_rect: TextureRect
var _leaving: bool = false
var _siren_enabled: bool = false
var _siren_started: bool = false


func _ready() -> void:
	if has_node("/root/AudioManager") and AudioManager.has_method("stop_bgm"):
		AudioManager.stop_bgm()

	if old_bg_node != null:
		old_bg_node.hide()

	_add_backdrop_and_background()

	var key: String = DayCycle.ending if ENDING_DATA.has(DayCycle.ending) else "TEBANG_TUA_TANAM_LAGI"
	var data: Dictionary = ENDING_DATA[key]

	if data["bg_path"] != "" and ResourceLoader.exists(data["bg_path"]):
		_bg_rect.texture = load(data["bg_path"])

	if data["sound_path"] != "" and ResourceLoader.exists(data["sound_path"]):
		audio_node.stream = load(data["sound_path"])
		if AudioServer.get_bus_index("Music") != -1:
			audio_node.bus = "Music" # tombol musik on/off ikut mematikan musik ending
		audio_node.set("playback_type", AudioServer.PLAYBACK_TYPE_STREAM) # musik panjang: jangan sebagai sample di web
		audio_node.play()

	_siren_enabled = bool(data.get("siren", false))
	DialogueManager.got_dialogue.connect(_on_got_dialogue)
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)
	DialogueManager.show_dialogue_balloon(DIALOGUE_RES, data["title"])


# Lapisan paling belakang: hitam polos, lalu gambar ending di atasnya.
# Gambar memakai TextureRect Full Rect + "Keep Aspect Covered", jadi otomatis menutupi
# seluruh layar (proporsi tetap, kelebihan terpotong) dan ikut berubah saat window di-resize,
# tanpa hitungan posisi/skala manual.
func _add_backdrop_and_background() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -10
	add_child(layer)

	var black := ColorRect.new()
	black.color = Color.BLACK
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(black)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_bg_rect = TextureRect.new()
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR # foto kecil diperbesar: halus, bukan kotak-kotak
	layer.add_child(_bg_rect)
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


# Sirine berbunyi saat baris dialog terakhir muncul
func _on_got_dialogue(line: DialogueLine) -> void:
	if not _siren_enabled or _siren_started or line == null:
		return
	if line.next_id in ["end", "end!", ""]:
		_start_siren()


func _start_siren() -> void:
	_siren_started = true
	if not ResourceLoader.exists(SIREN_PATH):
		return
	var siren := AudioStreamPlayer.new()
	siren.stream = load(SIREN_PATH)
	siren.bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
	siren.volume_db = -4.0
	siren.set("playback_type", AudioServer.PLAYBACK_TYPE_STREAM)
	add_child(siren) # ikut hilang saat scene ending ditutup
	siren.play()


# Dialog ending selesai -> minta kembali ke halaman awal. Pekerjaan sebenarnya (pindah scene
# dan reset game) dijaga oleh autoload DayCycle, bukan oleh scene ini.
func _on_dialogue_ended(_resource: DialogueResource) -> void:
	if _leaving:
		return
	_leaving = true
	DayCycle.request_exit_to_start()
	GameManager.goto_scene(DayCycle.START_SCENE)
