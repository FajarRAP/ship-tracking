# Implementation Plan — Ship Monitoring & Tracking App

Dokumen rencana arsitektur dan breakdown pengerjaan aplikasi **Ship Monitoring & Tracking** (Flutter) berdasarkan `docs/requirements/Technical_Test_Mobile_Developer_Ship_Tracking.pdf`.

Prinsip utama: **minimalis namun tetap solid secara arsitektur dan maksimal di UX** — tanpa over-engineering (no codegen, no bloated dependencies), menggunakan struktur **Feature-First** dengan batas layer yang tegas (`domain`, `data` + Anti-Corruption Layer, `presentation` MVVM), defensive DTO parsing, error handling terstruktur, serta unit & widget test yang memadai.

---

## 1. Temuan Penting dari Live API

Hasil inspeksi langsung terhadap kedua endpoint API (`https://tracking.owa.my.id`):

1. **Inkonsistensi Schema API (Alasan Kuat untuk DTO + Anti-Corruption Layer)**
   - Endpoint A (`GET /ship-groups/last-positions`) mengembalikan `items` berformat camelCase:
     `shipId`, `vesselName`, `imo`, `speed`, `updatedAt`, `latitude`, `longitude` (tidak ada field `mmsi`).
   - Endpoint B (`GET /ship-groups/last-positions/{id}`) mengembalikan snake_case + nested object (`ship`, `position`) + field sensitif/internal (`auth_key`, `groupKey`) + banyak field `null`.
   - Nilai contoh `525012101` yang disebut `{MMSI}` pada PDF sebenarnya berada di field `imo` (*CARAKA JAYA NIAGA III*), dan Endpoint B menerima nilai `imo` tersebut sementara field `mmsi` saat ini bernilai `null`.
   - `latitude` & `longitude` bisa bertipe `int` maupun `double` (mis. `-7`, `112`), sehingga DTO parsing wajib menggunakan `(value as num?)?.toDouble()`.
   - `photo_url` bisa berupa relative path (`/uploads/ship-photos/...jpg`) atau `null` → dinormalisasi di Anti-Corruption Layer menggunakan `baseUrl`.
2. **Latensi Endpoint Detail (~20–22 detik)**
   - Endpoint A merespons cepat (< 1 detik), namun Endpoint B memakan waktu **~21 detik** karena backend melakukan live-fetch ke VesselFinder (`source: "vesselfinder"`).
   - **Strategi penanganan**:
     - HTTP timeout khusus Endpoint B diset **45 detik** (Endpoint A **15 detik**).
     - Saat navigasi ke Detail dari List/Map, tampilkan **data awal (`ShipPosition`) secara instan** (nama, IMO, koordinat, mini-map, speed) dengan progress indicator non-blocking sambil menunggu data lengkap (`course`, `reported`, `reported_at`, `kode_kapal`, `captain_name`, `photo_url`).
     - In-memory cache di `ShipRepositoryImpl` agar membuka ulang kapal yang sama instan; tombol Refresh selalu memaksa fetch terbaru (`forceRefresh: true`).

---

## 2. Keputusan Teknis Final

| Aspek | Keputusan Final | Status |
|---|---|---|
| **Struktur Folder** | **Feature-First** (`core/` + `features/ship_tracking/` dengan `domain`, `data`, `presentation`) | Final |
| **Arsitektur** | Clean Layered MVVM + Anti-Corruption Layer (ACL) + Constructor DI (tanpa UseCase boilerplate) | Final |
| **State Management** | Bawaan Flutter: `ChangeNotifier` + `ListenableBuilder` | Final |
| **Maps SDK** | `flutter_map` + `latlong2` (tile CartoDB Voyager / OSM, tanpa API key/billing) | Final |
| **HTTP & Formatting** | `http` (mudah diuji via `MockClient`) + `intl` | Final |
| **API Key Security** | `--dart-define-from-file=.env.json` (`.env.json` di `.gitignore`, `.env.example.json` di-commit) | Final |
| **Layout Utama (Screen 1)** | **Opsi 2B — 2 Tab (`NavigationBar`)**: Tab **Peta** & Tab **Daftar Kapal** berbagi 1 `ShipTrackingViewModel` | Final |
| **Detail Loading UX** | Optimistic preview dari `ShipPosition` + live fetch background + in-memory cache | Final |
| **Refresh Strategy** | **Manual refresh** (pull-to-refresh di Daftar Kapal + tombol refresh di Peta & Detail) | Final |
| **Android `applicationId`** | `id.shiptracking.app` (`android:label="Ship Tracking"`) | Final |

