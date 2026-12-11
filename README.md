# AppPrioritasTugas
# Aplikasi Prioritas Tugas

## Deskripsi Masalah

Mahasiswa sering menghadapi banyak tugas dari berbagai mata kuliah dengan deadline yang berbeda-beda. Banyaknya tugas dapat membuat mahasiswa kesulitan menentukan tugas mana yang harus dikerjakan terlebih dahulu. Akibatnya, tugas dapat terlambat diselesaikan atau dikerjakan secara terburu-buru menjelang deadline.

Aplikasi Prioritas Tugas dibuat untuk membantu mahasiswa mengatur dan menentukan prioritas tugas berdasarkan deadline, tingkat kesulitan, dan tingkat kepentingan tugas.

## Profil Target Pengguna

Target pengguna aplikasi ini adalah:

- Mahasiswa perguruan tinggi.
- Mahasiswa yang memiliki banyak tugas dari berbagai mata kuliah.
- Mahasiswa yang sering kesulitan menentukan tugas yang harus dikerjakan terlebih dahulu.
- Mahasiswa yang membutuhkan pengingat terhadap deadline tugas.

## Manfaat Aplikasi

Aplikasi ini memberikan beberapa manfaat, yaitu:

1. Membantu mahasiswa mencatat tugas kuliah.
2. Membantu mahasiswa mengetahui tugas yang memiliki deadline paling dekat.
3. Membantu menentukan tugas yang perlu dikerjakan terlebih dahulu.
4. Mengurangi risiko mahasiswa lupa terhadap deadline tugas.
5. Membantu mahasiswa mengatur waktu pengerjaan tugas dengan lebih terstruktur.

## Daftar Fitur Inti

### 1. Tambah Tugas
Pengguna dapat menambahkan tugas baru dengan informasi:
- Nama tugas
- Mata kuliah
- Deadline
- Tingkat kesulitan
- Tingkat prioritas
- Catatan tambahan

### 2. Daftar Tugas
Menampilkan seluruh tugas yang telah ditambahkan oleh pengguna.

### 3. Prioritas Tugas
Aplikasi mengurutkan tugas berdasarkan tingkat urgensi dan prioritas sehingga pengguna dapat mengetahui tugas mana yang sebaiknya dikerjakan terlebih dahulu.

### 4. Status Tugas
Pengguna dapat mengubah status tugas menjadi:
- Belum dikerjakan
- Sedang dikerjakan
- Selesai

### 5. Deadline
Pengguna dapat melihat deadline setiap tugas sehingga dapat memperkirakan waktu yang tersedia untuk menyelesaikannya.

### 6. Edit dan Hapus Tugas
Pengguna dapat mengubah informasi tugas atau menghapus tugas yang sudah tidak diperlukan.

### 7. Pengingat dan sesi fokus
- Popup sementara di bagian atas beranda mengingatkan tugas belum selesai yang jatuh tempo dalam satu jam; penghitung tugas aktif ditandai merah.
- Notifikasi Android dijadwalkan satu jam sebelum deadline tugas setelah pengguna mengizinkan notifikasi.
- Sesi fokus dengan durasi yang dapat diatur dapat dikaitkan dengan tugas aktif,
  dijeda, dan diulang. Pilihan **Fokus pada tugas (opsional)** menyediakan opsi
  **Tidak Ada** untuk menjalankan sesi tanpa mengaitkan tugas. Pengguna dapat
  memilih file MP3 sebagai bunyi alarm saat sesi berakhir.
- Data tugas disimpan per akun di Firestore dan memiliki cache lokal untuk membantu membaca tugas ketika layanan tidak tersedia.

### 8. Riwayat dan akun pengguna
- Penyelesaian tugas meminta konfirmasi, lalu memindahkan tugas dari daftar aktif ke riwayat tanpa menghapus datanya secara permanen.
- Menu titik tiga pada tab riwayat menyediakan **Hapus semua riwayat tugas**.
  Pengguna harus mengonfirmasi tindakan; hanya tugas dengan status selesai
  yang dihapus, sedangkan tugas aktif tetap dipertahankan.
