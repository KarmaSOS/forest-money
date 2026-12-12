extends Node2D
# NPC yang menawarkan misi "bakar hutan". Muncul di hari tertentu (lihat GameBalance.NPC_DAYS).
# Tekan "interact" (F) saat dekat untuk membuka dialog.

@export var balloon_scene: PackedScene
## File dialog yang dibaca saat berbicara dengan NPC
@export_file("*.dialogue") var dialogue_path: String = "res://scenes/dialogues/MissionNpc.dialogue"
## Judul (~) di file dialog untuk pertemuan pertama / ketika misi sudah diterima
@export var first_cue: String = "start"
@export var accepted_cue: String = "already_accepted"

@onready var hint_button: Button = $Interact

var is_nearby: bool = false
var is_talking: bool = false


func _ready() -> void:
	_set_nearby(false)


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
	
	var cue: String = accepted_cue if GameManager.has_flag("mission_accepted") else first_cue
	balloon.start(resource, cue)


func _on_dialogue_closed() -> void:
	if not is_inside_tree():
		return # scene sedang berganti
	is_talking = false
	_lock_player(false)
	hint_button.visible = is_nearby


func _lock_player(locked: bool) -> void:
	for player in get_tree().get_nodes_in_group("player"):
		if player.has_method("set_input_locked"):
			player.set_input_locked(locked)


func _is_player(body: Node2D) -> bool:
	return body.is_in_group("player") or body.name == "Player"


func _set_nearby(active: bool) -> void:
	is_nearby = active
	hint_button.visible = active and not is_talking
