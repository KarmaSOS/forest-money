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


const ConfirmDialog = preload("res://scripts/ConfirmDialog.gd")

var _going_to_sleep: bool = false
var _confirming: bool = false

# Tombol tidur menampilkan pop up "Mau tidur?" dulu supaya tidak terpencet tidak sengaja
func _on_to_sleep_pressed() -> void:
	if _going_to_sleep or _confirming:
		return
	_confirming = true
	var dialog := ConfirmDialog.new()
	add_child(dialog)
	dialog.setup("Mau tidur?", "Ya", "Tidak")
	var wants_sleep: bool = await dialog.answered
	_confirming = false
	if wants_sleep:
		_start_sleep()


func _start_sleep() -> void:
	_going_to_sleep = true
	AudioManager.play_sfx("sleep")
	for player in get_tree().get_nodes_in_group("player"):
		if player.has_method("set_input_locked"):
			player.set_input_locked(true)
	
	# layar perlahan menghitam, lalu pindah ke ringkasan (yang sudah hitam)
	var layer := CanvasLayer.new()
	layer.layer = 150
	add_child(layer)
	var black := ColorRect.new()
	black.color = Color(0, 0, 0, 0)
	layer.add_child(black)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tween := create_tween()
	tween.tween_property(black, "color:a", 1.0, 1.1)
	await tween.finished
	GameManager.goto_scene("res://scenes/SceneSummary.tscn")


func _on_to_forest_pressed() -> void:
	GameManager.goto_scene("uid://dmk1n261ko8mp")


func _on_day_update(day: int) -> void:
	day_count.text = "Hari %d / %d" % [day, GameBalance.FINAL_DAY]
	expense_count.text = str(DayCycle.get_mandatory_expense(day))
