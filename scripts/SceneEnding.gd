extends Node2D

# Dipakai oleh semua scene ending. Setelah ending, game di-reset dan kembali ke menu awal.

func _on_button_pressed() -> void:
	GameManager.reset_game()
	get_tree().change_scene_to_file("res://scenes/SceneStart.tscn")
