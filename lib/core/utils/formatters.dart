import 'package:intl/intl.dart';

/// Formatting helpers for maritime coordinates, speed, course, and timestamps.
abstract final class Formatters {
  static const List<String> _compassPoints = <String>[
    'N',
    'NE',
    'E',
    'SE',
    'S',
    'SW',
    'W',
    'NW',
  ];

  /// Formats a latitude or longitude value in degrees with hemisphere suffix.
  static String formatCoordinate(
    double? value, {
    required bool isLatitude,
    int decimals = 4,
  }) {
    if (value == null || value.isNaN || value.isInfinite) {
      return '-';
    }
    final hemisphere = isLatitude
        ? (value >= 0 ? 'N' : 'S')
        : (value >= 0 ? 'E' : 'W');
    return '${value.abs().toStringAsFixed(decimals)}° $hemisphere';
  }

  /// Formats a latitude/longitude pair into a single readable string.
  static String formatCoordinates(
    double? latitude,
    double? longitude, {
    int decimals = 4,
  }) {
    if (latitude == null || longitude == null) {
      return '-';
    }
    final lat = formatCoordinate(
      latitude,
      isLatitude: true,
      decimals: decimals,
    );
    final lon = formatCoordinate(
      longitude,
      isLatitude: false,
      decimals: decimals,
    );
    if (lat == '-' || lon == '-') return '-';
    return '$lat, $lon';
  }

  /// Formats vessel speed in knots (e.g. `12.5 kn`).
  static String formatSpeed(double? speedKnots) {
    if (speedKnots == null || speedKnots.isNaN || speedKnots.isInfinite) {
      return '-';
    }
    return '${speedKnots.toStringAsFixed(1)} kn';
  }

  /// Formats vessel course/heading in degrees with 8-point compass direction.
  static String formatCourse(double? degrees) {
    if (degrees == null || degrees.isNaN || degrees.isInfinite) {
      return '-';
    }
    final normalized = ((degrees % 360) + 360) % 360;
    final index = ((normalized + 22.5) / 45).floor() % 8;
    final direction = _compassPoints[index];
    return '${normalized.round()}° ($direction)';
  }

  /// Formats a timestamp as a concise relative string, falling back to date.
  static String formatRelativeTime(DateTime? dateTime, {DateTime? now}) {
    if (dateTime == null) return '-';
    final reference = (now ?? DateTime.now()).toLocal();
    final target = dateTime.toLocal();
    final diff = reference.difference(target);

    if (diff.isNegative || diff.inSeconds < 60) {
      return 'Baru saja';
    }
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes} menit lalu';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours} jam lalu';
    }
    if (diff.inDays < 7) {
      return '${diff.inDays} hari lalu';
    }
    return formatDateTime(target);
  }

  /// Formats a timestamp into local date and time (`dd MMM yyyy, HH:mm`).
  static String formatDateTime(DateTime? dateTime) {
    if (dateTime == null) return '-';
    return DateFormat('dd MMM yyyy, HH:mm').format(dateTime.toLocal());
  }

  /// Formats a vessel identifier label (`IMO`, `MMSI`, or `ID`).
  static String formatShipIdentifierLabel({
    String? imo,
    String? mmsi,
    required String identifier,
    String separator = ' ',
  }) {
    if (imo != null) return 'IMO$separator$imo';
    if (mmsi != null) return 'MMSI$separator$mmsi';
    return 'ID$separator$identifier';
  }

  /// Formats vessel movement status label in Indonesian.
  static String formatMovementStatus(bool isMoving) =>
      isMoving ? 'Berlayar' : 'Berlabuh';
}
