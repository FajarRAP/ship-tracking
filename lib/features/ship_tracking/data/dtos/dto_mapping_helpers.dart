/// Shared normalization helpers used by DTO `toEntity` mappers.
String? cleanDtoString(String? value) {
  if (value == null) return null;
  final trimmed = value.trim();
  if (trimmed.isEmpty || trimmed == '-' || trimmed.toLowerCase() == 'null') {
    return null;
  }
  return trimmed;
}

/// Resolves the canonical vessel identifier (`imo` > `mmsi` > `shipId`).
String resolveShipIdentifier({
  String? imo,
  String? mmsi,
  required String shipId,
}) {
  if (imo != null) return imo;
  if (mmsi != null) return mmsi;
  if (shipId.isNotEmpty) return shipId;
  return 'unknown';
}

/// Parses an ISO-8601 timestamp string safely after cleaning.
DateTime? parseDtoDateTime(String? raw) {
  final cleaned = cleanDtoString(raw);
  if (cleaned == null) return null;
  return DateTime.tryParse(cleaned);
}
