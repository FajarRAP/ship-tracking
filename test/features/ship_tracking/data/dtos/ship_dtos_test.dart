import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ship_tracking/features/ship_tracking/data/dtos/ship_detail_dto.dart';
import 'package:ship_tracking/features/ship_tracking/data/dtos/ship_position_dto.dart';

void main() {
  group('ShipPositionDto', () {
    test('parses live-like fixture with int and double coordinates', () {
      final raw = File('test/fixtures/get_last_ship_positions.json')
          .readAsStringSync();
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final items = (json['data'] as Map<String, dynamic>)['items'] as List;

      final dtos = items
          .cast<Map<String, dynamic>>()
          .map(ShipPositionDto.fromJson)
          .toList();

      expect(dtos, hasLength(4));
      expect(dtos.first.shipId, '10');
      expect(dtos.first.vesselName, 'MV WETAR STRAIT');
      expect(dtos.first.imo, '1084326');
      expect(dtos.first.mmsi, isNull);
      expect(dtos.first.speed, 6.4);
      expect(dtos.first.latitude, -6.0);
      expect(dtos.first.longitude, 111.0);

      expect(dtos.last.shipId, '21');
      expect(dtos.last.imo, '525012101');
      expect(dtos.last.speed, 0.0);
    });

    test('parses numeric strings and handles null fields gracefully', () {
      final dto = ShipPositionDto.fromJson(<String, dynamic>{
        'shipId': 99,
        'vesselName': null,
        'imo': 1234567,
        'speed': ' 12.5 ',
        'latitude': '-7.25',
        'longitude': 112,
      });

      expect(dto.shipId, '99');
      expect(dto.vesselName, isNull);
      expect(dto.imo, '1234567');
      expect(dto.speed, 12.5);
      expect(dto.latitude, -7.25);
      expect(dto.longitude, 112.0);
    });
  });

  group('ShipDetailDto', () {
    test('parses live-like nested detail fixture', () {
      final raw =
          File('test/fixtures/get_ship_detail.json').readAsStringSync();
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final data = json['data'] as Map<String, dynamic>;

      final dto = ShipDetailDto.fromJson(data);

      expect(dto.imo, '1084326');
      expect(dto.shipId, '10');
      expect(dto.vesselName, 'MV WETAR STRAIT');
      expect(dto.kodeKapal, 'WS');
      expect(dto.captainName, 'EKO');
      expect(dto.isActive, isTrue);
      expect(
        dto.photoUrl,
        '/uploads/ship-photos/10_d585d37e614549f1988f6e1509d79df0.jpg',
      );
      expect(dto.mmsi, isNull);
      expect(dto.ship?.namaKapal, 'MV WETAR STRAIT');
      expect(dto.ship?.shipId, '10');
      expect(dto.position?.latitude, -6.0);
      expect(dto.position?.longitude, 111.0);
      expect(dto.position?.course, 211.4);
      expect(dto.position?.speed, 6.4);
      expect(dto.position?.reported, '1 min ago');
      expect(dto.position?.reportedAt, 'Dec 5, 2026 01:25 UTC');
    });

    test('handles string booleans and missing nested objects', () {
      final dto = ShipDetailDto.fromJson(<String, dynamic>{
        'imo': '525012101',
        'is_active': 'false',
        'ship': 'invalid',
        'position': null,
      });

      expect(dto.imo, '525012101');
      expect(dto.isActive, isFalse);
      expect(dto.ship, isNull);
      expect(dto.position, isNull);
    });
  });
}
