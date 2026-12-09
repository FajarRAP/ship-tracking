/// Shared OpenStreetMap tile configuration constants.
abstract final class MapConfig {
  static const String osmTileUrlTemplate =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String userAgentPackageName = 'id.shiptracking.app';
  static const String osmAttributionText = 'OpenStreetMap contributors';
}
