extends RefCounted

## Semua angka balancing di satu tempat. Nilai yang masih "provisional" di dokumen desain
## cukup diubah di sini.

# --- kampanye ---
const FINAL_DAY: int = 7

# --- NPC misi "bakar hutan" muncul di hari ini ---
const NPC_DAYS: Array[int] = [2, 4, 6, 7]

# --- NPC hewan pemberi petunjuk & Goddess: hanya muncul kalau kerusakan hutan belum melewati
# batas (DAMAGE_THRESHOLD_PERCENT). Menanam benih menurunkan kerusakan, jadi bisa "pulih" lagi. ---
const BIRD_DAY: int = 3     # burung melayang
const MONKEY_DAY: int = 5   # monyet

# --- tipe pohon yang dihitung di statistik ---
# (jumlah spawn young/old ada di spawn_config pada ForestManager.gd)
const TYPE_TUA: String = "dry"                       # pohon tanpa daun, aman
const KOKOH_TYPES: Array[String] = ["young", "old"]  # pohon berdaun, merusak lingkungan

# --- jumlah Pohon Tua (dry) per hari, jadwal tetap (hari 1..7), tidak tergantung hasil tebangan ---
const TUA_PER_DAY: Array[int] = [30, 28, 27, 25, 23, 20, 18]

# --- kerusakan lingkungan ---
const KOKOH_DAMAGE: float = 1.0               # per Pohon Kokoh ditebang
const PLANT_RECOVERY: float = 0.25            # per pohon ditanam
const DAMAGE_REFERENCE_KOKOH: float = 20.0    # populasi acuan awal Pohon Kokoh
const DAMAGE_THRESHOLD_PERCENT: float = 30.0  # PROPOSED

# --- benih ---
const SAPLING_ID: String = "sapling"          # harga (2 gold) ada di itemDatabase.gd

# --- pengeluaran wajib per hari (hari 1..7), PROVISIONAL ---
const MANDATORY_EXPENSES: Array[int] = [120, 160, 200, 240, 290, 340, 390]

# --- peluang pengeluaran acak per hari (hari 1..7), PROPOSED ---
const RANDOM_CHANCE: Array[float] = [0.10, 0.15, 0.20, 0.30, 0.40, 0.50, 0.60]

# --- jenis pengeluaran acak: weight = bobot pemilihan (persen), cost = gold ---
const RANDOM_EVENTS: Array[Dictionary] = [
	{"id": "medical", "name": "Biaya pengobatan", "cost": 20, "weight": 15},
	{"id": "repair", "name": "Perbaikan peralatan", "cost": 15, "weight": 25},
	{"id": "bill", "name": "Tagihan tak terduga", "cost": 10, "weight": 30},
	{"id": "food", "name": "Kenaikan harga makanan", "cost": 10, "weight": 30},
]
