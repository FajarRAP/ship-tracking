import 'package:equatable/equatable.dart';

import 'ship_position.dart';

/// Immutable domain entity representing detailed vessel and navigation info.
class ShipDetail extends Equatable {
  const ShipDetail({
    required this.shipId,
    required this.vesselName,
    required this.identifier,
    this.imo,
    this.mmsi,
    this.shipCode,
    this.captainName,
    this.isActive,
    this.photoUrl,
    this.callsign,
    this.vesselType,
    this.flag,
    this.status,
    this.destination,
    this.source,
    this.latitude,
    this.longitude,
    required this.speed,
    this.course,
    this.reported,
    this.reportedAt,
    this.fetchedAt,
  });

  /// Creates an optimistic [ShipDetail] preview from a [ShipPosition].
  factory ShipDetail.fromPosition(ShipPosition position) {
    return ShipDetail(
      shipId: position.shipId,
      vesselName: position.vesselName,
      identifier: position.identifier,
      imo: position.imo,
      mmsi: position.mmsi,
      latitude: position.latitude,
      longitude: position.longitude,
      speed: position.speed,
      fetchedAt: position.updatedAt,
    );
  }

  final String shipId;
  final String vesselName;
  final String identifier;
  final String? imo;
  final String? mmsi;
  final String? shipCode;
  final String? captainName;
  final bool? isActive;
  final String? photoUrl;
  final String? callsign;
  final String? vesselType;
  final String? flag;
  final String? status;
  final String? destination;
  final String? source;
  final double? latitude;
  final double? longitude;
  final double speed;
  final double? course;
  final String? reported;
  final String? reportedAt;
  final DateTime? fetchedAt;

  /// Returns `true` when both [latitude] and [longitude] are present and finite.
  bool get hasValidCoordinates =>
      latitude != null &&
      longitude != null &&
      latitude!.isFinite &&
      longitude!.isFinite;

  /// Returns `true` when the vessel has positive speed.
  bool get isMoving => speed > 0;

  /// Returns a copy of this [ShipDetail] with updated position metrics.
  ShipDetail copyWithPosition({
    double? latitude,
    double? longitude,
    double? speed,
  }) {
    return ShipDetail(
      shipId: shipId,
      vesselName: vesselName,
      identifier: identifier,
      imo: imo,
      mmsi: mmsi,
      shipCode: shipCode,
      captainName: captainName,
      isActive: isActive,
      photoUrl: photoUrl,
      callsign: callsign,
      vesselType: vesselType,
      flag: flag,
      status: status,
      destination: destination,
      source: source,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      speed: speed ?? this.speed,
      course: course,
      reported: reported,
      reportedAt: reportedAt,
      fetchedAt: fetchedAt,
    );
  }

  @override
  List<Object?> get props => [
    shipId,
    vesselName,
    identifier,
    imo,
    mmsi,
    shipCode,
    captainName,
    isActive,
    photoUrl,
    callsign,
    vesselType,
    flag,
    status,
    destination,
    source,
    latitude,
    longitude,
    speed,
    course,
    reported,
    reportedAt,
    fetchedAt,
  ];
}
