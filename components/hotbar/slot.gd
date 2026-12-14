@tool
extends PanelContainer
signal slot_hovered(index: int)
signal slot_unhovered(index: int)
signal slot_selected(index: int)

@onready var icon_rect = %icon
var slot_index: int = -1
var _style: StyleBoxFlat

# Fungsi pembantu untuk memastikan _style tidak pernah Nil
func _get_style() -> StyleBoxFlat:
	if _style == null:
		var base_style = get_theme_stylebox("panel")
		if base_style is StyleBoxFlat:
			_style = base_style.duplicate()
		else:
			_style = StyleBoxFlat.new()
		add_theme_stylebox_override("panel", _style)
	return _style

const IconAnimator = preload("res://scripts/IconAnimator.gd")

func set_icon(icon: Texture2D, item: ItemData = null) -> void:
	if icon == null:
		return
	# Gunakan get_node_or_null agar aman jika dipanggil sebelum _ready()
	var rect = get_node_or_null("%icon")
	if rect:
		rect.texture = icon
		IconAnimator.attach(rect, item)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		slot_selected.emit(slot_index)
		
func _on_mouse_entered() -> void:
	slot_hovered.emit(slot_index)

func _on_mouse_exited() -> void:
	slot_unhovered.emit(slot_index)

func apply_select() -> void:
	var s = _get_style()
	s.border_color = Color.GREEN
	s.set_border_width_all(2)
	
func apply_hover() -> void:
	var s = _get_style()
	s.set_border_width_all(2)
	s.border_color = Color.BLUE

func apply_unhover() -> void:
	var s = _get_style()
	s.set_border_width_all(1)
	s.border_color = Color.WHITE
