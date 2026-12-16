extends Node2D
# Layar ringkasan malam. Layar sudah menghitam (transisi tidur), lalu rincian hari muncul
# satu per satu: kiri = keterangan, kanan = jumlah gold, paling bawah = total.
# Tombol "Hari Berikutnya >" di kanan bawah muncul setelah semuanya tampil.

const CHEVRON: Texture2D = preload("res://assets/images/icons/chevron_right.png")

const COLOR_TEXT := Color(0.93, 0.93, 0.93)
const COLOR_DIM := Color(0.62, 0.62, 0.66)
const COLOR_PLUS := Color(0.55, 0.9, 0.6)
const COLOR_MINUS := Color(0.96, 0.52, 0.46)
const COLOR_GOLD := Color(0.96, 0.71, 0.27)

var _result: Dictionary = {}
var _next_button: Button
var _ready_for_next: bool = false


func _ready() -> void:
	_result = DayCycle.settle_night()
	_build_ui(_result)


func _unhandled_input(event: InputEvent) -> void:
	if _ready_for_next and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_on_next_pressed()


# ---------------------------------------------------------------- tampilan

func _build_ui(r: Dictionary) -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	
	var black := ColorRect.new()
	black.color = Color.BLACK
	layer.add_child(black)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	var center := CenterContainer.new()
	layer.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(760, 0)
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	
	var lines: Array[Control] = []
	var sound_for: Array[String] = []   # bunyi saat tiap baris muncul
	
	var title := _label("Hari %d Berakhir" % int(r["day"]), 42, COLOR_GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	lines.append(title); sound_for.append("summary_line")
	
	var revenue: int = int(r["revenue"])
	var mandatory: int = int(r["mandatory"])
	var random_cost: int = int(r["random"])
	
	var rows: Array = []
	rows.append([_row("Penjualan kayu (%d batang)" % int(r["logs"]), "+%d" % revenue, COLOR_PLUS if revenue > 0 else COLOR_DIM), "coin" if revenue > 0 else "summary_line"])
	rows.append([_row("Pengeluaran wajib", "-%d" % mandatory, COLOR_MINUS), "summary_line"])
	if random_cost > 0:
		rows.append([_row(str(r["random_event"]), "-%d" % random_cost, COLOR_MINUS), "summary_line"])
	for entry in rows:
		box.add_child(entry[0])
		lines.append(entry[0]); sound_for.append(entry[1])
	
	var rule := ColorRect.new()
	rule.color = Color(1, 1, 1, 0.55)
	rule.custom_minimum_size = Vector2(0, 2)
	box.add_child(rule)
	lines.append(rule); sound_for.append("")
	
	var net: int = revenue - mandatory - random_cost
	var total := _row("Total", ("+%d" % net) if net >= 0 else str(net), COLOR_PLUS if net >= 0 else COLOR_MINUS, 34)
	box.add_child(total)
	lines.append(total); sound_for.append("summary_total")
	
	var balance := _row("Saldo gold sekarang", str(int(r["final_gold"])), COLOR_DIM, 22)
	box.add_child(balance)
	lines.append(balance); sound_for.append("")
	
	if not bool(r["survived"]):
		var warning := _label("Gold tidak cukup untuk membayar pengeluaran.", 24, COLOR_MINUS)
		warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(warning)
		lines.append(warning); sound_for.append("")
	
	# tombol hari berikutnya (kanan bawah, ada panah)
	var is_ending: bool = str(r.get("ending", "")) != ""
	_next_button = Button.new()
	_next_button.text = "Lanjutkan" if is_ending else "Hari Berikutnya"
	_next_button.icon = CHEVRON
	_next_button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_next_button.focus_mode = Control.FOCUS_NONE
	_next_button.flat = true
	_next_button.add_theme_font_size_override("font_size", 28)
	_next_button.add_theme_color_override("font_color", COLOR_TEXT)
	_next_button.add_theme_color_override("font_hover_color", COLOR_GOLD)
	_next_button.add_theme_color_override("font_pressed_color", COLOR_GOLD)
	_next_button.add_theme_color_override("icon_normal_color", COLOR_TEXT)
	_next_button.add_theme_color_override("icon_hover_color", COLOR_GOLD)
	_next_button.add_theme_constant_override("h_separation", 8) # jarak teks ke panah
	_next_button.pressed.connect(_on_next_pressed)
	# kontainer layar penuh dengan margin; tombol menempel di pojok kanan bawah dan selebar isinya
	# (teks tepat di sebelah panah)
	var corner := MarginContainer.new()
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner.add_theme_constant_override("margin_right", 48)
	corner.add_theme_constant_override("margin_bottom", 36)
	layer.add_child(corner)
	corner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_next_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_next_button.size_flags_vertical = Control.SIZE_SHRINK_END
	corner.add_child(_next_button)
	_next_button.modulate.a = 0.0
	_next_button.disabled = true
	
	_play_reveal(lines, sound_for)


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


# Satu baris: keterangan di kiri, jumlah di kanan
func _row(description: String, amount: String, amount_color: Color, size: int = 28) -> HBoxContainer:
	var line := HBoxContainer.new()
	var left := _label(description, size, COLOR_TEXT if size >= 28 else COLOR_DIM)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(left)
	var right := _label(amount, size, amount_color)
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(right)
	return line


# Baris muncul pelan-pelan satu per satu setelah jeda gelap
func _play_reveal(lines: Array[Control], sound_for: Array[String]) -> void:
	for line in lines:
		line.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_interval(1.0) # layar gelap sebentar dulu
	for i in range(lines.size()):
		if sound_for[i] != "":
			tween.tween_callback(AudioManager.play_sfx.bind(sound_for[i]))
		tween.tween_property(lines[i], "modulate:a", 1.0, 0.35)
		tween.tween_interval(0.35)
	tween.tween_property(_next_button, "modulate:a", 1.0, 0.4)
	tween.tween_callback(_enable_next)


func _enable_next() -> void:
	_ready_for_next = true
	_next_button.disabled = false
	# panah bergerak pelan ke kanan-kiri
	var pulse := create_tween().set_loops()
	pulse.tween_method(func(v: float) -> void: _next_button.add_theme_constant_override("h_separation", int(v)), 8.0, 14.0, 0.6)
	pulse.tween_method(func(v: float) -> void: _next_button.add_theme_constant_override("h_separation", int(v)), 14.0, 8.0, 0.6)


# ---------------------------------------------------------------- lanjut

func _on_next_pressed() -> void:
	if not _ready_for_next:
		return
	_ready_for_next = false
	_next_button.disabled = true
	
	var ending: String = str(_result.get("ending", ""))
	if ending != "":
		DayCycle.finish_game(ending)
		return
	
	GameManager.wake_fade_pending = true # hutan muncul dari layar hitam
	DayCycle.begin_next_day()
	GameManager.go_back()
