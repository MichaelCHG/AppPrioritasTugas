# Prioritas Tugas

Aplikasi Flutter untuk mencatat tugas kuliah, mengatur deadline, prioritas,
kesulitan, catatan, dan status pengerjaan.

## Alur demo

1. Daftar dengan username (3-24 karakter: huruf kecil, angka, atau `_`) dan
   password minimal 6 karakter, lalu masuk.
2. Tambah atau edit tugas dengan mata kuliah, deadline, prioritas, kesulitan,
   dan catatan. Tugas baru harus memiliki deadline di masa depan.
3. Gunakan filter status dan menu tiap tugas untuk memperbarui status menjadi
   belum dikerjakan atau sedang dikerjakan. Saat tugas dicentang selesai,
   setujui dialog konfirmasi untuk memindahkannya dari daftar aktif ke tab
   **Riwayat**. Riwayat mempertahankan data tugas; tindakan ini tidak menghapus
   dokumen secara permanen. Pada tab **Riwayat**, buka menu titik tiga untuk
   memilih **Hapus semua riwayat tugas**. Aplikasi meminta konfirmasi sebelum
   menghapus seluruh tugas selesai; tugas aktif tetap dipertahankan.
4. Beranda menampilkan popup pengingat jika tugas aktif akan jatuh tempo dalam
   satu jam. Aplikasi juga meminta izin notifikasi Android saat tugas
   ditambahkan; setelah diizinkan, notifikasi sistem dijadwalkan satu jam
   sebelum deadline (atau segera bila deadline kurang dari satu jam lagi).
   Kotak **Belum selesai** berwarna merah menampilkan jumlah tugas aktif.
5. Tab **Fokus** menyediakan timer yang durasinya dapat diatur dalam menit,
   disimpan untuk penggunaan berikutnya, dikaitkan dengan tugas, dijeda, atau
   diulang. Pada pilihan **Fokus pada tugas (opsional)**, pilih **Tidak Ada**
   untuk menjalankan sesi fokus tanpa mengaitkan tugas. Pilih file MP3 untuk
   bunyi saat
   sesi berakhir; Android membuka pemilih file sistem dan hanya memberikan
   akses ke file yang dipilih. File disalin ke penyimpanan privat aplikasi, jadi
   izin akses luas ke penyimpanan tidak diperlukan. Saat aplikasi berada di
   latar belakang, Android menjadwalkan alarm native melalui `AlarmManager`.
   Alarm menggunakan mode alarm clock agar Android tetap menjalankannya tepat
   waktu saat perangkat masuk Doze atau aplikasi tidak dibuka. Alarm tersebut
   menjalankan foreground service untuk memutar MP3 pilihan, sehingga alarm
   tetap dapat terdengar bahkan ketika
   proses Flutter sudah keluar. Penjadwalan native dipanggil sebelum
   inisialisasi plugin agar sesi yang segera ditutup tetap memiliki alarm.
   Android dapat meminta izin alarm tepat waktu untuk menjaga ketepatan.
   Android 15 menerima izin `USE_EXACT_ALARM` untuk aplikasi timer/alarm,
   sehingga jadwal exact dapat dibuat tanpa bergantung pada persetujuan
   `SCHEDULE_EXACT_ALARM` pengguna.
   Pemutar MP3 meminta audio focus dengan penggunaan `USAGE_ALARM` dan tetap
   berada dalam foreground service sampai lagu selesai.
   Android 15 juga menerima izin `USE_EXACT_ALARM` untuk aplikasi timer/alarm,
   sehingga jadwal exact dapat dibuat tanpa bergantung pada persetujuan
   `SCHEDULE_EXACT_ALARM` pengguna.
   Saat sesi dijadwalkan, aplikasi menampilkan notifikasi tetap dengan teks
   **Alarm fokus • ... menit** dan tombol **Matikan alarm**. Saat waktu habis,
   notifikasi tersebut dihapus dan MP3 diputar tanpa membuat notifikasi selesai
   baru.
   Tombol **Matikan alarm** membatalkan alarm Android, menghentikan MP3,
   menghapus notifikasi, dan mereset timer aplikasi ke durasi awal.
   Notifikasi memiliki tombol
   **Matikan alarm**; tombol tersebut menghentikan lagu dan menghapus
   notifikasi. Jika aplikasi dibuka kembali, tombol **Matikan alarm** pada
   layar Fokus juga dapat menghentikan lagu native yang masih berjalan.
   Status tombol disinkronkan dengan aksi notifikasi: jika alarm dimatikan
   dari notifikasi, tombol pada aplikasi menghilang; jika dimatikan dari
   aplikasi, notifikasi ikut hilang. Setiap sesi fokus baru menjadwalkan alarm
   tersendiri, sehingga sesi berikutnya tetap memutar lagu dan menampilkan
   notifikasi. Waktu selesai disimpan oleh Android secara absolut; jika proses
   Flutter dihentikan lalu aplikasi dibuka kembali, sisa waktu dipulihkan dari
   waktu selesai tersebut, bukan dihitung ulang dari durasi awal.
   Jika Android membatasi foreground service saat alarm berdering, receiver
   langsung memutar MP3 sebagai jalur cadangan
   dengan wake lock, sehingga alarm tetap dapat berjalan saat proses Flutter
   tidak tersedia. Alarm clock memakai receiver independen, sedangkan jalur
   exact alarm memulai foreground service langsung. Kedua jalur dideduplikasi
   agar MP3 dan notifikasi hanya muncul satu kali.

