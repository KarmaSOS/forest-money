extends Node2D
# NPC yang menawarkan misi "bakar hutan". Muncul di hari tertentu (lihat GameBalance.NPC_DAYS).
# Tekan "interact" (F) saat dekat untuk membuka dialog.

@export var balloon_scene: PackedScene
## File dialog yang dibaca saat berbicara dengan NPC
@export_file("*.dialogue") var dialogue_path: String = "res://scenes/dialogues/MissionNpc.dialogue"
## Judul (~) di file dialog untuk pertemuan pertama / ketika misi sudah diterima
@export var first_cue: String = "start"
## Kosongkan untuk NPC yang selalu memakai first_cue (mis. hewan, Goddess)
@export var accepted_cue: String = "already_accepted"
## > 0: NPC melayang naik-turun sejauh ini (piksel)
@export var bob_height: float = 0.0
## Kalau diisi: setelah dialog di hari ini selesai dan flag "vanish_unless_flag" belum aktif,
## NPC menghilang dan flag "vanish_flag" diaktifkan (dipakai Mysterious Figure di hari 7)
@export var vanish_on_day: int = 0
@export var vanish_unless_flag: String = "mission_accepted"
@export var vanish_flag: String = "figure_rejected_final"
## true = hanya menghilang kalau kerusakan hutan belum melewati batas (Goddess hanya muncul untuk hutan yang sehat)
@export var vanish_requires_healthy_forest: bool = false
## Kalau diisi: NPC langsung menghilang setelah dialog selesai jika flag ini aktif
## (diaktifkan dari file dialog lewat: do GameManager.set_flag("nama_flag"))
@export var vanish_if_flag: String = ""
## true = NPC langsung menghilang setelah dialog selesai (hewan pemberi petunjuk). Flag "vanish_flag" dicatat
## supaya NPC tidak muncul lagi kalau scene dimuat ulang di hari yang sama.
@export var vanish_after_dialogue: bool = false

signal vanished

@onready var hint_button: Button = $Interact
@onready var sprite: Node2D = $Sprite2D

var is_nearby: bool = false
var is_talking: bool = false


var _base_sprite_y: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	_base_sprite_y = sprite.position.y
	_set_nearby(false)
	set_process(bob_height > 0.0)


func _process(delta: float) -> void:
	_time += delta
	sprite.position.y = _base_sprite_y + sin(_time * 2.0) * bob_height


func _unhandled_input(event: InputEvent) -> void:
	if not is_nearby or is_talking:
		return
	if event.is_action_pressed("interact"):
		_on_interact_pressed()
		get_viewport().set_input_as_handled()


func _on_body_entered(body: Node2D) -> void:
	if _is_player(body):
		_set_nearby(true)


func _on_body_exited(body: Node2D) -> void:
	if _is_player(body):
		_set_nearby(false)


func _on_interact_pressed() -> void:
	if not is_nearby or is_talking:
		return
	
	var resource := load(dialogue_path) as DialogueResource
	if resource == null or balloon_scene == null:
		push_warning("MissionNpc: file dialog atau balloon tidak ditemukan: " + dialogue_path)
		return
	
	is_talking = true
	hint_button.hide()
	_lock_player(true)
	
	var balloon := balloon_scene.instantiate()
	get_tree().current_scene.add_child(balloon)
	balloon.tree_exited.connect(_on_dialogue_closed)
	
	var cue: String = first_cue
	if accepted_cue != "" and GameManager.has_flag("mission_accepted"):
		cue = accepted_cue
	balloon.start(resource, cue)


func _on_dialogue_closed() -> void:
	if not is_inside_tree():
		return # scene sedang berganti
	is_talking = false
	_lock_player(false)
	hint_button.visible = is_nearby
	_check_vanish()


func _check_vanish() -> void:
	if vanish_after_dialogue:
		if vanish_flag != "":
			GameManager.set_flag(vanish_flag)
		_fade_away()
		return
	if vanish_if_flag != "" and GameManager.has_flag(vanish_if_flag):
		_fade_away()
		return
	if vanish_on_day <= 0 or GameManager.day != vanish_on_day:
		return
	if GameManager.has_flag(vanish_unless_flag):
		return
	if vanish_requires_healthy_forest and not ForestManager.is_forest_healthy():
		return
	GameManager.set_flag(vanish_flag)
	vanished.emit()
	_fade_away()


func _fade_away() -> void:
	hint_button.hide()
	set_process(false)
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.8)
	tween.tween_callback(queue_free)


func _lock_player(locked: bool) -> void:
	for player in get_tree().get_nodes_in_group("player"):
		if player.has_method("set_input_locked"):
			player.set_input_locked(locked)


func _is_player(body: Node2D) -> bool:
	return body.is_in_group("player") or body.name == "Player"


func _set_nearby(active: bool) -> void:
	is_nearby = active
	hint_button.visible = active and not is_talking