- Pengguna dapat mendaftar dan masuk dengan username serta password. Username dipetakan ke email internal Firebase, jadi pengguna tidak perlu menyiapkan alamat email saat menggunakan aplikasi.
- Penghapusan akun tersedia dari menu akun, meminta verifikasi password, lalu menghapus akun Firebase, tugas cloud, dan cache lokal.

## Fitur di Luar MVP

Untuk menjaga agar pengembangan aplikasi tetap sederhana dan dapat diselesaikan dalam waktu yang tersedia, fitur berikut tidak akan dikerjakan:

- Sinkronisasi dengan Google Calendar.
- Sistem chat.
- Integrasi dengan sistem akademik kampus.
- Artificial Intelligence (AI).
- Sistem pembayaran.
- Sinkronisasi antar perangkat.
- Fitur kerja kelompok secara real-time.

## Kriteria Aplikasi Dinyatakan Berhasil

Aplikasi dinyatakan berhasil apabila:

1. Pengguna dapat menambahkan tugas dengan informasi yang diperlukan.
2. Pengguna dapat melihat daftar tugas yang telah dibuat.
3. Aplikasi dapat menampilkan tugas berdasarkan prioritas.
4. Pengguna dapat mengetahui deadline setiap tugas.
5. Pengguna dapat mengubah status tugas.
6. Pengguna dapat mengedit dan menghapus tugas.
7. Aplikasi dapat digunakan dengan mudah oleh mahasiswa.
8. Fitur utama aplikasi dapat berjalan tanpa error.
9. Aplikasi dapat membantu pengguna menentukan tugas yang perlu dikerjakan terlebih dahulu.

## Tujuan Pengembangan

Tujuan utama pengembangan aplikasi ini adalah menyediakan aplikasi sederhana yang dapat membantu mahasiswa mengelola tugas kuliah dan menentukan prioritas pengerjaan berdasarkan deadline dan tingkat kepentingan tugas.

## Batasan Pengembangan

Aplikasi difokuskan pada pengelolaan tugas secara pribadi. Aplikasi tidak mencakup sistem akademik kampus, komunikasi antar mahasiswa, maupun integrasi dengan layanan eksternal.

## Kesimpulan

Aplikasi Prioritas Tugas diharapkan dapat menjadi solusi sederhana bagi mahasiswa dalam mengelola tugas kuliah. Dengan adanya fitur pencatatan tugas, deadline, status, dan prioritas, mahasiswa dapat lebih mudah menentukan tugas yang harus diselesaikan terlebih dahulu dan mengurangi risiko terlambat mengumpulkan tugas.

## 01 · Identifikasi Risiko: Log

- **Fitur:** Logging runtime aplikasi Android/Flutter.
- **Pemicu:** Error Flutter yang tidak tertangani, kegagalan inisialisasi Firebase, atau kegagalan operasi aplikasi seperti autentikasi dan pengelolaan tugas/profil.
- **Data atau akses yang terpapar:** Objek error dan stack trace yang dicatat dapat mengungkap detail teknis aplikasi atau layanan. Log runtime dapat dilihat oleh pihak yang memiliki akses ke perangkat atau alat debugging seperti ADB/logcat. Password dan isi tugas tidak dicatat secara langsung, tetapi detail sensitif yang mungkin terkandung dalam pesan error tetap berisiko terbuka.


## Bukti Visual P4
https://docs.google.com/document/d/1jU221n2JBUzXiuxHoGYE2fsdg-1obOOlIHwQ6Yk54ng/edit?usp=sharing

## Pengerjaan P5
https://docs.google.com/document/d/1iguGg44L-jRPGOZF1VckO8a3YigKOeDQr58c05ZCc3s/edit?tab=t.0

## Pengerjaan P6
https://docs.google.com/document/d/13c2LEjvcovEeVipLdn08Z3k1YRBfzyxg7wsu8pangmQ/edit?usp=sharing

## Pengerjaan P7 (Cek di README mobile untuk detail)
https://docs.google.com/document/d/1loVD8cEYStUS_y7Fq-UE4O4IeEiTbDEppnMLO_HY4vo/edit?usp=sharing

## Pengerjaan P8 (Menggunakan Android Virtual dikarenakan handphone tidak bisa dikonekan ke desktop)
https://docs.google.com/document/d/1GVQpmsvLXElpLO5B5qLIqGSRqoXamZ9iSIvMkPNoViI/edit?usp=sharing

