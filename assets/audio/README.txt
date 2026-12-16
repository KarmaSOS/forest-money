AUDIO FOLDER
============
Masukkan file audio ke folder ini lalu jalankan game. Format: .ogg (disarankan, bisa diulang), .mp3 atau .wav.
Nama file HARUS sama dengan daftar di bawah (tanpa ekstensi). Kalau file belum ada, game tetap jalan tanpa
suara itu.

Variasi: satu nama boleh punya beberapa file  nama_1, nama_2, nama_3, ...
 - efek suara: yang diputar dipilih acak (tidak sama dua kali berturut-turut)
 - musik: lagu-lagunya diputar bergantian (mulai dari yang acak)

voice/   (suara bicara karakter gaya Undertale; daftar karakter ada di VOICES di AudioManager.gd)
  monkey_1..4       Monyet: bunyi pendek tiap 2 huruf, nada naik-turun mengikuti huruf dan tanda baca   [SUDAH ADA]
  kutilang_1..4     Burung: satu kicauan per kata, bergantian, nada mengikuti tanda baca                [SUDAH ADA]

music/   (otomatis per scene; tombol musik di kiri atas mematikannya)
  menu             lobby / halaman awal + intro                [SUDAH ADA]
  forest_1, _2     hutan + ringkasan akhir hari (bergantian)   [SUDAH ADA]
  ending_tanam     ending TEBANG_TUA_TANAM_LAGI (FirstEnding)  [SUDAH ADA]
  ending_bakar     ending BAKAR_HUTAN (SecondEnding)           [SUDAH ADA]
  ending_liar      ending TEBANG_LIAR (ThirdEnding) dan juga dipakai sementara untuk GAGAL_SURVIVE (FourthEnding)  [SUDAH ADA]

sfx/
  SUDAH ADA
  chop_1..5         kapak mengenai pohon
  axe_swing_1..3    ayunan kapak (tiap kali menekan E dengan kapak)
  pour_1..3         menuang bensin
  match_hit_1..2    menggesek korek
  fire              pohon mulai terbakar (percikan awal)
  tree_burn         api menyala terus selama pohon terbakar (diulang, posisinya di pohon itu)
  tree_fall         pohon tumbang
  monkey_full, monkey_wild, kutilang_full   suara panjang karakter, bisa dimainkan dari dialog: do AudioManager.play_sfx("monkey_wild")
  buy               pembelian berhasil
  coin              gold masuk (jual kayu di akhir hari, Goddess membeli)
  shop_open         shop dibuka
  shop_close        shop ditutup
  jump_1..2         loncat
  sleep_1..2        dengkuran saat menekan tombol tidur (layar menghitam)
  ui_click          semua tombol
  siren             DISIMPAN untuk salah satu ending nanti (belum dipakai di mana pun)

  BELUM ADA
  plant             menanam benih
  buy_fail          pembelian gagal
  summary_line      tiap baris ringkasan malam muncul
  summary_total     baris total ringkasan malam muncul
  pickup            menerima hadiah (Biji Emas / Pisang Emas)
  notify            notifikasi kiri atas
  dialogue_blip     bunyi ketikan dialog untuk karakter tanpa suara sendiri (Goddess, Mysterious Figure)
  ui_open           membuka panduan / pop up item
  ui_select         memilih slot hotbar

Volume dasar tiap efek diatur di AudioManager.gd (SFX_VOLUME_DB). Musik di-normalisasi ke loudness yang sama.
Mengganti musik tiap scene: edit daftar SCENE_MUSIC di AudioManager.gd.
Tambah suara baru: letakkan file lalu panggil  AudioManager.play_sfx("nama_file")  dari script mana pun,
atau  AudioManager.play_music("nama_file").
