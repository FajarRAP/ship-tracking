import 'package:flutter_test/flutter_test.dart';
import 'package:ship_tracking/core/errors/app_exception.dart';
import 'package:ship_tracking/features/ship_tracking/domain/entities/ship_detail.dart';
import 'package:ship_tracking/features/ship_tracking/domain/entities/ship_position.dart';
import 'package:ship_tracking/features/ship_tracking/domain/repositories/ship_repository.dart';
import 'package:ship_tracking/features/ship_tracking/presentation/viewmodel/ship_tracking_view_model.dart';

class _FakeShipRepository implements ShipRepository {
  List<ShipPosition> positionsResult = const [];
  Object? positionsError;
  int positionsCalls = 0;

  @override
  Future<List<ShipPosition>> getShipPositions() async {
    positionsCalls++;
    final error = positionsError;
    if (error != null) throw error;
    return positionsResult;
  }

  @override
  Future<ShipDetail> getShipDetail(
    String identifier, {
    bool forceRefresh = false,
  }) async {
    throw UnimplementedError();
  }
}

void main() {
  final wetar = ShipPosition(
    shipId: '10',
    vesselName: 'MV WETAR STRAIT',
    identifier: '1084326',
    imo: '1084326',
    latitude: -6,
    longitude: 111,
    speed: 6.4,
    updatedAt: DateTime.utc(2026, 12, 9, 11, 57),
  );

  final caraka = ShipPosition(
    shipId: '21',
    vesselName: 'CARAKA JAYA NIAGA III',
    identifier: '525012101',
    imo: '525012101',
    mmsi: '525000999',
    latitude: -7,
    longitude: 112,
    speed: 0,
    updatedAt: DateTime.utc(2026, 12, 9, 11, 57),
  );

  late _FakeShipRepository repo;
  late ShipTrackingViewModel vm;

  setUp(() {
    repo = _FakeShipRepository()..positionsResult = [wetar, caraka];
    vm = ShipTrackingViewModel(repository: repo);
  });

  tearDown(() {
    vm.dispose();
  });

  test(
    'loadShips transitions to loaded and populates ships & filteredShips',
    () async {
      expect(vm.status, ShipTrackingStatus.initial);

      await vm.loadShips();

      expect(vm.status, ShipTrackingStatus.loaded);
      expect(vm.ships, [wetar, caraka]);
      expect(vm.filteredShips, [wetar, caraka]);
      expect(vm.errorMessage, isNull);
    },
  );

  test('loadShips sets error state on AppException', () async {
    repo.positionsError = const NetworkException('Koneksi terputus');

    await vm.loadShips();

    expect(vm.status, ShipTrackingStatus.error);
    expect(vm.errorMessage, 'Koneksi terputus');
    expect(vm.ships, isEmpty);
  });

  test('setSearchQuery filters case-insensitively by name, IMO, MMSI, or shipId and clears unmatched selection', () async {
    await vm.loadShips();
    vm.selectShip(wetar);

    vm.setSearchQuery('caraka');
    expect(vm.filteredShips, [caraka]);
    expect(vm.selectedShip, isNull);

    vm.setSearchQuery('525012101');
    expect(vm.filteredShips, [caraka]);

    vm.setSearchQuery('525000999');
    expect(vm.filteredShips, [caraka]);

    vm.setSearchQuery('21');
    expect(vm.filteredShips, [caraka]);

    vm.clearSearch();
    expect(vm.filteredShips, [wetar, caraka]);
  });

  test('refreshShips preserves loaded ships when refresh fails', () async {
    await vm.loadShips();
    repo.positionsError = const RequestTimeoutException('Timeout');

    await vm.refreshShips();

    expect(vm.status, ShipTrackingStatus.loaded);
    expect(vm.ships, [wetar, caraka]);
    expect(vm.errorMessage, 'Timeout');
    expect(vm.isRefreshing, isFalse);

    vm.clearError();
    expect(vm.errorMessage, isNull);
  });

  test(
    'focusShipOnMap selects ship, switches to Map tab, and bumps focus version',
    () async {
      await vm.loadShips();
      vm.setActiveTab(ShipTrackingViewModel.listTabIndex);
      final previousVersion = vm.focusRequestVersion;

      vm.focusShipOnMap(caraka);

      expect(vm.selectedShip, caraka);
      expect(vm.activeTabIndex, ShipTrackingViewModel.mapTabIndex);
      expect(vm.focusRequestVersion, previousVersion + 1);
    },
  );

  test(
    'guards concurrent loadShips/refreshShips and handles calls after dispose',
    () async {
      await Future.wait([vm.loadShips(), vm.loadShips()]);
      expect(vm.status, ShipTrackingStatus.loaded);

      await Future.wait([vm.refreshShips(), vm.refreshShips()]);
      expect(vm.isRefreshing, isFalse);

      final disposedVm = ShipTrackingViewModel(repository: repo);
      disposedVm.dispose();

      await disposedVm.loadShips();
      await disposedVm.refreshShips();
      disposedVm.setSearchQuery('test');
      disposedVm.selectShip(wetar);
      expect(disposedVm.searchQuery, 'test');
    },
  );
}
