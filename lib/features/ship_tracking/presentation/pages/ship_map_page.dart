import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:ship_tracking/core/config/map_config.dart';
import 'package:ship_tracking/core/theme/app_theme.dart';
import 'package:ship_tracking/core/widgets/state_views.dart';
import 'package:ship_tracking/features/ship_tracking/domain/entities/ship_position.dart';
import 'package:ship_tracking/features/ship_tracking/presentation/viewmodel/ship_tracking_view_model.dart';
import 'package:ship_tracking/features/ship_tracking/presentation/widgets/ship_map_marker.dart';
import 'package:ship_tracking/features/ship_tracking/presentation/widgets/ship_preview_card.dart';
import 'package:ship_tracking/features/ship_tracking/presentation/widgets/ship_search_bar.dart';

/// Interactive Map tab displaying vessel markers, search overlay, status pill,
/// zoom/fit controls, and a preview card when a vessel is selected.
class ShipMapPage extends StatefulWidget {
  const ShipMapPage({
    super.key,
    required this.viewModel,
    required this.onOpenDetail,
  });

  final ShipTrackingViewModel viewModel;
  final Future<void> Function(ShipPosition ship) onOpenDetail;

  @override
  State<ShipMapPage> createState() => _ShipMapPageState();
}

class _ShipMapPageState extends State<ShipMapPage> {
  static const LatLng _defaultCenter = LatLng(-2.5, 118.0);
  static const double _defaultZoom = 4.5;

  final MapController _mapController = MapController();
  int _lastFocusRequestVersion = 0;
  bool _hasFittedInitialBounds = false;
  bool _isMapReady = false;

  @override
  void initState() {
    super.initState();
    _lastFocusRequestVersion = widget.viewModel.focusRequestVersion;
    widget.viewModel.addListener(_handleViewModelChange);
  }

