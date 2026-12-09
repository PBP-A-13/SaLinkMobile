# SaLink Mobile

> Aplikasi mobile **SaLink**: platform pertukaran dan pemanfaatan kembali sumber daya di lingkungan kampus Universitas Indonesia.

Aplikasi ini dibangun menggunakan **Flutter** untuk Proyek Akhir Semester **Pemrograman Berbasis Platform (CSGE602022)** Gasal 2026/2027, Fakultas Ilmu Komputer Universitas Indonesia. Seluruh data aplikasi tersimpan di situs web Django (Proyek Tengah Semester) yang di-deploy di PWS dan diakses melalui web service **Django REST Framework (DRF)**.

---

## 1. Anggota Kelompok

| Nama Lengkap | NPM |
| --- | --- |
| KEIZORA JELITA WOHINGATI | 2506597510 |
| HADYASALHA ALINA ANINDYA | 2506620406 |
| MUHAMMAD HASBI ASSIDDIQ | 2506624360 |
| BALQIS RAIHANA | 2506625981 |
| BAGAS MAHENDRA SRIKASTA | 2506656551 |

---

## 2. Deskripsi Aplikasi

**SaLink Mobile** memfasilitasi pertukaran dan pemanfaatan kembali sumber daya di lingkungan kampus Universitas Indonesia dengan alur COD/serah-terima di titik temu kampus yang mudah dikenali (seperti Perpusat UI, Fasilkom UI, Kutek, dan Stasiun UI). Melalui aplikasi ini, mahasiswa dapat:

- Melihat katalog dan bertransaksi barang bekas layak pakai (*preloved*) maupun hibah gratis (**Saling Beli**).
- Meminjam serta meminjamkan alat perkuliahan atau perlengkapan praktikum/kegiatan dengan konfirmasi serah-terima dua arah (**Saling Pinjam**).
- Mengklaim maupun membagikan makanan berlebih yang masih layak konsumsi untuk mengurangi pemborosan makanan (**Saling Bagi**).
- Melihat jadwal, menawarkan, dan mencari tumpangan (tebengan) di sekitar kampus UI beserta fitur chat koordinasi (**Saling Nebeng**).
- Mengakses akun mahasiswa melalui autentikasi terpusat yang terintegrasi dengan situs web Django (**User Page**).

---

## 3. Daftar Modul & Pembagian Kerja

### KEIZORA JELITA WOHINGATI: User Page / Main Page / Akun Bersama (`auth` / `main`)
- Halaman utama (beranda) dengan navigasi cepat ke seluruh modul dan *navigation drawer* (`LeftDrawer`).
- Manajemen sesi login, registrasi akun mahasiswa, profil pengguna, dan logout terintegrasi dengan DRF Token Authentication (`/api/v1/auth/`).

### HADYASALHA ALINA ANINDYA: Saling Nebeng / Transportasi Bersama (`saling_tebeng`)
- Daftar tawaran tebengan aktif lengkap dengan filter rute asal, tujuan kampus, waktu, dan kapasitas kursi.
- Formulir untuk menawarkan tebengan baru beserta jadwal mingguan dan detail kendaraan.
- Halaman daftar booking perjalanan saya dan ruang percakapan (*chat*) untuk koordinasi titik jemput antara driver dan penumpang.

### MUHAMMAD HASBI ASSIDDIQ: Saling Bagi / Makanan Berlebih (`saling_bagi`)
- Etalase makanan berlebih dengan fitur pencarian, filter 10 lokasi kantin UI, dan pengurutan (terbaru, porsi terbanyak, segera kedaluwarsa).
- Lembar detail makanan (*bottom sheet*) beserta pengajuan janji temu pengambilan makanan.
- Formulir bagikan makanan baru dengan validasi input, opsi lokasi lainnya, dan pemilihan batas layak konsumsi.
- Integrasi endpoint DRF `/api/saling-bagi/makanan/` dan `/api/saling-bagi/janji-temu/`.

### BALQIS RAIHANA: Saling Beli / Preloved & Hibah (`saling_beli`)
- Katalog barang bekas dan hibah gratis melalui HTTP request ke endpoint DRF `/saling-beli/json/`, lengkap dengan pencarian, filter kategori, filter hibah gratis, sorting harga, label username penjual, dan paginasi 10 item per segmen (*Muat Lebih Banyak*).
- Halaman detail barang (`SalingBeliDetailPage`) dengan informasi kondisi, titik COD kampus, metode payout, tombol **Beli Sekarang / Klaim Gratis** + **Tracker Transaksi COD 2-Arah** (`/saling-beli/order/<id>/update-stage/`), **Tawar Harga (Nego)**, **Chat Penjual** (`SalingBeliChatPage`, wajib login), serta tombol **Edit & Hapus** khusus pemilik barang.
- Formulir tambah dan edit barang (`SalingBeliFormPage`) dengan toggle hibah gratis (Rp0), validasi input, serta integrasi CRUD (`POST /saling-beli/create/`, `PATCH /saling-beli/<id>/update/`, `DELETE /saling-beli/<id>/delete/`).

