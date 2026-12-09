import 'package:ship_tracking/core/config/app_config.dart';
import 'package:ship_tracking/features/ship_tracking/data/dtos/ship_detail_dto.dart';
import 'package:ship_tracking/features/ship_tracking/data/dtos/ship_position_dto.dart';
import 'package:ship_tracking/features/ship_tracking/domain/entities/ship_detail.dart';
import 'package:ship_tracking/features/ship_tracking/domain/entities/ship_position.dart';

/// Anti-Corruption Layer (ACL) translating raw API DTOs into clean domain
/// entities.
class ShipMapper {
  const ShipMapper(this._config);

  final AppConfig _config;

  /// Maps a [ShipPositionDto] into a pure [ShipPosition] domain entity.
  ShipPosition toShipPosition(ShipPositionDto dto) {
    final shipId = _cleanString(dto.shipId) ?? '';
    final imo = _cleanString(dto.imo);
    final mmsi = _cleanString(dto.mmsi);

    return ShipPosition(
      shipId: shipId,
      vesselName: _cleanString(dto.vesselName) ?? 'Kapal Tanpa Nama',
      identifier: _resolveIdentifier(imo: imo, mmsi: mmsi, shipId: shipId),
      imo: imo,
      mmsi: mmsi,
      latitude: dto.latitude,
      longitude: dto.longitude,
      speed: dto.speed ?? 0.0,
      updatedAt: _parseDateTime(dto.updatedAt),
    );
  }

  /// Maps a [ShipDetailDto] into a pure [ShipDetail] domain entity.
  ShipDetail toShipDetail(ShipDetailDto dto) {
    final shipId =
        _cleanString(dto.shipId) ?? _cleanString(dto.ship?.shipId) ?? '';
    final imo = _cleanString(dto.imo) ?? _cleanString(dto.ship?.imo);
    final mmsi = _cleanString(dto.mmsi);
    final vesselName =
        _cleanString(dto.vesselName) ??
        _cleanString(dto.namaKapal) ??
        _cleanString(dto.ship?.namaKapal) ??
        'Kapal Tanpa Nama';

    final rawPhotoUrl =
        _cleanString(dto.photoUrl) ?? _cleanString(dto.ship?.photoUrl);

    return ShipDetail(
      shipId: shipId,
      vesselName: vesselName,
      identifier: _resolveIdentifier(imo: imo, mmsi: mmsi, shipId: shipId),
      imo: imo,
      mmsi: mmsi,
      shipCode:
          _cleanString(dto.kodeKapal) ?? _cleanString(dto.ship?.kodeKapal),
      captainName:
          _cleanString(dto.captainName) ?? _cleanString(dto.ship?.captainName),
      isActive: dto.isActive ?? dto.ship?.isActive,
      photoUrl: _config.resolveUrl(rawPhotoUrl),
      callsign: _cleanString(dto.callsign),
      vesselType: _cleanString(dto.vesselType),
      flag: _cleanString(dto.flag),
      status: _cleanString(dto.status),
      destination: _cleanString(dto.destination),
      source: _cleanString(dto.source),
      latitude: dto.position?.latitude,
      longitude: dto.position?.longitude,
      speed: dto.position?.speed ?? 0.0,
      course: dto.position?.course,
      reported: _cleanString(dto.position?.reported),
      reportedAt: _cleanString(dto.position?.reportedAt),
      fetchedAt:
          _parseDateTime(dto.fetchedAt) ??
          _parseDateTime(dto.updatedAt) ??
          _parseDateTime(dto.ship?.updatedAt),
    );
  }

  String _resolveIdentifier({
    String? imo,
    String? mmsi,
    required String shipId,
  }) {
    if (imo != null) return imo;
    if (mmsi != null) return mmsi;
    if (shipId.isNotEmpty) return shipId;
    return 'unknown';
  }

  String? _cleanString(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    if (trimmed.isEmpty || trimmed == '-' || trimmed.toLowerCase() == 'null') {
      return null;
    }
    return trimmed;
  }

  DateTime? _parseDateTime(String? raw) {
    final cleaned = _cleanString(raw);
    if (cleaned == null) return null;
    return DateTime.tryParse(cleaned);
  }
}
