extends Node

var _items_by_id: Dictionary = {}
var _items_list: Array[ItemData] = []

const RAW_ITEMS: Array[Dictionary] = [
	{
		"id": "sapling",
		"item_name": "Benih Pohon",
		"type": "material",
		"price": 2,
		"short_desc": "ditanam untuk memulihkan hutan",
		"icon_path": "res://assets/images/icons/sapling.png",
		"stackable": true,
		"max_stack": 9999,
		"unlimited_stock": true,
		"stats": {
			"max_target": 0,
			"damage": 0
		},
		"effects": []
	},
	{
		"id": "golden_seed",
		"in_shop": false,
		"item_name": "Biji Emas",
		"type": "material",
		"price": 1000,
		"short_desc": "hadiah dari burung kutilang",
		"info_text": "Telur burung kutilang berwarna merah jambu dengan bintik-bintik halus berwarna ungu atau abu-abu.",
		"icon_path": "res://assets/images/icons/golden_seed.png",
		"stackable": true,
		"max_stack": 99,
		"stats": {
			"max_target": 0,
			"damage": 0
		},
		"effects": []
	},
	{
		"id": "golden_banana",
		"in_shop": false,
		"item_name": "Pisang Emas",
		"type": "material",
		"price": 1000,
		"short_desc": "hadiah dari monyet",
		"info_text": "Monyet memiliki ekor, sedangkan kera umumnya tidak memiliki ekor.",
		"icon_path": "res://assets/images/icons/golden_banana.png",
		"icon_sheet": "res://assets/images/icons/golden_banana_sheet.png",
		"icon_frame_count": 2,
		"icon_fps": 10.0,
		"stackable": true,
		"max_stack": 99,
		"stats": {
			"max_target": 0,
			"damage": 0
		},
		"effects": []
	},
	{
		"id": "adit_axe",
		"in_shop": false,
		"item_name": "Kapak adid",
		"type": "tool",
		"price": 100,
		"short_desc": "digunakan untuk menembang kayu... ya",
		"icon_path": "res://assets/images/items/kapak.png",
		"stackable": true,
		"max_stack": 4,
		"default_stock" : 64,
		"stats": {
			"max_target": 1,
			"damage": 10,
			"stamina_cost": 5,
			"time_cost": 10,
		},
		"effects": []
	},
	{
		"id": "golden_axe",
		"in_shop": false,
		"item_name": "Kapak Emas",
		"type": "tool",
		"price": 2000,
		"short_desc": "Kapak pemotong kejahatan",
		"icon_path": "uid://c0llcp0g4wffx",
		"stackable": true,
		"max_stack": 1,
		"default_stock" : 64,
		"stats": {
			"max_target": 1,
			"damage": 10000,
			"stamina_cost": 5,
			"time_cost": 10,
		},
		"effects": []
	},
	{
		"id": "jerrycan",
		"item_name": "bensin",
		"type": "tool",
		"price": 40,
		"requires_flag": "mission_accepted",
		"short_desc": "bahan fosil terbaik abad ini",
		"icon_path": "res://assets/images/items/Jerrycan assets.png",
		"stackable": true,
		"max_stack": 4,
		"default_stock" : 64,
		"stats": {
			"max_target": 3,
			"damage": 0,
			"stamina_cost": 0
		},
		"effects": [
			{"id": "burn", "damage": 5, "duration": 3.0}
		]
	},
	{
		"id": "korek_api",
		"item_name": "korek api",
		"type": "tool",
		"price": 1,
		"requires_flag": "mission_accepted",
		"short_desc": "untuk menyulut api",
		"icon_path": "res://assets/images/items/Korek_Kayu.png",
		"stackable": true,
		"max_stack": 64,
		"default_stock" : 64,
		"stats": {
			"max_target": 4,
			"damage": 0
		},
		"effects": []
	},
	{
		"id": "log",
		"in_shop": false,
		"item_name": "log",
		"type": "material",
		"price": 10,
		"short_desc": "pohon yang telah mati",
		"icon_path": "res://assets/images/icons/log.png",
		"stackable": true,
		"max_stack": 800,
		"default_stock" : 64,
		"stats": {
			"max_target": 3,
			"damage": 10
		},
		"effects": []
	},
]

func _ready() -> void:
	_load_catalog()


func _load_catalog() -> void:
	_items_by_id.clear()
	_items_list.clear()
	
	for raw in RAW_ITEMS:
		var item := ItemData.from_dict(raw)
		if item.id.is_empty():
			push_warning("ItemDatabase: Item tanpa 'id' dilewati.")
			continue
		
		if _items_by_id.has(item.id):
			push_warning("ItemDatabase: Duplikat item id '%s', menimpa data lama." % item.id)
		
		_items_by_id[item.id] = item
		_items_list.append(item)


func get_all_items() -> Array[ItemData]:
	return _items_list.duplicate()


func get_item(item_id: String) -> ItemData:
	return _items_by_id.get(item_id, null)


func get_items_by_type(item_type: String) -> Array[ItemData]:
	if item_type.is_empty() or item_type == "all":
		return get_all_items()
	
	var filtered: Array[ItemData] = []
	for item in _items_list:
		if item.type == item_type:
			filtered.append(item)
	return filtered


## Item yang dijual di shop (item dengan in_shop = false dilewati)
func get_shop_items(item_type: String = "all") -> Array[ItemData]:
	var result: Array[ItemData] = []
	for item in get_items_by_type(item_type):
		if item.in_shop:
			result.append(item)
	return result
