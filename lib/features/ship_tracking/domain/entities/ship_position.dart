import 'package:equatable/equatable.dart';

/// Immutable domain entity representing a ship's latest tracked position.
class ShipPosition extends Equatable {
  const ShipPosition({
    required this.shipId,
    required this.vesselName,
    required this.identifier,
    this.imo,
    this.mmsi,
    this.latitude,
    this.longitude,
    required this.speed,
    this.updatedAt,
  });

  final String shipId;
  final String vesselName;

  /// Canonical vessel identifier used for detail lookup (`imo`, fallback `mmsi`,
  /// or `shipId`).
  final String identifier;
  final String? imo;
  final String? mmsi;
  final double? latitude;
  final double? longitude;
  final double speed;
  final DateTime? updatedAt;

  /// Returns `true` when both [latitude] and [longitude] are present and finite.
  bool get hasValidCoordinates =>
      latitude != null &&
      longitude != null &&
      latitude!.isFinite &&
      longitude!.isFinite;

  /// Returns `true` when the vessel has positive speed.
  bool get isMoving => speed > 0;

  @override
  List<Object?> get props => [
    shipId,
    vesselName,
    identifier,
    imo,
    mmsi,
    latitude,
    longitude,
    speed,
    updatedAt,
  ];
}
