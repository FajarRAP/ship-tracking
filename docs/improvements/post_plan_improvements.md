# Catatan Improvement Pasca-Plan — Ship Monitoring & Tracking App

Dokumen ini mencatat seluruh peningkatan arsitektur, kualitas kode, dan pengalaman pengguna yang dilakukan **di luar rencana awal** ([`docs/plans/ship_tracking_plan.md`](../plans/ship_tracking_plan.md)) selama proses iterasi dan tindak lanjut audit ([`docs/audits/ship_tracking_audit_2026-12-09.md`](../audits/ship_tracking_audit_2026-12-09.md)).

---

## 1. Perbandingan Ringkas: Plan Awal vs Implementasi Final

| Aspek | Plan Awal (`ship_tracking_plan.md`) | Implementasi Final (Post-Plan Improvement) | Commit Terkait |
|---|---|---|---|
| **Map Tile & Atribusi** | CartoDB Voyager tanpa file konfigurasi peta terpisah | Migrasi ke tile resmi **OpenStreetMap** (`tile.openstreetmap.org`), penambahan `RichAttributionWidget` sesuai kebijakan OSM, serta sentralisasi di `lib/core/config/map_config.dart` | `98d8890`, `c992437`, `9fb2c53` |
| **Anti-Corruption Layer (ACL)** | Class terpisah `data/repositories/ship_mapper.dart` | Mapping dipindahkan langsung ke method `toEntity()` pada `ShipPositionDto` & `ShipDetailDto` dengan helper bersama `dto_mapping_helpers.dart` | `f6f6922`, `722762d` |
| **Domain Entity Equality** | Manual override `operator ==` dan `hashCode` | Menggunakan `equatable` (`^3.0.0`) pada `ShipPosition` dan `ShipDetail` | `8da2582` |
| **Dokumentasi Trade-off** | Belum didokumentasikan secara eksplisit | Penjelasan eksplisit trade-off shared `ShipTrackingViewModel` beserta opsi skalabilitas di `README.md` | `61927e7` |
| **Konfigurasi Proyek & Gaya Kode** | Konfigurasi minimum (`applicationId` saja) | Keseragaman `namespace` Android & `MainActivity.kt` ke `id.shiptracking.app`, deskripsi `pubspec.yaml`, argumen `.vscode/launch.json`, dan penyeragaman *package import* | `681c779`, `9fb2c53`, `abfff14` |

---

## 2. Detail Improvement Arsitektur & Desain (Di Luar Plan Awal)

### 2.1 Migrasi ke OpenStreetMap Resmi & Ekstraksi `MapConfig`
- **Commit**: `98d8890`, `c992437`, `9fb2c53`
- **Perubahan**:
  - Mengganti tile URL dari CartoDB Voyager ke `https://tile.openstreetmap.org/{z}/{x}/{y}.png`.
  - Menambahkan `RichAttributionWidget` (`OpenStreetMap contributors`) pada `ShipMapPage` dan `ShipMiniMap` agar patuh terhadap *Tile Usage Policy* OpenStreetMap.
  - Mengekstrak konstanta peta (`osmTileUrlTemplate`, `userAgentPackageName`, `osmAttributionText`) ke `lib/core/config/map_config.dart` sehingga tidak ada duplikasi antar halaman peta dan mini-map.
- **Alasan**: Menghindari ketergantungan pada tile pihak ketiga tertentu, memastikan kepatuhan atribusi peta, serta menjaga *single source of truth* konfigurasi peta.

### 2.2 Penyederhanaan ACL: `ShipMapper` → DTO `toEntity()`
- **Commit**: `f6f6922`, `722762d`
- **Perubahan**:
  - Menghapus class `ShipMapper` terpisah di `data/repositories/` dan memindahkan transformasi DTO → Domain Entity langsung ke `ShipPositionDto.toEntity()` dan `ShipDetailDto.toEntity(AppConfig)`.
  - Mengekstrak normalisasi bersama (`cleanDtoString`, `resolveShipIdentifier`, `parseDtoDateTime`) ke `lib/features/ship_tracking/data/dtos/dto_mapping_helpers.dart`.
