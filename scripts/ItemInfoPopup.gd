extends CanvasLayer
# Pop up informasi untuk item yang punya info_text (mis. Biji Emas, Pisang Emas).
# Dibuat dari charPlayer saat item dipakai; player terkunci selama pop up terbuka.

const IconAnimator = preload("res://scripts/IconAnimator.gd")

var _can_close: bool = false


func show_item(item: ItemData) -> void:
	AudioManager.play_sfx("ui_open")
	layer = 60
	add_to_group("item_info_popup")
	_build_ui(item)
	_lock_player(true)
	# jangan langsung menutup oleh tombol E yang sama yang membuka pop up
	await get_tree().create_timer(0.2).timeout
	_can_close = true


func close() -> void:
	_lock_player(false)
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		get_viewport().set_input_as_handled() # tombol tidak sampai ke game selama terbuka
		if _can_close and event.pressed and not event.echo and (
				event.is_action_pressed("ui_cancel") or event.is_action_pressed("basic_attack") or event.is_action_pressed("ui_accept")):
			close()


func _lock_player(locked: bool) -> void:
	for player in get_tree().get_nodes_in_group("player"):
		if player.has_method("set_input_locked"):
			player.set_input_locked(locked)


func _build_ui(item: ItemData) -> void:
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
	style.content_margin_left = 28.0
	style.content_margin_right = 28.0
	style.content_margin_top = 20.0
	style.content_margin_bottom = 20.0
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(540, 0)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	
	# judul: ikon item + nama + tombol x
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	box.add_child(header)
	if item.icon != null:
		var picture := TextureRect.new()
		picture.texture = item.icon
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2(64, 64)
		header.add_child(picture)
		IconAnimator.attach(picture, item)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_child(titles)
	var title := Label.new()
	title.text = item.item_name
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.96, 0.71, 0.27))
	titles.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Informasi"
	subtitle.add_theme_font_size_override("font_size", 16)
	subtitle.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	titles.add_child(subtitle)
	var close_button := Button.new()
	close_button.text = "x"
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.custom_minimum_size = Vector2(38, 38)
	close_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close_button.pressed.connect(close)
	header.add_child(close_button)
	
	box.add_child(HSeparator.new())
	
	var body := Label.new()
	body.text = item.info_text
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(480, 0)
	body.add_theme_font_size_override("font_size", 22)
	box.add_child(body)
