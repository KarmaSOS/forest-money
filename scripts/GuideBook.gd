extends CanvasLayer
# Buku panduan: beberapa halaman, isinya ada di data/guidePages.gd

const GuidePages = preload("res://data/guidePages.gd")

var _page: int = 0
var _title: Label
var _content: VBoxContainer
var _page_label: Label
var _prev_button: Button
var _next_button: Button


func _ready() -> void:
	layer = 50
	_build_ui()
	hide()


func open() -> void:
	AudioManager.play_sfx("ui_open")
	_page = 0
	_refresh()
	show()
	_lock_player(true)


func close() -> void:
	hide()
	_lock_player(false)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		close()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("move_left"):
		_change_page(-1)
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("move_right"):
		_change_page(1)
	if event is InputEventKey:
		get_viewport().set_input_as_handled() # selama terbuka, tombol tidak sampai ke game


func _change_page(step: int) -> void:
	_page = clampi(_page + step, 0, GuidePages.PAGES.size() - 1)
	_refresh()


func _refresh() -> void:
	var page: Dictionary = GuidePages.PAGES[_page]
	_title.text = str(page["title"])
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	match str(page.get("type", "text")):
		"controls":
			_build_controls(page)
		"trees":
			_build_trees(page)
		_:
			_build_text(page)
	_page_label.text = "%d / %d" % [_page + 1, GuidePages.PAGES.size()]
	_prev_button.disabled = _page == 0
	_next_button.disabled = _page == GuidePages.PAGES.size() - 1


# Tombol di kiri, fungsinya mentok ke kanan
func _build_controls(page: Dictionary) -> void:
	for row in page["rows"]:
		var line := HBoxContainer.new()
		line.custom_minimum_size = Vector2(0, 38)
		var key := Label.new()
		key.text = str(row[0])
		key.add_theme_font_size_override("font_size", 22)
		key.add_theme_color_override("font_color", Color(0.96, 0.71, 0.27))
		line.add_child(key)
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(spacer)
		var action := Label.new()
		action.text = str(row[1])
		action.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		action.add_theme_font_size_override("font_size", 20)
		line.add_child(action)
		_content.add_child(line)
		var separator := HSeparator.new()
		separator.modulate = Color(1, 1, 1, 0.25)
		_content.add_child(separator)


# Gambar pohon + nama + keterangan
func _build_trees(page: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(row)
	for tree in page["trees"]:
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 4)
		row.add_child(column)
		var picture := TextureRect.new()
		picture.texture = load(str(tree["image"])) as Texture2D
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2(128, 128)
		column.add_child(picture)
		var tree_name := Label.new()
		tree_name.text = str(tree["name"])
		tree_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tree_name.add_theme_font_size_override("font_size", 20)
		column.add_child(tree_name)
		var note := Label.new()
		note.text = str(tree["note"])
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.add_theme_font_size_override("font_size", 16)
		var bad: bool = bool(tree.get("bad", false))
		note.add_theme_color_override("font_color", Color(0.95, 0.45, 0.4) if bad else Color(0.5, 0.9, 0.55))
		column.add_child(note)
	var footer := Label.new()
	footer.text = str(page.get("footer", ""))
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 20)
	_content.add_child(footer)


func _build_text(page: Dictionary) -> void:
	var body := RichTextLabel.new()
	body.bbcode_enabled = true
	body.scroll_active = false
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_font_size_override("normal_font_size", 20)
	body.add_theme_font_size_override("bold_font_size", 20)
	body.text = str(page["body"])
	_content.add_child(body)


func _lock_player(locked: bool) -> void:
	for player in get_tree().get_nodes_in_group("player"):
		if player.has_method("set_input_locked"):
			player.set_input_locked(locked)


func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(130, 36)
	return button


func _build_ui() -> void:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_STOP # klik tidak tembus ke game
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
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
	style.content_margin_left = 30.0
	style.content_margin_right = 30.0
	style.content_margin_top = 22.0
	style.content_margin_bottom = 22.0
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(680, 400)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	
	var header := HBoxContainer.new()
	box.add_child(header)
	_title = Label.new()
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.add_theme_font_size_override("font_size", 30)
	_title.add_theme_color_override("font_color", Color(0.96, 0.71, 0.27))
	header.add_child(_title)
	var close_button := Button.new()
	close_button.text = "x"
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.custom_minimum_size = Vector2(38, 38)
	close_button.pressed.connect(close)
	header.add_child(close_button)
	box.add_child(HSeparator.new())
	
	_content = VBoxContainer.new()
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 6)
	box.add_child(_content)
	
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 10)
	box.add_child(nav)
	_prev_button = _make_button("< Sebelumnya")
	_prev_button.pressed.connect(_change_page.bind(-1))
	nav.add_child(_prev_button)
	_page_label = Label.new()
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(_page_label)
	_next_button = _make_button("Berikutnya >")
	_next_button.pressed.connect(_change_page.bind(1))
	nav.add_child(_next_button)
