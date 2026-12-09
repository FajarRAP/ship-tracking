import 'package:flutter/material.dart';
import 'package:ship_tracking/core/theme/app_theme.dart';
import 'package:ship_tracking/core/utils/formatters.dart';
import 'package:ship_tracking/core/widgets/state_views.dart';
import 'package:ship_tracking/features/ship_tracking/domain/entities/ship_detail.dart';
import 'package:ship_tracking/features/ship_tracking/domain/entities/ship_position.dart';
import 'package:ship_tracking/features/ship_tracking/domain/repositories/ship_repository.dart';
import 'package:ship_tracking/features/ship_tracking/presentation/viewmodel/ship_detail_view_model.dart';
import 'package:ship_tracking/features/ship_tracking/presentation/widgets/ship_info_section.dart';
import 'package:ship_tracking/features/ship_tracking/presentation/widgets/ship_mini_map.dart';

/// Detail page displaying full vessel metadata, last known coordinates,
/// mini map preview, and a CTA to focus the vessel on the Map tab.
///
/// Pops with an updated [ShipPosition] when the user requests to view the
/// ship's position on the main map.
class ShipDetailPage extends StatefulWidget {
  const ShipDetailPage({
    super.key,
    required this.repository,
    required this.identifier,
    this.initialPosition,
  });

  final ShipRepository repository;
  final String identifier;
  final ShipPosition? initialPosition;

  @override
  State<ShipDetailPage> createState() => _ShipDetailPageState();
}

