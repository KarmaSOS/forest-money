extends Node2D
const IconAnimator = preload("res://scripts/IconAnimator.gd")
@onready var sprite = %Sprite2D

# set_item = set_texture + animasi ikon (kalau item punya frame animasi)
func set_item(item: ItemData) -> void:
	await set_texture(item.icon)
	IconAnimator.attach(sprite, item)

func set_texture(icon: Texture2D) -> void:
	if icon != null:
		if not is_node_ready():
			await ready
		sprite.texture = icon
		
		var target_size := Vector2(32, 32)
		sprite.scale = target_size / icon.get_size()
