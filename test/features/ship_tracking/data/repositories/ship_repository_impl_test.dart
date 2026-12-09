import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ship_tracking/core/config/app_config.dart';
import 'package:ship_tracking/core/errors/app_exception.dart';
import 'package:ship_tracking/features/ship_tracking/data/data_sources/ship_remote_data_source.dart';
import 'package:ship_tracking/features/ship_tracking/data/dtos/ship_detail_dto.dart';
import 'package:ship_tracking/features/ship_tracking/data/dtos/ship_position_dto.dart';
import 'package:ship_tracking/features/ship_tracking/data/repositories/ship_mapper.dart';
import 'package:ship_tracking/features/ship_tracking/data/repositories/ship_repository_impl.dart';

void main() {
  const config = AppConfig(
    baseUrl: 'https://tracking.owa.my.id/',
    groupKey: 'test-key',
  );

  group('ShipMapper (ACL)', () {
    const mapper = ShipMapper(config);

    test(
      'normalizes identifier priority (imo > mmsi > shipId) and cleans strings',
      () {
        final fromImo = mapper.toShipPosition(
          const ShipPositionDto(
            shipId: '10',
            vesselName: '  MV WETAR STRAIT ',
            imo: '1084326',
            mmsi: null,
            latitude: -6,
            longitude: 111,
            speed: 6.4,
            updatedAt: '2026-12-09T11:57:36.208914Z',
          ),
        );
        expect(fromImo.identifier, '1084326');
        expect(fromImo.vesselName, 'MV WETAR STRAIT');
        expect(fromImo.isMoving, isTrue);

        final fromMmsi = mapper.toShipPosition(
          const ShipPositionDto(
            shipId: '11',
            vesselName: '-',
            imo: '   ',
            mmsi: '525000111',
            latitude: null,
            longitude: null,
            speed: null,
          ),
        );
        expect(fromMmsi.identifier, '525000111');
        expect(fromMmsi.vesselName, 'Kapal Tanpa Nama');
        expect(fromMmsi.imo, isNull);
        expect(fromMmsi.isMoving, isFalse);

        final fromShipId = mapper.toShipPosition(
          const ShipPositionDto(
            shipId: '22',
            vesselName: 'null',
            imo: 'null',
            mmsi: '-',
          ),
        );
        expect(fromShipId.identifier, '22');
        expect(fromShipId.vesselName, 'Kapal Tanpa Nama');
      },
    );

    test('resolves relative photoUrl against baseUrl and maps nested detail fields', () {
      final raw = File('test/fixtures/get_ship_detail.json').readAsStringSync();
      final data =
          (jsonDecode(raw) as Map<String, dynamic>)['data']
              as Map<String, dynamic>;
      final dto = ShipDetailDto.fromJson(data);

      final entity = mapper.toShipDetail(dto);

      expect(entity.shipId, '10');
      expect(entity.identifier, '1084326');
      expect(entity.vesselName, 'MV WETAR STRAIT');
      expect(entity.shipCode, 'WS');
      expect(entity.captainName, 'EKO');
      expect(
        entity.photoUrl,
        'https://tracking.owa.my.id/uploads/ship-photos/10_d585d37e614549f1988f6e1509d79df0.jpg',
      );
      expect(entity.course, 211.4);
      expect(entity.reported, '1 min ago');
      expect(entity.source, 'vesselfinder');
    });
  });

  group('ShipRepositoryImpl', () {
    test(
      'caches ship detail and bypasses cache when forceRefresh is true',
      () async {
        final listFixture = File('test/fixtures/get_last_ship_positions.json')
            .readAsStringSync();
        final detailFixture = File('test/fixtures/get_ship_detail.json')
            .readAsStringSync();

        var detailCalls = 0;
        final client = MockClient((request) async {
          if (request.url.path.endsWith('/last-positions')) {
            return http.Response(listFixture, 200);
          }
          detailCalls++;
          return http.Response(detailFixture, 200);
        });

        final repo = ShipRepositoryImpl(
          remoteDataSource: ShipRemoteDataSource(
            client: client,
            config: config,
          ),
          mapper: const ShipMapper(config),
        );

        final positions = await repo.getShipPositions();
        expect(positions, hasLength(4));

        final first = await repo.getShipDetail('1084326');
        final second = await repo.getShipDetail(' 1084326 ');
        expect(detailCalls, 1);
        expect(second, first);

        final refreshed = await repo.getShipDetail(
          '1084326',
          forceRefresh: true,
        );
        expect(detailCalls, 2);
        expect(refreshed.vesselName, 'MV WETAR STRAIT');
      },
    );

    test('does not cache failed getShipDetail responses', () async {
      final detailFixture = File('test/fixtures/get_ship_detail.json')
          .readAsStringSync();

      var detailCalls = 0;
      final client = MockClient((_) async {
        detailCalls++;
        if (detailCalls == 1) {
          return http.Response('Server Error', 500);
        }
        return http.Response(detailFixture, 200);
      });

      final repo = ShipRepositoryImpl(
        remoteDataSource: ShipRemoteDataSource(client: client, config: config),
        mapper: const ShipMapper(config),
      );

      await expectLater(
        repo.getShipDetail('1084326'),
        throwsA(isA<ServerException>()),
      );
      final recovered = await repo.getShipDetail('1084326');
      expect(detailCalls, 2);
      expect(recovered.vesselName, 'MV WETAR STRAIT');
    });
  });
}
