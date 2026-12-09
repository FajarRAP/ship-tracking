import 'package:ship_tracking/features/ship_tracking/domain/entities/ship_detail.dart';
import 'package:ship_tracking/features/ship_tracking/domain/entities/ship_position.dart';

/// Contract for retrieving ship tracking positions and vessel details.
abstract class ShipRepository {
  /// Fetches the latest positions for all ships in the configured group.
  Future<List<ShipPosition>> getShipPositions();

  /// Fetches detailed information for a vessel by its [identifier] (e.g. IMO).
  ///
  /// When [forceRefresh] is `false`, implementations may return a cached entry.
  Future<ShipDetail> getShipDetail(
    String identifier, {
    bool forceRefresh = false,
  });
}