### Diagram Alur Layer (Feature-First + ACL)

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
        RepoImpl["repositories/\nShipRepositoryImpl + ACL Mapper\n(DTO -> Entity + In-Memory Cache)"]
        DataSource["data_sources/\nShipRemoteDataSource (HTTP GET, Timeout)"]
        DTOs["dtos/\nShipPositionDto, ShipDetailDto"]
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

---

## 3. Struktur Folder Target

```text
lib/
├── core/
│   ├── config/
│   │   └── app_config.dart                     # --dart-define baseUrl & groupKey + resolveUrl()
│   ├── errors/
│   │   └── app_exception.dart                  # Sealed class: Network, Timeout, Unauthorized, NotFound, Server, Parsing, Config
│   ├── theme/
│   │   └── app_theme.dart                      # Maritime light theme (Navy #0F2942, Ocean #1E6B9B, Surface #F5F7FA)
│   ├── utils/
│   │   └── formatters.dart                     # Format koordinat, knot, course/heading + arah, waktu relatif
│   └── widgets/
│       └── state_views.dart                    # LoadingStateView, ErrorStateView (+ Retry), EmptyStateView
├── features/
│   └── ship_tracking/
│       ├── domain/
│       │   ├── entities/
│       │   │   ├── ship_position.dart          # Pure immutable entity posisi kapal
│       │   │   └── ship_detail.dart            # Pure immutable entity detail kapal + fromPosition()
│       │   └── repositories/
│       │       └── ship_repository.dart        # Abstract contract ShipRepository
│       ├── data/
│       │   ├── dtos/
│       │   │   ├── ship_position_dto.dart      # Raw JSON parsing Endpoint A
│       │   │   └── ship_detail_dto.dart        # Raw JSON parsing Endpoint B (nested ship & position)
│       │   ├── data_sources/
│       │   │   └── ship_remote_data_source.dart # HTTP GET, header X-Group-Key, timeout 15s/45s, status & envelope check
│       │   └── repositories/
│       │       ├── ship_mapper.dart            # Anti-Corruption Layer: DTO -> Domain Entity (normalisasi imo/mmsi, photoUrl, null-safe)
│       │       └── ship_repository_impl.dart   # Implementasi ShipRepository + ACL + in-memory cache detail
│       └── presentation/
│           ├── viewmodel/
│           │   ├── ship_tracking_view_model.dart # Shared state tab Peta & Daftar (load, manual refresh, search, activeTab, selectedShip)
│           │   └── ship_detail_view_model.dart   # Optimistic preview + fetch detail + forceRefresh + error fallback
│           ├── pages/
│           │   ├── ship_home_page.dart         # Shell NavigationBar 2 tab (Peta & Daftar Kapal) + koordinasi fokus kamera
│           │   ├── ship_map_page.dart          # Tab Peta: search bar, status badge, FlutterMap, zoom/fit controls, marker preview card
│           │   ├── ship_list_page.dart         # Tab Daftar Kapal: search bar, RefreshIndicator, daftar kapal, loading/error/empty
│           │   └── ship_detail_page.dart       # Halaman Detail: header, Posisi Terakhir 2x2, Mini Map, Info Kapal & Navigasi, CTA Lihat di Peta
│           └── widgets/
│               ├── ship_search_bar.dart        # Search bar sinkron antara tab Peta & Daftar Kapal
│               ├── ship_map_marker.dart        # Custom marker kapal + label nama + highlight selected
│               ├── ship_preview_card.dart      # Info singkat saat marker diketuk (nama, IMO/MMSI, lat/lon, speed, CTA Detail)
│               ├── ship_list_tile.dart         # Item kartu/row daftar kapal
│               ├── ship_mini_map.dart          # Mini map preview di halaman Detail + aksi Lihat di Peta
│               └── ship_info_section.dart      # Reusable key-value section card di halaman Detail
├── app.dart                                    # Composition root (DI wiring) & MaterialApp
└── main.dart
```

### Struktur Test (`test/`)
```text
test/
├── core/
│   └── utils/
│       └── formatters_test.dart
├── features/
│   └── ship_tracking/
│       ├── data/
│       │   ├── dtos/
│       │   │   └── ship_dtos_test.dart
│       │   ├── data_sources/
│       │   │   └── ship_remote_data_source_test.dart
│       │   └── repositories/
│       │       └── ship_repository_impl_test.dart
│       └── presentation/
│           └── viewmodel/
│               ├── ship_tracking_view_model_test.dart
│               └── ship_detail_view_model_test.dart
└── widget_test.dart
```

---

