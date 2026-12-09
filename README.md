# SaLink Mobile

SaLink Mobile adalah aplikasi Flutter untuk berbagi, menggunakan kembali, membeli, meminjam, dan mengatur perjalanan bersama di lingkungan Universitas Indonesia. Aplikasi terhubung ke backend SaLink berbasis Django yang dideploy di PWS.

## Informasi proyek

- **Mata kuliah:** Pemrograman Berbasis Platform (CSGE602022), Fasilkom UI
- **Tahun akademik:** 2026/2027
- **Aplikasi:** Flutter / Dart
- **Backend:** Django dan Django REST Framework (DRF)
- **Host API produksi:** [`muhammad-hasbi52-salink.pws.cs.ui.ac.id`](https://muhammad-hasbi52-salink.pws.cs.ui.ac.id)
- **Android application ID:** `salink.ui`

## Fitur

| Modul | Fitur utama |
| --- | --- |
| **Saling Beli** | Menjelajahi barang preloved dan hibah, melihat detail, membuat serta mengelola listing, memesan atau mengklaim barang, menawar dan merespons penawaran, mengirim pesan, serta mengikuti tahapan transaksi COD. |
| **Saling Pinjam** | Menjelajahi barang, memeriksa tanggal yang tersedia, mengajukan pinjaman, mengelola listing, melihat aktivitas pinjaman, serta mengonfirmasi serah-terima dan pengembalian oleh kedua pihak. |
| **Saling Bagi** | Menjelajahi makanan berlebih, mencari dan memfilter lokasi pengambilan, membagikan makanan, mengajukan janji temu, serta mengelola status janji temu. |
| **Saling Nebeng** | Menjelajahi dan memfilter jadwal, menawarkan perjalanan, bergabung atau membatalkan booking, serta berkoordinasi melalui pesan. Beberapa operasi saat ini masih menggunakan endpoint form/HTML Django, sedangkan chat memakai JSON; belum seluruh alur menggunakan DRF. |
| **Akun** | Mendaftar, masuk, melihat dan mengubah profil, mengelola avatar, serta keluar melalui layanan akun SaLink. |

Katalog publik dapat dilihat tanpa masuk. Pembuatan listing, booking, pesan, perubahan profil, dan aksi akun lainnya memerlukan autentikasi sesuai aturan backend.

## Anggota kelompok

| Nama | NPM | Area utama |
| --- | --- | --- |
| KEIZORA JELITA WOHINGATI | 2506597510 | User page, autentikasi, dan halaman utama |
| HADYASALHA ALINA ANINDYA | 2506620406 | Saling Nebeng |
| MUHAMMAD HASBI ASSIDDIQ | 2506624360 | Saling Bagi |
| BALQIS RAIHANA | 2506625981 | Saling Beli |
| BAGAS MAHENDRA SRIKASTA | 2506656551 | Saling Pinjam |

## Persyaratan dan menjalankan aplikasi

- Flutter SDK yang kompatibel dengan Dart `^3.13.7` (CI menggunakan Flutter `3.50.2`).
- Android Studio atau Android SDK untuk build Android.
- Java 17 untuk build Android Gradle.

Jalankan perintah berikut dari direktori ini:

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

Untuk membuat APK release:

```sh
flutter build apk --release
```

APK dibuat di `build/app/outputs/flutter-apk/app-release.apk`. Konfigurasi Android saat ini menandatangani build release dengan debug key agar build dapat dijalankan. Sebelum distribusi melalui toko aplikasi, gunakan keystore produksi yang disimpan secara aman.

## Arsitektur dan alur data

UI Flutter memanggil kelas layanan pada `lib/services/`. Layanan mengirim HTTP request secara asinkron ke backend Django, membaca JSON jika endpoint mengembalikan JSON, lalu memetakan data ke model Dart di `lib/models/`. Token akun disimpan menggunakan `SharedPreferences` dan dikirim pada request terautentikasi melalui header `Authorization: Token <token>`. Halaman Nebeng juga menggunakan beberapa endpoint form atau HTML lama seperti yang dijelaskan di bawah.

Host produksi saat ini ditulis langsung pada kelas layanan. Untuk memakai backend pengembangan, ubah base URL secara konsisten pada layanan terkait. Jangan menyimpan kredensial atau personal access token ke dalam repository. Aplikasi tidak menyertakan database lokal maupun sinkronisasi offline.

## Referensi API dan route mobile

Path berikut relatif terhadap host produksi. `<uuid>` dan `<id>` mewakili nilai yang dikembalikan backend. Daftar method dan route disesuaikan dengan pemanggilan pada service mobile serta konfigurasi URL backend SaLink yang tersedia.

### Akun (`/api/v1/auth/`)

| Method | Path | Kegunaan |
| --- | --- | --- |
| POST | `/api/v1/auth/register/` | Mendaftarkan akun |
| POST | `/api/v1/auth/login/` | Masuk dan memperoleh token |
| POST | `/api/v1/auth/logout/` | Mencabut token aktif |
| GET, PATCH | `/api/v1/auth/profile/` | Membaca atau mengubah profil |
| DELETE | `/api/v1/auth/delete-account/` | Menghapus akun yang sedang masuk |

### Saling Beli (`/saling-beli/`)

| Method | Path | Kegunaan |
| --- | --- | --- |
| GET | `/saling-beli/json/` | Melihat listing yang tersedia |
| GET | `/saling-beli/<uuid>/` | Melihat detail listing |
| POST | `/saling-beli/create/` | Membuat listing |
| PATCH | `/saling-beli/<uuid>/update/` | Mengubah listing |
| DELETE | `/saling-beli/<uuid>/delete/` | Menghapus listing |
| GET | `/saling-beli/api/my-activity/` | Membaca aktivitas pesanan dan chat |
| POST | `/saling-beli/detail/<uuid>/order/` | Membuat pesanan atau mengklaim hibah |
| POST | `/saling-beli/detail/<uuid>/offer/` | Mengajukan penawaran harga |
| POST | `/saling-beli/offer/<uuid>/respond/` | Menerima atau menolak penawaran |
| GET, POST | `/saling-beli/detail/<uuid>/chats/` | Membaca atau mengirim pesan listing |
| POST | `/saling-beli/order/<uuid>/update-stage/` | Mengubah tahap transaksi COD |

### Saling Pinjam (`/saling-pinjam/`)

| Method | Path | Kegunaan |
| --- | --- | --- |
| GET | `/saling-pinjam/api/items/` | Melihat barang; service mendukung parameter pencarian dan kategori |
| GET | `/saling-pinjam/api/items/<uuid>/` | Melihat detail barang dan pilihan tanggal kembali |
| POST | `/saling-pinjam/api/items/` | Membuat listing barang |
| POST | `/saling-pinjam/api/items/<uuid>/update/` | Mengubah listing barang |
| POST | `/saling-pinjam/api/items/<uuid>/delete/` | Menghapus listing barang |
| POST | `/saling-pinjam/api/items/<uuid>/request/` | Mengajukan pinjaman |
| GET | `/saling-pinjam/api/my-borrows/` | Melihat aktivitas pinjaman |
| POST | `/saling-pinjam/api/requests/<uuid>/status/` | Menyetujui atau menolak permohonan |
| POST | `/saling-pinjam/api/requests/<uuid>/confirm-handover/` | Mengonfirmasi serah-terima |
| POST | `/saling-pinjam/api/requests/<uuid>/confirm-return/` | Mengonfirmasi pengembalian |
| POST | `/saling-pinjam/api/requests/<uuid>/cancel/` | Membatalkan permohonan pinjam |

### Saling Bagi (`/api/saling-bagi/`)

| Method | Path | Kegunaan |
| --- | --- | --- |
| GET | `/api/saling-bagi/makanan/` | Melihat makanan tersedia; mendukung filter `lokasi` dan `search` |
| POST | `/api/saling-bagi/makanan/` | Membagikan makanan |
| PATCH | `/api/saling-bagi/makanan/<id>/` | Mengubah listing makanan |
| DELETE | `/api/saling-bagi/makanan/<id>/` | Menghapus listing makanan |
| GET | `/api/saling-bagi/janji-temu/` | Melihat janji temu pengguna yang masuk |
| POST | `/api/saling-bagi/janji-temu/` | Mengajukan janji temu pengambilan |
| PATCH | `/api/saling-bagi/janji-temu/<id>/` | Mengubah status janji temu |
| DELETE | `/api/saling-bagi/janji-temu/<id>/` | Membatalkan janji temu |

### Saling Nebeng (`/saling-nebeng/`)

Service mobile yang digunakan sekarang mencakup route halaman/form lama dan route chat JSON:

| Method | Path | Respons / kegunaan |
| --- | --- | --- |
| GET | `/saling-nebeng/api/schedules/` | Mengambil jadwal tebengan aktif dalam format JSON |
| GET | `/saling-nebeng/nebeng/` | Halaman daftar perjalanan; menerima filter `asal`, `tujuan`, `jam`, dan `tanggal` |
| POST | `/saling-nebeng/nebeng/tawarkan/` | Mengirim form tawaran dan jadwal |
| POST | `/saling-nebeng/nebeng/jadwal/<id>/batal/` | Membatalkan jadwal yang ditawarkan |
| POST | `/saling-nebeng/nebeng/jadwal/<id>/gabung/` | Bergabung ke jadwal |
| GET | `/saling-nebeng/nebeng/pesan/` | Membuka halaman pesan perjalanan |
| GET, POST | `/saling-nebeng/nebeng/jadwal/<id>/chat/pesan/` | Membaca atau mengirim pesan chat JSON |
| POST | `/saling-nebeng/nebeng/jadwal/<id>/chat/gabung/` | Bergabung ke perjalanan dari halaman chat |
| GET | `/saling-nebeng/nebeng/saya/` | Membuka halaman booking pengguna |
| POST | `/saling-nebeng/nebeng/booking/<id>/batal/` | Membatalkan booking |

Backend juga menyediakan resource DRF di `/saling-nebeng/api/` (vehicles, offers, schedules, requests, bookings, conversations, dan messages). Service Flutter saat ini belum memakai resource tersebut untuk alur utama Nebeng.

## CI/CD dan rilis

GitHub Actions menjalankan analisis Flutter serta unit/widget test untuk push dan pull request. Workflow build Android berjalan saat ada push ke `main` atau dijalankan manual; workflow mengunggah APK sebagai artifact dan membuat GitHub Release dengan tag unik per build. Kedua workflow menggunakan Flutter `3.50.2` agar versi Flutter, Dart, dan toolchain Android konsisten. Android Gradle Plugin dipatok pada `9.1.1` sesuai batas minimum Flutter tersebut.

Bitrise punya konfigurasi proyek di `bitrise.yml`: pull request ke `main` menjalankan verifikasi, sedangkan push ke `main` menjalankan verifikasi, build APK release, lalu mengunggah APK ke tab Artifacts Bitrise melalui Deploy to Bitrise.io. Di Bitrise, repository perlu memakai konfigurasi proyek dari berkas ini dan workflow `release_apk` perlu diaktifkan untuk push ke `main`.

Untuk menjalankan build secara manual dari dashboard, pilih branch `main` dan workflow `release_apk`; APK tersedia di halaman build pada tab **Artifacts**. Jika memakai workflow dashboard `build_app`, atur **Platform** pada step Flutter Build ke **Android only** agar build tidak mencoba menandatangani aplikasi iOS.

Nama APK Bitrise mengikuti format `SaLinkMobile-<nomor-build>.apk`. Jika artifact tidak muncul, periksa apakah step **Deploy to Bitrise.io** berhasil.

- [GitHub Actions](https://github.com/PBP-A-13/SaLinkMobile/actions)
- [GitHub Release terbaru](https://github.com/PBP-A-13/SaLinkMobile/releases/latest)
- [APK Bitrise — tautan instalasi publik](https://app.bitrise.io/app/b088523a-7b25-46af-b5a4-bcfb5237db67/installable-artifacts/db41e1846c2044bb/public-install-page/815b3e2e84abf8b5a41b627d822d17e7)
- [Desain Figma](https://www.figma.com/design/mLX7a6qFC62AiaaPumui8N/SaLink)
- [Video proyek](https://youtu.be/06TC-oW_Mt8)

Tautan Bitrise di atas menunjuk ke artifact yang diberikan. Setiap deployment Bitrise menghasilkan artifact baru; jika Bitrise memberikan tautan publik yang berbeda untuk artifact terbaru, perbarui tautan tersebut di README.

## AI Disclosures

Dalam pengembangan SaLink Mobile, kelompok kami memanfaatkan bantuan AI (coding assistant) secara bertanggung jawab sebagai alat bantu percepatan penulisan kode, debugging, dan penyusunan unit/widget test. Seluruh kode yang dihasilkan tetap ditinjau, disesuaikan dengan arsitektur proyek, dan diuji secara manual maupun otomatis.

### Tujuan & Strategi Prompt
    Membantu merancang struktur model Dart (ItemListing, BorrowItem, ActiveBorrowSlot), service layer HTTP client dengan autentikasi Token DRF, serta komponen UI Flutter yang selaras dengan tema retro SaLink Web.
    Membantu menyusun logika konfirmasi serah-terima dua arah (Two-Way Handover & Return Confirmation) pada modul Saling Pinjam beserta unit test Django dan widget test Flutter.
    Membantu troubleshooting konfigurasi build Android (SDK/NDK), CORS, dan GitHub Actions CI.

### Batasan & Kelemahan AI yang Ditemukan

    Asinkron & BuildContext: Beberapa kode UI awal yang disarankan AI memanggil ScaffoldMessenger atau Navigator setelah operasi await tanpa pengecekan mounted, yang memicu peringatan use_build_context_synchronously.
    Ketidaksesuaian Model & Widget Test: Perubahan skema model (seperti penambahan field konfirmasi dua arah di ActiveBorrowSlot) sempat menyebabkan error kompilasi pada pemanggilan constructor lama dan kegagalan pumpAndSettle() di widget test.
    Konfigurasi Lingkungan Lokal: AI tidak langsung mengetahui kondisi spesifik SDK lokal (seperti NDK Android yang belum terunduh utuh atau perbedaan database lokal vs PWS).

### Perbaikan Manual yang Dilakukan

    Melakukan refactoring penanganan BuildContext dengan menyimpan referensi ScaffoldMessengerState sebelum await dan memastikan pengecekan if (!mounted) return;.
    Menambahkan backward compatibility pada model ActiveBorrowSlot, safe JSON decoding (_safeJsonDecode) untuk menangani respons non-JSON, serta menyesuaikan widget test dan backend unit test hingga flutter analyze (0 issues) dan seluruh 13 test lulus.
    Memperbaiki RenderFlex bottom overflow pada menu.dart (mainAxisExtent & catalogCardHeight) serta saling_beli_page.dart (childAspectRatio), dan memverifikasi seluruh endpoint terhadap server PWS serta perangkat Android.

## Tautan terkait

- [Repository backend SaLink](https://github.com/PBP-A-13/SaLink)
- [Repository SaLink Mobile](https://github.com/PBP-A-13/SaLinkMobile)