### BAGAS MAHENDRA SRIKASTA: Saling Pinjam / Alat & Barang (`saling_pinjam`)
- Katalog barang pinjaman dengan filter kategori, pencarian, dan kalender peminjaman interaktif.
- Formulir pengajuan pinjaman barang dan formulir CRUD untuk mendaftarkan, mengedit, serta menghapus barang pinjaman milik sendiri (`SalingPinjamFormPage`).
- Mekanisme **konfirmasi serah-terima dua arah** (*Two-Way Handover & Return Confirmation*) pada tahap pengambilan dan pengembalian barang melalui endpoint `/saling-pinjam/api/requests/<id>/confirm-handover/` dan `confirm-return/`.

---

## 4. Peran / Aktor Pengguna

| Aktor | Hak Akses |
| --- | --- |
| **Pengguna Tamu (Guest)** | Membuka aplikasi dan menjelajah seluruh katalog (barang preloved, makanan berlebih, jadwal tebengan, dan barang pinjaman) tanpa login. |
| **Mahasiswa Terautentikasi** | Semua akses tamu, ditambah aksi yang mengubah/mengirim data: membuat/mengedit/menghapus listing barang, mengajukan pinjaman & konfirmasi serah-terima dua arah, membagikan/mengklaim makanan, menawarkan/memesan tebengan, chat, dan mengelola profil. |

---

## 5. Alur Integrasi Data (Web Service Django REST Framework)

Data tidak disimpan statis di dalam aplikasi, melainkan diambil dan dikirim secara asinkron ke backend Django yang di-deploy di PWS (`https://muhammad-hasbi52-salink.pws.cs.ui.ac.id`).

1. **Endpoint REST API (Django):** Situs web menyediakan endpoint JSON melalui Django REST Framework (DRF).
2. **Pemanggilan Asinkron (Flutter):** Aplikasi mengirim HTTP request (`http.get`, `http.post`, `http.patch`, `http.delete`) secara asinkron dengan header `Accept: application/json` dan `Content-Type: application/json`.
3. **Autentikasi Berbasis Token:** Pengguna login melalui `/api/v1/auth/login/`, lalu token disimpan secara lokal menggunakan `SharedPreferences` dan dikirim pada header setiap request yang membutuhkan autentikasi (`Authorization: Token <token>`).
4. **Parsing JSON ke Model Dart:** Respons JSON di-decode menggunakan `dart:convert` dan dipetakan ke model Dart (`ItemListing.fromJson`, `BorrowItem.fromJson`, `Makanan.fromJson`, dll.).
5. **Penyajian Data di UI:** Data ditampilkan secara reaktif menggunakan `FutureBuilder`, `ListView.builder`, `GridView.builder`, dan `RefreshIndicator`.
6. **Mutasi Data:** Formulir dan tombol aksi mengirim payload JSON ke endpoint DRF terkait lalu memperbarui tampilan secara langsung.

### Daftar Endpoint Utama

| Modul | Method | Endpoint | Keterangan |
| --- | --- | --- | --- |
| Autentikasi | POST | `/api/v1/auth/login/` | Autentikasi login pengguna dan penerbitan Token |
| Autentikasi | POST | `/api/v1/auth/register/` | Pendaftaran akun pengguna baru via REST API |
| Autentikasi | GET | `/api/v1/auth/profile/` | Mengambil data profil pengguna yang sedang login |
| Autentikasi | POST | `/api/v1/auth/logout/` | Menghapus token autentikasi di server |
| Saling Beli | GET | `/saling-beli/json/` | Mengambil seluruh katalog barang aktif |
| Saling Beli | GET | `/saling-beli/<id>/` | Mengambil data detail satu barang preloved |
| Saling Beli | POST | `/saling-beli/create/` | Menambah barang baru via REST API |
| Saling Beli | PATCH | `/saling-beli/<id>/update/` | Memperbarui data barang milik penjual |
| Saling Beli | DELETE | `/saling-beli/<id>/delete/` | Menghapus barang milik penjual |
| Saling Beli | POST | `/saling-beli/detail/<id>/order/` | Membuat pesanan langsung (Beli Sekarang / Klaim Hibah) |
| Saling Beli | POST | `/saling-beli/order/<id>/update-stage/` | Memperbarui tahap transaksi COD 2-arah |
| Saling Beli | POST | `/saling-beli/detail/<id>/offer/` | Mengajukan penawaran harga (Nego) ke penjual |
| Saling Beli | GET / POST | `/saling-beli/detail/<id>/chats/` | Mengambil riwayat & mengirim pesan chat ke penjual |
| Saling Pinjam | GET | `/saling-pinjam/api/items/` | Mengambil daftar barang yang dapat dipinjam |
| Saling Pinjam | POST | `/saling-pinjam/api/items/` | Mendaftarkan barang pinjaman baru |
| Saling Pinjam | POST | `/saling-pinjam/api/items/<id>/update/` | Memperbarui data barang pinjaman milik sendiri |
| Saling Pinjam | POST | `/saling-pinjam/api/items/<id>/delete/` | Menghapus barang pinjaman milik sendiri |
| Saling Pinjam | POST | `/saling-pinjam/api/items/<id>/request/` | Mengajukan peminjaman barang ke pemilik |
| Saling Pinjam | GET | `/saling-pinjam/api/my-borrows/` | Mengambil riwayat pinjaman dan daftar barang milik user |
| Saling Pinjam | POST | `/saling-pinjam/api/requests/<id>/confirm-handover/` | Konfirmasi serah-terima dua arah saat pengambilan |
| Saling Pinjam | POST | `/saling-pinjam/api/requests/<id>/confirm-return/` | Konfirmasi serah-terima dua arah saat pengembalian |
| Saling Bagi | GET | `/api/saling-bagi/makanan/` | Mengambil daftar makanan berlebih (`?lokasi=` & `?search=`) |
| Saling Bagi | POST | `/api/saling-bagi/makanan/` | Menambahkan makanan berlebih yang dibagikan |
| Saling Bagi | GET | `/api/saling-bagi/janji-temu/` | Mengambil daftar janji temu pengambilan makanan |
| Saling Bagi | POST | `/api/saling-bagi/janji-temu/` | Mengajukan janji temu pengambilan makanan |
| Saling Nebeng | GET | `/saling-nebeng/json/` | Mengambil daftar jadwal tebengan aktif |
| Saling Nebeng | POST | `/saling-nebeng/nebeng/tawarkan/` | Mempublikasikan jadwal tebengan baru |
| Saling Nebeng | GET / POST | `/saling-nebeng/nebeng/jadwal/<id>/chat/pesan/` | Mengambil & mengirim pesan chat perjalanan |

