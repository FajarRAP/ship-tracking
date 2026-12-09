import 'package:flutter/material.dart';
import 'package:ship_tracking/core/theme/app_theme.dart';
import 'package:ship_tracking/core/widgets/state_views.dart';
import 'package:ship_tracking/features/ship_tracking/domain/entities/ship_position.dart';
import 'package:ship_tracking/features/ship_tracking/presentation/viewmodel/ship_tracking_view_model.dart';
import 'package:ship_tracking/features/ship_tracking/presentation/widgets/ship_list_tile.dart';
import 'package:ship_tracking/features/ship_tracking/presentation/widgets/ship_search_bar.dart';

/// Ship List tab displaying searchable vessels with pull-to-refresh and
/// explicit loading, error, and empty states.
class ShipListPage extends StatelessWidget {
  const ShipListPage({
    super.key,
    required this.viewModel,
    required this.onOpenDetail,
  });

  final ShipTrackingViewModel viewModel;
  final Future<void> Function(ShipPosition ship) onOpenDetail;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Kapal'),
        actions: [
          ListenableBuilder(
            listenable: viewModel,
            builder: (context, _) {
              final isBusy = viewModel.isLoading || viewModel.isRefreshing;
              return IconButton(
                tooltip: 'Muat ulang data',
                onPressed: isBusy ? null : viewModel.refreshShips,
                icon: isBusy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.refresh_rounded),
              );
            },
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                child: ShipSearchBar(
                  query: viewModel.searchQuery,
                  onChanged: viewModel.setSearchQuery,
                  onClear: viewModel.clearSearch,
                ),
              ),
              Expanded(child: _buildContent(context)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    if (viewModel.isLoading && viewModel.ships.isEmpty) {
      return const LoadingStateView();
    }

    if (viewModel.status == ShipTrackingStatus.error &&
        viewModel.ships.isEmpty) {
      return ErrorStateView(
        message: viewModel.errorMessage ?? 'Gagal memuat data kapal.',
        onRetry: viewModel.loadShips,
      );
    }

    if (viewModel.ships.isEmpty) {
      return RefreshIndicator(
        color: AppColors.ocean,
        onRefresh: viewModel.refreshShips,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 80),
            EmptyStateView(
              title: 'Belum Ada Data Kapal',
              message: 'Tarik ke bawah atau tekan tombol muat ulang.',
            ),
          ],
        ),
      );
    }

    final filtered = viewModel.filteredShips;
    if (filtered.isEmpty) {
      return EmptyStateView(
        title: 'Kapal Tidak Ditemukan',
        message:
            'Tidak ada kapal yang cocok dengan "${viewModel.searchQuery}".',
        icon: Icons.search_off_rounded,
        actionLabel: 'Reset Pencarian',
        onAction: viewModel.clearSearch,
      );
    }

    return RefreshIndicator(
      color: AppColors.ocean,
      onRefresh: viewModel.refreshShips,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        itemCount: filtered.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final ship = filtered[index];
          return ShipListTile(
            ship: ship,
            onTap: () => onOpenDetail(ship),
          );
        },
      ),
    );
  }
}
