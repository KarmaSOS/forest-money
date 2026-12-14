extends Node2D
# Skala dan tengahkan seluruh isi scene supaya latar menutupi layar penuh
# (tidak ada area abu-abu di kiri/kanan atau atas/bawah, di ukuran window berapa pun).
# Tombol dll. ikut diskala sehingga posisinya tetap pas di atas gambar.

@export var background_path: NodePath = ^"MainMenu"


func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var bg := get_node_or_null(background_path) as Sprite2D
	if bg == null or bg.texture == null:
		return
	var bg_size: Vector2 = bg.texture.get_size() * bg.scale
	var viewport_size: Vector2 = get_viewport_rect().size
	var fit_scale: float = maxf(viewport_size.x / bg_size.x, viewport_size.y / bg_size.y)
	scale = Vector2(fit_scale, fit_scale)
	position = viewport_size / 2.0 - bg.position * fit_scale
