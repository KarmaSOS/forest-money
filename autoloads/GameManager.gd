extends Node
const GameBalance = preload("res://data/gameBalance.gd")

const SAVE_PATH: String = "user://savegame.json"
const DEFAULT_DATA: Dictionary = {
	"day": 1,
	"money": 0,
	"inventory": {
		"adit_axe": 1
	}
}

signal money_update(new_value: int)
signal inventory_update(item_id: String, new_value: int)
signal stock_update(item_id: String, new_value: int)
signal held_update(held_item: ItemData)
signal day_update(new_value: int)
signal flag_update(flag: String, value: bool)
## pesan singkat untuk ditampilkan sebagai notifikasi di layar (mis. "Mendapat Biji Emas")
signal notify(message: String)

# item yang otomatis terjual di akhir hari
const AUTO_SELL_ITEMS: Array[String] = ["log"]

var previous_scene_path: String = ""

## true setelah layar ringkasan: scene berikutnya (hutan) muncul dari layar hitam
var wake_fade_pending: bool = false

var held_item: ItemData= null:
	set(value):
		held_item = value
		held_update.emit(value)

var day: int = DEFAULT_DATA["day"]:
	set(value):
		day = value
		day_update.emit(day)
	
var money: int = DEFAULT_DATA["money"]:
	set(value):
		money = value
		money_update.emit(money)
var inventory: Dictionary = DEFAULT_DATA["inventory"].duplicate()
# progres cerita, mis. "mission_accepted"
var flags: Dictionary = {}
var shop_stock: Dictionary = {}

func restock_shop() -> void:
	shop_stock.clear()
	for item in ItemDatabase.get_all_items():
		shop_stock[item.id] = item.default_stock
	print("hasil restock", shop_stock)
	
func get_stock(item_id: String) -> Variant:
	if item_id == "":
		return shop_stock.duplicate()
	else:
		return shop_stock.get(item_id, 0)
	
func buy_item(item_id: String, request: int = 1) -> bool:
	var item = ItemDatabase.get_item(item_id)
	if item == null:
		print("item tidak ditemukan")
		return false
	
	if not is_item_unlocked(item_id):
		print("item masih terkunci")
		return false
		
	var current_stock = get_stock(item_id)
	if request <= 0 or (not item.unlimited_stock and request > current_stock):
		print("request: ", request)
		print("requestnya tidak masuk akal")
		return false
		
	var total_harga = item.price * request
	
	if money >= total_harga:
		money -= total_harga
		
		add_item(item_id, request)
		if not item.unlimited_stock:
			shop_stock[item_id] = current_stock - request
			stock_update.emit(item_id, shop_stock[item_id])
		print("pembelian berhasil")
		return true
	else:
		print("money tidak cukup!")
		return false
		
func set_flag(flag: String, value: bool = true) -> void:
	flags[flag] = value
	flag_update.emit(flag, value)

func has_flag(flag: String) -> bool:
	return bool(flags.get(flag, false))

# dipanggil saat player menerima misi dari NPC
func accept_mission() -> void:
	set_flag("mission_accepted")

func is_item_unlocked(item_id: String) -> bool:
	var item := ItemDatabase.get_item(item_id)
	if item == null:
		return false
	return item.requires_flag.is_empty() or has_flag(item.requires_flag)

# Hadiah dari NPC: hanya diberikan satu kali per item, aman dipanggil dari file dialog:
#   do GameManager.give_reward_once("golden_seed")
func give_reward_once(item_id: String, quantity: int = 1) -> bool:
	var flag: String = "reward_" + item_id
	if has_flag(flag):
		return false
	var item := ItemDatabase.get_item(item_id)
	if item == null:
		return false
	set_flag(flag)
	add_item(item_id, quantity)
	AudioManager.play_sfx("pickup")
	notify.emit("Mendapat %s" % item.item_name)
	return true

# Goddess membeli Biji Emas dan Pisang Emas milik player (harga tiap item ada di itemDatabase.gd)
func sell_golden_items() -> int:
	var earned: int = 0
	var sold_names: Array[String] = []
	for item_id in ["golden_seed", "golden_banana"]:
		var qty: int = get_item_count(item_id)
		if qty <= 0:
			continue
		var item := ItemDatabase.get_item(item_id)
		var income: int = item.price * qty
		if sell_item(item_id, qty):
			earned += income
			sold_names.append(item.item_name)
	if earned > 0:
		AudioManager.play_sfx("coin")
		notify.emit("%s terjual: +%d gold" % [" & ".join(sold_names), earned])
	return earned

