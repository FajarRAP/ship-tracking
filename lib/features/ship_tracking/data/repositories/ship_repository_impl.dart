import 'package:ship_tracking/core/config/app_config.dart';
import 'package:ship_tracking/features/ship_tracking/data/data_sources/ship_remote_data_source.dart';
import 'package:ship_tracking/features/ship_tracking/domain/entities/ship_detail.dart';
import 'package:ship_tracking/features/ship_tracking/domain/entities/ship_position.dart';
import 'package:ship_tracking/features/ship_tracking/domain/repositories/ship_repository.dart';

/// [ShipRepository] implementation backed by [ShipRemoteDataSource] and an
/// in-memory cache for ship details.
class ShipRepositoryImpl implements ShipRepository {
  ShipRepositoryImpl({required this._remoteDataSource, required this._config});

  final ShipRemoteDataSource _remoteDataSource;
  final AppConfig _config;
  final Map<String, ShipDetail> _detailCache = <String, ShipDetail>{};

  @override
  Future<List<ShipPosition>> getShipPositions() async {
    final dtos = await _remoteDataSource.fetchShipPositions();
    return dtos.map((dto) => dto.toEntity()).toList(growable: false);
  }

  @override
  Future<ShipDetail> getShipDetail(
    String identifier, {
    bool forceRefresh = false,
  }) async {
    final key = identifier.trim();
    if (!forceRefresh && _detailCache.containsKey(key)) {
      return _detailCache[key]!;
    }

    final dto = await _remoteDataSource.fetchShipDetail(key);
    final detail = dto.toEntity(_config);
    _detailCache[key] = detail;
    return detail;
  }
}
