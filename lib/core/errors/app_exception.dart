/// Base sealed exception for all structured application errors.
sealed class AppException implements Exception {
  const AppException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => '$runtimeType: $message';
}

/// Thrown when a network connection fails or cannot reach the server.
final class NetworkException extends AppException {
  const NetworkException([
    super.message =
        'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
    Object? cause,
  ]) : super(cause: cause);
}

/// Thrown when an HTTP request exceeds the configured timeout.
final class RequestTimeoutException extends AppException {
  const RequestTimeoutException([
    super.message = 'Permintaan memakan waktu terlalu lama. Silakan coba lagi.',
    Object? cause,
  ]) : super(cause: cause);
}

/// Thrown when the API rejects authentication or `X-Group-Key` (401/403).
final class UnauthorizedException extends AppException {
  const UnauthorizedException([
    super.message = 'Akses ditolak. Periksa konfigurasi API key Anda.',
    Object? cause,
  ]) : super(cause: cause);
}

/// Thrown when the requested ship or resource is not found (404).
final class NotFoundException extends AppException {
  const NotFoundException([
    super.message = 'Data kapal tidak ditemukan.',
    Object? cause,
  ]) : super(cause: cause);
}

/// Thrown when the server returns an unexpected 5xx or non-2xx status code.
final class ServerException extends AppException {
  const ServerException([
    super.message =
        'Terjadi gangguan pada server. Silakan coba beberapa saat lagi.',
    this.statusCode,
    Object? cause,
  ]) : super(cause: cause);

  final int? statusCode;
}

/// Thrown when the response payload cannot be parsed into expected models.
final class ParsingException extends AppException {
  const ParsingException([
    super.message = 'Format data dari server tidak valid.',
    Object? cause,
  ]) : super(cause: cause);
}

/// Thrown when required application configuration (e.g. API key) is missing.
final class ConfigException extends AppException {
  const ConfigException([
    super.message = 'Konfigurasi aplikasi belum lengkap. Pastikan SHIP_API_GROUP_KEY telah diatur.',
    Object? cause,
  ]) : super(cause: cause);
}
