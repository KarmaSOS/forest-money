extends RefCounted
## Isi buku panduan. Tambah / ubah halaman cukup dengan mengedit daftar PAGES di bawah.
## Tipe halaman:
##   "controls" -> daftar baris [tombol, fungsi]: tombol di kiri, fungsi mentok ke kanan
##   "trees"    -> deretan gambar pohon (image, name, note, bad) + teks "footer"
##   "text"     -> teks biasa di "body" (mendukung BBCode: [b]tebal[/b], [color=red]warna[/color])

const PAGES: Array[Dictionary] = [
	{
		"title": "Kontrol",
		"type": "controls",
		"rows": [
			["A / D", "Jalan ke kiri / kanan"],
			["Space", "Loncat"],
			["1, 2, 3, ...", "Pilih slot hotbar (angka sama = batal)"],
			["E", "Pakai item (tebang / tanam)"],
			["F", "Bicara / berinteraksi"],
			["Esc", "Tutup panduan"],
		],
	},
	{
		"title": "Pohon",
		"type": "trees",
		"trees": [
			{"name": "Pohon Muda", "image": "res://assets/images/items/young.png", "note": "Merusak hutan", "bad": true},
			{"name": "Pohon Kokoh", "image": "res://assets/images/items/old.png", "note": "Merusak hutan", "bad": true},
			{"name": "Pohon Tua", "image": "res://assets/images/items/dry.png", "note": "Aman ditebang", "bad": false},
		],
		"footer": "Kalau mau menebang, pilih Pohon Tua dulu.",
	},
	{
		"title": "Tips",
		"type": "text",
		"body": "- Jangan menebang lebih dari [b]6[/b] pohon muda / kokoh.\n\n- [b]Benih Pohon[/b] dapat menyembuhkan kerusakan hutan, tetapi butuh [b]4 benih[/b] untuk memulihkan kerusakan dari 1 pohon yang ditebang.\n\n- Jangan membakar hutan.",
	},
]
