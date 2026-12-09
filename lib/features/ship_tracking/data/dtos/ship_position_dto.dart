import 'package:ship_tracking/features/ship_tracking/data/dtos/dto_mapping_helpers.dart';
import 'package:ship_tracking/features/ship_tracking/domain/entities/ship_position.dart';

/// Raw Data Transfer Object for an item from `GET /ship-groups/last-positions`.
class ShipPositionDto {
  const ShipPositionDto({
    this.shipId,
    this.vesselName,
    this.imo,
    this.mmsi,
    this.speed,
    this.updatedAt,
    this.latitude,
    this.longitude,
  });

  factory ShipPositionDto.fromJson(Map<String, dynamic> json) {
    return ShipPositionDto(
      shipId: _asString(json['shipId']),
      vesselName: _asString(json['vesselName']),
      imo: _asString(json['imo']),
      mmsi: _asString(json['mmsi']),
      speed: _asDouble(json['speed']),
      updatedAt: _asString(json['updatedAt']),
      latitude: _asDouble(json['latitude']),
      longitude: _asDouble(json['longitude']),
    );
  }

  final String? shipId;
  final String? vesselName;
  final String? imo;
  final String? mmsi;
  final double? speed;
  final String? updatedAt;
  final double? latitude;
  final double? longitude;

  /// Maps this raw DTO into a pure [ShipPosition] domain entity.
  ShipPosition toEntity() {
    final normalizedShipId = cleanDtoString(shipId) ?? '';
    final normalizedImo = cleanDtoString(imo);
    final normalizedMmsi = cleanDtoString(mmsi);

    return ShipPosition(
      shipId: normalizedShipId,
      vesselName: cleanDtoString(vesselName) ?? 'Kapal Tanpa Nama',
      identifier: resolveShipIdentifier(
        imo: normalizedImo,
        mmsi: normalizedMmsi,
        shipId: normalizedShipId,
      ),
      imo: normalizedImo,
      mmsi: normalizedMmsi,
      latitude: latitude,
      longitude: longitude,
      speed: speed ?? 0.0,
      updatedAt: parseDtoDateTime(updatedAt),
    );
  }

  static String? _asString(Object? value) => value?.toString();

  static double? _asDouble(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim());
    return null;
  }
}
