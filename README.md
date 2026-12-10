# Ship Monitoring & Tracking App

Aplikasi mobile **Ship Monitoring & Tracking** berbasis Flutter untuk memantau posisi kapal secara real-time melalui peta interaktif, daftar kapal yang dapat dicari, serta halaman detail kapal lengkap dengan informasi navigasi.

---

## Fitur Utama

- **Peta Interaktif (`Peta`)**: Menampilkan seluruh posisi kapal berdasarkan koordinat aktual API menggunakan `flutter_map` (OpenStreetMap), dilengkapi kontrol Zoom In/Out, Fit All Bounds, status badge jumlah kapal, dan *preview card* saat marker diketuk.
- **Daftar Kapal (`Daftar Kapal`)**: Menampilkan seluruh kapal beserta indikator status (`Berlayar` / `Berlabuh`), IMO/MMSI, koordinat, kecepatan, dan waktu pembaruan terakhir, dengan dukungan *pull-to-refresh*.
- **Pencarian Sinkron**: Pencarian berdasarkan nama kapal, IMO, MMSI, atau ID kapal secara *case-insensitive* dan otomatis tersinkronisasi antara tab Peta dan Daftar Kapal.
- **Detail Kapal**:
  - *Optimistic preview* dari data posisi awal sehingga halaman tampil instan sambil mengambil detail lengkap di latar belakang.
  - Grid posisi terakhir (Latitude, Longitude, Kecepatan, Haluan/Course), Mini-Map interaktif, Informasi Kapal & Navigasi, tombol **Refresh** manual, dan CTA **Lihat Posisi di Peta**.
- **Penanganan State Lengkap**: Loading state, error state terstruktur dengan tombol **Coba Lagi**, serta empty state untuk data kosong maupun hasil pencarian kosong.

---

## Arsitektur (Feature-First + Clean Layered MVVM + ACL)

Proyek ini menggunakan struktur **Feature-First** dengan pemisahan layer yang tegas dan **Anti-Corruption Layer (ACL)** untuk mengisolasi inkonsistensi skema API dari domain entity.

```mermaid
flowchart TD
    subgraph Presentation["features/ship_tracking/presentation/"]
        Pages["pages/\nShipHomePage (2 Tabs)\nShipMapPage, ShipListPage, ShipDetailPage"]
        Widgets["widgets/\nSearchBar, MapMarker, PreviewCard,\nListTile, MiniMap, InfoSection"]
        VM["viewmodel/\nShipTrackingViewModel\nShipDetailViewModel"]
    end

    subgraph Domain["features/ship_tracking/domain/"]
        RepoContract["repositories/\nShipRepository (abstract)"]
        Entities["entities/\nShipPosition, ShipDetail (pure)"]
    end

    subgraph Data["features/ship_tracking/data/"]
        RepoImpl["repositories/\nShipRepositoryImpl\n(In-Memory Cache + DTO.toEntity)"]
        DataSource["data_sources/\nShipRemoteDataSource (HTTP GET, Timeout)"]
        DTOs["dtos/\nShipPositionDto, ShipDetailDto\n(toEntity() ACL Mapping)"]
    end

    subgraph Core["lib/core/"]
        Config["config/AppConfig (--dart-define)"]
        Errors["errors/AppException (sealed)"]
        UIUtils["theme/, utils/Formatters, widgets/StateViews"]
    end

    Pages --> Widgets
    Pages --> VM
    VM --> RepoContract
    VM --> Entities
    RepoImpl -.implements.-> RepoContract
    RepoImpl --> DataSource
    RepoImpl --> DTOs
    RepoImpl --> Entities
    DataSource --> DTOs
    DataSource --> Config
    DataSource --> Errors
```

### Struktur Direktori

```text
lib/
├── core/
│   ├── config/
│   │   ├── app_config.dart             # Konfigurasi --dart-define-from-file
│   │   └── map_config.dart             # Konfigurasi tile & atribusi OpenStreetMap
│   ├── errors/app_exception.dart       # Sealed class error terstruktur
│   ├── theme/app_theme.dart            # Maritime light theme
│   ├── utils/formatters.dart           # Formatter koordinat, kecepatan, haluan, waktu
│   └── widgets/state_views.dart        # LoadingStateView, ErrorStateView, EmptyStateView
├── features/
│   └── ship_tracking/
│       ├── domain/                     # Pure entities & ShipRepository contract
│       ├── data/                       # DTOs (toEntity), RemoteDataSource, RepositoryImpl
│       └── presentation/               # ViewModels (ChangeNotifier), Pages, Widgets
├── app.dart                            # Composition root (DI wiring)
└── main.dart
```

### Architectural Trade-off (`ShipTrackingViewModel`)

Tab **Peta** dan **Daftar Kapal** sengaja berbagi satu `ShipTrackingViewModel` sebagai *single source of truth* agar hasil pencarian, *refresh*, dan navigasi *focus-on-map* dari halaman Detail tetap sinkron tanpa duplikasi *request*. Untuk skala aplikasi yang lebih besar (misalnya ribuan kapal atau penambahan fitur/tab baru), *state* navigasi tab (`activeTabIndex`) dan interaksi peta (`selectedShip`) dapat dipisah ke `ValueNotifier` / *controller* tersendiri atau menggunakan *state selector* agar cakupan *rebuild* widget lebih granular.

