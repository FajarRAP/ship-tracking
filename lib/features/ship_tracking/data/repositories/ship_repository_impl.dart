import '../../domain/entities/ship_detail.dart';
import '../../domain/entities/ship_position.dart';
import '../../domain/repositories/ship_repository.dart';
import '../data_sources/ship_remote_data_source.dart';
import 'ship_mapper.dart';

/// [ShipRepository] implementation backed by [ShipRemoteDataSource],
/// [ShipMapper] (ACL), and an in-memory cache for ship details.
class ShipRepositoryImpl implements ShipRepository {
  ShipRepositoryImpl({
    required this._remoteDataSource,
    required this._mapper,
  });

  final ShipRemoteDataSource _remoteDataSource;
  final ShipMapper _mapper;
  final Map<String, ShipDetail> _detailCache = <String, ShipDetail>{};

  @override
  Future<List<ShipPosition>> getShipPositions() async {
    final dtos = await _remoteDataSource.fetchShipPositions();
    return dtos.map(_mapper.toShipPosition).toList(growable: false);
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
    final detail = _mapper.toShipDetail(dto);
    _detailCache[key] = detail;
    return detail;
  }
}