## 4. Breakdown Task per Fase

### Fase 1 — Foundation, Config & Platform Setup
- [ ] Update `pubspec.yaml`: tambahkan `http`, `flutter_map`, `latlong2`, `intl`.
- [ ] Update `.gitignore`: tambahkan `.env.json`.
- [ ] Buat `.env.example.json` berisi template `SHIP_API_BASE_URL` dan `SHIP_API_GROUP_KEY`.
- [ ] Update `android/app/build.gradle.kts`: ubah `applicationId` menjadi `"id.shiptracking.app"`.
- [ ] Update `android/app/src/main/AndroidManifest.xml`: tambahkan `<uses-permission android:name="android.permission.INTERNET" />` (wajib untuk release APK) dan ubah `android:label` menjadi `Ship Tracking`.
- [ ] Implementasi `lib/core/` (`app_config.dart`, `app_exception.dart`, `app_theme.dart`, `formatters.dart`, `state_views.dart`).

### Fase 2 — Domain & Data Layer (`features/ship_tracking/`)
- [ ] **Domain (`domain/`)**:
  - `entities/ship_position.dart`: pure immutable entity (`shipId`, `vesselName`, `identifier`, `imo`, `mmsi`, `latitude`, `longitude`, `speed`, `updatedAt`, getter `isMoving`, `==`/`hashCode`).
  - `entities/ship_detail.dart`: pure immutable entity (`shipId`, `vesselName`, `identifier`, `imo`, `mmsi`, `shipCode`, `captainName`, `isActive`, `photoUrl`, `callsign`, `vesselType`, `flag`, `status`, `destination`, `source`, `latitude`, `longitude`, `speed`, `course`, `reported`, `reportedAt`, `fetchedAt`, factory `ShipDetail.fromPosition()`).
  - `repositories/ship_repository.dart`: abstract `ShipRepository` (`getShipPositions()`, `getShipDetail(String identifier, {bool forceRefresh = false})`).
- [ ] **Data (`data/`)**:
  - `dtos/ship_position_dto.dart` & `dtos/ship_detail_dto.dart`: raw JSON parsing dengan defensive `num -> double` & null safety.
  - `data_sources/ship_remote_data_source.dart`: HTTP GET dengan injected `http.Client`, header `Accept: */*` & `X-Group-Key`, timeout 15s (list) & 45s (detail), validasi status code & JSON envelope, mapping error ke `AppException`.
  - `repositories/ship_mapper.dart`: **Anti-Corruption Layer** yang menerjemahkan DTO ke Domain Entity (menormalkan `imo`/`mmsi` → `identifier`, resolve relative `photo_url`, membersihkan string kosong/`"-"`, fallback aman tanpa membocorkan field internal seperti `auth_key`/`groupKey`).
  - `repositories/ship_repository_impl.dart`: implementasi `ShipRepository`, menjalankan ACL mapper, dan menyimpan in-memory cache `Map<String, ShipDetail>` dengan dukungan `forceRefresh`.

### Fase 3 — Presentation: ViewModels
- [ ] `ShipTrackingViewModel` (`ChangeNotifier`):
  - State: `status` (`initial`, `loading`, `loaded`, `error`), `ships`, `filteredShips`, `searchQuery`, `selectedShip`, `activeTabIndex` (`0`: Daftar Kapal atau Peta, konsisten dengan alur navigasi), `isRefreshing`, `errorMessage`.
  - Filtering case-insensitive berdasarkan `vesselName`, `imo`, `mmsi`, `identifier`, atau `shipId` — hasil filter otomatis sinkron di Tab Daftar Kapal dan Tab Peta.
  - Method `focusShipOnMap(ShipPosition ship)`: memilih kapal, pindah otomatis ke Tab Peta, dan memicu focus kamera (dipakai saat user menekan **"Lihat Posisi di Peta"** dari halaman Detail).
  - Manual refresh via `refreshShips()` (tanpa polling timer).
- [ ] `ShipDetailViewModel` (`ChangeNotifier`):
  - Inisialisasi instan dengan `ShipDetail.fromPosition(initialPosition)` jika tersedia.
  - Memanggil `repository.getShipDetail(identifier)` sambil mengekspos `isLoadingDetail`.
  - Jika error saat preview ada → data preview tetap tampil + banner/action retry; jika error tanpa preview → `ErrorStateView` penuh + tombol Coba Lagi.
  - Manual refresh via `refresh()` (`forceRefresh: true`).