---

## 6. Tautan Desain & Deployment

- **Desain Figma:** [SaLink UI/UX Wireframe](https://www.figma.com/design/mLX7a6qFC62AiaaPumui8N/SaLink)
- **APK (GitHub Release):** *(ditambahkan setelah rilis)*
- **APK (Bitrise):** [SaLink Mobile APK (Bitrise)](https://app.bitrise.io/release-management/workspaces/7ca049257c53f82a/connected-apps/b2fcda6f-9736-4a26-a0fc-b48f8ed69769/installable-artifacts/f13b409f-2fd8-48a7-b95e-f4817b561f32)
- **Video Promosi (Bonus):** [Video Promosi SaLink (Web & Mobile)](https://youtu.be/06TC-oW_Mt8)


---

## 7. AI Disclosure

Dalam pengembangan **SaLink Mobile**, kelompok kami memanfaatkan bantuan AI (*coding assistant*) secara bertanggung jawab sebagai alat bantu percepatan penulisan kode, *debugging*, dan penyusunan *unit/widget test*. Seluruh kode yang dihasilkan tetap ditinjau, disesuaikan dengan arsitektur proyek, dan diuji secara manual maupun otomatis.

### Tujuan & Strategi Prompt
- Membantu merancang struktur model Dart (`ItemListing`, `BorrowItem`, `ActiveBorrowSlot`), *service layer* HTTP client dengan autentikasi Token DRF, serta komponen UI Flutter yang selaras dengan tema retro SaLink Web.
- Membantu menyusun logika **konfirmasi serah-terima dua arah** (*Two-Way Handover & Return Confirmation*) pada modul Saling Pinjam beserta *unit test* Django dan *widget test* Flutter.
- Membantu *troubleshooting* konfigurasi *build* Android (SDK/NDK), CORS, dan *GitHub Actions CI*.

### Batasan & Kelemahan AI yang Ditemukan
- **Asinkron & `BuildContext`:** Beberapa kode UI awal yang disarankan AI memanggil `ScaffoldMessenger` atau `Navigator` setelah operasi `await` tanpa pengecekan `mounted`, yang memicu peringatan `use_build_context_synchronously`.
- **Ketidaksesuaian Model & Widget Test:** Perubahan skema model (seperti penambahan field konfirmasi dua arah di `ActiveBorrowSlot`) sempat menyebabkan *error* kompilasi pada pemanggilan *constructor* lama dan kegagalan `pumpAndSettle()` di *widget test*.
- **Konfigurasi Lingkungan Lokal:** AI tidak langsung mengetahui kondisi spesifik SDK lokal (seperti NDK Android yang belum terunduh utuh atau perbedaan *database* lokal vs PWS).

### Perbaikan Manual yang Dilakukan
- Melakukan *refactoring* penanganan `BuildContext` dengan menyimpan referensi `ScaffoldMessengerState` sebelum `await` dan memastikan pengecekan `if (!mounted) return;`.
- Menambahkan *backward compatibility* pada model `ActiveBorrowSlot`, safe JSON decoding (`_safeJsonDecode`) untuk menangani respons non-JSON, serta menyesuaikan *widget test* dan *backend unit test* hingga `flutter analyze` (0 *issues*) dan seluruh 13 *test* lulus.
- Memperbaiki *RenderFlex bottom overflow* pada `menu.dart` (`mainAxisExtent` & `catalogCardHeight`) serta `saling_beli_page.dart` (`childAspectRatio`), dan memverifikasi seluruh endpoint terhadap server PWS serta perangkat Android.
