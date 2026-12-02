extends Node2D

const TREE: PackedScene = preload("uid://b3ibniindnkp")

@onready var spawn_start: float = %spawnStart.position.x
@onready var spawn_end: float = %spawnEnd.position.x
@onready var ground: float = %spawnStart.position.y
@onready var forest: Node2D = %Forest

func _ready() -> void:
	if ForestManager.active_trees.is_empty():
		ForestManager.generate_initial_forest()
	
	spawn_trees()

func spawn_trees() -> void:
	for data in ForestManager.active_trees:
		var tree := TREE.instantiate()
		tree.tree_type = data["type"]
		tree.set_meta("tree_id", data["id"]) 
		
		var pos_x: float = lerp(spawn_start, spawn_end, data["ratio"])
		tree.position = Vector2(pos_x, ground)
		tree.scale = Vector2(data["scale_x"], data["scale_y"])
		
		forest.add_child(tree)
