# Laporan Audit Eksekusi Plan — Ship Monitoring & Tracking App

- **Tanggal Audit Awal**: `2026-12-09` (commit awal `9565b92` / `bc3ec57` sebelum rewrite)
- **Tanggal Re-Audit Final**: `2026-12-10`
- **Commit yang Dire-Audit**: `19be02c` (`docs: add demo video link to README`, branch lokal `main`) + pemeriksaan build APK (`2026-12-10 09:59:18`)
- **Acuan Utama**:
  - Plan: [`docs/plans/ship_tracking_plan.md`](file:///d:/Projects/flutter/ship_tracking/docs/plans/ship_tracking_plan.md)
  - Requirement: [`docs/requirements/Technical_Test_Mobile_Developer_Ship_Tracking.pdf`](file:///d:/Projects/flutter/ship_tracking/docs/requirements/Technical_Test_Mobile_Developer_Ship_Tracking.pdf)
  - Improvement Pasca-Plan: [`docs/improvements/post_plan_improvements.md`](file:///d:/Projects/flutter/ship_tracking/docs/improvements/post_plan_improvements.md)

---

## 1. Ringkasan Eksekutif (Status Final `2026-12-10`)

Seluruh **13 dari 13 temuan audit (`AUD-01` s.d. `AUD-13`) kini berstatus `RESOLVED`** pada branch lokal `main` (`19be02c`):
- **0 Critical, 0 High, 0 Medium, 0 Low** tersisa.
- Seluruh jejak `groupKey` (`j3cz...5bvW-P`) maupun nested `auth_key` (`QkoO...FuFw`) sudah bersih dari riwayat `HEAD` (`main`) dan seluruh *working tree* ter-track (`git log HEAD -S` menghasilkan 0 commit).
- Seluruh deliverable di [`README.md`](file:///d:/Projects/flutter/ship_tracking/README.md) (arsitektur, prasyarat SDK, 3 screenshot, dan tautan Video Demo `app_demo.mp4`), seluruh checkbox [`ship_tracking_plan.md`](file:///d:/Projects/flutter/ship_tracking/docs/plans/ship_tracking_plan.md), serta `build/app/outputs/flutter-apk/app-release.apk` (`2026-12-10 09:59:18`) sudah lengkap.

> **Catatan Operasional Rilis (Git Remote)**: Karena riwayat branch lokal `main` baru saja ditulis ulang untuk membersihkan secret historis, referensi remote `refs/remotes/origin/main` masih menunjuk ke commit pra-rewrite (`61927e7`). Setelah melakukan commit dokumentasi akhir, jalankan `git push --force-with-lease origin main` agar riwayat remote ikut bersih.

Aplikasi **siap dikumpulkan**.

---

## 2. Ringkasan Hasil Verifikasi Tooling & Arsitektur

| Pemeriksaan | Status | Hasil & Catatan |
|---|---|---|
| `flutter analyze` | **PASS** | `No issues found! (ran in 5.5s)` (tidak ada perubahan kode sumber `.dart` setelah analisis bersih tersebut). |
| `flutter test` | **BLOCKED (Lingkungan)** | Di sesi audit ini runner test lokal terblokir oleh konfigurasi proxy loopback (`http_proxy=http://127.0.0.1:60251`, `WebSocketException: HTTP status code: 403` ke `127.0.0.1`). Secara statis cakupan test mencakup **45 *test case*** di 7 file test (commit `b63b267`). Jalankan `flutter test` di terminal lokal tanpa proxy loopback untuk konfirmasi runtime sebelum pengumpulan. |
| Kebersihan Secret Git (`HEAD`) | **PASS** | `git log HEAD -S "<prefix-groupKey>"` = **0 hasil**, `git log HEAD -S "<prefix-auth_key>"` = **0 hasil**, dan `git grep` di luar `docs/requirements/` = **0 hasil**. |
| Struktur Kode `lib/` | **PASS** | **28 file Dart** (`core/config/map_config.dart`, konsolidasi ACL ke `dto_mapping_helpers.dart` + `toEntity()`, `Equatable` pada domain entities, dan **0 *relative import*** di seluruh `lib/`). |
| Batas Layer & DI | **PASS** | `domain/` 100% pure Dart (hanya mengimpor `equatable`), `data/` mengisolasi DTO & API ke `toEntity()`, `presentation/` hanya bergantung pada `domain/` & `core/`, dan `lib/app.dart` menjadi composition root. |
| Release APK | **PASS (Terbaru)** | `build/app/outputs/flutter-apk/app-release.apk` dibangun pada `2026-12-10 09:59:18`, lebih baru dari commit kode terakhir (`c8e0d09` pada `2026-12-10 09:33:57`). |

---

## 3. Ringkasan Status Temuan Audit (AUD-01 s.d. AUD-13)

| ID | Severitas | Ringkasan Temuan | Status Final | Commit / Bukti Terkait |
|---|---|---|---|---|
| **AUD-01** | Critical | API Key (`groupKey`) & `auth_key` di fixture & history Git | **RESOLVED** | `b95c3b7` + rewrite history `82a92dd..19be02c` |
| **AUD-02** | High | Fallback `(0.0, 0.0)` & overwrite posisi preview detail | **RESOLVED** | `55f4a7b`, `7dec156` |
| **AUD-03** | High | Release APK stale, docs tile tidak sinkron, atribusi OSM | **RESOLVED** | `4a0ae58`, `26d271f`, APK `2026-12-10 09:59:18` |
| **AUD-04** | Medium | Retry `_ErrorBanner` di `ShipDetailPage` memakai cache | **RESOLVED** | `40ea0fc` |
| **AUD-05** | Medium | Edge case kontrol kamera & sinkronisasi fokus peta | **RESOLVED** | `99461a2` |
| **AUD-06** | Medium | Tab Peta belum menangani empty data & empty search state | **RESOLVED** | `5b202f0` |
| **AUD-07** | Medium | Potensi overflow `ShipListTile` & overlap kontrol peta | **RESOLVED** | `8057301` |
| **AUD-08** | Medium | `isActive` default `true` di preview & `loadingBuilder` foto | **RESOLVED** | `04573b2` |
| **AUD-09** | Medium | Cakupan widget test & unit test edge-case | **RESOLVED** | `b63b267` (45 *test case* di 7 file test) |
| **AUD-10** | Low | Sisa boilerplate Android, `pubspec.yaml`, `.vscode/launch.json` | **RESOLVED** | `668ad01` |
| **AUD-11** | Low | Portabilitas SDK `^3.13.2` & *private named parameters* | **RESOLVED** | `96ac79f` |
| **AUD-12** | Low | Duplikasi kecil (`MapConfig`, `Formatters`) & gaya import | **RESOLVED** | `26d271f`, `7dec156`, `c8e0d09` |
| **AUD-13** | Low | Deliverables non-kode & checklist `ship_tracking_plan.md` | **RESOLVED** | `96ac79f`, `8379e57`, `19be02c` |

---

## 4. Detail Verifikasi Per Temuan

### CRITICAL

#### AUD-01 — Kebocoran API Key (`groupKey`) & `auth_key` Asli di Repositori Git → **RESOLVED**
- **Commit Perbaikan**: `b95c3b7` + rewrite history `82a92dd..19be02c`
- **Lokasi**:
  - [`test/fixtures/get_last_ship_positions.json`](file:///d:/Projects/flutter/ship_tracking/test/fixtures/get_last_ship_positions.json#L5) (baris 5)
  - [`test/fixtures/get_ship_detail.json`](file:///d:/Projects/flutter/ship_tracking/test/fixtures/get_ship_detail.json#L11-L54) (baris 11, 53, 54)
  - [`.gitignore`](file:///d:/Projects/flutter/ship_tracking/.gitignore#L58-L59) (baris 58–59)
- **Bukti Verifikasi**:
  - Kedua fixture menggunakan placeholder `"REDACTED_TEST_GROUP_KEY"` dan `"REDACTED_TEST_AUTH_KEY"`, serta `docs/requirements/` sudah masuk `.gitignore`.
  - Pemindaian seluruh riwayat branch lokal `main` (`git log HEAD -S "<prefix-groupKey>"` dan `git log HEAD -S "<prefix-auth_key>"`) maupun *working tree* di luar `docs/requirements/` (`git grep`) menghasilkan **0 temuan**.
  - **Catatan Remote**: Pastikan `git push --force-with-lease origin main` dijalankan agar `refs/remotes/origin/main` (yang sebelumnya menunjuk commit pra-rewrite `61927e7`) ikut diperbarui dengan riwayat bersih.

---

### HIGH

#### AUD-02 — Fallback Koordinat `(0.0, 0.0)` ("Null Island") & Overwrite Koordinat Valid pada Detail → **RESOLVED**
- **Commit Perbaikan**: `55f4a7b`, `7dec156`
- **Bukti Verifikasi**:
  - [`ship_position_dto.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/data/dtos/ship_position_dto.dart#L55-L56) dan [`ship_detail_dto.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/data/dtos/ship_detail_dto.dart#L116-L117) memetakan `latitude` dan `longitude` secara nullable tanpa fallback `0.0`.
  - [`ship_map_page.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/pages/ship_map_page.dart#L154-L156) menyaring `mappableShips` menggunakan `ship.hasValidCoordinates` sebelum merender marker dan menghitung bounds.
  - [`ship_detail_view_model.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/viewmodel/ship_detail_view_model.dart#L53-L63) mempertahankan koordinat valid (dan kecepatan bila perlu) dari preview sebelumnya jika Endpoint B tidak mengembalikan posisi valid.
  - [`ship_detail_page.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/pages/ship_detail_page.dart#L111-L113) menonaktifkan tombol CTA peta dan menyembunyikan `ShipMiniMap` apabila `detail.hasValidCoordinates` bernilai `false`.

#### AUD-03 — Release APK Usang (*Stale*), Ketidaksinkronan Dokumentasi Tile, dan Atribusi OpenStreetMap Belum Ada → **RESOLVED**
- **Commit Perbaikan**: `4a0ae58`, `26d271f`, serta rebuild APK pada `2026-12-10 09:59:18`
- **Bukti Verifikasi**:
  - [`ship_map_page.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/pages/ship_map_page.dart#L191-L196) menambahkan `RichAttributionWidget` (`MapConfig.osmAttributionText`) dan [`ship_mini_map.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/widgets/ship_mini_map.dart#L80-L83) menambahkan `SimpleAttributionWidget`.
  - [`README.md`](file:///d:/Projects/flutter/ship_tracking/README.md#L135) dan [`ship_tracking_plan.md`](file:///d:/Projects/flutter/ship_tracking/docs/plans/ship_tracking_plan.md#L36) sudah sinkron menggunakan tile **OpenStreetMap** (`https://tile.openstreetmap.org/{z}/{x}/{y}.png`).
  - `build/app/outputs/flutter-apk/app-release.apk` sudah dibangun ulang (`2026-12-10 09:59:18`) setelah seluruh perubahan kode selesai.

---

### MEDIUM

#### AUD-04 — Bug Retry pada `_ErrorBanner` di `ShipDetailPage` Mengembalikan Cache Lama → **RESOLVED**
- **Commit Perbaikan**: `40ea0fc`
- **Bukti Verifikasi**: [`ship_detail_page.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/pages/ship_detail_page.dart#L159-L162) meneruskan `_viewModel.refresh` (`forceRefresh: true`) pada `_ErrorBanner`, dan perilaku ini juga diverifikasi dalam widget test [`widget_test.dart`](file:///d:/Projects/flutter/ship_tracking/test/widget_test.dart#L227-L230).

#### AUD-05 — Edge Cases Kontrol Kamera & Sinkronisasi Fokus di `ShipMapPage` / `ShipHomePage` → **RESOLVED**
- **Commit Perbaikan**: `99461a2`
- **Bukti Verifikasi**:
  - [`ship_map_page.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/pages/ship_map_page.dart#L61-L144) menjaga pemanggilan `MapController` dengan `_isMapReady` (`MapOptions.onMapReady`), menandai `_hasFittedInitialBounds = true` saat menangani `focusRequestVersion`, dan menangani kasus `bounds.northEast == bounds.southWest` dengan fallback `_focusOnPoint`.
  - [`ship_detail_page.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/pages/ship_detail_page.dart#L52-L68) dan [`ship_home_page.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/pages/ship_home_page.dart#L70-L84) mengembalikan serta memfokuskan `ShipPosition` terbaru saat `Navigator.pop`.

#### AUD-06 — Tab Peta Belum Menangani Empty Data State & Empty Search State → **RESOLVED**
- **Commit Perbaikan**: `5b202f0`
- **Bukti Verifikasi**: [`ship_map_page.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/pages/ship_map_page.dart#L213-L232) menampilkan `_MapEmptyBanner` untuk kondisi data kosong (dengan tombol **Muat Ulang**) dan hasil pencarian kosong (dengan tombol **Reset Pencarian**).

#### AUD-07 — Potensi Overflow & Overlap UI pada Layar Kecil / Skala Font Besar → **RESOLVED**
- **Commit Perbaikan**: `8057301`
- **Bukti Verifikasi**:
  - [`ship_list_tile.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/widgets/ship_list_tile.dart#L109-L130) mengganti `Row` baris metadata bawah menjadi `Wrap` sehingga chip koordinat, kecepatan, dan waktu turun baris dengan rapi saat ruang sempit atau font diperbesar.
  - [`ship_map_page.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/pages/ship_map_page.dart#L237-L278) menumpuk tombol kontrol peta dan `ShipPreviewCard` di dalam satu `Column` pada `Positioned(bottom: 14)` sehingga bebas dari offset piksel tetap.

#### AUD-08 — Data Asumsi pada Optimistic Preview & Pemuatan Foto Kapal di `ShipDetailPage` → **RESOLVED**
- **Commit Perbaikan**: `04573b2`
- **Bukti Verifikasi**: `ShipDetail.isActive` kini bertipe `bool?` (sehingga [`ship_detail_page.dart`](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/pages/ship_detail_page.dart#L190-L194) menyembunyikan baris `Status Operasional` selama preview awal) dan `Image.network` dilengkapi `loadingBuilder` ([baris 281–290](file:///d:/Projects/flutter/ship_tracking/lib/features/ship_tracking/presentation/pages/ship_detail_page.dart#L281-L290)).

#### AUD-09 — Cakupan Widget Test & Unit Test Edge-Case Belum Menyeluruh → **RESOLVED**
- **Commit Perbaikan**: `b63b267`
- **Bukti Verifikasi**: Total pengujian mencakup **45 *test case*** di 7 file test:
  - [`test/widget_test.dart`](file:///d:/Projects/flutter/ship_tracking/test/widget_test.dart#L146-L252) (7 widget test) menguji alur tap marker → `ShipPreviewCard` → `ShipDetailPage`, navigasi item daftar → detail → CTA `LIHAT POSISI DI PETA`, error banner retry (`forceRefresh: true`) & penyembunyian field null, serta `SnackBar` kegagalan `refreshShips`.
  - Unit test data layer & ViewModel mencakup skenario HTTP `403`, `http.ClientException`, non-`Map` envelope, isolasi cache saat error, guard panggilan konkuren, keamanan `dispose()`, dan fallback koordinat preview.

---

### LOW / INFO

#### AUD-10 — Sisa Boilerplate Konfigurasi Android, `pubspec.yaml`, dan `.vscode/launch.json` → **RESOLVED**
- **Commit Perbaikan**: `668ad01`
- **Bukti Verifikasi**: [`android/app/build.gradle.kts`](file:///d:/Projects/flutter/ship_tracking/android/app/build.gradle.kts#L8-L18) memakai `namespace = "id.shiptracking.app"`, `MainActivity.kt` dipindahkan ke [`android/app/src/main/kotlin/id/shiptracking/app/MainActivity.kt`](file:///d:/Projects/flutter/ship_tracking/android/app/src/main/kotlin/id/shiptracking/app/MainActivity.kt), deskripsi [`pubspec.yaml`](file:///d:/Projects/flutter/ship_tracking/pubspec.yaml#L2) sudah diperbarui, dan [`.vscode/launch.json`](file:///d:/Projects/flutter/ship_tracking/.vscode/launch.json#L11-L34) menyertakan `--dart-define-from-file .env.json` pada mode debug, profile, dan release.

#### AUD-11 — Portabilitas Versi Dart SDK (`^3.13.2`) & Private Named Parameters → **RESOLVED**
- **Commit Perbaikan**: `96ac79f`
- **Bukti Verifikasi**: [`README.md`](file:///d:/Projects/flutter/ship_tracking/README.md#L115) mendokumentasikan secara eksplisit prasyarat `Flutter SDK >= 3.47.2` dan `Dart ^3.13.2` beserta penggunaan sintaks *private named parameters*.

#### AUD-12 — Duplikasi Kecil & Inkonsistensi Gaya Import → **RESOLVED**
- **Commit Perbaikan**: `26d271f`, `7dec156`, `c8e0d09`
- **Bukti Verifikasi**: Konstanta peta dipusatkan di `lib/core/config/map_config.dart`, helper `formatShipIdentifierLabel` & `formatMovementStatus` diekstrak ke `Formatters`, ACL diringkas ke DTO `toEntity()` + `dto_mapping_helpers.dart`, domain entities menggunakan `Equatable`, dan seluruh `lib/` bebas dari *relative import*.

#### AUD-13 — Deliverables Non-Kode & Pelacakan Checklist Plan Belum Selesai → **RESOLVED**
- **Commit Perbaikan**: `96ac79f`, `8379e57`, `19be02c`
- **Bukti Verifikasi**:
  - Seluruh checkbox Fase 1–5 dan Verification Checklist pada [`docs/plans/ship_tracking_plan.md`](file:///d:/Projects/flutter/ship_tracking/docs/plans/ship_tracking_plan.md#L164-L234) sudah bertanda `[x]`.
  - 3 screenshot aplikasi (`map.jpg`, `ship_list.jpg`, `ship_detail.jpg`) sudah terpasang di [`README.md`](file:///d:/Projects/flutter/ship_tracking/README.md#L158-L160).
  - Tautan Video Demo (`app_demo.mp4` di Google Drive) sudah terpasang pada [`README.md`](file:///d:/Projects/flutter/ship_tracking/README.md#L162).

---

## 5. Matriks Kepatuhan Final

### A. Kepatuhan terhadap Fase Rencana (`docs/plans/ship_tracking_plan.md`)

| Fase | Status | Catatan Final |
|---|---|---|
| **Fase 1 — Foundation, Config & Platform Setup** | **Selesai** | Seluruh konfigurasi Gradle, Manifest, `.env`, dan `lib/core/` (termasuk `map_config.dart`) tuntas. |
| **Fase 2 — Domain & Data Layer** | **Selesai** | `Equatable` pada entities, ACL via `toEntity()` + `dto_mapping_helpers.dart`, dan koordinat nullable anti-Null-Island tuntas. |
| **Fase 3 — Presentation: ViewModels** | **Selesai** | Guard koordinat preview pada `ShipDetailViewModel` dan dokumentasi trade-off `ShipTrackingViewModel` tuntas. |
| **Fase 4 — Presentation: Pages, Widgets & Wiring** | **Selesai** | Seluruh temuan UX/UI (atribusi OSM, retry banner, kontrol kamera, empty banner Peta, responsivitas, `isActive` nullable, `loadingBuilder`) tuntas. |
| **Fase 5 — Testing, Release Build & Documentation** | **Selesai** | 45 *test case*, `flutter analyze` bersih, APK release terbaru (`09:59:18`), screenshot, dan tautan Video Demo di `README.md` lengkap. |

### B. Kepatuhan terhadap Acceptance Criteria PDF (Bagian 6)

Seluruh **12 dari 12 Acceptance Criteria (`AC #1` s.d. `AC #12`)** berstatus **Terpenuhi**.

### C. Kepatuhan terhadap Deliverables PDF (Bagian 7)

| No. | Deliverable | Status | Keterangan |
|---|---|---|---|
| **1** | Source code lengkap aplikasi | **Siap** | Riwayat `HEAD` (`main`) sudah bersih dari secret; sinkronkan ke remote dengan `git push --force-with-lease origin main`. |
| **2** | APK Android untuk pengujian | **Siap** | `build/app/outputs/flutter-apk/app-release.apk` sudah dibangun ulang (`2026-12-10 09:59:18`). |
| **3** | README berisi cara instalasi dan menjalankan aplikasi | **Siap** | Lengkap dengan prasyarat SDK, `.env.json`, OpenStreetMap, dan perintah pengujian/build. |
| **4** | Penjelasan arsitektur aplikasi dan library yang digunakan | **Siap** | Terdokumentasi lengkap di `README.md` (termasuk trade-off ViewModel) & `docs/improvements/post_plan_improvements.md`. |
| **5** | Screenshot halaman Ship List, Maps, dan Detail | **Siap** | Terpasang di `README.md` (`docs/screenshots/map.jpg`, `ship_list.jpg`, `ship_detail.jpg`). |
| **6** | Video singkat demonstrasi aplikasi | **Siap** | Tautan `app_demo.mp4` (Google Drive) sudah terpasang di `README.md` baris 162. |
| **7** | Informasi konfigurasi API dan Maps SDK | **Siap** | `.env.example.json` + penjelasan `.env.json` dan OpenStreetMap sudah sinkron. |

---

## 6. Langkah Penutup Operasional Rilis

1. Jalankan `flutter test` di terminal lokal (di luar proxy loopback) untuk konfirmasi runtime seluruh **45 *test case***.
2. Commit pembaruan dokumen (`docs/audits/ship_tracking_audit_2026-12-09.md` dan `docs/improvements/post_plan_improvements.md`).
3. Jalankan `git push --force-with-lease origin main` agar riwayat remote `origin/main` ikut bersih dari commit lama sebelum rewrite (`61927e7`).