## Cara mengecek autentikasi dan form

1. Pastikan koneksi internet tersedia dan Firebase Authentication provider
   **Email/Password** aktif di Firebase Console proyek.
   Pastikan juga database Cloud Firestore sudah dibuat dan aturan dari
   `firestore.rules` sudah dipublikasikan pada proyek Firebase yang sama.
2. Jalankan aplikasi dari `apps/mobile` dengan `flutter run` (atau jalankan
   aplikasi yang sama dari VS Code).
3. Pada layar masuk, tekan **Belum punya akun? Daftar**. Masukkan username
   3-24 karakter (huruf kecil, angka, atau `_`) dan password minimal 6
   karakter. Tekan **Daftar**; setelah berhasil aplikasi masuk ke beranda.
   Username dipetakan ke email internal Firebase, jadi tidak perlu email pribadi.
4. Tekan **Keluar**, lalu masukkan username dan password yang sama untuk menguji
   login. Username yang belum terdaftar atau password salah akan menampilkan
   pesan error.
5. Tekan **Tambah tugas**, isi nama tugas, mata kuliah, pilih deadline masa
   depan, prioritas, kesulitan, dan catatan opsional. Tekan **Simpan** lalu
   pastikan tugas terlihat di daftar. Nama kosong/kurang dari 3 karakter dan
   deadline yang sudah lewat akan ditolak.
6. Untuk mencoba batal, buka kembali form lalu tekan **Batal**, atau tutup
   pemilih tanggal/jam tanpa memilih. Untuk menguji penyuntingan dan penghapusan,
   gunakan menu titik tiga pada kartu tugas; penghapusan meminta konfirmasi.
7. Centang tugas aktif, pilih **Selesaikan** pada dialog, lalu buka **Riwayat**
   untuk memastikan tugas berpindah dan masih tersimpan. Pilih **Batal** pada
   dialog untuk memastikan tugas tidak berubah.
8. Untuk menguji penghapusan akun, buka menu **⋮ > Hapus akun**, baca peringatan,
   masukkan password akun, lalu konfirmasi. Firebase meminta verifikasi password
   terbaru; jika password salah, akun tetap ada. Jika berhasil, dokumen tugas
   cloud, profil, cache lokal, dan akun Firebase dihapus permanen.
9. Buka menu **⋮ > Profil**, isi **Nama tampilan** dan **Jurusan**, lalu pilih
   **Simpan profil**. Nama dan jurusan akan muncul di kiri atas beranda dengan
   ukuran teks yang menyesuaikan ruang, lalu tetap tersimpan saat form dibuka
   kembali. Jika Firestore gagal dibaca atau ditulis, form menampilkan pesan
   dan mempertahankan input agar pengguna dapat mencoba lagi.

Jika login gagal dengan pesan provider belum aktif, aktifkan Email/Password di
Firebase Console > Authentication > Sign-in method. Data akun dan tugas demo
akan tersimpan pada proyek Firebase yang dikonfigurasi untuk aplikasi.

## Review UI adaptif, keyboard, aksesibilitas, dan feedback

Jalankan aplikasi terlebih dahulu dari folder `apps/mobile` dengan `flutter run`
(atau tekan **F5** di VS Code setelah memilih emulator/perangkat). Ambil empat
screenshot saat aplikasi sedang berjalan:

1. **Layar kecil:** beranda di emulator ponsel, tampilkan ringkasan dan kartu
   tugas.
2. **Layar besar:** beranda di tablet/desktop atau browser dengan jendela lebar,
   tampilkan keseluruhan ringkasan dan daftar tugas.
3. **Keyboard aktif:** buka **Tambah tugas**, fokuskan kolom catatan atau nama,
   lalu ambil screenshot dengan keyboard terbuka dan kolom yang sedang diedit
   tetap terlihat. Geser isi form bila perlu.
4. **Feedback aksi:** simpan tugas dan ambil screenshot segera setelah pesan
   **“Tugas berhasil ditambahkan.”** muncul.

