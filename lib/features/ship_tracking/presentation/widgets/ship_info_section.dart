import 'package:flutter/material.dart';
import 'package:ship_tracking/core/theme/app_theme.dart';

/// Key-value row item for [ShipInfoSection].
class ShipInfoItem {
  const ShipInfoItem({required this.label, required this.value});

  final String label;
  final String? value;
}

/// Reusable card displaying a titled group of key-value vessel metadata rows.
///
/// Optional rows with `null`, empty, or `"-"` values are automatically omitted.
class ShipInfoSection extends StatelessWidget {
  const ShipInfoSection({
    super.key,
    required this.title,
    required this.icon,
    required this.items,
  });

  final String title;
  final IconData icon;
  final List<ShipInfoItem> items;

  @override
  Widget build(BuildContext context) {
    final visibleItems = items
        .where((item) {
          final value = item.value?.trim();
          return value != null && value.isNotEmpty && value != '-';
        })
        .toList(growable: false);

    if (visibleItems.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: AppColors.ocean),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < visibleItems.length; i++) ...[
              if (i > 0) ...[
                const SizedBox(height: 10),
                const Divider(),
                const SizedBox(height: 10),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 4,
                    child: Text(
                      visibleItems[i].label,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 6,
                    child: Text(
                      visibleItems[i].value!.trim(),
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