## Pengerjaan P9 
https://docs.google.com/document/d/1UxRTnt5EBwzr1ppFTJOcy-tWpIYphYTb8eVJQK1laGM/edit?tab=t.0

## Pengerjaan P10
https://docs.google.com/document/d/1yKKolQmPWeZ20GEaT9xZOk8jxSg6qcg88H3V2GVDYdg/edit?usp=sharing

## Pengerjaan P11(docs dibawah opsional, pengerjaan asli lihat Branch dan alur release)
https://docs.google.com/document/d/1TOZFMlBYdn3vdJz0vDfhDS2UBwAYhHIETB3yKCxr0zI/edit?usp=sharing


### Branch dan alur release

- `v1.0`: release yang sudah dinyatakan OK.
- `v1.0_dev`: branch pengembangan untuk memperbaiki bug tertentu dan menjalankan unit test.
- `v1.1`: branch target untuk hasil P11 yang telah lulus pengujian.

Pipeline di
[.github/workflows/flutter-ci.yml](apps/mobile/.github/workflows/flutter-ci.yml)
menjalankan `flutter analyze` dan `flutter test` untuk push serta pull request ke
branch `v1.0_dev`, `v1.1`, dan `main`. Pipeline harus berstatus hijau sebelum
build/deploy dapat dilakukan.

### Simulasi unit test gagal

Untuk membuktikan bahwa pipeline membentuk quality gate:

1. Tambahkan sementara satu test yang sengaja salah pada branch `v1.0_dev`,
   misalnya mengharapkan `2 + 2 == 5`.
2. Jalankan `flutter test`.
3. Ambil screenshot terminal yang memperlihatkan nama test, assertion, dan status
   `Some tests failed`.
4. Pastikan GitHub Actions berwarna merah dan tidak menjalankan tahap deploy.
5. Perbaiki test/bug, kembalikan ekspetasi ke benar, lalu jalankan
   `flutter test` lagi.
6. Ambil screenshot `All tests passed!` dan pipeline hijau.

Contoh kegagalan uji yang disengaja sementara:

```dart
test('simulasi kegagalan P11', () {
  expect(2 + 2, 5);
});
```

Dampak kegagalan unit test:

- Build/deploy tidak boleh melanjutkan ke live.
- Pull request atau branch tidak boleh dianggap siap untuk testing tahap dua.
- Kegagalan commit terlihat pada log CI dan perlu ditindaklanjuti.
- Hanya perbaikan yang membuat seluruh unit test lulus yang boleh diteruskan ke
  `v1.1` dan deployment.

## Pengerjaan P12 dan P13 - Project Review

Pengerjaan P12 berfokus pada review proyek, pencarian bug, perbaikan bug, dan
penambahan fitur kecil tanpa mengubah alur utama aplikasi.

### Finding Bug

Bug yang ditemukan pada bagian sesi fokus:

- Saat pengguna berpindah dari tab **Fokus** ke tab **Beranda** atau
  **Riwayat**, lalu kembali lagi ke tab **Fokus**, waktu sesi dapat kembali ke
  durasi awal.
- Kondisi ini membuat sesi fokus yang sedang berjalan atau dijeda kehilangan
  progres karena state layar fokus tidak dipertahankan.
- Dampaknya, pengguna harus memulai ulang sesi dan waktu yang sudah berjalan
  tidak lagi sesuai dengan progres sebelumnya.

### Fixing Bug

Bug timer sesi fokus telah diperbaiki:

- Layar **Fokus** tetap dipasang pada struktur navigasi utama dan disimpan
  dengan state-nya ketika pengguna berpindah tab.
- Waktu yang tersisa, status berjalan/jeda, serta pengaturan sesi tetap
  dipertahankan saat pengguna kembali ke tab **Fokus**.
- Timer tidak lagi kembali ke durasi awal hanya karena pengguna membuka bagian
  lain aplikasi.
- Tombol **Ulangi** tetap berfungsi untuk mengatur ulang timer secara sengaja.

Untuk menguji perbaikan ini:

