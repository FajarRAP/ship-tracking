import 'package:flutter/foundation.dart';

import 'package:ship_tracking/core/errors/app_exception.dart';
import 'package:ship_tracking/features/ship_tracking/domain/entities/ship_position.dart';
import 'package:ship_tracking/features/ship_tracking/domain/repositories/ship_repository.dart';

/// Loading lifecycle status for the ship tracking list and map views.
enum ShipTrackingStatus {
  initial,
  loading,
  loaded,
  error,
}

/// Shared ViewModel coordinating ship positions, search filtering, tab
/// navigation, and map selection across the Map and List tabs.
class ShipTrackingViewModel extends ChangeNotifier {
  ShipTrackingViewModel({required this._repository});

  static const int mapTabIndex = 0;
  static const int listTabIndex = 1;

  final ShipRepository _repository;

  ShipTrackingStatus _status = ShipTrackingStatus.initial;
  List<ShipPosition> _ships = const [];
  List<ShipPosition> _filteredShips = const [];
  String _searchQuery = '';
  ShipPosition? _selectedShip;
  int _activeTabIndex = mapTabIndex;
  int _focusRequestVersion = 0;
  bool _isRefreshing = false;
  String? _errorMessage;
  bool _isDisposed = false;

  ShipTrackingStatus get status => _status;
  List<ShipPosition> get ships => _ships;
  List<ShipPosition> get filteredShips => _filteredShips;
  String get searchQuery => _searchQuery;
  ShipPosition? get selectedShip => _selectedShip;
  int get activeTabIndex => _activeTabIndex;
  int get focusRequestVersion => _focusRequestVersion;
  bool get isRefreshing => _isRefreshing;
  String? get errorMessage => _errorMessage;

  bool get isLoading => _status == ShipTrackingStatus.loading;
  bool get hasSearchQuery => _searchQuery.trim().isNotEmpty;

  /// Loads ship positions from the repository.
  Future<void> loadShips() async {
    if (_status == ShipTrackingStatus.loading) return;

    _status = ShipTrackingStatus.loading;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      final result = await _repository.getShipPositions();
      _ships = List.unmodifiable(result);
      _applyFilter();
      _syncSelectedShip();
      _status = ShipTrackingStatus.loaded;
      _errorMessage = null;
    } on AppException catch (e) {
      _status = ShipTrackingStatus.error;
      _errorMessage = e.message;
    } catch (_) {
      _status = ShipTrackingStatus.error;
      _errorMessage = 'Terjadi kesalahan saat memuat data kapal.';
    }

    _safeNotifyListeners();
  }

  /// Manually refreshes ship positions while keeping existing loaded data
  /// visible if the refresh fails.
  Future<void> refreshShips() async {
    if (_status != ShipTrackingStatus.loaded) {
      return loadShips();
    }
    if (_isRefreshing) return;

    _isRefreshing = true;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      final result = await _repository.getShipPositions();
      _ships = List.unmodifiable(result);
      _applyFilter();
      _syncSelectedShip();
      _errorMessage = null;
    } on AppException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat memperbarui data kapal.';
    } finally {
      _isRefreshing = false;
      _safeNotifyListeners();
    }
  }

  /// Updates the search query and filters ships across both Map and List tabs.
  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    _applyFilter();
    _syncSelectedShip();
    _safeNotifyListeners();
  }

  /// Clears the active search query.
  void clearSearch() {
    setSearchQuery('');
  }

  /// Updates the active tab index (`0` = Map, `1` = Ship List).
  void setActiveTab(int index) {
    if (_activeTabIndex == index) return;
    _activeTabIndex = index;
    _safeNotifyListeners();
  }

  /// Selects or deselects a ship on the map.
  void selectShip(ShipPosition? ship) {
    if (_selectedShip == ship) return;
    _selectedShip = ship;
    _safeNotifyListeners();
  }

  /// Selects [ship], switches to the Map tab, and triggers a camera focus
  /// request (e.g. from the Detail page CTA).
  void focusShipOnMap(ShipPosition ship) {
    _selectedShip = ship;
    _activeTabIndex = mapTabIndex;
    _focusRequestVersion++;
    _safeNotifyListeners();
  }

  /// Clears any transient error message (for example after showing a SnackBar).
  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    _safeNotifyListeners();
  }

  void _applyFilter() {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) {
      _filteredShips = _ships;
      return;
    }

    _filteredShips = List.unmodifiable(
      _ships.where((ship) {
        return ship.vesselName.toLowerCase().contains(query) ||
            (ship.imo?.toLowerCase().contains(query) ?? false) ||
            (ship.mmsi?.toLowerCase().contains(query) ?? false) ||
            ship.identifier.toLowerCase().contains(query) ||
            ship.shipId.toLowerCase().contains(query);
      }),
    );
  }

  void _syncSelectedShip() {
    final selected = _selectedShip;
    if (selected == null) return;

    for (final ship in _filteredShips) {
      if (ship.shipId == selected.shipId) {
        _selectedShip = ship;
        return;
      }
    }
    _selectedShip = null;
  }

  void _safeNotifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
