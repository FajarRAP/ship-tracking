import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'package:ship_tracking/core/config/app_config.dart';
import 'package:ship_tracking/core/errors/app_exception.dart';
import 'package:ship_tracking/features/ship_tracking/data/dtos/ship_detail_dto.dart';
import 'package:ship_tracking/features/ship_tracking/data/dtos/ship_position_dto.dart';

/// Remote data source communicating with the Ship Tracking HTTP API.
class ShipRemoteDataSource {
  ShipRemoteDataSource({required this._client, required this._config});

  static const Duration listTimeout = Duration(seconds: 15);
  static const Duration detailTimeout = Duration(seconds: 45);

  final http.Client _client;
  final AppConfig _config;

  /// Fetches the latest ship positions from `GET /ship-groups/last-positions`.
  Future<List<ShipPositionDto>> fetchShipPositions() async {
    final data = await _getEnvelopeData(
      path: '/ship-groups/last-positions',
      timeout: listTimeout,
    );

    final items = data['items'];
    if (items is! List) {
      throw const ParsingException(
        'Field "items" tidak ditemukan atau tidak valid.',
      );
    }

    return items
        .whereType<Map<String, dynamic>>()
        .map(ShipPositionDto.fromJson)
        .toList(growable: false);
  }

  /// Fetches detailed ship info from `GET /ship-groups/last-positions/{id}`.
  Future<ShipDetailDto> fetchShipDetail(String identifier) async {
    final trimmedId = identifier.trim();
    if (trimmedId.isEmpty) {
      throw const ParsingException('Identifier kapal tidak boleh kosong.');
    }

    final encodedId = Uri.encodeComponent(trimmedId);
    final data = await _getEnvelopeData(
      path: '/ship-groups/last-positions/$encodedId',
      timeout: detailTimeout,
    );

    return ShipDetailDto.fromJson(data);
  }

  Future<Map<String, dynamic>> _getEnvelopeData({
    required String path,
    required Duration timeout,
  }) async {
    if (!_config.isConfigured) {
      throw const ConfigException();
    }

    final uri = Uri.parse('${_config.normalizedBaseUrl}$path');
    final http.Response response;
    try {
      response = await _client
          .get(
            uri,
            headers: <String, String>{
              'Accept': '*/*',
              'X-Group-Key': _config.groupKey,
            },
          )
          .timeout(timeout);
    } on TimeoutException catch (e) {
      throw RequestTimeoutException(
        'Permintaan ke server melebihi batas waktu (${timeout.inSeconds} detik).',
        e,
      );
    } on SocketException catch (e) {
      throw NetworkException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
        e,
      );
    } on http.ClientException catch (e) {
      throw NetworkException('Gagal melakukan koneksi ke server.', e);
    }

    _ensureSuccessStatus(response);

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException catch (e) {
      throw ParsingException('Respons server bukan JSON yang valid.', e);
    }

    if (decoded is! Map<String, dynamic>) {
      throw const ParsingException('Struktur respons JSON tidak sesuai.');
    }

    final status = decoded['status'];
    if (status == false) {
      final serverMessage = decoded['message']?.toString();
      throw ServerException(
        (serverMessage != null && serverMessage.trim().isNotEmpty)
            ? serverMessage
            : 'Permintaan ditolak oleh server.',
        response.statusCode,
      );
    }

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw const ParsingException(
        'Field "data" tidak ditemukan atau tidak valid.',
      );
    }

    return data;
  }

  void _ensureSuccessStatus(http.Response response) {
    final code = response.statusCode;
    if (code >= 200 && code < 300) return;

    if (code == 401 || code == 403) {
      throw const UnauthorizedException();
    }
    if (code == 404) {
      throw const NotFoundException();
    }
    throw ServerException('Server mengembalikan status error ($code).', code);
  }
}
