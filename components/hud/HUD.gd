extends Control
const GameBalance = preload("res://data/gameBalance.gd")

@onready var day_count := %day_count
@onready var expense_count := %expense_count


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Tombol HUD tidak boleh menyimpan fokus keyboard, kalau tidak Space/Enter
	# (ui_accept) akan "menekan" tombol terakhir yang diklik lagi.
	for btn in $container/container/container_bottom.find_children("*", "BaseButton", true, false):
		btn.focus_mode = Control.FOCUS_NONE
	_on_day_update(GameManager.day)
	GameManager.day_update.connect(_on_day_update)
	
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_to_guide_pressed() -> void:
	$GuideBook.open()


func _on_to_shop_pressed() -> void:
	# Kalau scene yang sedang aktif punya node "SceneShop" (mis. SceneForest),
	# buka shop sebagai overlay, tidak pindah scene.
	var shop := get_tree().current_scene.get_node_or_null("SceneShop")
	if shop is SceneShop:
		shop.open_shop()
	else:
		GameManager.goto_scene("res://scenes/SceneCity.tscn")


func _on_to_sleep_pressed() -> void:
	AudioManager.play_sfx("sleep")
	GameManager.goto_scene("res://scenes/SceneSummary.tscn")


func _on_to_forest_pressed() -> void:
	GameManager.goto_scene("uid://dmk1n261ko8mp")


func _on_add_money_pressed() -> void:
	GameManager.money += 10
	
func _on_day_update(day: int) -> void:
	day_count.text = "day: " + str(day) + " / " + str(GameBalance.FINAL_DAY)
	expense_count.text = "expenses today: " + str(DayCycle.get_mandatory_expense(day))