### Fase 4 — Presentation: Pages, Widgets & Wiring
- [ ] `ShipHomePage`:
  - `Scaffold` dengan `NavigationBar` 2 tab (**Peta** & **Daftar Kapal**) dan `IndexedStack` agar posisi kamera peta & scroll list tetap terjaga saat berpindah tab.
- [ ] `ShipListPage` (Tab Daftar Kapal):
  - AppBar + tombol Refresh manual + `ShipSearchBar` (`Cari nama kapal atau IMO/MMSI...`).
  - `RefreshIndicator` (pull-to-refresh) membungkus `ListView` `ShipListTile` (nama kapal, status dot, IMO/MMSI, koordinat, kecepatan, waktu update).
  - Menangani loading state, error state (+ Retry), empty data state, dan empty search state (+ Reset Pencarian).
  - Tap item → buka `ShipDetailPage`.
- [ ] `ShipMapPage` (Tab Peta):
  - `FlutterMap` (tile CartoDB Voyager) + `ShipSearchBar` overlay + status pill (`● N Kapal Terpantau | AIS Live`).
  - Tombol kontrol mengambang: Refresh manual, Zoom In (`+`), Zoom Out (`-`), Fit All Bounds (`CameraFit.bounds`).
  - `ShipMapMarker` menggunakan koordinat aktual API, mendukung tap untuk highlight & menampilkan `ShipPreviewCard` (Nama kapal, IMO/MMSI, Lat/Lon, Kecepatan, tombol **Lihat Detail**).
  - Merespons `focusShipOnMap` dari halaman Detail untuk mengarahkan & zoom kamera ke posisi kapal yang dipilih.
- [ ] `ShipDetailPage`:
  - AppBar dengan Back, judul `"Detail Kapal"`, tombol Refresh manual, dan progress indicator tipis selama Endpoint B sedang fetch.
  - Header Card (foto kapal jika ada / fallback ikon kapal, nama, IMO/MMSI, badge status `Berlayar`/`Berlabuh`, kode kapal).
  - Card **Posisi Terakhir** (grid 2×2: Latitude, Longitude, Kecepatan, Haluan/Course + Pembaruan).
  - `ShipMiniMap` terpusat pada koordinat kapal + tombol `Lihat di Peta`.
  - `ShipInfoSection` untuk **Informasi Kapal** dan **Informasi Navigasi** (field opsional hanya ditampilkan bila tersedia).
  - Bottom CTA **"LIHAT POSISI DI PETA"** → `Navigator.pop` dengan hasil fokus ke kapal → otomatis berpindah ke Tab Peta dan menyorot kapal tersebut.
- [ ] Wiring DI di `lib/app.dart` dan `lib/main.dart`.

### Fase 5 — Testing, Release Build & Documentation
- [ ] Unit tests: `formatters_test.dart`, `ship_dtos_test.dart`, `ship_remote_data_source_test.dart` (`MockClient`), `ship_repository_impl_test.dart` (ACL mapping + cache + `forceRefresh`), `ship_tracking_view_model_test.dart`, `ship_detail_view_model_test.dart`.
- [ ] Widget test (`test/widget_test.dart`): alur Tab Daftar Kapal & Peta, pencarian, empty state, error + retry dengan `FakeShipRepository`.
- [ ] Verifikasi `flutter analyze`, `flutter test`, dan `flutter build apk --release --dart-define-from-file=.env.json`.
- [ ] Update `README.md` lengkap sesuai Deliverables #3, #4, #7 (instalasi, konfigurasi `.env.json` & Maps SDK, diagram & penjelasan arsitektur Feature-First + ACL, daftar library, catatan API, placeholder Screenshot & Video Demo).

---

## 5. Verification Checklist (Acceptance Criteria PDF)

- [ ] **AC #1 & #2**: Berhasil mengambil & menampilkan daftar kapal dari API.
- [ ] **AC #3 & #4**: Peta menampilkan seluruh marker sesuai koordinat lat/lon API + zoom in/out, drag, dan auto-fit bounds.
- [ ] **AC #5 & #6**: Bisa memilih kapal dari daftar maupun dari marker peta.
- [ ] **AC #7**: Menampilkan detail kapal berdasarkan identifier/IMO dari Endpoint B.
- [ ] **AC #8**: Loading state, error state (+ retry), dan empty state tertangani rapi.
- [ ] **AC #9**: Search berdasarkan nama kapal atau IMO/MMSI bekerja sinkron di daftar & peta.
- [ ] **AC #10**: Pull-to-refresh di daftar & tombol refresh manual di peta/detail mengambil data terbaru.
- [ ] **AC #11 & #12**: UI/UX rapi & responsif, struktur kode Feature-First terorganisasi bersih.