1. Buka tab **Fokus** dan mulai sesi.
2. Berpindah ke tab **Beranda** atau **Riwayat**.
3. Kembali ke tab **Fokus**.
4. Pastikan waktu yang tersisa tidak kembali ke durasi awal dan sesi tetap
   berjalan atau dijeda sesuai keadaan sebelumnya.

### Add Small Features

Fitur kecil yang ditambahkan adalah pilihan bunyi alarm MP3 untuk sesi fokus:

- Pengguna dapat memilih satu file MP3 dari pemilih file Android.
- File MP3 yang dipilih disalin ke penyimpanan privat aplikasi, sehingga tidak
  perlu izin akses luas ke penyimpanan.
- Nama file dan lokasi salinan disimpan agar alarm tetap tersedia setelah
  aplikasi ditutup.
- Saat sesi fokus berakhir, aplikasi memutar file MP3 yang dipilih.
- Saat aplikasi berada di latar belakang atau proses Flutter sudah keluar,
  Android menggunakan alarm native dalam mode alarm clock untuk menjalankan
  foreground service dan memutar MP3 pilihan
  tepat waktu meskipun aplikasi tidak dibuka. Penjadwalan native dipanggil
  sebelum inisialisasi plugin, dan Android dapat meminta izin alarm tepat waktu
  agar alarm tidak tertunda saat perangkat masuk Doze.
- Android 15 menerima izin `USE_EXACT_ALARM` untuk aplikasi timer/alarm,
  sehingga jadwal exact tidak bergantung pada persetujuan pengguna terhadap
  `SCHEDULE_EXACT_ALARM`.
- Pemutar MP3 meminta audio focus khusus alarm dan tetap berada dalam
  foreground service sampai lagu selesai, sehingga audio tidak tertahan oleh
  aplikasi lain atau mode layar mati.
- Notifikasi selesai menyediakan aksi **Matikan alarm**. Saat aplikasi dibuka
  kembali, layar Fokus juga menampilkan tombol untuk menghentikan lagu native
  dan menghapus notifikasi.
- Saat sesi dijadwalkan, aplikasi menampilkan notifikasi tetap berisi teks
  **Alarm fokus • ... menit** dan tombol **Matikan alarm**. Saat waktu habis,
  notifikasi tersebut dihapus dan MP3 diputar tanpa membuat notifikasi selesai
  baru.
- Tombol **Matikan alarm** membatalkan alarm Android, menghentikan MP3,
  menghapus notifikasi, dan mereset timer aplikasi ke durasi awal.
- Status tombol aplikasi dan aksi notifikasi disinkronkan. Mematikan alarm dari
  notifikasi menghapus tombol pada aplikasi, sedangkan mematikan dari aplikasi
  menghapus notifikasi. Setiap sesi fokus berikutnya dijadwalkan sebagai alarm
  baru dan tetap menampilkan notifikasi serta memutar MP3.
- Waktu selesai sesi disimpan oleh Android secara absolut. Jika proses Flutter
  dihentikan lalu aplikasi dibuka kembali, sisa waktu dipulihkan dari waktu
  selesai yang tersimpan sehingga timer tidak kembali ke durasi awal.
- Jika Android membatasi foreground service saat alarm berdering, receiver
  langsung memutar MP3 sebagai jalur cadangan,
  sehingga alarm tetap dapat berjalan meskipun proses Flutter tidak tersedia.
- Alarm clock memakai receiver independen, sedangkan jalur exact alarm memulai
  foreground service langsung. Kedua jalur dideduplikasi agar MP3 dan
  notifikasi hanya muncul satu kali.
- Jika file MP3 belum dipilih atau dihapus, aplikasi menggunakan bunyi alarm
  bawaan sistem.
- Saat MP3 sedang diputar, pengguna dapat menekan **Matikan alarm**.

Catatan: Fitur Alarm berfungsi, tetapi saat aplikasi berada di latar belakang dalam waktu yang lama, file mp3 tidak terbuka, setelah melalui testing dan perbaikan, masih tidak menghasilkan apapun, di waktu 8 detik aplikasi masih memainkan file mp3 saat berada di latar belakang tetapi diatas waktu tersebut (8detik) aplikasi tidak bisa memainkan mp3.
Detail penggunaan fitur MP3 dan alur demo sesi fokus tersedia pada
[README aplikasi mobile](apps/mobile/README.md).