- **Alasan**: Menjaga filosofi minimalis tanpa mengurangi isolasi Anti-Corruption Layer. Setiap DTO bertanggung jawab menerjemahkan dirinya sendiri ke domain entity, sementara `ShipRepositoryImpl` tetap ramping dan fokus pada orkestrasi `ShipRemoteDataSource` serta *in-memory cache*.

### 2.3 Value Equality dengan `Equatable` pada Domain Entities
- **Commit**: `8da2582`
- **Perubahan**:
  - Mengadopsi `equatable` (`^3.0.0`) pada `ShipPosition` (9 properti) dan `ShipDetail` (22 properti).
- **Alasan**: Menghilangkan boilerplate manual `operator ==` / `hashCode` yang rawan terlewat saat menambah field baru, sambil tetap mempertahankan `domain/` bebas dari dependensi Flutter UI maupun *code generator*.

### 2.4 Dokumentasi Architectural Trade-off (`ShipTrackingViewModel`)
- **Commit**: `61927e7`
- **Perubahan**:
  - Menambahkan penjelasan eksplisit pada `README.md` tentang alasan penggunaan satu `ShipTrackingViewModel` bersama untuk tab **Peta** dan **Daftar Kapal** (sinkronisasi pencarian, *refresh*, dan *focus-on-map* tanpa duplikasi request) beserta strategi skalabilitas jika aplikasi berkembang (pemisahan `ValueNotifier`/controller atau selector).
- **Alasan**: Menunjukkan keputusan arsitektur yang sadar konteks (*pragmatic minimalism*), bukan sekadar mengikuti pola secara membabi buta.

### 2.5 Standardisasi Proyek, Helper Formatting & Konfigurasi Developer
- **Commit**: `681c779`, `9fb2c53`, `4b021aa`
- **Perubahan**:
  - Menyelaraskan `namespace` Gradle dan package `MainActivity.kt` ke `id.shiptracking.app`, merapikan deskripsi `pubspec.yaml`, dan menyamakan argumen `--dart-define-from-file .env.json` di seluruh mode `.vscode/launch.json`.
  - Mengekstrak helper bersama di `Formatters` (`formatShipIdentifierLabel`, `formatMovementStatus`) dan menyeragamkan seluruh import di `lib/` menjadi `package:ship_tracking/...`.
  - Mendokumentasikan prasyarat minimum Flutter/Dart SDK secara eksplisit di `README.md`.

---

## 3. Ringkasan Peningkatan Stabilitas, UX & Pengujian (Tindak Lanjut Audit)

Selain improvement desain di atas, dilakukan penguatan ketahanan produksi berdasarkan hasil audit di `docs/audits/ship_tracking_audit_2026-12-09.md`:

- **Anti-Null-Island & Proteksi Posisi Preview (`332234e`)**: Membuat `latitude`/`longitude` nullable dengan getter `hasValidCoordinates`, menyaring marker tanpa koordinat valid, dan mempertahankan koordinat valid dari preview awal apabila Endpoint B tidak mengembalikan posisi.
- **Kontrol Kamera & Sinkronisasi Fokus Peta (`c829c86`)**: Menambahkan guard kesiapan peta (`onMapReady`), penanganan *zero-area* `LatLngBounds` saat beberapa kapal memiliki koordinat identik, serta mengembalikan `ShipPosition` terbaru saat kembali dari `ShipDetailPage`.
- **Feedback State Lengkap di Tab Peta (`423d952`)**: Menambahkan banner ringkas untuk *empty data* (dengan aksi Muat Ulang) dan *empty search* (dengan aksi Reset Pencarian) di `ShipMapPage`.
- **Ketepatan Retry, Preview Detail & Responsivitas (`e971af1`, `ccf7d0b`, `7c1518b`)**: Memastikan tombol retry pada `_ErrorBanner` memanggil `forceRefresh: true`, menjadikan `isActive` nullable agar tidak menampilkan asumsi status saat *optimistic preview*, menambahkan `loadingBuilder` foto kapal, serta mencegah overflow/overlap UI pada layar kecil dan skala font besar.
- **Perluasan Cakupan Pengujian (`d2d27be`)**: Memperluas unit test (HTTP 403, `ClientException`, kegagalan tidak masuk cache, concurrency & dispose guard) serta widget test end-to-end (tap marker → `ShipPreviewCard` → `ShipDetailPage` → CTA fokus peta, error banner retry, dan `SnackBar` kegagalan refresh).
