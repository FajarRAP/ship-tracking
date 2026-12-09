import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:ship_tracking/core/config/map_config.dart';
import 'package:ship_tracking/core/theme/app_theme.dart';

/// Non-interactive mini map preview centered on a vessel's position, with an
/// overlay button to jump to the full Map tab.
class ShipMiniMap extends StatelessWidget {
  const ShipMiniMap({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.isMoving,
    this.onOpenMap,
    this.height = 180,
  });

  final double latitude;
  final double longitude;
  final bool isMoving;
  final VoidCallback? onOpenMap;
  final double height;

  @override
  Widget build(BuildContext context) {
    final center = LatLng(latitude, longitude);
    final statusColor = isMoving ? AppColors.moving : AppColors.anchored;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            FlutterMap(
              key: ValueKey('mini_map_${latitude}_$longitude'),
              options: MapOptions(
                initialCenter: center,
                initialZoom: 11,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.none,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: MapConfig.osmTileUrlTemplate,
                  userAgentPackageName: MapConfig.userAgentPackageName,
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: center,
                      width: 44,
                      height: 44,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.navy,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.5),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.navy.withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.directions_boat_rounded,
                          size: 20,
                          color: statusColor == AppColors.moving
                              ? Colors.lightGreenAccent
                              : Colors.amberAccent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SimpleAttributionWidget(
                  alignment: Alignment.bottomLeft,
                  source: Text('© OpenStreetMap'),
                ),
              ],
            ),
            if (onOpenMap != null)
              Positioned(
                right: 10,
                bottom: 10,
                child: FilledButton.tonalIcon(
                  onPressed: onOpenMap,
                  icon: const Icon(Icons.map_outlined, size: 16),
                  label: const Text('Lihat di Peta'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.94),
                    foregroundColor: AppColors.navy,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
