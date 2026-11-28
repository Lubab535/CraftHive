# Catatan Perubahan

Dokumentasi ini mencatat perubahan yang dilakukan pada proyek CraftHive beserta penyesuaian lingkungan pengembangannya.

## 28 November 2026

### Konfigurasi proyek

- Menambahkan `laravel/boost` sebagai dependensi pengembangan melalui Composer.
- Memperbarui [composer.lock](composer.lock) untuk dependency Laravel Boost dan package pendukungnya.
- Mengonfigurasi Laravel Boost untuk alat pengembangan Claude Code.
- Menyiapkan guideline, skill, dan MCP server yang mendukung pengembangan Laravel.

### Backend REST API

- Mengaktifkan routing API Laravel di `/api` tanpa menambahkan paket autentikasi baru.
- Menambahkan registrasi, login, logout, dan profil pengguna dengan bearer token yang di-hash di database dan kedaluwarsa setelah 30 hari.
- Menambahkan role `member`, `moderator`, dan `admin`, middleware autentikasi/otorisasi, serta perintah CLI untuk menetapkan admin pertama.
- Menambahkan postingan, komentar, kategori, unggah gambar, pencarian, filter, pengurutan trending/likes, dan detail artikel.
- Menambahkan fitur suka, follow kreator, notifikasi database, dan riwayat kunjungan.
- Menambahkan laporan konten dan endpoint moderasi untuk meninjau atau menyembunyikan postingan/komentar.
- Menambahkan endpoint dashboard trending dan aktivitas terbaru serta endpoint admin untuk mengelola pengguna dan kategori.
- Menambahkan kategori awal melalui seeder. Seeder tidak lagi membuat akun demo dengan kata sandi bawaan.
- Memodelkan katalog sebagai postingan forum sesuai tujuan CraftHive dan referensi aplikasi mirip Reddit; data penerbit dan stok buku tidak diterapkan.

### Aplikasi Flutter

- Mengganti layar penghitung bawaan Flutter dengan aplikasi CraftHive yang terhubung ke Laravel REST API.
- Membagi kode Flutter ke dalam `screens/`, `services/`, `theme/`, `utils/`, dan `widgets/`; `main.dart` hanya menjadi entry point.
- Menambahkan login/registrasi, penyimpanan bearer token aman, feed trending/terbaru, pencarian/filter, detail postingan, komentar, suka, laporan, dan unggah gambar.
- Menambahkan halaman notifikasi, profil beserta riwayat baca, pengelolaan anggota/kategori untuk admin, dan antrean moderasi untuk moderator.
- Menambahkan alamat API bawaan untuk emulator Android dan localhost; dapat diubah dengan `--dart-define=API_BASE_URL=https://alamat-backend/api`.

### Pengujian

- Menambahkan pengujian fitur untuk registrasi/token, autentikasi, validasi postingan, idempotensi suka/notifikasi, izin moderasi, penyembunyian konten, dan riwayat kunjungan.
- Menjalankan seluruh pengujian backend: 13 kasus lulus.
- Menambahkan uji widget Flutter untuk halaman masuk dan alur menampilkan formulir registrasi.
- Flutter static analysis selesai tanpa temuan; kedua uji widget lulus.
- Build Flutter Web berhasil; build standar menampilkan peringatan kompatibilitas WASM dari plugin penyimpanan aman, tetapi output web berhasil dibuat.

### Cara menggunakan

- Jalankan migrasi dan seeder dengan `php artisan migrate --seed`.
- Promosikan akun yang sudah terdaftar menjadi admin melalui terminal tepercaya: `php artisan app:promote-user-to-admin email@example.com`.
- Jalankan `php artisan storage:link` agar gambar postingan dari disk `public` dapat diakses.
- Kirim token hasil registrasi/login pada header `Authorization: Bearer <token>`.
- Endpoint publik utama: `GET /api/categories`, `GET /api/posts`, `GET /api/posts/{id}`, dan `GET /api/users/{id}`.
- Endpoint terautentikasi utama: `GET /api/dashboard`, `POST /api/posts`, `PUT /api/posts/{id}/like`, `GET /api/notifications`, dan endpoint komentar/follow/laporan.
- Daftar komentar publik tersedia melalui `GET /api/posts/{id}/comments`.
- Endpoint admin/moderator berada di `/api/admin/*` dan `/api/moderation/*`.
- Jalankan Flutter dari `craft_hive/` dengan `flutter run`; gunakan `--dart-define=API_BASE_URL=...` jika backend tidak berada di alamat bawaan.