# Hapus semua kapak dari inventory (dipakai setelah player membakar hutan)
func remove_axes() -> void:
	var count: int = get_item_count("adit_axe")
	if count > 0:
		sub_item("adit_axe", count)
	if held_item != null and held_item.id == "adit_axe":
		held_item = null

func is_final_day() -> bool:
	return day >= GameBalance.FINAL_DAY

# jual semua item di AUTO_SELL_ITEMS, dipanggil saat akhir hari
func auto_sell_items() -> Dictionary:
	var sold_count: int = 0
	var earned: int = 0
	for item_id in AUTO_SELL_ITEMS:
		var qty: int = get_item_count(item_id)
		if qty <= 0:
			continue
		var item := ItemDatabase.get_item(item_id)
		if item == null:
			continue
		var income: int = item.price * qty
		if sell_item(item_id, qty):
			sold_count += qty
			earned += income
	return {"count": sold_count, "earned": earned}

func sell_item(item_id : String, request: int = 1) -> bool:
	var current_stock : int = get_item_count(item_id)
	if request <= 0:
		print("jumlahnya tidak masuk akal")
		return false
	if current_stock <= 0:
		print("item tidak tersedia")
		return false
	if request > current_stock:
		print("item tidak cukup")
		return false
	
	var item = ItemDatabase.get_item(item_id);
	if item == null: return false
	
	money += item.price * request
	sub_item(item_id, request)
	

	print("pembelian berhasil")
	return true

func add_item(item_id: String, jumlah: int =1)-> void:
	if inventory.has(item_id):
		inventory[item_id] += jumlah
	else:
		inventory[item_id] = jumlah
		
	inventory_update.emit(item_id, get_item_count(item_id))
	
func sub_item(item_id: String, jumlah: int = 1)-> void:
	var current_stock : int = inventory.get(item_id, 0)
	inventory[item_id] = current_stock - jumlah
	
	if inventory[item_id] <= 0:
		inventory.erase(item_id)

	inventory_update.emit(item_id, get_item_count(item_id))

func get_inventory_items(filter_type: String = "all") -> Array[ItemData]:
	var daftar_item: Array[ItemData] = []
	
	for item_id in inventory.keys():
		if inventory[item_id] > 0:
			var item_data: ItemData = ItemDatabase.get_item(item_id)
			
			if item_data != null:
				if filter_type.is_empty() or filter_type == "all" or item_data.type == filter_type:
					daftar_item.append(item_data)
					
	return daftar_item

	
func save_game():
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(get_save_data(), "\t")) # "\t" agar file JSON rapi & mudah dibaca
		print("Game berhasil disimpan!")

func get_save_data() -> Dictionary:
	return {
		"day": day,
		"money": money,
		"inventory": inventory.duplicate(),
		"flags": flags.duplicate(),
		"day_cycle": DayCycle.get_save_data(),
		"forest": ForestManager.get_save_data()
	}

func load_game():
	if not FileAccess.file_exists(SAVE_PATH):
		print("Belum ada file save, pakai data default.")
		return
		
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file:
		var parsed = JSON.parse_string(file.get_as_text())
		if parsed is Dictionary:
			day = parsed.get("day", DEFAULT_DATA["day"])
			money = parsed.get("money", DEFAULT_DATA["money"])
			inventory = parsed.get("inventory", DEFAULT_DATA["inventory"]).duplicate()
			flags = parsed.get("flags", {}).duplicate()
			
			if parsed.has("forest"):
				ForestManager.load_save_data(parsed["forest"])
			if parsed.has("day_cycle"):
				DayCycle.load_save_data(parsed["day_cycle"])
			print("Data game berhasil dimuat!")
		else:
			print("Format file JSON tidak valid.")

func reset_game():
	day = DEFAULT_DATA["day"]
	money = DEFAULT_DATA["money"]
	inventory = DEFAULT_DATA["inventory"].duplicate()
	flags.clear()
	held_item = null
	ForestManager.reset_forest()
	DayCycle.reset()
	restock_shop()
	save_game()
	print("Game telah di-reset ke kondisi awal!")


func _ready():
	restock_shop()
	load_game()
	
func get_item_count(id: String) -> int:
	return inventory.get(id, 0)

func goto_scene(target_path: String) -> void:
	if get_tree().current_scene:
		previous_scene_path = get_tree().current_scene.scene_file_path
	get_tree().change_scene_to_file(target_path)

func go_back() -> void:
	if previous_scene_path != "":
		get_tree().change_scene_to_file(previous_scene_path)
	else:
		print("Tidak ada halaman sebelumnya.")