class _ShipDetailPageState extends State<ShipDetailPage> {
  late final ShipDetailViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = ShipDetailViewModel(
      repository: widget.repository,
      identifier: widget.identifier,
      initialPosition: widget.initialPosition,
    )..loadDetail();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  void _focusOnMap() {
    final detail = _viewModel.detail;
    final result = detail != null
        ? ShipPosition(
            shipId: detail.shipId,
            vesselName: detail.vesselName,
            identifier: detail.identifier,
            imo: detail.imo,
            mmsi: detail.mmsi,
            latitude: detail.latitude,
            longitude: detail.longitude,
            speed: detail.speed,
            updatedAt: detail.fetchedAt,
          )
        : widget.initialPosition;
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final detail = _viewModel.detail;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Detail Kapal'),
            actions: [
              IconButton(
                tooltip: 'Muat ulang detail',
                onPressed: _viewModel.isLoadingDetail ? null : _viewModel.refresh,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
            bottom: _viewModel.isLoadingDetail
                ? const PreferredSize(
                    preferredSize: Size.fromHeight(3),
                    child: LinearProgressIndicator(
                      minHeight: 3,
                      color: Colors.white,
                      backgroundColor: AppColors.ocean,
                    ),
                  )
                : null,
          ),
          body: _buildBody(context, detail),
          bottomNavigationBar: detail == null
              ? null
              : SafeArea(
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: AppColors.border),
                      ),
                    ),
                    child: FilledButton.icon(
                      onPressed:
                          detail.hasValidCoordinates ? _focusOnMap : null,
                      icon: const Icon(Icons.my_location_rounded, size: 18),
                      label: const Text('LIHAT POSISI DI PETA'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.navy,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, ShipDetail? detail) {
    if (detail == null && _viewModel.isLoadingDetail) {
      return const LoadingStateView(message: 'Memuat detail kapal...');
    }

    if (detail == null && _viewModel.hasError) {
      return ErrorStateView(
        message: _viewModel.errorMessage!,
        onRetry: _viewModel.loadDetail,
      );
    }

    if (detail == null) {
      return const EmptyStateView(
        title: 'Detail Tidak Tersedia',
        message: 'Informasi kapal belum dapat ditampilkan.',
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        if (_viewModel.hasError) ...[
          _ErrorBanner(
            message: _viewModel.errorMessage!,
            onRetry: _viewModel.isLoadingDetail ? null : _viewModel.refresh,
          ),
          const SizedBox(height: 12),
        ],
        _HeaderCard(detail: detail),
        const SizedBox(height: 12),
        _LastPositionCard(detail: detail),
        if (detail.hasValidCoordinates) ...[
          const SizedBox(height: 12),
          ShipMiniMap(
            latitude: detail.latitude!,
            longitude: detail.longitude!,
            isMoving: detail.isMoving,
            onOpenMap: _focusOnMap,
          ),
        ],
        const SizedBox(height: 12),
        ShipInfoSection(
          title: 'Informasi Kapal',
          icon: Icons.directions_boat_outlined,
          items: [
            ShipInfoItem(label: 'Kode Kapal', value: detail.shipCode),
            ShipInfoItem(label: 'IMO', value: detail.imo),
            ShipInfoItem(label: 'MMSI', value: detail.mmsi),
            ShipInfoItem(label: 'Callsign', value: detail.callsign),
            ShipInfoItem(label: 'Jenis Kapal', value: detail.vesselType),
            ShipInfoItem(label: 'Bendera', value: detail.flag),
            ShipInfoItem(label: 'Nakhoda', value: detail.captainName),
            ShipInfoItem(
              label: 'Status Operasional',
              value: detail.isActive == null
                  ? null
                  : (detail.isActive! ? 'Aktif' : 'Nonaktif'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ShipInfoSection(
          title: 'Informasi Navigasi',
          icon: Icons.explore_outlined,
          items: [
            ShipInfoItem(label: 'Status AIS', value: detail.status),
            ShipInfoItem(label: 'Tujuan', value: detail.destination),
            ShipInfoItem(label: 'Dilaporkan', value: detail.reported),
            ShipInfoItem(label: 'Waktu Laporan', value: detail.reportedAt),
            ShipInfoItem(label: 'Sumber Data', value: detail.source),
            ShipInfoItem(
              label: 'Diperbarui',
              value: detail.fetchedAt != null
                  ? Formatters.formatDateTime(detail.fetchedAt)
                  : null,
            ),
          ],
        ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({
    required this.message,
    this.onRetry,
  });

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.error),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.detail});

  final ShipDetail detail;

  @override
  Widget build(BuildContext context) {
    final statusColor = detail.isMoving ? AppColors.moving : AppColors.anchored;
    final statusLabel = detail.isMoving ? 'Berlayar' : 'Berlabuh';
    final idLabel = detail.imo != null
        ? 'IMO ${detail.imo}'
        : (detail.mmsi != null
            ? 'MMSI ${detail.mmsi}'
            : 'ID ${detail.identifier}');

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (detail.photoUrl != null)
            Image.network(
              detail.photoUrl!,
              height: 170,
              width: double.infinity,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return const SizedBox(
                  height: 170,
                  width: double.infinity,
                  child: ColoredBox(
                    color: AppColors.surface,
                    child: Center(
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                  ),
                );
              },
              errorBuilder: (_, _, _) => const _PhotoPlaceholder(),
            )
          else
            const _PhotoPlaceholder(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        detail.vesselName,
                        style:
                            Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.navy,
                                ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            statusLabel,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _TagChip(icon: Icons.tag_rounded, label: idLabel),
                    if (detail.shipCode != null)
                      _TagChip(
                        icon: Icons.badge_outlined,
                        label: detail.shipCode!,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 120,
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.navy, AppColors.ocean],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(
          Icons.directions_boat_filled_rounded,
          size: 52,
          color: Colors.white.withValues(alpha: 0.85),
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.ocean),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _LastPositionCard extends StatelessWidget {
  const _LastPositionCard({required this.detail});

  final ShipDetail detail;

  @override
  Widget build(BuildContext context) {
    final lastUpdated = detail.reportedAt ??
        (detail.fetchedAt != null
            ? Formatters.formatDateTime(detail.fetchedAt)
            : '-');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.my_location_rounded,
                  size: 18,
                  color: AppColors.ocean,
                ),
                const SizedBox(width: 8),
                Text(
                  'Posisi Terakhir',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _PositionTile(
                    label: 'Latitude',
                    value: Formatters.formatCoordinate(
                      detail.latitude,
                      isLatitude: true,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _PositionTile(
                    label: 'Longitude',
                    value: Formatters.formatCoordinate(
                      detail.longitude,
                      isLatitude: false,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _PositionTile(
                    label: 'Kecepatan',
                    value: Formatters.formatSpeed(detail.speed),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _PositionTile(
                    label: 'Haluan / Course',
                    value: Formatters.formatCourse(detail.course),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.schedule_rounded,
                  size: 15,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Pembaruan: $lastUpdated',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PositionTile extends StatelessWidget {
  const _PositionTile({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
