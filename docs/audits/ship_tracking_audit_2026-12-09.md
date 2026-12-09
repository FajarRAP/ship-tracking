# Laporan Audit Eksekusi Plan — Ship Monitoring & Tracking App

- **Tanggal Audit**: `2026-12-09`
- **Acuan Utama**:
  - Plan: [`docs/plans/ship_tracking_plan.md`](file:///d:/Projects/flutter/ship_tracking/docs/plans/ship_tracking_plan.md)
  - Requirement: [`docs/requirements/Technical_Test_Mobile_Developer_Ship_Tracking.pdf`](file:///d:/Projects/flutter/ship_tracking/docs/requirements/Technical_Test_Mobile_Developer_Ship_Tracking.pdf)
- **Commit yang Diaudit**: `bc3ec57` (`chore(tile): change map tile to openstreetmap`)

---

## 1. Ringkasan Eksekutif

Secara arsitektural dan struktural, implementasi aplikasi **Ship Monitoring & Tracking** mengikuti rencana kerja di `docs/plans/ship_tracking_plan.md` dengan sangat rapi: seluruh **27 file sumber di `lib/`** dan **7 file pengujian di `test/`** (36 *test case*) telah terbentuk sesuai struktur **Feature-First + Clean Layered MVVM + Anti-Corruption Layer (ACL)**. Analisis statis (`flutter analyze`) lulus bersih tanpa temuan (`No issues found!`).

Namun, aplikasi **belum siap dikumpulkan atau di-*push* ke repositori publik** sebelum temuan berisiko tinggi diselesaikan, khususnya:
1. **Kebocoran kredensial asli (`groupKey` dan `auth_key`)** di dua file fixture pengujian yang sudah ter-*commit* ke riwayat Git (**Critical**).
2. **Penanganan koordinat `null` yang jatuh ke `(0.0, 0.0)` (*Null Island*)** dan risiko menimpa koordinat awal saat fetch detail (**High**).
3. **APK release yang sudah usang (*stale*)** terhadap perubahan tile OpenStreetMap pada commit `bc3ec57`, ketidaksinkronan dokumentasi di `README.md`, serta belum adanya widget atribusi OpenStreetMap pada peta (**High**).

---

## 2. Ringkasan Hasil Verifikasi Tooling & Arsitektur

| Pemeriksaan | Status | Hasil & Catatan |
|---|---|---|
| `flutter analyze` | **PASS** | `No issues found! (ran in 8.1s)` pada commit `bc3ec57`. |
| `flutter test` | **BLOCKED (Lingkungan)** | Tidak dapat dijalankan di sesi audit karena konfigurasi proxy lokal (`http_proxy=http://127.0.0.1:60251`) menolak upgrade WebSocket test runner lokal (`WebSocketException: HTTP status code: 403` ke `127.0.0.1`). Seluruh 7 file test (36 *test case*) telah diaudit secara statis; harap jalankan ulang `flutter test` secara lokal di luar proxy loopback untuk verifikasi runtime. |
| Batas Layer `domain/` | **PASS** | 100% pure Dart (`ship_position.dart`, `ship_detail.dart`, `ship_repository.dart`), bebas import Flutter maupun `data/`, serta memiliki `==` dan `hashCode`. |
| Batas Layer `data/` | **PASS** | Pemisahan DTO, `ShipRemoteDataSource`, ACL `ShipMapper`, dan `ShipRepositoryImpl` (in-memory cache + `forceRefresh`) terjaga ketat. |
| Batas Layer `presentation/` | **PASS** | Pages, Widgets, dan ViewModels hanya mengimpor `domain/` dan `core/` (tidak ada ketergantungan langsung ke `data/`). |
| Composition Root (`lib/app.dart`) | **PASS** | Merakit dependensi secara terpusat dan memanggil `dispose()` pada `ShipTrackingViewModel` serta `close()` pada `http.Client`. |

---

## 3. Daftar Temuan Audit

Total ditemukan **13 temuan**: **1 Critical**, **2 High**, **6 Medium**, dan **4 Low / Info**.

---

### CRITICAL

#### AUD-01 — Kebocoran API Key (`groupKey`) & `auth_key` Asli di Repositori Git
- **Lokasi**:
  - [`test/fixtures/get_last_ship_positions.json`](file:///d:/Projects/flutter/ship_tracking/test/fixtures/get_last_ship_positions.json#L5) (baris 5)
  - [`test/fixtures/get_ship_detail.json`](file:///d:/Projects/flutter/ship_tracking/test/fixtures/get_ship_detail.json#L11-L54) (baris 11, 53, 54)
- **Bukti**: Kedua file fixture ter-track di Git (ditambahkan pada commit `8bded94`) dan masih memuat nilai asli dari live API: `groupKey` (`j3cz...5bvW-P`, kunci autentikasi API dari dokumen requirement) serta `auth_key` kapal (`QkoO...FuFw`). Selain itu, [`docs/requirements/Technical_Test_Mobile_Developer_Ship_Tracking.pdf`](file:///d:/Projects/flutter/ship_tracking/docs/requirements/Technical_Test_Mobile_Developer_Ship_Tracking.pdf) (saat ini berstatus *untracked*) juga memuat API key asli pada halaman 2.
- **Dampak**: Melanggar langsung ketentuan keamanan PDF Bagian 2.2 dan Bagian 5 (*"API Key tidak boleh di-hardcode ke repository publik"* / *"Jangan menyimpan key di repository publik atau mengeksposnya dalam dokumentasi publik"*).
- **Rekomendasi**:
  1. Ganti nilai `groupKey` dan `auth_key` pada kedua fixture test dengan nilai dummy tersensor (misalnya `"REDACTED_TEST_GROUP_KEY"` dan `"REDACTED_TEST_AUTH_KEY"`).
  2. Bersihkan riwayat Git (misalnya via `git filter-repo` atau interactive rebase sebelum *push* ke remote publik) agar kredensial tidak tetap tersimpan di commit `8bded94`.
  3. Tambahkan `docs/requirements/` ke `.gitignore` apabila PDF requirement tetap disimpan di folder proyek lokal.

---

### HIGH

#### AUD-02 — Fallback Koordinat `(0.0, 0.0)` ("Null Island") & Overwrite Koordinat Valid pada Detail
- **Lokasi**:
  - [`lib/features/ship_tracking/data/repositories/ship_mapper.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/data/repositories/ship_mapper.dart#L26-L28) (baris 26–28 dan 63–65)
  - [`lib/features/ship_tracking/presentation/viewmodel/ship_detail_view_model.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/viewmodel/ship_detail_view_model.dart#L48-L52) (baris 48–52)
- **Bukti**:
  - `ShipMapper.toShipPosition()` dan `ShipMapper.toShipDetail()` menggunakan `?? 0.0` ketika `latitude` atau `longitude` bernilai `null`.
  - Pada `ShipDetailViewModel.loadDetail()`, `_detail = fetched;` langsung menggantikan seluruh objek `ShipDetail` hasil *optimistic preview* tanpa memeriksa apakah respons Endpoint B memiliki posisi valid (`position: null` atau `latitude`/`longitude` `null`).
- **Dampak**:
  - Jika suatu kapal tidak memiliki koordinat dari API, marker akan ditempatkan di koordinat `(0.0, 0.0)` (Teluk Guinea) sehingga `CameraFit.bounds` memaksa peta melakukan *zoom-out* ekstrem mencakup Afrika hingga Indonesia.
  - Pada halaman Detail, koordinat valid yang sudah tampil dari `ShipPosition` bisa tertimpa menjadi `0.0000° N, 0.0000° E` setelah Endpoint B selesai dimuat jika `position` pada Endpoint B bernilai `null`.
- **Rekomendasi**:
  - Jadikan `latitude`/`longitude` nullable pada entity atau tambahkan properti `hasValidCoordinates`, lalu saring kapal tanpa koordinat valid saat merender marker dan menghitung bounds di `ShipMapPage`.
  - Pada `ShipDetailViewModel.loadDetail()`, pertahankan koordinat (dan `speed` jika perlu) dari `initialPosition` apabila data posisi dari Endpoint B kosong/tidak valid.

#### AUD-03 — Release APK Usang (*Stale*), Ketidaksinkronan Dokumentasi Tile, dan Atribusi OpenStreetMap Belum Ada
- **Lokasi**:
  - `build/app/outputs/flutter-apk/app-release.apk` (timestamp `2026-12-09 20:11:39`)
  - [`README.md`](file:///d:/Projects/flutter/ship_tracking/README.md#L9) (baris 9 dan 128)
  - [`docs/plans/ship_tracking_plan.md`](file:///d:/Projects/flutter/ship_tracking/docs/plans/ship_tracking_plan.md#L36) (baris 36 dan 204)
  - [`lib/features/ship_tracking/presentation/pages/ship_map_page.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/pages/ship_map_page.dart#L137-L141) (baris 137–141)
  - [`lib/features/ship_tracking/presentation/widgets/ship_mini_map.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/widgets/ship_mini_map.dart#L45-L48) (baris 45–48)
- **Bukti**:
  - Commit `bc3ec57` (`2026-12-09 23:43:08`) mengganti `TileLayer.urlTemplate` dari CartoDB Voyager ke `https://tile.openstreetmap.org/{z}/{x}/{y}.png`, tetapi `app-release.apk` terakhir kali di-build pada `20:11:39` (sekitar 3,5 jam lebih awal) sehingga masih memakai tile URL lama.
  - [`README.md`](file:///d:/Projects/flutter/ship_tracking/README.md#L128) baris 128 masih menyebut tile **CartoDB Voyager** (`https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png`).
  - Baik `ShipMapPage` maupun `ShipMiniMap` belum menyertakan `RichAttributionWidget` atau `SimpleAttributionWidget` (`© OpenStreetMap contributors`) yang disyaratkan oleh kebijakan penggunaan tile server resmi OpenStreetMap (`tile.openstreetmap.org`).
- **Rekomendasi**:
  - Tambahkan widget atribusi OpenStreetMap di `FlutterMap` pada `ShipMapPage` (dan ringkas/sesuai porsi di `ShipMiniMap`).
  - Perbarui [`README.md`](file:///d:/Projects/flutter/ship_tracking/README.md) (serta catatan di plan bila perlu) agar konsisten menyebut OpenStreetMap.
  - Jalankan ulang `flutter build apk --release --dart-define-from-file=.env.json` sebelum distribusi APK pengujian.

---

### MEDIUM

#### AUD-04 — Bug Retry pada `_ErrorBanner` di `ShipDetailPage` Mengembalikan Cache Lama
- **Lokasi**: [`lib/features/ship_tracking/presentation/pages/ship_detail_page.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/pages/ship_detail_page.dart#L142-L148) (baris 142–148)
- **Bukti**: Pada `_ErrorBanner` (tampil saat `detail != null` dan `_viewModel.hasError`), parameter `onRetry` diteruskan ke `_viewModel.loadDetail` (`forceRefresh` default `false`), bukan `_viewModel.refresh` (`forceRefresh: true`).
- **Dampak**: Jika pengguna membuka detail kapal yang sudah pernah di-cache di `ShipRepositoryImpl`, lalu menekan tombol Refresh dan request gagal (memunculkan `_ErrorBanner`), menekan **"Coba Lagi"** pada banner tersebut hanya akan mengambil ulang data dari in-memory cache tanpa memanggil API, lalu menyembunyikan error seolah-olah refresh terbaru berhasil.
- **Rekomendasi**: Ubah `onRetry` pada `_ErrorBanner` menjadi `_viewModel.refresh`.

#### AUD-05 — Edge Cases Kontrol Kamera & Sinkronisasi Fokus di `ShipMapPage` / `ShipHomePage`
- **Lokasi**:
  - [`lib/features/ship_tracking/presentation/pages/ship_map_page.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/pages/ship_map_page.dart#L37-L108) (baris 37–108)
  - [`lib/features/ship_tracking/presentation/pages/ship_home_page.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/pages/ship_home_page.dart#L70-L84) (baris 70–84)
- **Bukti**:
  1. Pemanggilan `_mapController.move` / `_mapController.fitCamera` tidak dijaga oleh state kesiapan peta (`MapOptions.onMapReady`).
  2. Apabila `viewModel.status` sudah `loaded` sebelum `ShipMapPage.initState()`, `_fitAllBounds()` tidak otomatis dipanggil.
  3. Di `_handleViewModelChange()` (baris 61–71), ketika `vm.focusRequestVersion != _lastFocusRequestVersion`, method langsung `return;` sebelum mengeset `_hasFittedInitialBounds = true`. Akibatnya, notifikasi perubahan ViewModel berikutnya saat `_hasFittedInitialBounds` masih `false` dapat memicu `_fitAllBounds()` dan memindahkan kamera menjauh dari kapal yang sedang difokuskan.
  4. `_fitAllBounds()` hanya membedakan `ships.length == 1`, tetapi belum menangani kasus `ships.length >= 2` yang seluruh koordinatnya identik (zero-area `LatLngBounds`).
  5. `ShipDetailPage` hanya mengembalikan `bool` (`Navigator.pop(true)`), sehingga jika user melakukan refresh detail di halaman Detail dan koordinat kapal berubah dari data daftar awal, fokus peta di `ShipHomePage` masih menggunakan objek `ShipPosition` lama.
- **Rekomendasi**: Gunakan flag `_isMapReady` dari `MapOptions.onMapReady`, set `_hasFittedInitialBounds = true` ketika permintaan fokus kapal ditangani, tangani `bounds.northEast == bounds.southWest` dengan fallback `_focusOnPoint`, dan opsional kembalikan koordinat/detail terbaru saat menutup `ShipDetailPage`.

#### AUD-06 — Tab Peta Belum Menangani Empty Data State & Empty Search State
- **Lokasi**: [`lib/features/ship_tracking/presentation/pages/ship_map_page.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/pages/ship_map_page.dart#L221-L239) (baris 221–239)
- **Bukti**: Overlay pada `ShipMapPage` hanya menangani state `isLoading` dan `status == ShipTrackingStatus.error`. Saat `vm.ships` kosong atau `vm.filteredShips` kosong akibat query pencarian, pengguna hanya melihat peta kosong dan badge `0 Kapal Terpantau | AIS Live` tanpa penjelasan maupun tombol aksi (berbeda dengan `ShipListPage` yang menampilkan `EmptyStateView` dan tombol **Reset Pencarian**).
- **Rekomendasi**: Tambahkan banner/overlay ringkas yang tidak menghalangi interaksi dasar ketika data kapal kosong (dengan tombol muat ulang) atau hasil pencarian di peta kosong (dengan tombol **Reset Pencarian**).

#### AUD-07 — Potensi Overflow & Overlap UI pada Layar Kecil / Skala Font Besar
- **Lokasi**:
  - [`lib/features/ship_tracking/presentation/widgets/ship_list_tile.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/widgets/ship_list_tile.dart#L114-L136) (baris 114–136)
  - [`lib/features/ship_tracking/presentation/pages/ship_map_page.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/pages/ship_map_page.dart#L178-L181) (baris 178–181)
- **Bukti**:
  - Pada `ShipListTile`, baris metadata bawah menaruh `Expanded(_InfoChip koordinat)` bersama dua `_InfoChip` kanan (kecepatan dan waktu) langsung di dalam `Row` tanpa `Flexible` pembungkus. Saat `updatedAt` berumur ≥ 7 hari (format menjadi `dd MMM yyyy, HH:mm`) atau ukuran font sistem diperbesar, total lebar chip berpotensi memicu `RenderFlex overflow` atau menyempitkan tampilan koordinat.
  - Pada `ShipMapPage`, posisi tombol kontrol peta menggunakan angka piksel tetap `bottom: selected != null ? 218 : 20`, yang dapat bertumpuk dengan `ShipPreviewCard` bila tinggi kartu bertambah karena `textScaler` besar atau teks panjang.
- **Rekomendasi**: Gunakan `Wrap` atau pembungkus `Flexible` yang tepat di baris metadata `ShipListTile`, dan posisikan tombol kontrol peta relatif di atas `ShipPreviewCard` (misalnya dengan satu kontainer `Column` di `Positioned` bawah).

#### AUD-08 — Data Asumsi pada Optimistic Preview & Pemuatan Foto Kapal di `ShipDetailPage`
- **Lokasi**:
  - [`lib/features/ship_tracking/domain/entities/ship_detail.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/domain/entities/ship_detail.dart#L13) (baris 13, 31–43)
  - [`lib/features/ship_tracking/presentation/pages/ship_detail_page.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/pages/ship_detail_page.dart#L171-L174) (baris 171–174 dan 261–268)
- **Bukti**:
  - Field `isActive` bertipe `bool` dengan nilai default `true`, sehingga `ShipDetail.fromPosition()` otomatis menghasilkan `Status Operasional: Aktif` pada fase *optimistic preview* sebelum data Endpoint B diterima—padahal status aktif kapal belum diketahui dari Endpoint A.
  - `Image.network` pada `_HeaderCard` memiliki `errorBuilder`, namun belum memiliki `loadingBuilder` sehingga area foto kosong/berkedip sebelum gambar selesai diunduh.
- **Rekomendasi**: Ubah `isActive` pada `ShipDetail` menjadi `bool?` agar `Status Operasional` hanya ditampilkan jika data dari Endpoint B sudah tersedia, serta tambahkan `loadingBuilder` pada `Image.network`.

#### AUD-09 — Cakupan Widget Test & Unit Test Edge-Case Belum Menyeluruh
- **Lokasi**:
  - [`test/widget_test.dart`](file:///d:/Projects/flutter/ship_tracking/test/widget_test.dart)
  - [`test/features/ship_tracking/data/data_sources/ship_remote_data_source_test.dart`](file:///d:/Projects/flutter/ship_tracking/test/features/ship_tracking/data/data_sources/ship_remote_data_source_test.dart)
  - [`test/features/ship_tracking/data/repositories/ship_repository_impl_test.dart`](file:///d:/Projects/flutter/ship_tracking/test/features/ship_tracking/data/repositories/ship_repository_impl_test.dart)
  - [`test/features/ship_tracking/presentation/viewmodel/ship_tracking_view_model_test.dart`](file:///d:/Projects/flutter/ship_tracking/test/features/ship_tracking/presentation/viewmodel/ship_tracking_view_model_test.dart)
  - [`test/features/ship_tracking/presentation/viewmodel/ship_detail_view_model_test.dart`](file:///d:/Projects/flutter/ship_tracking/test/features/ship_tracking/presentation/viewmodel/ship_detail_view_model_test.dart)
- **Bukti**:
  - `test/widget_test.dart` (3 test) sudah menguji perpindahan tab, pencarian, empty state, dan error recovery, namun **belum menguji**: (a) tap marker peta → tampil `ShipPreviewCard` → navigasi ke `ShipDetailPage`, (b) tap item daftar → `ShipDetailPage` → CTA `LIHAT POSISI DI PETA` kembali ke Tab Peta, (c) perilaku `ShipDetailPage` (banner error saat preview ada, tombol retry, penyembunyian field null pada `ShipInfoSection`), serta (d) `SnackBar` saat `refreshShips()` gagal.
  - Unit test belum menguji HTTP `403`, `http.ClientException`, envelope `data` bernilai `null`/bukan `Map`, jaminan bahwa fetch detail yang gagal tidak masuk ke cache `ShipRepositoryImpl`, guard panggilan konkuren (`loadShips`/`refreshShips`/`loadDetail`), dan keamanan pemanggilan method setelah `dispose()`.
- **Rekomendasi**: Tambahkan widget test untuk alur interaksi utama Map ↔ Detail ↔ List serta unit test untuk skenario edge-case di atas.

---

### LOW / INFO

#### AUD-10 — Sisa Boilerplate Konfigurasi Android, `pubspec.yaml`, dan `.vscode/launch.json`
- **Lokasi**:
  - [`android/app/build.gradle.kts`](file:///d:/Projects/flutter/ship_tracking/android/app/build.gradle.kts#L8) (baris 8 dan komentar `TODO` baris 18)
  - [`android/app/src/main/kotlin/com/example/ship_tracking/MainActivity.kt`](file:///d:/Projects/flutter/ship_tracking/android/app/src/main/kotlin/com/example/ship_tracking/MainActivity.kt)
  - [`pubspec.yaml`](file:///d:/Projects/flutter/ship_tracking/pubspec.yaml#L2) (baris 2)
  - [`.vscode/launch.json`](file:///d:/Projects/flutter/ship_tracking/.vscode/launch.json#L16-L27) (baris 16–27)
- **Bukti**: `namespace` Gradle dan package `MainActivity.kt` masih `com.example.ship_tracking` (meski `applicationId` sudah `id.shiptracking.app`), deskripsi `pubspec.yaml` masih `"A new Flutter project."`, dan `.vscode/launch.json` baru menambahkan `--dart-define-from-file .env.json` pada konfigurasi debug (belum pada konfigurasi profile dan release).
- **Rekomendasi**: Rapikan metadata package/deskripsi agar seragam dan tambahkan `--dart-define-from-file` pada konfigurasi profile/release bila digunakan untuk running lokal.

#### AUD-11 — Portabilitas Versi Dart SDK (`^3.13.2`) & Private Named Parameters
- **Lokasi**:
  - [`pubspec.yaml`](file:///d:/Projects/flutter/ship_tracking/pubspec.yaml#L22) (baris 22)
  - [`ship_remote_data_source.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/data/data_sources/ship_remote_data_source.dart#L14-L17), [`ship_repository_impl.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/data/repositories/ship_repository_impl.dart#L10-L13), [`ship_tracking_view_model.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/viewmodel/ship_tracking_view_model.dart#L18), [`ship_detail_view_model.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/viewmodel/ship_detail_view_model.dart#L14-L17)
- **Bukti**: Project menargetkan `sdk: ^3.13.2` dan menggunakan sintaks *private named parameters* (`required this._repository`). Hal ini valid di toolchain lokal (`flutter analyze` 0 issues), tetapi berisiko gagal `pub get`/kompilasi jika penilai (*reviewer*) memakai versi Flutter/Dart yang sedikit lebih lama.
- **Rekomendasi**: Dokumentasikan versi minimum Flutter/Dart di `README.md` secara eksplisit, atau gunakan pola constructor parameter publik + initializer list bila ingin kompatibilitas SDK yang lebih luas.

#### AUD-12 — Duplikasi Kecil & Inkonsistensi Gaya Import
- **Lokasi**:
  - URL tile & `userAgentPackageName` di [`ship_map_page.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/pages/ship_map_page.dart#L138-L140) dan [`ship_mini_map.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/widgets/ship_mini_map.dart#L46-L47)
  - Format label `IMO`/`MMSI`/`ID` di [`ship_list_tile.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/widgets/ship_list_tile.dart#L21-L25), [`ship_preview_card.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/widgets/ship_preview_card.dart#L23-L25), dan [`ship_detail_page.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/pages/ship_detail_page.dart#L250-L254)
  - Status `Berlayar`/`Berlabuh` di 4 widget presentasi, serta campuran gaya *relative import* (`data/`, `viewmodel/`) dan *package import* (`pages/`, `widgets/`, `app.dart`).
- **Rekomendasi**: Ekstrak konstanta konfigurasi peta dan helper format label/status bersama, serta seragamkan gaya import di `lib/`.

#### AUD-13 — Deliverables Non-Kode & Pelacakan Checklist Plan Belum Selesai
- **Lokasi**:
  - [`README.md`](file:///d:/Projects/flutter/ship_tracking/README.md#L149-L158) (baris 149–158)
  - [`docs/plans/ship_tracking_plan.md`](file:///d:/Projects/flutter/ship_tracking/docs/plans/ship_tracking_plan.md#L164-L234) (baris 164–234)
- **Bukti**: Bagian Screenshot dan Video Demo di `README.md` masih berupa placeholder (`_Placeholder Screenshot ..._` dan `_Placeholder link video demo_`). Seluruh checkbox Fase 1–5 dan Verification Checklist pada `docs/plans/ship_tracking_plan.md` juga masih bertanda `[ ]`.
- **Rekomendasi**: Lengkapi screenshot 3 tampilan utama dan tautan video demo sebelum pengumpulan, serta perbarui status checkbox di dokumen plan agar progres terdokumentasi akurat.

---

## 4. Matriks Kepatuhan

### A. Kepatuhan terhadap Fase Rencana (`docs/plans/ship_tracking_plan.md`)

| Fase | Status | Catatan Audit |
|---|---|---|
| **Fase 1 — Foundation, Config & Platform Setup** | **Selesai** | Dependencies (`http`, `flutter_map`, `latlong2`, `intl`), `.gitignore` (`.env.json`), `.env.example.json`, `applicationId`, izin `INTERNET`, `android:label`, dan 5 file `lib/core/` lengkap terimplementasi. |
| **Fase 2 — Domain & Data Layer** | **Selesai (Perlu Perbaikan Minor)** | Pure entities, contract `ShipRepository`, DTOs, `ShipRemoteDataSource` (timeout 15s/45s), ACL `ShipMapper`, dan in-memory cache di `ShipRepositoryImpl` selesai. Perlu perbaikan fallback koordinat `(0.0, 0.0)` (AUD-02). |
| **Fase 3 — Presentation: ViewModels** | **Selesai (Perlu Perbaikan Minor)** | `ShipTrackingViewModel` & `ShipDetailViewModel` lengkap dengan sinkronisasi filter, `focusShipOnMap`, optimistic preview, dan `forceRefresh`. Perlu guard preserve posisi preview saat Endpoint B tidak mengembalikan posisi (AUD-02). |
| **Fase 4 — Presentation: Pages, Widgets & Wiring** | **Parsial (Perlu Perbaikan)** | Seluruh page, widget, dan DI wiring `app.dart` terimplementasi. Terdapat temuan atribusi OSM (AUD-03), retry cache di `_ErrorBanner` (AUD-04), edge-case kontrol kamera (AUD-05), empty state peta (AUD-06), potensi overflow/overlap (AUD-07), dan `isActive` preview (AUD-08). |
| **Fase 5 — Testing, Release Build & Documentation** | **Parsial (Perlu Tindak Lanjut)** | 7 file test dan `README.md` ada, `flutter analyze` bersih. Namun fixture mengandung secret asli (AUD-01), `app-release.apk` sudah usang terhadap commit `bc3ec57` & README belum sinkron (AUD-03), `flutter test` belum terverifikasi ulang di luar proxy, serta screenshot/video demo masih placeholder (AUD-13). |

### B. Kepatuhan terhadap Acceptance Criteria PDF (Bagian 6)

| No. | Acceptance Criteria | Status | Keterangan |
|---|---|---|---|
| **1** | Berhasil mengambil daftar kapal dari API | **Terpenuhi** | Via `ShipRemoteDataSource.fetchShipPositions()` dengan header `Accept: */*` dan `X-Group-Key`. |
| **2** | Menampilkan daftar kapal | **Terpenuhi** | `ShipListPage` + `ShipListTile` menampilkan nama, IMO/MMSI, status, koordinat, kecepatan, dan waktu update. |
| **3** | Menampilkan posisi kapal di Maps | **Terpenuhi** | `ShipMapPage` merender `FlutterMap` dengan `MarkerLayer` dari daftar kapal (perlu tambah atribusi OSM, AUD-03). |
| **4** | Marker menggunakan koordinat API | **Terpenuhi (Perlu Guard)** | Menggunakan `latitude` & `longitude` dari response API; perlu guard untuk koordinat `null` agar tidak jatuh ke `(0.0, 0.0)` (AUD-02). |
| **5** | Bisa memilih kapal dari daftar | **Terpenuhi** | Tap `ShipListTile` membuka `ShipDetailPage`. |
| **6** | Bisa memilih kapal dari marker Maps | **Terpenuhi** | Tap `ShipMapMarker` memilih kapal & menampilkan `ShipPreviewCard` dengan tombol **Lihat Detail**. |
| **7** | Menampilkan detail berdasarkan MMSI/identifier | **Terpenuhi** | `ShipDetailPage` memanggil `GET /ship-groups/last-positions/{id}` berdasarkan `identifier` (`imo`/`mmsi`/`shipId`). |
| **8** | Menampilkan loading dan error state | **Terpenuhi (Parsial di Peta)** | Loading & error (+ retry) tersedia di Daftar, Peta, dan Detail; empty data/search state belum ada di Tab Peta (AUD-06) dan bug retry banner Detail (AUD-04). |
| **9** | Search berdasarkan nama atau MMSI/IMO | **Terpenuhi** | `ShipSearchBar` sinkron antara Tab Peta & Tab Daftar Kapal, mencocokkan nama, IMO, MMSI, identifier, dan `shipId`. |
| **10** | Pull to refresh | **Terpenuhi** | `RefreshIndicator` + tombol refresh manual di Daftar Kapal, serta tombol refresh manual di Peta dan Detail. |
| **11** | UI/UX responsif dan rapi | **Terpenuhi (Perlu Polish)** | Tema maritim konsisten, mini-map, grid 2×2; perlu perbaikan potensi overflow pada `ShipListTile` & overlap tombol kontrol peta pada skala font besar (AUD-07). |
| **12** | Struktur kode terorganisasi | **Terpenuhi** | Feature-First (`core/` + `features/ship_tracking/{domain,data,presentation}`), pemisahan tanggung jawab sangat jelas. |

### C. Kepatuhan terhadap Deliverables PDF (Bagian 7)

| No. | Deliverable | Status | Keterangan |
|---|---|---|---|
| **1** | Source code lengkap aplikasi | **Siap (Terblokir AUD-01)** | Lengkap di repo; wajib bersihkan secret di fixture test & history Git sebelum *push* ke repo publik. |
| **2** | APK Android untuk pengujian | **Usang (*Stale*)** | `build/app/outputs/flutter-apk/app-release.apk` ada, tetapi dibuat sebelum commit `bc3ec57` (tile OSM). Wajib di-rebuild. |
| **3** | README berisi cara instalasi dan menjalankan aplikasi | **Perlu Sinkronisasi** | Sudah lengkap alur `.env.json`, `flutter run`, dan `build apk`, namun bagian tile masih menyebut CartoDB Voyager (AUD-03). |
| **4** | Penjelasan arsitektur aplikasi dan library yang digunakan | **Siap** | Tercakup jelas di `README.md` lengkap dengan diagram Mermaid dan tabel library. |
| **5** | Screenshot halaman Ship List, Maps, dan Detail | **Belum Selesai** | Masih berupa placeholder di `README.md` (AUD-13). |
| **6** | Video singkat demonstrasi aplikasi | **Belum Selesai** | Masih berupa placeholder di `README.md` (AUD-13). |
| **7** | Informasi konfigurasi API dan Maps SDK | **Perlu Sinkronisasi** | API config `.env.example.json` & `.env.json` terdokumentasi baik; keterangan Maps SDK di `README.md` perlu disesuaikan ke OpenStreetMap (AUD-03). |

---

## 5. Rekomendasi Prioritas Tindak Lanjut

1. **P0 — Wajib Sebelum Commit Publik / Pengumpulan**:
   - **AUD-01**: Ganti `groupKey` dan `auth_key` di `test/fixtures/*.json` dengan data dummy, bersihkan riwayat Git, dan lindungi `docs/requirements/` di `.gitignore`.
   - **AUD-03**: Tambahkan atribusi OpenStreetMap pada `FlutterMap`, sinkronkan `README.md` ke OpenStreetMap, lalu rebuild `flutter build apk --release --dart-define-from-file=.env.json`.
   - **AUD-13**: Lengkapi screenshot (Peta, Daftar Kapal, Detail Kapal) dan tautan video demo di `README.md`, serta jalankan `flutter test` di lingkungan lokal tanpa blokir proxy untuk memverifikasi seluruh 36 test lulus di runtime.
2. **P1 — Perbaikan Stabilitas & UX**:
   - **AUD-02**: Hilangkan fallback koordinat `(0.0, 0.0)` dan pertahankan koordinat valid dari preview awal jika Endpoint B tidak mengembalikan posisi.
   - **AUD-04**: Arahkan retry `_ErrorBanner` di `ShipDetailPage` ke `_viewModel.refresh` (`forceRefresh: true`).
   - **AUD-05**: Amankan kontrol kamera `MapController` (`onMapReady`, `_hasFittedInitialBounds`, zero-area bounds, dan update posisi setelah `pop`).
   - **AUD-06, AUD-07, AUD-08**: Tambahkan empty state/search feedback di Tab Peta, perbaiki layout responsif `ShipListTile` & kontrol peta, jadikan `isActive` nullable pada preview, dan tambahkan `loadingBuilder` foto kapal.
3. **P2 — Penguatan Kualitas & Kerapian**:
   - **AUD-09, AUD-10, AUD-11, AUD-12, AUD-13**: Perluas widget & unit test edge-case, rapikan boilerplate Android/`pubspec.yaml`/`.vscode/launch.json`, ekstraksi konstanta/helper kecil, dan perbarui checklist pada `docs/plans/ship_tracking_plan.md`.
