extends Node2D
const GameBalance = preload("res://data/gameBalance.gd")

const TREE: PackedScene = preload("uid://b3ibniindnkp")
const NPC_SCENE: PackedScene = preload("res://components/characters/MissionNpc.tscn")
const NPC_X: float = 1600.0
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
	_spawn_npc()
	ForestManager.tree_planted.connect(_on_tree_planted)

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

# NPC misi hanya muncul di hari tertentu (GameBalance.NPC_DAYS)
func _spawn_npc() -> void:
	if not GameManager.day in GameBalance.NPC_DAYS:
		return
	var npc: Node2D = NPC_SCENE.instantiate()
	npc.position = Vector2(NPC_X, ground)
	add_child(npc)