---

## Catatan Integrasi API

1. **Inkonsistensi Schema & Anti-Corruption Layer (ACL)**:
   - Endpoint daftar kapal (`GET /ship-groups/last-positions`) menggunakan *camelCase* (`shipId`, `vesselName`, `imo`, `speed`, `updatedAt`, `latitude`, `longitude`).
   - Endpoint detail kapal (`GET /ship-groups/last-positions/{id}`) menggunakan *snake_case* dengan *nested object* (`ship`, `position`) serta field internal seperti `auth_key` dan `groupKey`.
   - Method `toEntity()` pada `ShipPositionDto` dan `ShipDetailDto` (dibantu `dto_mapping_helpers.dart`) menormalkan `imo` / `mmsi` / `shipId` menjadi `identifier`, mengonversi `num` (`int` maupun `double`) ke `double`, menormalkan `photo_url` relatif terhadap `baseUrl`, dan menyaring field sensitif/kosong.
2. **Latensi Endpoint Detail (~20–22 detik)**:
   - Timeout HTTP dibedakan: **15 detik** untuk daftar posisi dan **45 detik** untuk detail kapal.
   - `ShipDetailViewModel` menampilkan data awal (`ShipDetail.fromPosition`) secara instan dengan indikator progres non-blocking, dan `ShipRepositoryImpl` menyediakan *in-memory cache* agar pembukaan ulang kapal yang sama berlangsung instan (tombol Refresh menggunakan `forceRefresh: true`).

---

## Library yang Digunakan

| Package | Kegunaan |
|---|---|
| `http` | Klien HTTP untuk komunikasi REST API & pengujian via `MockClient` |
| `flutter_map` | Rendering peta interaktif berbasis tile OpenStreetMap |
| `latlong2` | Tipe koordinat `LatLng` untuk `flutter_map` |
| `intl` | Pemformatan tanggal dan waktu lokal |
| `equatable` | *Value equality* tanpa boilerplate untuk domain entities (`ShipPosition`, `ShipDetail`) |

---

## Instalasi & Konfigurasi

### 1. Prasyarat
- Flutter SDK `>= 3.47.2` (Dart `^3.13.2` sesuai `pubspec.yaml`, menggunakan sintaks *private named parameters*)
- Android SDK / Emulator atau perangkat Android fisik

### 2. Konfigurasi Environment (`.env.json`)
Salin template `.env.example.json` menjadi `.env.json` di root proyek (file `.env.json` diabaikan oleh `.gitignore` agar API key tidak masuk ke repositori):

```bash
cp .env.example.json .env.json
```

Isi `.env.json` dengan URL API dan Group Key Anda:

```json
{
  "SHIP_API_BASE_URL": "https://tracking.owa.my.id",
  "SHIP_API_GROUP_KEY": "your_api_group_key_here"
}
```

### 3. Konfigurasi Maps SDK
Aplikasi menggunakan `flutter_map` dengan tile **OpenStreetMap** (`https://tile.openstreetmap.org/{z}/{x}/{y}.png`) sehingga tidak memerlukan API key atau billing tambahan. Pastikan izin `INTERNET` aktif di `android/app/src/main/AndroidManifest.xml` (sudah dikonfigurasi).

### 4. Menjalankan Aplikasi & Pengujian

```bash
# Install dependencies
flutter pub get

# Jalankan aplikasi dengan konfigurasi .env.json
flutter run --dart-define-from-file=.env.json

# Jalankan static analysis & unit/widget tests
flutter analyze
flutter test

# Build release APK
flutter build apk --release --dart-define-from-file=.env.json
```

---

## Screenshot, Video Demo & Release APK

| Peta Kapal | Daftar Kapal | Detail Kapal |
|---|---|---|
| ![Peta Kapal](docs/screenshots/map.jpg) | ![Daftar Kapal](docs/screenshots/ship_list.jpg) | ![Detail Kapal](docs/screenshots/ship_detail.jpg) |

- **Video Demo**: [app_demo.mp4 (Google Drive)](https://drive.google.com/file/d/11dpOtA4jYmMptTzS_8_C9uETQOzcAEO2/view?usp=drivesdk)
- **Output Build Lokal**: `build/app/outputs/flutter-apk/app-release.apk` *(diabaikan oleh `.gitignore` agar repositori tetap ringan)*

---

## Dokumentasi Proses Pengembangan

- **Rencana Awal & Breakdown**: [`docs/plans/ship_tracking_plan.md`](docs/plans/ship_tracking_plan.md)
- **Laporan Audit Kualitas**: [`docs/audits/ship_tracking_audit_2026-12-09.md`](docs/audits/ship_tracking_audit_2026-12-09.md)
- **Catatan Improvement Pasca-Plan**: [`docs/improvements/post_plan_improvements.md`](docs/improvements/post_plan_improvements.md)