Untuk dokumentasi fitur profil, tambahkan screenshot berikut:

1. **Menu profil:** menu akun terbuka dengan pilihan **Profil**.
2. **Form profil:** tampilkan nama tampilan dan jurusan yang sudah terisi
   (gunakan data contoh, bukan data pribadi).
3. **Validasi profil:** kosongkan salah satu field lalu tekan **Simpan profil**
   agar pesan validasi terlihat.
4. **Profil tersimpan:** simpan perubahan, lalu buka kembali form untuk
   menunjukkan nilai tetap tersimpan dan terlihat pada kiri atas beranda.

Jika mengabadikan kondisi error koneksi, gunakan screenshot terpisah yang
memperlihatkan pesan gagal dan tombol **Coba lagi**; jangan tampilkan kredensial
atau data pribadi.

Screenshot diambil dari emulator/perangkat (misalnya tombol screenshot emulator
atau Snipping Tool), bukan dari hasil test. Untuk pemeriksaan aksesibilitas,
coba navigasi dengan TalkBack/VoiceOver dan pastikan label tombol, checkbox,
status tugas, serta tab dapat dibacakan. Ukuran layar dan keyboard emulator
dapat diubah untuk menguji tampilan adaptif dan form.

## Implementasi lanjutan

- **Autentikasi:** Firebase Authentication memakai username yang dipetakan ke
  email internal aplikasi; tidak memerlukan alamat email pribadi.
- **Pengingat deadline:** popup sementara dan penghitung tugas aktif berwarna
  merah, serta notifikasi Android terjadwal satu jam sebelum deadline. Izin
  notifikasi diminta saat tugas baru disimpan.
- **Sesi fokus:** timer Pomodoro dan bunyi alarm saat sesi berakhir. Pengguna
  dapat memilih MP3 melalui pemilih file Android; salinan lokalnya bertahan
  setelah aplikasi ditutup. Saat aplikasi berada di latar belakang,
  `AlarmManager` menjalankan foreground service Android untuk menampilkan
  pesan selesai dan memutar MP3 pilihan meskipun proses Flutter sudah keluar.
  Notifikasi menyediakan aksi **Matikan alarm** dan layar Fokus menampilkan
  tombol yang sama saat aplikasi dibuka kembali.
- **Penyimpanan:** Firestore menyimpan data per pengguna di
  `users/{uid}/tasks`; SharedPreferences menjadi cache baca per akun saat
  Firestore tidak tersedia.
- **Profil:** `namaTampilan` dan `jurusan` disimpan pada dokumen Firestore
  `users/{uid}`. Akses dokumen hanya diizinkan untuk pengguna yang UID-nya
  cocok, dan profil dihapus saat akun dihapus. Aturan ini memerlukan deployment
  `firestore.rules` ke Firebase Console.
- **Hapus akun:** meminta password untuk autentikasi ulang, menghapus tugas
  Firestore dan cache pengguna, kemudian menghapus akun Firebase. Karena
  penghapusan data cloud dan akun bukan satu transaksi, gangguan koneksi di
  tengah proses dapat membuat sebagian tugas terhapus sebelum akun selesai
  dihapus; aplikasi menampilkan error agar pengguna dapat mencoba lagi.

Firestore diakses melalui Firebase SDK, bukan REST API terpisah. Jalankan
verifikasi dari folder ini dengan `flutter test` dan `flutter analyze`.

## Log runtime Android

Error Flutter yang tidak tertangani, kegagalan inisialisasi Firebase, dan
kegagalan operasi aplikasi dicatat dengan kategori `prioritas_tugas` beserta
stack trace. Log tidak mencatat password atau isi tugas. Saat perangkat Android
terhubung melalui ADB, jalankan `flutter logs` dari folder ini untuk melihat log
runtime.

## APK untuk instalasi langsung

APK yang disiapkan untuk ponsel Android ARM64 dibuat dengan:

```powershell
flutter build apk --debug --split-per-abi --target-platform android-arm64
```

Hasilnya ada di `build/app/outputs/flutter-apk/app-arm64-v8a-debug.apk`. APK
debug dapat di-sideload untuk uji coba, tetapi belum dioptimalkan dan tetap
memungkinkan debugging. Pastikan perangkat mendukung ABI `arm64-v8a`.

Untuk APK release yang lebih kecil dan teroptimasi, jalankan
`flutter build apk --release --target-platform android-arm64` dari lingkungan
build yang diizinkan. Build release pada mesin ini terhenti karena Windows
Application Control memblokir `gen_snapshot.exe`; file release belum
dihasilkan. Konfigurasi Gradle saat ini menggunakan debug signing key, jadi
siapkan signing key release tersendiri untuk pembaruan aplikasi yang konsisten.
