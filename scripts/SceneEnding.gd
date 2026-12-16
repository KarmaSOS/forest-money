extends Control

const DIALOGUE_RES = preload("res://data/endings.dialogue")

const ENDING_DATA: Dictionary = {
	"TEBANG_TUA_TANAM_LAGI": {
		"title": "first_ending",
		"bg_path": "", 
		"sound_path": "res://assets/audio/music/ending_tanam.ogg",
	},
	"BAKAR_HUTAN": {
		"title": "second_ending",
		"bg_path": "",
		"sound_path": "res://assets/audio/music/ending_bakar.ogg",
	},
	"TEBANG_LIAR": {
		"title": "third_ending",
		"bg_path": "",
		"sound_path": "res://assets/audio/music/ending_liar.ogg",
	},
	"GAGAL_SURVIVE": {
		"title": "fourth_ending",
		"bg_path": "",
		"sound_path": "res://assets/audio/music/ending_liar.ogg",
	},
}

@onready var bg_node: Sprite2D = %Background
@onready var audio_node: AudioStreamPlayer2D = %EndingAudio


func _ready() -> void:
	if has_node("/root/AudioManager") and AudioManager.has_method("stop_bgm"):
		AudioManager.stop_bgm()
	
	var key: String = DayCycle.ending if ENDING_DATA.has(DayCycle.ending) else "TEBANG_TUA_TANAM_LAGI"
	var data: Dictionary = ENDING_DATA[key]
	
	if data["bg_path"] != "" and ResourceLoader.exists(data["bg_path"]):
		bg_node.texture = load(data["bg_path"])
	
	if data["sound_path"] != "" and ResourceLoader.exists(data["sound_path"]):
		audio_node.stream = load(data["sound_path"])
		audio_node.play()
	
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)
	DialogueManager.show_dialogue_balloon(DIALOGUE_RES, data["title"])


func _on_dialogue_ended(_resource: DialogueResource) -> void:
	await get_tree().create_timer(1.0).timeout
	DayCycle.reset()
	GameManager.goto_scene("res://scenes/SceneIntro.tscn")
