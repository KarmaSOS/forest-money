extends CanvasLayer

@onready var label: Label = %tutorial_instruction
@export var player: Node2D
@export var target_tree: Node2D
#@export var arrow: Node2D 

var step: int = 0
var texts: Array[String] = [
	"Tekan A / D untuk bergerak",
	"Pergi ke kanan ->",
	"Tekan E untuk menebang pohon"
]

func _ready() -> void:
	if GameManager.day != 1:
		queue_free()
		return
	
	#arrow.visible = false
	label.text = texts[0]

func _process(_delta: float) -> void:
	match step:
		0: # Cek gerak kiri/kanan
			if Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("move_right"):
				_next_step()
				#arrow.visible = true
				#arrow.global_position = target_tree.global_position + Vector2(0, -120)
		1: # Cek jarak ke pohon target
			if is_instance_valid(target_tree) and player.global_position.distance_to(target_tree.global_position) < 80.0:
				#arrow.visible = false
				_next_step()
		2: # Cek pohon target sudah tumbang/hilang
			if not is_instance_valid(target_tree) or target_tree.is_felled:
				visible = false
				set_process(false)
				# Panggil DialogueManager di sini!

func _next_step() -> void:
	step += 1
	if step < texts.size():
		label.text = texts[step]
