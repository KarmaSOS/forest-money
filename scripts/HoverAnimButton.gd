extends Button
# Tombol ikon beranimasi: diam di frame pertama, animasi berjalan hanya saat kursor di atasnya.

## Sprite sheet berisi frame berjajar horizontal
@export var sheet: Texture2D
@export var frame_size: Vector2i = Vector2i(62, 64)
## Urutan frame yang dimainkan (indeks di sheet), bolak-balik seperti gif aslinya
@export var sequence: PackedInt32Array = [0, 1, 2, 3, 4, 5, 4, 3, 2, 1]
@export var seconds_per_frame: float = 0.15

var _frames: Array[AtlasTexture] = []
var _time: float = 0.0


func _ready() -> void:
	if sheet == null:
		return
	for i in range(sheet.get_width() / frame_size.x):
		var frame := AtlasTexture.new()
		frame.atlas = sheet
		frame.region = Rect2(i * frame_size.x, 0, frame_size.x, frame_size.y)
		_frames.append(frame)
	icon = _frames[0]
	set_process(false)
	mouse_entered.connect(_on_hover_started)
	mouse_exited.connect(_on_hover_ended)


func _on_hover_started() -> void:
	_time = 0.0
	set_process(true)


func _on_hover_ended() -> void:
	set_process(false)
	if not _frames.is_empty():
		icon = _frames[0]


func _process(delta: float) -> void:
	if _frames.is_empty() or sequence.is_empty():
		return
	_time += delta
	var step: int = int(_time / seconds_per_frame) % sequence.size()
	icon = _frames[sequence[step]]
