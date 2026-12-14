extends Node
const GameBalance = preload("res://data/gameBalance.gd")

signal tree_planted(world_position: Vector2)
signal forest_burned

# Konfigurasi spawn pohon (sama seperti versi awal)
var spawn_config := {
	"young": {"count": 10, "mean": 0.25, "dev": 0.10, "uniform": false},
	"old":   {"count": 10, "mean": 0.65, "dev": 0.20, "uniform": false},
	"dry":   {"count": 30, "mean": 0.50, "dev": 1.0, "uniform": true}
}

var tree_counts := {
	"young": 0,
	"old": 0,
	"dry": 0
}

var initial_total_trees: int = 0
var active_trees: Array[Dictionary] = []


# Dipanggil tiap pagi (lewat SceneForest) untuk membuat pohon hari itu.
func generate_daily_forest() -> void:
	if not active_trees.is_empty():
		return
	
	var used_ratios: Array[float] = []
	var min_gap: float = 0.1 # Jarak minimal antar-pohon (3.5% dari panjang map)
	
#	tipe_pohon
	for type in spawn_config.keys():
		var config = spawn_config[type]
		
#		jumlah_pohon
		var count: int = config["count"]
		if type == GameBalance.TYPE_TUA:
			var schedule: Array[int] = GameBalance.TUA_PER_DAY
			count = schedule[clampi(GameManager.day - 1, 0, schedule.size() - 1)]
		
		for i in range(count):
			var ratio: float = 0.5
			# Cari titik yang tidak bertumpuk (maksimal 100x percobaan)
			for attempt in range(100):
				if config["uniform"]:
					ratio = randf_range(0.05, 0.99)
				else:
					ratio = clamp(randfn(config["mean"], config["dev"]), 0.05, 0.95)
				
				var too_close = false
				for r in used_ratios:
					if abs(ratio - r) < min_gap:
						too_close = true
						break
				if not too_close:
					break
			
			used_ratios.append(ratio)
			# skala bulat (6 atau 7) supaya piksel gambar tidak tampak buram/tidak rata
			var tree_scale: float = float(randi_range(6, 7))
			var sx: float = -tree_scale if randf() > 0.7 else tree_scale
			
			active_trees.append({
				"id": str(Time.get_ticks_usec()) + "_" + str(used_ratios.size()),
				"type": type,
				"ratio": ratio,
				"scale_x": sx,
				"scale_y": tree_scale
			})
			register_tree(type)

func remove_active_tree(tree_id: String) -> void:
	for i in range(active_trees.size()):
		if active_trees[i]["id"] == tree_id:
			active_trees.remove_at(i)
			break

func register_tree(tree_type: String) -> void:
	if tree_counts.has(tree_type):
		tree_counts[tree_type] += 1
		initial_total_trees += 1

func on_tree_fell(tree_type: String, tree_id: String) -> void:
	remove_active_tree(tree_id)
	DayCycle.record_tree_cut(tree_type)
	
	if tree_counts.has(tree_type):
		tree_counts[tree_type] = max(0, tree_counts[tree_type] - 1)


# --- kerusakan lingkungan (kumulatif seluruh kampanye) ---

func get_environmental_damage() -> float:
	var raw_damage: float = DayCycle.get_total("kokoh_cut") * GameBalance.KOKOH_DAMAGE \
		- DayCycle.get_total("trees_planted") * GameBalance.PLANT_RECOVERY
	return maxf(0.0, raw_damage)

# Batas kerusakan (6 pohon muda/kokoh ditebang = 30%)
func get_damage_limit() -> float:
	return GameBalance.DAMAGE_REFERENCE_KOKOH * GameBalance.DAMAGE_THRESHOLD_PERCENT / 100.0

# true selama kerusakan hutan belum melewati batas. Menanam benih ikut menurunkan kerusakan,
# jadi player yang sempat melewati batas bisa "pulih" lagi.
func is_forest_healthy() -> bool:
	return get_environmental_damage() <= get_damage_limit() + 0.0001

func get_damage_percentage() -> float:
	return get_environmental_damage() / GameBalance.DAMAGE_REFERENCE_KOKOH * 100.0


# --- menanam benih ---

func plant_tree(world_position: Vector2 = Vector2.ZERO) -> bool:
	if GameManager.get_item_count(GameBalance.SAPLING_ID) <= 0:
		return false
	
	GameManager.sub_item(GameBalance.SAPLING_ID, 1)
	DayCycle.record_planted()
	AudioManager.play_sfx("plant", 0.06)
	tree_planted.emit(world_position)
	return true


# --- bakar hutan ---

func burn_forest() -> void:
	forest_burned.emit()


func reset_daily_trees() -> void:
	active_trees.clear()
	initial_total_trees = 0
	tree_counts = {
		"young": 0,
		"old": 0,
		"dry": 0
	}

func reset_forest() -> void:
	reset_daily_trees()

func get_save_data() -> Dictionary:
	return {
		"tree_counts": tree_counts.duplicate(),
		"initial_total_trees": initial_total_trees
	}

func load_save_data(data: Dictionary) -> void:
	initial_total_trees = data.get("initial_total_trees", 0)
	
	var saved_counts = data.get("tree_counts", {})
	tree_counts["young"] = saved_counts.get("young", 0)
	tree_counts["old"] = saved_counts.get("old", 0)
	tree_counts["dry"] = saved_counts.get("dry", 0)
