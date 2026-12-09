/// Application configuration loaded from `--dart-define` or `.env.json`.
class AppConfig {
  const AppConfig({
    required this.baseUrl,
    required this.groupKey,
  });

  /// Creates [AppConfig] from compile-time environment defines.
  factory AppConfig.fromEnvironment() {
    const baseUrl = String.fromEnvironment(
      'SHIP_API_BASE_URL',
      defaultValue: 'https://tracking.owa.my.id',
    );
    const groupKey = String.fromEnvironment('SHIP_API_GROUP_KEY');
    return const AppConfig(
      baseUrl: baseUrl,
      groupKey: groupKey,
    );
  }

  final String baseUrl;
  final String groupKey;

  /// Returns `true` when both [baseUrl] and [groupKey] are non-empty.
  bool get isConfigured =>
      baseUrl.trim().isNotEmpty && groupKey.trim().isNotEmpty;

  /// Normalized base URL without a trailing slash.
  String get normalizedBaseUrl {
    final trimmed = baseUrl.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  /// Resolves a relative or absolute [path] against [baseUrl].
  ///
  /// Returns `null` when [path] is `null`, empty, or `"-"`.
  String? resolveUrl(String? path) {
    if (path == null) return null;
    final trimmed = path.trim();
    if (trimmed.isEmpty || trimmed == '-') return null;

    final lower = trimmed.toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return trimmed;
    }

    if (normalizedBaseUrl.isEmpty) return null;
    final normalizedPath = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return '$normalizedBaseUrl$normalizedPath';
  }
}
