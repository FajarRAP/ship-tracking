import 'package:flutter/material.dart';
import 'package:ship_tracking/core/theme/app_theme.dart';

/// Search bar shared between the Map and Ship List tabs.
///
/// Syncs its [TextEditingController] whenever [query] changes externally
/// (for example when switching tabs or tapping "Reset Pencarian").
class ShipSearchBar extends StatefulWidget {
  const ShipSearchBar({
    super.key,
    required this.query,
    required this.onChanged,
    required this.onClear,
    this.hintText = 'Cari nama kapal atau IMO/MMSI...',
    this.elevated = false,
  });

  final String query;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final String hintText;
  final bool elevated;

  @override
  State<ShipSearchBar> createState() => _ShipSearchBarState();
}

class _ShipSearchBarState extends State<ShipSearchBar> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.query);
  }

  @override
  void didUpdateWidget(covariant ShipSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.query != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.query,
        selection: TextSelection.collapsed(offset: widget.query.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final field = TextField(
      controller: _controller,
      onChanged: widget.onChanged,
      textInputAction: TextInputAction.search,
      style: const TextStyle(
        fontSize: 14,
        color: AppColors.textPrimary,
      ),
      decoration: InputDecoration(
        hintText: widget.hintText,
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: AppColors.textSecondary,
          size: 20,
        ),
        suffixIcon: widget.query.isNotEmpty
            ? IconButton(
                tooltip: 'Hapus pencarian',
                onPressed: widget.onClear,
                icon: const Icon(
                  Icons.close_rounded,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
              )
            : null,
      ),
    );

    if (!widget.elevated) {
      return field;
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: field,
    );
  }
}
