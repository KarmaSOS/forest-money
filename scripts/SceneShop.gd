class_name SceneShop
extends CanvasLayer

const ITEM_CARD: PackedScene = preload("res://components/ItemCard.tscn")
@onready var btn_types: Array[Button] = [%type_all, %type_tools, %type_material]
@onready var btn_close: Button = %close_shop
@onready var items_grid: GridContainer = %items
@onready var spinbox_quantity: SpinBox = %quantity
@onready var quantity_field: LineEdit = spinbox_quantity.get_line_edit()
var quantity: int = 1

@export var types: Array[String]= ["all", "tool", "material"]

var _toast: Control = null

@onready var btn_buy: Button = %buy
@onready var label_total_price: Label = %total_price
var total_price: int = 0

var selected_card: ItemCard = null
var selected_item: ItemData = null

#ketika card dipilih
func _on_card_selected(current_card: ItemCard, item_data: ItemData) -> void:
	# item terkunci tidak bisa dipilih
	if not GameManager.is_item_unlocked(item_data.id):
		return
	
	if selected_card == current_card:
		reset_shop()
		return
		
	if selected_card != null:
		selected_card.set_selected(false)
		
	reset_shop()
	selected_card = current_card
	selected_item = item_data
	selected_card.set_selected(true)
	spinbox_quantity.editable=true
	count_total_price()
	
#koneksikan semua sinyal dan refresh item
func _ready() -> void:
	quantity_field.text_changed.connect(_on_quantity_text_changed)
	quantity_field.placeholder_text = "1"
	
	spinbox_quantity.editable = false
	
	var count: int = mini(btn_types.size(), types.size())
	for i in range(count):
		btn_types[i].pressed.connect(_on_filter_pressed.bind(types[i]))

	btn_close.pressed.connect(_on_close_pressed)

	_refresh_items(types[0])

func open_shop() -> void:
	AudioManager.play_sfx("shop_open")
	show()
	_refresh_items("all")
#
func _on_filter_pressed(item_type: String) -> void:
	_refresh_items(item_type)


func _on_close_pressed() -> void:
	AudioManager.play_sfx("shop_close")
	hide()


func _refresh_items(item_type: String) -> void:
	selected_card = null
	selected_item = null
	spinbox_quantity.editable = false
	
	if items_grid == null:
		push_warning("SceneShop2: Node 'Items' (GridContainer) tidak ditemukan.")
		return

	# bersihkan grid
	for child in items_grid.get_children():
		child.queue_free()

	# ambil daftar item dari db 
	# hanya item yang dijual di shop; item yang masih terkunci (mis. bensin/korek
	# sebelum misi diterima) disembunyikan
	var items: Array[ItemData] = []
	for item in ItemDatabase.get_shop_items(item_type):
		if GameManager.is_item_unlocked(item.id):
			items.append(item)

	# generate card
	for item in items:
		#check instance 
		if ITEM_CARD == null:
			push_warning("SceneShop2: ITEM_CARD belum di-preload")
			return
		
#		generate item
		var card := ITEM_CARD.instantiate()
		items_grid.add_child(card)

		if card.has_method("setup"):
			card.setup(item, true)

		if card.has_signal("card_selected"):
			card.card_selected.connect(_on_card_selected)


func _on_buy_pressed() -> void:
	if selected_item == null:
		print("no item selected")
		return
		
	var bought_name: String = selected_item.item_name
	var bought_quantity: int = quantity
	if GameManager.buy_item(selected_item.id, quantity):
		print("Berhasil membeli: ", bought_name)
		AudioManager.play_sfx("buy")
		_show_toast("Berhasil membeli %s x%d" % [bought_name, bought_quantity], true)
		reset_shop()
		
	else:
		AudioManager.play_sfx("buy_fail")
		_show_toast("Gagal membeli: gold tidak cukup atau stok habis", false)
	
	count_total_price()
		
	


# Pemberitahuan kecil di atas layar, hilang sendiri (pengganti kotak "Berhasil" yang besar)
func _show_toast(text: String, success: bool) -> void:
	if is_instance_valid(_toast):
		_toast.queue_free()
	
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.32, 0.17, 0.96) if success else Color(0.42, 0.12, 0.12, 0.96)
	style.border_color = Color(0.45, 0.85, 0.55) if success else Color(0.9, 0.45, 0.45)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 18)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	
	# layar penuh -> baris di atas -> panel di tengah (tidak terpotong di sisi kiri)
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	row.offset_top = 40.0
	row.add_child(panel)
	_toast = root
	
	root.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(root, "modulate:a", 1.0, 0.15)
	tween.tween_interval(1.4)
	tween.tween_property(root, "modulate:a", 0.0, 0.35)
	tween.tween_callback(root.queue_free)


func count_total_price() -> void:
	print("recount")
	if selected_card == null:
		return
	total_price = quantity * selected_item.price
	
	if total_price > GameManager.money:
		label_total_price.add_theme_color_override("font_color", Color.RED)
	else:
		label_total_price.add_theme_color_override("font_color", Color.GREEN)
	
	if total_price <= 0 or quantity <= 0:
		label_total_price.add_theme_color_override("font_color", Color.RED)
		
	label_total_price.text = str(total_price)
	
	
func _on_quantity_text_changed(value: String) -> void:
	print("text changed")
	if value.is_valid_int():
		quantity = int(value)
	else: 
		quantity = 0
	count_total_price()

func _on_quantity_value_changed(value: float) -> void:
	quantity = int(value)
	count_total_price()
	
func reset_shop() -> void:
	if selected_card: selected_card.set_selected(false)
	selected_card = null
	selected_item = null
	quantity_field.text = ""
	quantity_field.placeholder_text = "1"
	quantity = 1
	spinbox_quantity.value = 1
	spinbox_quantity.editable=true
	total_price = 0
	label_total_price.text = "0"
	
