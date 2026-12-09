import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ship_tracking/core/config/app_config.dart';
import 'package:ship_tracking/core/errors/app_exception.dart';
import 'package:ship_tracking/features/ship_tracking/data/data_sources/ship_remote_data_source.dart';

void main() {
  const validConfig = AppConfig(
    baseUrl: 'https://tracking.owa.my.id/',
    groupKey: 'test-group-key',
  );

  group('ShipRemoteDataSource.fetchShipPositions', () {
    test('sends X-Group-Key header and parses ship position list', () async {
      final fixture = File('test/fixtures/get_last_ship_positions.json')
          .readAsStringSync();

      late Uri capturedUri;
      late Map<String, String> capturedHeaders;

      final client = MockClient((request) async {
        capturedUri = request.url;
        capturedHeaders = request.headers;
        return http.Response(fixture, 200);
      });

      final dataSource = ShipRemoteDataSource(
        client: client,
        config: validConfig,
      );

      final result = await dataSource.fetchShipPositions();

      expect(
        capturedUri.toString(),
        'https://tracking.owa.my.id/ship-groups/last-positions',
      );
      expect(capturedHeaders['X-Group-Key'], 'test-group-key');
      expect(capturedHeaders['Accept'], '*/*');
      expect(result, hasLength(4));
      expect(result.first.vesselName, 'MV WETAR STRAIT');
    });

    test('throws ConfigException when groupKey is empty', () async {
      final client = MockClient((_) async => http.Response('{}', 200));
      final dataSource = ShipRemoteDataSource(
        client: client,
        config: const AppConfig(
          baseUrl: 'https://tracking.owa.my.id',
          groupKey: '',
        ),
      );

      expect(dataSource.fetchShipPositions(), throwsA(isA<ConfigException>()));
    });

    test('maps HTTP 401/403 to UnauthorizedException', () async {
      final client = MockClient(
        (_) async => http.Response('Unauthorized', 401),
      );
      final dataSource = ShipRemoteDataSource(
        client: client,
        config: validConfig,
      );

      expect(
        dataSource.fetchShipPositions(),
        throwsA(isA<UnauthorizedException>()),
      );
    });

    test('maps HTTP 404 to NotFoundException', () async {
      final client = MockClient((_) async => http.Response('Not found', 404));
      final dataSource = ShipRemoteDataSource(
        client: client,
        config: validConfig,
      );

      expect(
        dataSource.fetchShipDetail('9999999'),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('maps HTTP 500 to ServerException with statusCode', () async {
      final client = MockClient((_) async => http.Response('Error', 500));
      final dataSource = ShipRemoteDataSource(
        client: client,
        config: validConfig,
      );

      expect(
        dataSource.fetchShipPositions(),
        throwsA(
          isA<ServerException>().having((e) => e.statusCode, 'statusCode', 500),
        ),
      );
    });

    test('maps status:false JSON envelope to ServerException', () async {
      final client = MockClient(
        (_) async => http.Response(
          '{"status": false, "message": "Group key invalid"}',
          200,
        ),
      );
      final dataSource = ShipRemoteDataSource(
        client: client,
        config: validConfig,
      );

      expect(
        dataSource.fetchShipPositions(),
        throwsA(
          isA<ServerException>().having(
            (e) => e.message,
            'message',
            'Group key invalid',
          ),
        ),
      );
    });

    test('maps invalid JSON or missing items to ParsingException', () async {
      final invalidJsonClient = MockClient(
        (_) async => http.Response('not-json', 200),
      );
      final invalidJsonDs = ShipRemoteDataSource(
        client: invalidJsonClient,
        config: validConfig,
      );
      expect(
        invalidJsonDs.fetchShipPositions(),
        throwsA(isA<ParsingException>()),
      );

      final missingItemsClient = MockClient(
        (_) async => http.Response('{"status": true, "data": {}}', 200),
      );
      final missingItemsDs = ShipRemoteDataSource(
        client: missingItemsClient,
        config: validConfig,
      );
      expect(
        missingItemsDs.fetchShipPositions(),
        throwsA(isA<ParsingException>()),
      );
    });

    test(
      'maps SocketException and TimeoutException to domain exceptions',
      () async {
        final networkClient = MockClient(
          (_) async => throw const SocketException('No internet'),
        );
        final networkDs = ShipRemoteDataSource(
          client: networkClient,
          config: validConfig,
        );
        expect(
          networkDs.fetchShipPositions(),
          throwsA(isA<NetworkException>()),
        );

        final timeoutClient = MockClient(
          (_) async => throw TimeoutException('Timed out'),
        );
        final timeoutDs = ShipRemoteDataSource(
          client: timeoutClient,
          config: validConfig,
        );
        expect(
          timeoutDs.fetchShipPositions(),
          throwsA(isA<RequestTimeoutException>()),
        );
      },
    );
  });

  group('ShipRemoteDataSource.fetchShipDetail', () {
    test('encodes identifier and parses detail fixture', () async {
      final fixture = File('test/fixtures/get_ship_detail.json')
          .readAsStringSync();

      late Uri capturedUri;
      final client = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(fixture, 200);
      });

      final dataSource = ShipRemoteDataSource(
        client: client,
        config: validConfig,
      );

      final detail = await dataSource.fetchShipDetail(' 1084326 ');

      expect(
        capturedUri.toString(),
        'https://tracking.owa.my.id/ship-groups/last-positions/1084326',
      );
      expect(detail.vesselName, 'MV WETAR STRAIT');
      expect(detail.position?.course, 211.4);
    });

    test('throws ParsingException when identifier is blank', () async {
      final client = MockClient((_) async => http.Response('{}', 200));
      final dataSource = ShipRemoteDataSource(
        client: client,
        config: validConfig,
      );

      expect(
        dataSource.fetchShipDetail('   '),
        throwsA(isA<ParsingException>()),
      );
    });

    test(
      'maps HTTP 403, ClientException, and non-Map data to domain exceptions',
      () async {
        final forbiddenDs = ShipRemoteDataSource(
          client: MockClient((_) async => http.Response('Forbidden', 403)),
          config: validConfig,
        );
        expect(
          forbiddenDs.fetchShipDetail('1084326'),
          throwsA(isA<UnauthorizedException>()),
        );

        final clientErrDs = ShipRemoteDataSource(
          client: MockClient((_) async => throw http.ClientException('Reset')),
          config: validConfig,
        );
        expect(
          clientErrDs.fetchShipPositions(),
          throwsA(isA<NetworkException>()),
        );

        final nullDataDs = ShipRemoteDataSource(
          client: MockClient(
            (_) async => http.Response('{"status":true,"data":null}', 200),
          ),
          config: validConfig,
        );
        expect(
          nullDataDs.fetchShipPositions(),
          throwsA(isA<ParsingException>()),
        );

        final listDataDs = ShipRemoteDataSource(
          client: MockClient(
            (_) async => http.Response('{"status":true,"data":[]}', 200),
          ),
          config: validConfig,
        );
        expect(
          listDataDs.fetchShipDetail('1084326'),
          throwsA(isA<ParsingException>()),
        );
      },
    );
  });
}
