extends Node2D
const GameBalance = preload("res://data/gameBalance.gd")

const TREE: PackedScene = preload("uid://b3ibniindnkp")
const NPC_SCENE: PackedScene = preload("res://components/characters/MissionNpc.tscn")
const BIRD_SCENE: PackedScene = preload("res://components/characters/AnimalBird.tscn")
const MONKEY_SCENE: PackedScene = preload("res://components/characters/AnimalMonkey.tscn")
const GODDESS_SCENE: PackedScene = preload("res://components/characters/Goddess.tscn")
const NPC_X: float = 1600.0
const ANIMAL_X: float = 1650.0
const GODDESS_X: float = 500.0 # sisi kiri map, menghadap ke kanan
const SAPLING_TEXTURE: Texture2D = preload("res://assets/images/items/young.png")

@onready var spawn_start: float = %spawnStart.position.x
@onready var spawn_end: float = %spawnEnd.position.x
@onready var ground: float = %spawnStart.position.y
@onready var forest: Node2D = %Forest
@onready var tile_map: TileMapLayer = $TileMapLayer
@onready var player: CharacterBody2D = $Player

func _ready() -> void:
	if ForestManager.active_trees.is_empty():
		ForestManager.generate_daily_forest()
	
	spawn_trees()
	_setup_map_bounds()
	_spawn_npcs()
	ForestManager.tree_planted.connect(_on_tree_planted)
	GameManager.notify.connect(_show_notification)
	if GameManager.wake_fade_pending:
		GameManager.wake_fade_pending = false
		_fade_in_from_black()

func spawn_trees() -> void:
	for data in ForestManager.active_trees:
		var tree := TREE.instantiate()
		tree.tree_type = data["type"]
		tree.set_meta("tree_id", data["id"]) 
		
		var pos_x: float = lerp(spawn_start, spawn_end, data["ratio"])
		tree.position = Vector2(pos_x, ground)
		tree.scale = Vector2(data["scale_x"], data["scale_y"])
		
		forest.add_child(tree)

# benih yang baru ditanam muncul sebagai pohon kecil (hanya visual untuk hari ini)
func _on_tree_planted(world_position: Vector2) -> void:
	var sapling := Sprite2D.new()
	sapling.texture = SAPLING_TEXTURE
	sapling.scale = Vector2(2, 2)
	sapling.position = Vector2(world_position.x, ground - 64.0)
	forest.add_child(sapling)

# Dinding tak terlihat di ujung kiri & kanan map supaya player tidak jatuh keluar,
# dan kamera berhenti di tepi map. Ukuran map mengikuti tile yang terpasang.
func _setup_map_bounds() -> void:
	var rect: Rect2i = tile_map.get_used_rect()
	var tile_width: float = float(tile_map.tile_set.tile_size.x)
	var left: float = tile_map.position.x + rect.position.x * tile_width
	var right: float = tile_map.position.x + rect.end.x * tile_width
	
	_add_wall(left - 50.0)   # dinding kiri (sisi kanan dinding tepat di ujung map)
	_add_wall(right + 50.0)  # dinding kanan
	
	var camera: Camera2D = player.get_node_or_null("Camera2D")
	if camera:
		camera.limit_left = int(left)
		camera.limit_right = int(right)

func _add_wall(center_x: float) -> void:
	var wall := StaticBody2D.new()
	wall.collision_layer = 1
	wall.position = Vector2(center_x, 300.0)
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(100.0, 4000.0)
	shape.shape = rectangle
	wall.add_child(shape)
	add_child(wall)

# Bangun tidur: layar hitam perlahan terang
func _fade_in_from_black() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 150
	add_child(layer)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(black)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tween := create_tween()
	tween.tween_property(black, "color:a", 0.0, 1.3)
	tween.tween_callback(layer.queue_free)

# NPC yang muncul tergantung hari
func _spawn_npcs() -> void:
	var day: int = GameManager.day
	
	# Hari 7: kalau player menolak Mysterious Figure, dia pergi dan Goddess muncul di kiri
	if day == GameBalance.FINAL_DAY and GameManager.has_flag("figure_rejected_final"):
		if not GameManager.has_flag("goddess_done"):
			_add_npc(GODDESS_SCENE.instantiate(), GODDESS_X)
	elif day in GameBalance.NPC_DAYS:
		var figure: Node2D = NPC_SCENE.instantiate()
		if day == GameBalance.FINAL_DAY:
			figure.vanish_on_day = GameBalance.FINAL_DAY
			figure.vanish_requires_healthy_forest = true # tanpa hutan yang sehat, Goddess tidak datang
			figure.vanished.connect(_on_figure_vanished)
		_add_npc(figure, NPC_X)
	
	# Hewan pemberi petunjuk: tiap hari dicek sendiri-sendiri. Muncul kalau kerusakan hutan tidak
	# melewati batas (menanam benih ikut dihitung) dan player belum menerima tawaran Mysterious Figure.
	# Tidak ketemu burung di hari 3 tidak menutup kesempatan bertemu monyet di hari 5.
	if ForestManager.is_forest_healthy() and not GameManager.has_flag("mission_accepted"):
		if day == GameBalance.BIRD_DAY and not GameManager.has_flag("met_bird"):
			_add_npc(BIRD_SCENE.instantiate(), ANIMAL_X)
		elif day == GameBalance.MONKEY_DAY and not GameManager.has_flag("met_monkey"):
			_add_npc(MONKEY_SCENE.instantiate(), ANIMAL_X)

func _add_npc(npc: Node2D, x: float) -> void:
	npc.position = Vector2(x, ground)
	add_child(npc)

func _on_figure_vanished() -> void:
	_show_notification("Seseorang memanggilmu dari kiri.")
	await get_tree().create_timer(0.9).timeout
	_add_npc(GODDESS_SCENE.instantiate(), GODDESS_X)

# Notifikasi kecil di kiri atas, hilang sendiri
var _notification_layer: CanvasLayer = null

func _show_notification(text: String) -> void:
	AudioManager.play_sfx("notify")
	if is_instance_valid(_notification_layer):
		_notification_layer.queue_free() # ganti notifikasi lama
	var layer := CanvasLayer.new()
	_notification_layer = layer
	layer.layer = 40
	add_child(layer)
	
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.16, 0.12, 0.22, 0.96)
	style.border_color = Color(0.72, 0.58, 0.92)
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
	layer.add_child(panel)
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.position = Vector2(24, 84) # di bawah tombol musik (kiri atas)
	
	panel.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(panel, "modulate:a", 1.0, 0.25)
	tween.tween_interval(3.5)
	tween.tween_property(panel, "modulate:a", 0.0, 0.6)
	tween.tween_callback(layer.queue_free)
