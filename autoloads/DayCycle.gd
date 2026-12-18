extends Node
const GameBalance = preload("res://data/gameBalance.gd")
## Siklus 7 hari: statistik harian, pengeluaran, settlement malam, dan ending.

const ENDING_SCENES: Dictionary = {
	"TEBANG_TUA_TANAM_LAGI": "res://scenes/SceneEnding.tscn",
	"BAKAR_HUTAN": "res://scenes/SceneEnding.tscn",
	"TEBANG_LIAR": "res://scenes/SceneEnding.tscn",
	"GAGAL_SURVIVE": "res://scenes/SceneEnding.tscn",
}

var records: Array[Dictionary] = []   # statistik hari-hari yang sudah selesai
var today: Dictionary = {}            # statistik hari berjalan
var last_result: Dictionary = {}      # hasil settlement malam ini
var ending: String = ""               # terisi kalau game sudah berakhir


func _ready() -> void:
	ForestManager.forest_burned.connect(_on_forest_burned)
	if today.is_empty():
		_begin_day()


# ---------------------------------------------------------------- kembali ke halaman awal
# Dijalankan dari autoload (tidak ikut hilang saat scene berganti), jadi tetap bekerja
# walaupun ada kode lain yang memindahkan scene tepat setelah dialog ending selesai.

const START_SCENE: String = "res://scenes/SceneStart.tscn"
const ENDING_SCENE: String = "res://scenes/SceneEnding.tscn"

var exit_to_start_pending: bool = false


func request_exit_to_start() -> void:
	exit_to_start_pending = true


func _process(_delta: float) -> void:
	if not exit_to_start_pending:
		return
	var scene: Node = get_tree().current_scene
	if scene == null:
		return   # scene sedang berpindah
	var path: String = scene.scene_file_path
	if path == START_SCENE:
		# sudah di halaman awal: reset seluruh game (hari 1, gold 0, hutan, flag) lalu selesai
		exit_to_start_pending = false
		GameManager.reset_game()
	elif path != ENDING_SCENE:
		# scene lain (mis. hutan) muncul setelah ending: paksa kembali ke halaman awal
		GameManager.goto_scene(START_SCENE)


# ---------------------------------------------------------------- hari baru

func _begin_day() -> void:
	ending = ""   # hari baru = ending lama tidak berlaku lagi
	var day: int = GameManager.day
	today = {
		"day": day,
		"kokoh_cut": 0,
		"tua_cut": 0,
		"trees_planted": 0,
		"logs_collected": 0,
		"daily_revenue": 0,
		"mandatory_expense": get_mandatory_expense(day),
		"random_expense": 0,
		"random_event": "",
		"settled": false,
	}
	last_result = {}
	_roll_random_expense(day)


# Pengeluaran acak ditentukan diam-diam di awal hari, dibayar saat settlement malam.
func _roll_random_expense(day: int) -> void:
	var chances: Array[float] = GameBalance.RANDOM_CHANCE
	var chance: float = chances[clampi(day - 1, 0, chances.size() - 1)]
	if randf() >= chance:
		return
	
	var events: Array[Dictionary] = GameBalance.RANDOM_EVENTS
	var total_weight: float = 0.0
	for e in events:
		total_weight += float(e["weight"])
	
	var roll: float = randf() * total_weight
	var chosen: Dictionary = events[events.size() - 1]
	for e in events:
		roll -= float(e["weight"])
		if roll <= 0.0:
			chosen = e
			break
	today["random_expense"] = int(chosen["cost"])
	today["random_event"] = str(chosen["name"])


func begin_next_day() -> void:
	GameManager.day += 1
	if GameManager.has_flag("forest_burned"):
		GameManager.remove_axes() # setelah membakar, player hanya punya bensin dan korek
	ForestManager.reset_daily_trees()   # 27 Tua + 20 Kokoh tersedia lagi
	_begin_day()


func get_mandatory_expense(day: int) -> int:
	var schedule: Array[int] = GameBalance.MANDATORY_EXPENSES
	return schedule[clampi(day - 1, 0, schedule.size() - 1)]


