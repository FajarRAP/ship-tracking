import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ship_tracking/app.dart';
import 'package:ship_tracking/core/errors/app_exception.dart';
import 'package:ship_tracking/features/ship_tracking/domain/entities/ship_detail.dart';
import 'package:ship_tracking/features/ship_tracking/domain/entities/ship_position.dart';
import 'package:ship_tracking/features/ship_tracking/domain/repositories/ship_repository.dart';

class FakeShipRepository implements ShipRepository {
  List<ShipPosition> positions = _defaultShips;
  Object? positionsError;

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
  testWidgets('renders Map and List tabs, supports search and empty search reset', (
    WidgetTester tester,
  ) async {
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
  });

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
}