  @override
  void didUpdateWidget(covariant ShipMapPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      oldWidget.viewModel.removeListener(_handleViewModelChange);
      widget.viewModel.addListener(_handleViewModelChange);
    }
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_handleViewModelChange);
    _mapController.dispose();
    super.dispose();
  }

  void _handleMapReady() {
    _isMapReady = true;
    final vm = widget.viewModel;
    final selected = vm.selectedShip;
    if (selected != null && selected.hasValidCoordinates) {
      _hasFittedInitialBounds = true;
      _focusOnPoint(LatLng(selected.latitude!, selected.longitude!));
      return;
    }
    if (!_hasFittedInitialBounds &&
        vm.status == ShipTrackingStatus.loaded &&
        vm.filteredShips.any((ship) => ship.hasValidCoordinates)) {
      _hasFittedInitialBounds = true;
      _fitAllBounds();
    }
  }

  void _handleViewModelChange() {
    final vm = widget.viewModel;

    if (vm.focusRequestVersion != _lastFocusRequestVersion) {
      _lastFocusRequestVersion = vm.focusRequestVersion;
      _hasFittedInitialBounds = true;
      final selected = vm.selectedShip;
      if (selected != null && selected.hasValidCoordinates) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _focusOnPoint(LatLng(selected.latitude!, selected.longitude!));
        });
      }
      return;
    }

    if (!_hasFittedInitialBounds &&
        vm.status == ShipTrackingStatus.loaded &&
        vm.filteredShips.any((ship) => ship.hasValidCoordinates)) {
      _hasFittedInitialBounds = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _fitAllBounds();
      });
    }
  }

  void _focusOnPoint(LatLng target, {double zoom = 13.0}) {
    if (!_isMapReady) return;
    _mapController.move(target, zoom);
  }

  void _fitAllBounds() {
    if (!_isMapReady) return;
    final ships = widget.viewModel.filteredShips
        .where((ship) => ship.hasValidCoordinates)
        .toList(growable: false);
    if (ships.isEmpty) return;

    if (ships.length == 1) {
      final only = ships.first;
      _focusOnPoint(LatLng(only.latitude!, only.longitude!), zoom: 12.0);
      return;
    }

    final points = ships
        .map((ship) => LatLng(ship.latitude!, ship.longitude!))
        .toList(growable: false);
    final bounds = LatLngBounds.fromPoints(points);
    if (bounds.northEast == bounds.southWest) {
      _focusOnPoint(bounds.northEast, zoom: 12.0);
      return;
    }
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.fromLTRB(48, 140, 48, 160),
        maxZoom: 14.0,
      ),
    );
  }

  void _zoomBy(double delta) {
    if (!_isMapReady) return;
    final camera = _mapController.camera;
    final nextZoom = (camera.zoom + delta).clamp(2.0, 18.0);
    _mapController.move(camera.center, nextZoom);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final vm = widget.viewModel;
          final ships = vm.filteredShips;
          final mappableShips = ships
              .where((ship) => ship.hasValidCoordinates)
              .toList(growable: false);
          final selected = vm.selectedShip;
          final isBusy = vm.isLoading || vm.isRefreshing;

          return Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _defaultCenter,
                  initialZoom: _defaultZoom,
                  onMapReady: _handleMapReady,
                  onTap: (_, _) => vm.selectShip(null),
                ),
                children: [
                  TileLayer(
                    urlTemplate: MapConfig.osmTileUrlTemplate,
                    userAgentPackageName: MapConfig.userAgentPackageName,
                  ),
                  MarkerLayer(
                    markers: mappableShips
                        .map(
                          (ship) => Marker(
                            point: LatLng(ship.latitude!, ship.longitude!),
                            width: 132,
                            height: 70,
                            child: ShipMapMarker(
                              ship: ship,
                              isSelected: selected?.shipId == ship.shipId,
                              onTap: () => vm.selectShip(ship),
                            ),
                          ),
                        )
                        .toList(growable: false),
                  ),
                  const RichAttributionWidget(
                    alignment: AttributionAlignment.bottomLeft,
                    attributions: [
                      TextSourceAttribution(MapConfig.osmAttributionText),
                    ],
                  ),
                ],
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShipSearchBar(
                        elevated: true,
                        query: vm.searchQuery,
                        onChanged: vm.setSearchQuery,
                        onClear: vm.clearSearch,
                      ),
                      const SizedBox(height: 8),
                      _StatusPill(count: ships.length, isBusy: isBusy),
                      if (!vm.isLoading &&
                          vm.status == ShipTrackingStatus.loaded &&
                          vm.ships.isEmpty) ...[
                        const SizedBox(height: 8),
                        _MapEmptyBanner(
                          message: 'Belum ada data kapal yang terpantau.',
                          actionLabel: 'Muat Ulang',
                          onAction: isBusy ? null : vm.refreshShips,
                        ),
                      ] else if (!vm.isLoading &&
                          vm.ships.isNotEmpty &&
                          ships.isEmpty) ...[
                        const SizedBox(height: 8),
                        _MapEmptyBanner(
                          message:
                              'Tidak ada kapal yang cocok dengan "${vm.searchQuery.trim()}".',
                          actionLabel: 'Reset Pencarian',
                          onAction: vm.clearSearch,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Positioned(
                left: selected != null ? 14 : null,
                right: 14,
                bottom: 14,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _MapControlButton(
                      tooltip: 'Muat ulang posisi',
                      icon: Icons.refresh_rounded,
                      onPressed: isBusy ? null : vm.refreshShips,
                    ),
                    const SizedBox(height: 8),
                    _MapControlButton(
                      tooltip: 'Perbesar peta',
                      icon: Icons.add_rounded,
                      onPressed: () => _zoomBy(1.0),
                    ),
                    const SizedBox(height: 8),
                    _MapControlButton(
                      tooltip: 'Perkecil peta',
                      icon: Icons.remove_rounded,
                      onPressed: () => _zoomBy(-1.0),
                    ),
                    const SizedBox(height: 8),
                    _MapControlButton(
                      tooltip: 'Tampilkan semua kapal',
                      icon: Icons.fit_screen_rounded,
                      onPressed: mappableShips.isEmpty ? null : _fitAllBounds,
                    ),
                    if (selected != null) ...[
                      const SizedBox(height: 12),
                      ShipPreviewCard(
                        ship: selected,
                        onViewDetail: () => widget.onOpenDetail(selected),
                        onClose: () => vm.selectShip(null),
                      ),
                    ],
                  ],
                ),
              ),
              if (vm.isLoading && vm.ships.isEmpty)
                const Positioned.fill(
                  child: ColoredBox(
                    color: Color(0xCCFFFFFF),
                    child: LoadingStateView(),
                  ),
                )
              else if (vm.status == ShipTrackingStatus.error &&
                  vm.ships.isEmpty)
                Positioned.fill(
                  child: ColoredBox(
                    color: const Color(0xEBFFFFFF),
                    child: ErrorStateView(
                      message: vm.errorMessage ?? 'Gagal memuat data kapal.',
                      onRetry: vm.loadShips,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.count, required this.isBusy});

  final int count;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.navy.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.16),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isBusy)
            const SizedBox(
              width: 10,
              height: 10,
              child: CircularProgressIndicator(
                strokeWidth: 1.8,
                color: Colors.white,
              ),
            )
          else
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: AppColors.moving,
                shape: BoxShape.circle,
              ),
            ),
          const SizedBox(width: 8),
          Text(
            '$count Kapal Terpantau | AIS Live',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _MapControlButton extends StatelessWidget {
  const _MapControlButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 3,
      shadowColor: AppColors.navy.withValues(alpha: 0.18),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, color: AppColors.navy, size: 20),
      ),
    );
  }
}

class _MapEmptyBanner extends StatelessWidget {
  const _MapEmptyBanner({
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.96),
      elevation: 3,
      shadowColor: AppColors.navy.withValues(alpha: 0.14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            const Icon(
              Icons.info_outline_rounded,
              size: 18,
              color: AppColors.ocean,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}