# ---------------------------------------------------------------- statistik

func record_tree_cut(tree_type: String) -> void:
	if today.is_empty():
		return
	if tree_type in GameBalance.KOKOH_TYPES:
		today["kokoh_cut"] = int(today["kokoh_cut"]) + 1
	elif tree_type == GameBalance.TYPE_TUA:
		today["tua_cut"] = int(today["tua_cut"]) + 1


func record_planted() -> void:
	if today.is_empty():
		return
	today["trees_planted"] = int(today["trees_planted"]) + 1


# Total kumulatif seluruh kampanye (hari selesai + hari berjalan yang belum di-settle)
func get_total(key: String) -> int:
	var total: int = 0
	for rec in records:
		total += int(rec.get(key, 0))
	if not today.is_empty() and not bool(today.get("settled", false)):
		total += int(today.get(key, 0))
	return total


# ---------------------------------------------------------------- settlement malam

func settle_night() -> Dictionary:
	if bool(today.get("settled", false)):
		return last_result
	
	# 1-3. hitung & jual semua log, tambahkan ke gold
	var sale: Dictionary = GameManager.auto_sell_items()
	today["logs_collected"] = int(sale["count"])
	today["daily_revenue"] = int(sale["earned"])
	
	# 4-6. pengeluaran wajib + acak
	var mandatory: int = int(today["mandatory_expense"])
	var random_cost: int = int(today["random_expense"])
	var total_expenses: int = mandatory + random_cost
	
	# 9. survival check (pembelian benih sudah dipotong saat membeli)
	# Setelah hutan dibakar player tidak punya kapak lagi, jadi selalu dianggap selamat
	# (gold tidak pernah di bawah 0).
	var burned: bool = GameManager.has_flag("forest_burned")
	var survived: bool = burned or GameManager.money >= total_expenses
	if survived:
		GameManager.money = maxi(0, GameManager.money - total_expenses)
	
	# 7-8. simpan statistik hari ini (log sudah 0 setelah dijual)
	today["settled"] = true
	records.append(today.duplicate())
	
	var next_ending: String = ""
	if not survived:
		next_ending = "GAGAL_SURVIVE"
	elif GameManager.is_final_day():
		next_ending = "BAKAR_HUTAN" if burned else evaluate_final_ending()
	
	last_result = {
		"day": GameManager.day,
		"logs": int(today["logs_collected"]),
		"revenue": int(today["daily_revenue"]),
		"mandatory": mandatory,
		"random": random_cost,
		"random_event": str(today["random_event"]),
		"final_gold": GameManager.money,
		"survived": survived,
		"ending": next_ending,
	}
	return last_result


# ---------------------------------------------------------------- ending

func evaluate_final_ending() -> String:
	# Planting tidak wajib untuk best ending; planting hanya menurunkan damage.
	if not ForestManager.is_forest_healthy():
		return "TEBANG_LIAR"
	return "TEBANG_TUA_TANAM_LAGI"


func finish_game(ending_id: String) -> void:
	var path: String = ENDING_SCENES.get(ending_id, "")
	if path.is_empty():
		push_warning("DayCycle: ending tidak dikenal: " + ending_id)
		return
	ending = ending_id
	GameManager.goto_scene(path)


# Membakar hutan hanya menandai "rute bakar hutan". Ending BAKAR_HUTAN baru terjadi di hari terakhir.
func _on_forest_burned() -> void:
	GameManager.set_flag("forest_burned")


# ---------------------------------------------------------------- reset / save

func reset() -> void:
	records.clear()
	last_result = {}
	ending = ""
	_begin_day()


func get_save_data() -> Dictionary:
	return {
		"records": records.duplicate(true),
		"today": today.duplicate(true),
	}


func load_save_data(data: Dictionary) -> void:
	records.assign(data.get("records", []))
	today = data.get("today", {}).duplicate(true)
	last_result = {}
	ending = ""
