extends Sprite2D
# Latar yang selalu menutupi seluruh layar (proporsi gambar tetap, kelebihan dipotong).


func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	if texture == null:
		return
	var tex_size: Vector2 = texture.get_size()
	var viewport_size: Vector2 = get_viewport_rect().size
	var fit_scale: float = maxf(viewport_size.x / tex_size.x, viewport_size.y / tex_size.y)
	scale = Vector2(fit_scale, fit_scale)
	position = viewport_size / 2.0
