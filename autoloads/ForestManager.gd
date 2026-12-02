extends Node

signal forest_stats_changed(damage: float, heat: float)
signal forest_destroyed
signal forest_burn

const SAFE_OLD_TREE_RATIO: float = 0.10 
const SPAWN_CONFIG := {
	"young": {"count": 10, "mean": 0.25, "dev": 0.10, "uniform": false},
	"old":   {"count": 10,  "mean": 0.65, "dev": 0.20, "uniform": false},
	"dry":   {"count": 30,  "mean": 0.50, "dev": 1.0, "uniform": true}
}

var forest_heat: float = 40.0:
	set(value):
		forest_heat = clamp(value, 0.0, 100.0)
		forest_stats_changed.emit(forest_damage, forest_heat)
		if forest_heat >= 100.0 and not _is_burn:
			_is_burn = true
			forest_burn.emit()

var forest_damage: float = 40.0:
	set(value):
		forest_damage = clamp(value, 0.0, 100.0)
		forest_stats_changed.emit(forest_damage, forest_heat)
		if forest_damage >= 100.0 and not _is_destroyed:
			_is_destroyed = true
			forest_destroyed.emit()

var tree_counts := {
	"young": 0,
	"old": 0,
	"dry": 0
}

var initial_total_trees: int = 0
var _is_destroyed: bool = false
var _is_burn: bool = false
var active_trees: Array[Dictionary] = []


func generate_initial_forest() -> void:
	if not active_trees.is_empty():
		return
	
	var used_ratios: Array[float] = []
	var min_gap: float = 0.1 # Jarak minimal antar-pohon (3.5% dari panjang map)
	
#	tipe_pohon
	for type in SPAWN_CONFIG.keys():
		var config = SPAWN_CONFIG[type]
		
#		jumlah_pohon
		for i in range(config["count"]):
			var ratio: float = 0.5
			# Cari titik yang tidak bertumpuk (maksimal 25x percobaan)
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
			var sx = randf_range(6.0, 6.5)
			if randf() > 0.7: sx *= -1
			
			active_trees.append({
				"id": str(Time.get_ticks_usec()) + "_" + str(used_ratios.size()),
				"type": type,
				"ratio": ratio,
				"scale_x": sx,
				"scale_y": randfn(6.8, 0.5)
			})
			register_tree(type)
	#used_ratios.clear()
	
func remove_active_tree(tree_id: String) -> void:
	for i in range(active_trees.size()):
		if active_trees[i]["id"] == tree_id:
			active_trees.remove_at(i)
			break

func register_tree(tree_type: String) -> void:
	if tree_counts.has(tree_type):
		tree_counts[tree_type] += 1
		initial_total_trees += 1

func get_total_trees() -> int:
	return tree_counts["young"] + tree_counts["old"] + tree_counts["dry"]

func on_tree_fell(tree_type: String, tree_id: String) -> void:
	if not tree_counts.has(tree_type):
		return
	
	# Kurangi stok pohon
	tree_counts[tree_type] = max(0, tree_counts[tree_type] - 1)
	
	var total_now = get_total_trees()
	var base_portion = 100.0 / max(1, initial_total_trees)
	var heat_multiplier = 1.0 + (forest_heat / 100.0) # Panas tinggi memperparah kerusakan (1.0x - 2.0x)
	
	match tree_type:
		"young":
			# Menebang pohon muda merusak regenerasi hutan
			forest_damage += base_portion * 8.0 * heat_multiplier
			forest_heat += base_portion * 0.8
			
		"old":
			var old_ratio = float(tree_counts["old"]) / max(1, total_now)
			if old_ratio >= SAFE_OLD_TREE_RATIO:
				# Canopy thinning berhasil: mengurangi kepadatan & panas hutan
				forest_heat -= base_portion * 1.2
				forest_damage -= base_portion * 0.5
			else:
				# Over-thinning: pohon tua terlalu sedikit, hutan kehilangan peneduh
				forest_damage += base_portion * 1.8 * heat_multiplier
				forest_heat += base_portion * 1.5
				
		"dry":
			# Membersihkan pohon kering sangat efektif menurunkan risiko panas
			forest_heat -= base_portion * 1.5

func reset_forest() -> void:
	_is_destroyed = false
	_is_burn = false
	initial_total_trees = 0
	tree_counts = {
		"young": 0,
		"old": 0,
		"dry": 0
	}
	forest_heat = 0.0
	forest_damage = 0.0

func get_save_data() -> Dictionary:
	return {
		"forest_heat": forest_heat,
		"forest_damage": forest_damage,
		"tree_counts": tree_counts.duplicate(),
		"initial_total_trees": initial_total_trees
	}

func load_save_data(data: Dictionary) -> void:
	_is_destroyed = false
	_is_burn = false
	initial_total_trees = data.get("initial_total_trees", 0)
	
	var saved_counts = data.get("tree_counts", {})
	tree_counts["young"] = saved_counts.get("young", 0)
	tree_counts["old"] = saved_counts.get("old", 0)
	tree_counts["dry"] = saved_counts.get("dry", 0)
	
	forest_heat = data.get("forest_heat", 0.0)
	forest_damage = data.get("forest_damage", 0.0)
