import 'package:flutter/material.dart';
import 'package:ship_tracking/core/theme/app_theme.dart';
import 'package:ship_tracking/features/ship_tracking/domain/entities/ship_position.dart';

/// Custom map marker displaying a vessel icon, movement status color, and
/// vessel name label.
class ShipMapMarker extends StatelessWidget {
  const ShipMapMarker({
    super.key,
    required this.ship,
    required this.isSelected,
    required this.onTap,
  });

  final ShipPosition ship;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = ship.isMoving ? AppColors.moving : AppColors.anchored;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: EdgeInsets.all(isSelected ? 7 : 5),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.navy : Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? Colors.white : statusColor,
                width: isSelected ? 2.5 : 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: (isSelected ? AppColors.navy : Colors.black)
                      .withValues(alpha: isSelected ? 0.32 : 0.18),
                  blurRadius: isSelected ? 10 : 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              Icons.directions_boat_rounded,
              size: isSelected ? 20 : 16,
              color: isSelected ? Colors.white : statusColor,
            ),
          ),
          const SizedBox(height: 3),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.navy
                  : Colors.white.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: isSelected ? AppColors.navy : AppColors.border,
                width: 0.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Text(
              ship.vesselName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: isSelected ? Colors.white : AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
