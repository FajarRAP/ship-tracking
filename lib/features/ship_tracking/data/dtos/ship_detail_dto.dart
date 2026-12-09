import 'package:ship_tracking/core/config/app_config.dart';
import 'package:ship_tracking/features/ship_tracking/data/dtos/dto_mapping_helpers.dart';
import 'package:ship_tracking/features/ship_tracking/domain/entities/ship_detail.dart';

/// Raw Data Transfer Object for `data` from `GET /ship-groups/last-positions/{id}`.
class ShipDetailDto {
  const ShipDetailDto({
    this.imo,
    this.mmsi,
    this.shipId,
    this.vesselName,
    this.namaKapal,
    this.kodeKapal,
    this.captainName,
    this.isActive,
    this.photoUrl,
    this.source,
    this.callsign,
    this.flag,
    this.vesselType,
    this.status,
    this.destination,
    this.fetchedAt,
    this.updatedAt,
    this.ship,
    this.position,
  });

  factory ShipDetailDto.fromJson(Map<String, dynamic> json) {
    final shipMap = json['ship'];
    final positionMap = json['position'];

    return ShipDetailDto(
      imo: _asString(json['imo']),
      mmsi: _asString(json['mmsi']),
      shipId: _asString(json['ship_id']),
      vesselName: _asString(json['vessel_name']),
      namaKapal: _asString(json['nama_kapal']),
      kodeKapal: _asString(json['kode_kapal']),
      captainName: _asString(json['captain_name']),
      isActive: _asBool(json['is_active']),
      photoUrl: _asString(json['photo_url']),
      source: _asString(json['source']),
      callsign: _asString(json['callsign']),
      flag: _asString(json['flag']),
      vesselType: _asString(json['vessel_type']),
      status: _asString(json['status']),
      destination: _asString(json['destination']),
      fetchedAt: _asString(json['fetched_at']),
      updatedAt: _asString(json['updated_at']),
      ship: shipMap is Map<String, dynamic>
          ? ShipNestedInfoDto.fromJson(shipMap)
          : null,
      position: positionMap is Map<String, dynamic>
          ? ShipNestedPositionDto.fromJson(positionMap)
          : null,
    );
  }

  final String? imo;
  final String? mmsi;
  final String? shipId;
  final String? vesselName;
  final String? namaKapal;
  final String? kodeKapal;
  final String? captainName;
  final bool? isActive;
  final String? photoUrl;
  final String? source;
  final String? callsign;
  final String? flag;
  final String? vesselType;
  final String? status;
  final String? destination;
  final String? fetchedAt;
  final String? updatedAt;
  final ShipNestedInfoDto? ship;
  final ShipNestedPositionDto? position;

  /// Maps this raw DTO into a pure [ShipDetail] domain entity.
  ShipDetail toEntity(AppConfig config) {
    final normalizedShipId =
        cleanDtoString(shipId) ?? cleanDtoString(ship?.shipId) ?? '';
    final normalizedImo = cleanDtoString(imo) ?? cleanDtoString(ship?.imo);
    final normalizedMmsi = cleanDtoString(mmsi);
    final resolvedVesselName =
        cleanDtoString(vesselName) ??
        cleanDtoString(namaKapal) ??
        cleanDtoString(ship?.namaKapal) ??
        'Kapal Tanpa Nama';

    final rawPhotoUrl =
        cleanDtoString(photoUrl) ?? cleanDtoString(ship?.photoUrl);

    return ShipDetail(
      shipId: normalizedShipId,
      vesselName: resolvedVesselName,
      identifier: resolveShipIdentifier(
        imo: normalizedImo,
        mmsi: normalizedMmsi,
        shipId: normalizedShipId,
      ),
      imo: normalizedImo,
      mmsi: normalizedMmsi,
      shipCode: cleanDtoString(kodeKapal) ?? cleanDtoString(ship?.kodeKapal),
      captainName:
          cleanDtoString(captainName) ?? cleanDtoString(ship?.captainName),
      isActive: isActive ?? ship?.isActive,
      photoUrl: config.resolveUrl(rawPhotoUrl),
      callsign: cleanDtoString(callsign),
      vesselType: cleanDtoString(vesselType),
      flag: cleanDtoString(flag),
      status: cleanDtoString(status),
      destination: cleanDtoString(destination),
      source: cleanDtoString(source),
      latitude: position?.latitude,
      longitude: position?.longitude,
      speed: position?.speed ?? 0.0,
      course: position?.course,
      reported: cleanDtoString(position?.reported),
      reportedAt: cleanDtoString(position?.reportedAt),
      fetchedAt:
          parseDtoDateTime(fetchedAt) ??
          parseDtoDateTime(updatedAt) ??
          parseDtoDateTime(ship?.updatedAt),
    );
  }
}

/// Nested `ship` object inside [ShipDetailDto].
class ShipNestedInfoDto {
  const ShipNestedInfoDto({
    this.shipId,
    this.namaKapal,
    this.kodeKapal,
    this.imo,
    this.captainName,
    this.isActive,
    this.photoUrl,
    this.updatedAt,
  });

  factory ShipNestedInfoDto.fromJson(Map<String, dynamic> json) {
    return ShipNestedInfoDto(
      shipId: _asString(json['ship_id']),
      namaKapal: _asString(json['nama_kapal']),
      kodeKapal: _asString(json['kode_kapal']),
      imo: _asString(json['imo']),
      captainName: _asString(json['captain_name']),
      isActive: _asBool(json['is_active']),
      photoUrl: _asString(json['photo_url']),
      updatedAt: _asString(json['updated_at']),
    );
  }

  final String? shipId;
  final String? namaKapal;
  final String? kodeKapal;
  final String? imo;
  final String? captainName;
  final bool? isActive;
  final String? photoUrl;
  final String? updatedAt;
}

/// Nested `position` object inside [ShipDetailDto].
class ShipNestedPositionDto {
  const ShipNestedPositionDto({
    this.latitude,
    this.longitude,
    this.course,
    this.speed,
    this.reported,
    this.reportedAt,
  });

  factory ShipNestedPositionDto.fromJson(Map<String, dynamic> json) {
    return ShipNestedPositionDto(
      latitude: _asDouble(json['latitude']),
      longitude: _asDouble(json['longitude']),
      course: _asDouble(json['course']),
      speed: _asDouble(json['speed']),
      reported: _asString(json['reported']),
      reportedAt: _asString(json['reported_at']),
    );
  }

  final double? latitude;
  final double? longitude;
  final double? course;
  final double? speed;
  final String? reported;
  final String? reportedAt;
}

String? _asString(Object? value) => value?.toString();

bool? _asBool(Object? value) {
  if (value is bool) return value;
  if (value is String) {
    if (value.toLowerCase() == 'true') return true;
    if (value.toLowerCase() == 'false') return false;
  }
  return null;
}

double? _asDouble(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}
