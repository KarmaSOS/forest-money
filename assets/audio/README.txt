AUDIO FOLDER
============
Masukkan file audio ke folder ini lalu jalankan game. Format: .ogg (disarankan untuk musik, bisa diulang),
.mp3 atau .wav. Nama file HARUS sama dengan daftar di bawah (tanpa ekstensi). Kalau file belum ada,
game tetap jalan tanpa suara itu.

music/   (diputar otomatis per scene, diulang terus; tombol musik di kiri atas mematikannya)
  menu.ogg      judul + intro
  forest.ogg    hutan + ringkasan akhir hari
  ending.ogg    semua scene ending

sfx/
  chop.ogg          kapak mengenai pohon
  tree_fall.ogg     pohon tumbang
  pour.ogg          menuang bensin
  fire.ogg          pohon mulai terbakar
  jump.ogg          loncat
  plant.ogg         menanam benih
  buy.ogg           pembelian berhasil
  buy_fail.ogg      pembelian gagal
  pickup.ogg        menerima hadiah (Biji Emas / Pisang Emas)
  notify.ogg        notifikasi kiri atas
  sleep.ogg         menekan tombol tidur
  dialogue_blip.ogg bunyi ketikan dialog (diputar tiap 2 huruf)
  ui_click.ogg      semua tombol
  ui_open.ogg       membuka panduan / pop up item
  ui_select.ogg     memilih slot hotbar

Tambah suara baru: letakkan file lalu panggil  AudioManager.play_sfx("nama_file")  dari script mana pun,
atau  AudioManager.play_music("nama_file").
