import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ship_tracking/app.dart';
import 'package:ship_tracking/core/errors/app_exception.dart';
import 'package:ship_tracking/features/ship_tracking/domain/entities/ship_detail.dart';
import 'package:ship_tracking/features/ship_tracking/domain/entities/ship_position.dart';
import 'package:ship_tracking/features/ship_tracking/domain/repositories/ship_repository.dart';
import 'package:ship_tracking/features/ship_tracking/presentation/widgets/ship_map_marker.dart';
import 'package:ship_tracking/features/ship_tracking/presentation/widgets/ship_preview_card.dart';

class FakeShipRepository implements ShipRepository {
  List<ShipPosition> positions = _defaultShips;
  Object? positionsError;
  Object? detailError;
  ShipDetail? detailOverride;
  final List<bool> detailForceRefreshCalls = <bool>[];

  @override
  Future<List<ShipPosition>> getShipPositions() async {
    final error = positionsError;
    if (error != null) throw error;
    return positions;
  }

  @override
  Future<ShipDetail> getShipDetail(
    String identifier, {
    bool forceRefresh = false,
  }) async {
    detailForceRefreshCalls.add(forceRefresh);
    final error = detailError;
    if (error != null) throw error;
    if (detailOverride != null) return detailOverride!;
    final ship = positions.firstWhere(
      (item) => item.identifier == identifier,
      orElse: () => positions.first,
    );
    return ShipDetail.fromPosition(ship);
  }
}

final List<ShipPosition> _defaultShips = <ShipPosition>[
  ShipPosition(
    shipId: '10',
    vesselName: 'MV WETAR STRAIT',
    identifier: '1084326',
    imo: '1084326',
    latitude: -6,
    longitude: 111,
    speed: 6.4,
    updatedAt: DateTime.utc(2026, 12, 9, 11, 57),
  ),
  ShipPosition(
    shipId: '21',
    vesselName: 'CARAKA JAYA NIAGA III',
    identifier: '525012101',
    imo: '525012101',
    latitude: -7,
    longitude: 112,
    speed: 0,
    updatedAt: DateTime.utc(2026, 12, 9, 11, 57),
  ),
];

