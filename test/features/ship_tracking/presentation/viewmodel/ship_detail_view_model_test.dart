import 'package:flutter_test/flutter_test.dart';
import 'package:ship_tracking/core/errors/app_exception.dart';
import 'package:ship_tracking/features/ship_tracking/domain/entities/ship_detail.dart';
import 'package:ship_tracking/features/ship_tracking/domain/entities/ship_position.dart';
import 'package:ship_tracking/features/ship_tracking/domain/repositories/ship_repository.dart';
import 'package:ship_tracking/features/ship_tracking/presentation/viewmodel/ship_detail_view_model.dart';

class _FakeDetailRepository implements ShipRepository {
  ShipDetail? detailResult;
  Object? detailError;
  final List<bool> forceRefreshFlags = <bool>[];

  @override
  Future<ShipDetail> getShipDetail(
    String identifier, {
    bool forceRefresh = false,
  }) async {
    forceRefreshFlags.add(forceRefresh);
    final error = detailError;
    if (error != null) throw error;
    return detailResult!;
  }

  @override
  Future<List<ShipPosition>> getShipPositions() async {
    throw UnimplementedError();
  }
}

void main() {
  final previewPosition = ShipPosition(
    shipId: '10',
    vesselName: 'MV WETAR STRAIT',
    identifier: '1084326',
    imo: '1084326',
    latitude: -6,
    longitude: 111,
    speed: 6.4,
    updatedAt: DateTime.utc(2026, 12, 9, 11, 57),
  );

  const fullDetail = ShipDetail(
    shipId: '10',
    vesselName: 'MV WETAR STRAIT',
    identifier: '1084326',
    imo: '1084326',
    shipCode: 'WS',
    captainName: 'EKO',
    latitude: -6,
    longitude: 111,
    speed: 6.4,
    course: 211.4,
    reported: '1 min ago',
  );

  test(
    'initializes optimistic preview and updates with full detail on loadDetail',
    () async {
      final repo = _FakeDetailRepository()..detailResult = fullDetail;
      final vm = ShipDetailViewModel(
        repository: repo,
        identifier: '1084326',
        initialPosition: previewPosition,
      );
      addTearDown(vm.dispose);

      expect(vm.hasData, isTrue);
      expect(vm.detail?.vesselName, 'MV WETAR STRAIT');
      expect(vm.detail?.course, isNull);

      await vm.loadDetail();

      expect(vm.isLoadingDetail, isFalse);
      expect(vm.hasError, isFalse);
      expect(vm.detail, fullDetail);
      expect(repo.forceRefreshFlags, [false]);
    },
  );

  test(
    'preserves optimistic preview and exposes errorMessage when fetch fails',
    () async {
      final repo = _FakeDetailRepository()
        ..detailError = const RequestTimeoutException('Timeout detail');
      final vm = ShipDetailViewModel(
        repository: repo,
        identifier: '1084326',
        initialPosition: previewPosition,
      );
      addTearDown(vm.dispose);

      await vm.loadDetail();

      expect(vm.hasData, isTrue);
      expect(vm.detail?.vesselName, 'MV WETAR STRAIT');
      expect(vm.hasError, isTrue);
      expect(vm.errorMessage, 'Timeout detail');
    },
  );

  test(
    'refresh passes forceRefresh: true and clears previous error on success',
    () async {
      final repo = _FakeDetailRepository()
        ..detailError = const NetworkException('Gagal jaringan');
      final vm = ShipDetailViewModel(repository: repo, identifier: '1084326');
      addTearDown(vm.dispose);

      await vm.loadDetail();
      expect(vm.hasData, isFalse);
      expect(vm.hasError, isTrue);

      repo.detailError = null;
      repo.detailResult = fullDetail;

      await vm.refresh();

      expect(repo.forceRefreshFlags, [false, true]);
      expect(vm.hasData, isTrue);
      expect(vm.hasError, isFalse);
      expect(vm.detail, fullDetail);
    },
  );

  test(
    'preserves initialPosition coordinates when fetched detail has null coords',
    () async {
      final repo = _FakeDetailRepository()
        ..detailResult = const ShipDetail(
          shipId: '10',
          vesselName: 'MV WETAR STRAIT',
          identifier: '1084326',
          imo: '1084326',
          speed: 0.0,
        );
      final vm = ShipDetailViewModel(
        repository: repo,
        identifier: '1084326',
        initialPosition: previewPosition,
      );
      addTearDown(vm.dispose);

      await vm.loadDetail();

      expect(vm.detail?.hasValidCoordinates, isTrue);
      expect(vm.detail?.latitude, -6.0);
      expect(vm.detail?.longitude, 111.0);
      expect(vm.detail?.speed, 6.4);
    },
  );

  test(
    'guards concurrent loadDetail and handles calls after dispose',
    () async {
      final repo = _FakeDetailRepository()..detailResult = fullDetail;
      final vm = ShipDetailViewModel(repository: repo, identifier: '1084326');
      addTearDown(vm.dispose);

      await Future.wait([vm.loadDetail(), vm.loadDetail()]);
      expect(repo.forceRefreshFlags, [false]);

      final disposedVm = ShipDetailViewModel(
        repository: repo,
        identifier: '1084326',
      );
      disposedVm.dispose();
      await disposedVm.loadDetail();
      await disposedVm.refresh();
    },
  );
}
