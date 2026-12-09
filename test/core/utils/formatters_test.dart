import 'package:flutter_test/flutter_test.dart';
import 'package:ship_tracking/core/utils/formatters.dart';

void main() {
  group('Formatters.formatCoordinate', () {
    test('formats positive and negative latitude with N/S hemisphere', () {
      expect(
        Formatters.formatCoordinate(2.12345, isLatitude: true),
        '2.1235° N',
      );
      expect(Formatters.formatCoordinate(-6.5, isLatitude: true), '6.5000° S');
      expect(
        Formatters.formatCoordinate(0, isLatitude: true, decimals: 2),
        '0.00° N',
      );
    });

    test('formats positive and negative longitude with E/W hemisphere', () {
      expect(
        Formatters.formatCoordinate(112.9876, isLatitude: false),
        '112.9876° E',
      );
      expect(
        Formatters.formatCoordinate(-74.006, isLatitude: false, decimals: 2),
        '74.01° W',
      );
    });

    test('returns dash for null, NaN, or infinite values', () {
      expect(Formatters.formatCoordinate(null, isLatitude: true), '-');
      expect(Formatters.formatCoordinate(double.nan, isLatitude: true), '-');
      expect(
        Formatters.formatCoordinate(double.infinity, isLatitude: false),
        '-',
      );
    });
  });

  group('Formatters.formatCoordinates', () {
    test('formats valid lat/lon pair and handles null/invalid values', () {
      expect(
        Formatters.formatCoordinates(-6.0, 111.0, decimals: 2),
        '6.00° S, 111.00° E',
      );
      expect(Formatters.formatCoordinates(null, 111.0), '-');
      expect(Formatters.formatCoordinates(-6.0, null), '-');
      expect(Formatters.formatCoordinates(double.nan, 111.0), '-');
    });
  });

  group('Formatters.formatSpeed', () {
    test('formats speed in knots and handles invalid numbers', () {
      expect(Formatters.formatSpeed(6.44), '6.4 kn');
      expect(Formatters.formatSpeed(0), '0.0 kn');
      expect(Formatters.formatSpeed(null), '-');
      expect(Formatters.formatSpeed(double.nan), '-');
      expect(Formatters.formatSpeed(double.negativeInfinity), '-');
    });
  });

  group('Formatters.formatCourse', () {
    test('formats degrees with 8-point compass direction and normalizes', () {
      expect(Formatters.formatCourse(0), '0° (N)');
      expect(Formatters.formatCourse(45), '45° (NE)');
      expect(Formatters.formatCourse(211.4), '211° (SW)');
      expect(Formatters.formatCourse(359), '359° (N)');
      expect(Formatters.formatCourse(-90), '270° (W)');
      expect(Formatters.formatCourse(null), '-');
      expect(Formatters.formatCourse(double.nan), '-');
    });
  });

  group('Formatters.formatRelativeTime & formatDateTime', () {
    test('formats relative time across thresholds', () {
      final now = DateTime(2026, 12, 9, 12, 0, 0);

      expect(Formatters.formatRelativeTime(null, now: now), '-');
      expect(
        Formatters.formatRelativeTime(
          now.add(const Duration(seconds: 10)),
          now: now,
        ),
        'Baru saja',
      );
      expect(
        Formatters.formatRelativeTime(
          now.subtract(const Duration(seconds: 45)),
          now: now,
        ),
        'Baru saja',
      );
      expect(
        Formatters.formatRelativeTime(
          now.subtract(const Duration(minutes: 15)),
          now: now,
        ),
        '15 menit lalu',
      );
      expect(
        Formatters.formatRelativeTime(
          now.subtract(const Duration(hours: 3)),
          now: now,
        ),
        '3 jam lalu',
      );
      expect(
        Formatters.formatRelativeTime(
          now.subtract(const Duration(days: 2)),
          now: now,
        ),
        '2 hari lalu',
      );

      final older = now.subtract(const Duration(days: 10));
      expect(
        Formatters.formatRelativeTime(older, now: now),
        Formatters.formatDateTime(older),
      );
    });

    test(
      'formatDateTime returns dash for null and formatted string otherwise',
      () {
        expect(Formatters.formatDateTime(null), '-');
        expect(
          Formatters.formatDateTime(DateTime(2026, 12, 9, 14, 5)),
          '09 Dec 2026, 14:05',
        );
      },
    );
  });
}