void main() {
  testWidgets(
    'renders Map and List tabs, supports search and empty search reset',
    (WidgetTester tester) async {
      final repo = FakeShipRepository();

      await tester.pumpWidget(ShipTrackingApp(repository: repo));
      await tester.pumpAndSettle();

      // Map tab is active by default and displays ship count pill.
      expect(find.text('Peta'), findsOneWidget);
      expect(find.text('Daftar Kapal'), findsOneWidget);
      expect(find.text('2 Kapal Terpantau | AIS Live'), findsOneWidget);

      // Switch to Daftar Kapal tab.
      await tester.tap(find.text('Daftar Kapal'));
      await tester.pumpAndSettle();

      expect(find.text('MV WETAR STRAIT'), findsAtLeastNWidgets(1));
      expect(find.text('CARAKA JAYA NIAGA III'), findsAtLeastNWidgets(1));

      // Search by IMO in the Ship List tab.
      final listSearchFields = find.descendant(
        of: find.byType(IndexedStack),
        matching: find.byType(TextField),
      );
      await tester.enterText(listSearchFields.last, '525012101');
      await tester.pumpAndSettle();

      expect(find.text('MV WETAR STRAIT'), findsNothing);
      expect(find.text('CARAKA JAYA NIAGA III'), findsAtLeastNWidgets(1));

      // Search query with no matches displays empty search state and reset button.
      await tester.enterText(listSearchFields.last, 'UNKNOWN_VESSEL');
      await tester.pumpAndSettle();

      expect(find.text('Kapal Tidak Ditemukan'), findsOneWidget);
      await tester.tap(find.text('Reset Pencarian'));
      await tester.pumpAndSettle();

      expect(find.text('MV WETAR STRAIT'), findsAtLeastNWidgets(1));
      expect(find.text('CARAKA JAYA NIAGA III'), findsAtLeastNWidgets(1));
    },
  );

  testWidgets('shows empty state when repository returns no ships', (
    WidgetTester tester,
  ) async {
    final repo = FakeShipRepository()..positions = const [];

    await tester.pumpWidget(ShipTrackingApp(repository: repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Daftar Kapal'));
    await tester.pumpAndSettle();

    expect(find.text('Belum Ada Data Kapal'), findsOneWidget);
  });

  testWidgets('shows error state and recovers when Coba Lagi is tapped', (
    WidgetTester tester,
  ) async {
    final repo = FakeShipRepository()
      ..positionsError = const NetworkException('Tidak ada koneksi');

    await tester.pumpWidget(ShipTrackingApp(repository: repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Daftar Kapal'));
    await tester.pumpAndSettle();

    expect(find.text('Gagal Memuat Data'), findsOneWidget);
    expect(find.text('Tidak ada koneksi'), findsOneWidget);

    repo.positionsError = null;
    await tester.tap(find.text('Coba Lagi').first);
    await tester.pumpAndSettle();

    expect(find.text('MV WETAR STRAIT'), findsAtLeastNWidgets(1));
  });

  testWidgets('taps map marker to show preview card and navigates to detail', (
    WidgetTester tester,
  ) async {
    final repo = FakeShipRepository();

    await tester.pumpWidget(ShipTrackingApp(repository: repo));
    await tester.pumpAndSettle();

    final markers = find.byType(ShipMapMarker);
    expect(markers, findsAtLeastNWidgets(1));
    await tester.tap(markers.first);
    await tester.pumpAndSettle();

    expect(find.byType(ShipPreviewCard), findsOneWidget);
    await tester.tap(find.text('Lihat Detail'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Kapal'), findsOneWidget);
    expect(find.text('LIHAT POSISI DI PETA'), findsOneWidget);
  });

  testWidgets('navigates from list item to detail and focuses map on CTA', (
    WidgetTester tester,
  ) async {
    final repo = FakeShipRepository();

    await tester.pumpWidget(ShipTrackingApp(repository: repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Daftar Kapal'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('CARAKA JAYA NIAGA III').first);
    await tester.pumpAndSettle();

    expect(find.text('Detail Kapal'), findsOneWidget);
    await tester.tap(find.text('LIHAT POSISI DI PETA'));
    await tester.pumpAndSettle();

    expect(find.byType(ShipPreviewCard), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ShipPreviewCard),
        matching: find.text('CARAKA JAYA NIAGA III'),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'detail page shows error banner with retry and hides null fields',
    (WidgetTester tester) async {
      final repo = FakeShipRepository()
        ..detailError = const RequestTimeoutException('Timeout detail');

      await tester.pumpWidget(ShipTrackingApp(repository: repo));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Daftar Kapal'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('MV WETAR STRAIT').first);
      await tester.pumpAndSettle();

      expect(find.text('Timeout detail'), findsOneWidget);
      expect(find.text('Status Operasional'), findsNothing);
      expect(find.text('Nakhoda'), findsNothing);

      repo.detailError = null;
      repo.detailOverride = const ShipDetail(
        shipId: '10',
        vesselName: 'MV WETAR STRAIT',
        identifier: '1084326',
        imo: '1084326',
        captainName: 'EKO',
        isActive: true,
        latitude: -6.0,
        longitude: 111.0,
        speed: 6.4,
      );

      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(repo.detailForceRefreshCalls, [false, true]);
      expect(find.text('Timeout detail'), findsNothing);
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(find.text('EKO'), findsOneWidget);
      expect(find.text('Aktif'), findsOneWidget);
    },
  );

  testWidgets('shows SnackBar when refreshShips fails on loaded state', (
    WidgetTester tester,
  ) async {
    final repo = FakeShipRepository();

    await tester.pumpWidget(ShipTrackingApp(repository: repo));
    await tester.pumpAndSettle();

    repo.positionsError = const NetworkException('Gagal segarkan posisi');
    await tester.tap(find.byTooltip('Muat ulang posisi'));
    await tester.pumpAndSettle();

    expect(find.text('Gagal segarkan posisi'), findsOneWidget);
  });
}
