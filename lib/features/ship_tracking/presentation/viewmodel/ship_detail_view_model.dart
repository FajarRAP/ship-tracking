import 'package:flutter/foundation.dart';

import 'package:ship_tracking/core/errors/app_exception.dart';
import 'package:ship_tracking/features/ship_tracking/domain/entities/ship_detail.dart';
import 'package:ship_tracking/features/ship_tracking/domain/entities/ship_position.dart';
import 'package:ship_tracking/features/ship_tracking/domain/repositories/ship_repository.dart';

/// ViewModel for the Ship Detail screen.
///
/// Supports instant optimistic rendering from an optional [ShipPosition]
/// preview while fetching full details in the background, and preserves the
/// preview with a retryable error message if the live fetch fails.
class ShipDetailViewModel extends ChangeNotifier {
  ShipDetailViewModel({
    required this._repository,
    required this._identifier,
    ShipPosition? initialPosition,
  }) : _detail = initialPosition != null
            ? ShipDetail.fromPosition(initialPosition)
            : null;

  final ShipRepository _repository;
  final String _identifier;

  ShipDetail? _detail;
  bool _isLoadingDetail = false;
  String? _errorMessage;
  bool _isDisposed = false;

  String get identifier => _identifier;
  ShipDetail? get detail => _detail;
  bool get hasData => _detail != null;
  bool get isLoadingDetail => _isLoadingDetail;
  String? get errorMessage => _errorMessage;
  bool get hasError => _errorMessage != null;

  /// Loads detailed vessel data from the repository.
  ///
  /// When [forceRefresh] is `true`, bypasses any in-memory repository cache.
  Future<void> loadDetail({bool forceRefresh = false}) async {
    if (_isLoadingDetail) return;

    _isLoadingDetail = true;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      final previous = _detail;
      final fetched = await _repository.getShipDetail(
        _identifier,
        forceRefresh: forceRefresh,
      );
      if (!fetched.hasValidCoordinates &&
          previous != null &&
          previous.hasValidCoordinates) {
        _detail = fetched.copyWithPosition(
          latitude: previous.latitude,
          longitude: previous.longitude,
          speed: fetched.speed == 0.0 ? previous.speed : fetched.speed,
        );
      } else {
        _detail = fetched;
      }
      _errorMessage = null;
    } on AppException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat memuat detail kapal.';
    } finally {
      _isLoadingDetail = false;
      _safeNotifyListeners();
    }
  }

  /// Forces a fresh fetch from the remote API, bypassing the repository cache.
  Future<void> refresh() => loadDetail(forceRefresh: true);

  void _safeNotifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
