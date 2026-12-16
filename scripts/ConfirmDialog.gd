extends CanvasLayer
# Pop up konfirmasi Ya / Tidak. Pemakaian:
#   var dialog := ConfirmDialog.new(); add_child(dialog)
#   dialog.setup("Mau tidur?", "Ya", "Tidak")
#   var yes: bool = await dialog.answered
# Sengaja tidak bisa dijawab dengan Space / Enter (Space = loncat), supaya tidak terpencet tidak sengaja.
# Esc = jawaban "Tidak".

signal answered(yes: bool)

var _answered: bool = false


func setup(message: String, yes_text: String = "Ya", no_text: String = "Tidak") -> void:
	layer = 80
	_build_ui(message, yes_text, no_text)
	_lock_player(true)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event.pressed and not event.echo and event.is_action_pressed("ui_cancel"):
			_answer(false)


func _answer(yes: bool) -> void:
	if _answered:
		return
	_answered = true
	_lock_player(false)
	answered.emit(yes)
	queue_free()


func _lock_player(locked: bool) -> void:
	for player in get_tree().get_nodes_in_group("player"):
		if player.has_method("set_input_locked"):
			player.set_input_locked(locked)


func _build_ui(message: String, yes_text: String, no_text: String) -> void:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.11, 0.09, 0.98)
	style.border_color = Color(0.85, 0.54, 0.13)
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	style.content_margin_left = 40.0
	style.content_margin_right = 40.0
	style.content_margin_top = 28.0
	style.content_margin_bottom = 28.0
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(380, 0)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	panel.add_child(box)
	
	var label := Label.new()
	label.text = message
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 32)
	label.add_theme_color_override("font_color", Color(0.96, 0.71, 0.27))
	box.add_child(label)
	
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 20)
	box.add_child(buttons)
	
	var yes_button := _make_button(yes_text)
	yes_button.set_meta("no_click_sound", true) # yang memanggil punya bunyi sendiri (mis. dengkuran)
	yes_button.pressed.connect(_answer.bind(true))
	buttons.add_child(yes_button)
	var no_button := _make_button(no_text)
	no_button.pressed.connect(_answer.bind(false))
	buttons.add_child(no_button)


func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(130, 46)
	button.add_theme_font_size_override("font_size", 22)
	return button
