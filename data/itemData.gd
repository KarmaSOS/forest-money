class_name ItemData
extends Resource

@export var id: String = ""
@export var item_name: String = ""
@export var type: String = "" 
@export var price: int = 0
@export_multiline var short_desc: String = ""
@export var icon: Texture2D
@export var icon_path: String = ""

@export var stackable: bool = true
@export var max_stack: int = 99
@export var default_stock: int = 0
## true = stok shop tidak terbatas (angka stok tidak ditampilkan)
@export var unlimited_stock: bool = false
## Frame animasi ikon (kosong = ikon diam). Diisi otomatis dari "icon_sheet" di itemDatabase.gd
var icon_frames: Array[Texture2D] = []
var icon_fps: float = 10.0
## Kalau diisi: memakai item ini (pilih di hotbar lalu tekan E) menampilkan pop up berisi teks ini
@export_multiline var info_text: String = ""
## flag di GameManager yang harus aktif supaya item bisa dibeli (kosong = tidak terkunci)
@export var requires_flag: String = ""
## false = item tidak dijual di shop (tapi tetap ada di database)
@export var in_shop: bool = true

@export var stats: Dictionary = {}
@export var effects: Array[Dictionary] = []


## Membuat instance ItemData dari Dictionary 
static func from_dict(data: Dictionary) -> ItemData:
	var item := ItemData.new()
	item.id = str(data.get("id", ""))
	item.item_name = str(data.get("item_name", "Unnamed Item"))
	item.type = str(data.get("type", "misc"))
	item.price = int(data.get("price", 0))
	item.short_desc = str(data.get("short_desc", ""))
	item.icon_path = str(data.get("icon_path", ""))
	
	if item.icon_path != "" and ResourceLoader.exists(item.icon_path):
		item.icon = load(item.icon_path)
	
	# ikon beranimasi: sprite sheet berjajar horizontal
	var sheet_path: String = str(data.get("icon_sheet", ""))
	if sheet_path != "" and ResourceLoader.exists(sheet_path):
		var sheet: Texture2D = load(sheet_path)
		var frame_count: int = maxi(1, int(data.get("icon_frame_count", 1)))
		var frame_width: int = sheet.get_width() / frame_count
		for i in range(frame_count):
			var frame := AtlasTexture.new()
			frame.atlas = sheet
			frame.region = Rect2(i * frame_width, 0, frame_width, sheet.get_height())
			item.icon_frames.append(frame)
		item.icon_fps = float(data.get("icon_fps", 10.0))
		item.icon = item.icon_frames[0]
	
	item.stackable = bool(data.get("stackable", true))
	item.max_stack = int(data.get("max_stack", 99 if item.stackable else 1))
	item.default_stock = int(data.get("default_stock", 0))
	item.unlimited_stock = bool(data.get("unlimited_stock", false))
	item.info_text = str(data.get("info_text", ""))
	item.requires_flag = str(data.get("requires_flag", ""))
	item.in_shop = bool(data.get("in_shop", true))
	
	var raw_stats = data.get("stats", {})
	if raw_stats is Dictionary:
		item.stats = raw_stats.duplicate(true)
	
	var raw_effects = data.get("effects", [])
	if raw_effects is Array:
		for eff in raw_effects:
			if eff is Dictionary:
				item.effects.append(eff.duplicate(true))
	
	return item
