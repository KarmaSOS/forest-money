extends Control

@onready var forest_damage := %forest_damage
@onready var forest_heat := %forest_heat
@onready var progress_damage := %progress_damage
@onready var progress_heat := %progress_heat
@onready var day_count := %day_count


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_on_forest_stats_update(ForestManager.forest_damage, ForestManager.forest_heat)
	_on_day_update(GameManager.day)
	ForestManager.forest_stats_changed.connect(_on_forest_stats_update)
	GameManager.day_update.connect(_on_day_update)
	
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_to_shop_pressed() -> void:
	GameManager.goto_scene("res://scenes/SceneCity.tscn")


func _on_to_sleep_pressed() -> void:
	GameManager.goto_scene("res://scenes/SceneSummary.tscn")


func _on_to_forest_pressed() -> void:
	GameManager.goto_scene("uid://dmk1n261ko8mp")


func _on_add_money_pressed() -> void:
	GameManager.money += 10
	
func _on_forest_stats_update(damage: float, heat:float) -> void:
	var damage_txt =  String.num(damage,2)
	var heat_txt =  String.num(heat,2)
	
	progress_damage.value = damage
	progress_heat.value = heat
	forest_damage.text = "damage: " + damage_txt
	forest_heat.text = "heat: " + heat_txt
	
func _on_day_update(day: int) -> void:
	day_count.text = "day: " + str(GameManager.day)
