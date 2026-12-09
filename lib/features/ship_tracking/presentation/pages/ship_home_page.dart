import 'package:flutter/material.dart';
import 'package:ship_tracking/features/ship_tracking/domain/entities/ship_position.dart';
import 'package:ship_tracking/features/ship_tracking/domain/repositories/ship_repository.dart';
import 'package:ship_tracking/features/ship_tracking/presentation/pages/ship_detail_page.dart';
import 'package:ship_tracking/features/ship_tracking/presentation/pages/ship_list_page.dart';
import 'package:ship_tracking/features/ship_tracking/presentation/pages/ship_map_page.dart';
import 'package:ship_tracking/features/ship_tracking/presentation/viewmodel/ship_tracking_view_model.dart';

/// Root shell coordinating the Map and Ship List tabs via [IndexedStack]
/// and a Material 3 [NavigationBar].
class ShipHomePage extends StatefulWidget {
  const ShipHomePage({
    super.key,
    required this.viewModel,
    required this.repository,
  });

  final ShipTrackingViewModel viewModel;
  final ShipRepository repository;

  @override
  State<ShipHomePage> createState() => _ShipHomePageState();
}

class _ShipHomePageState extends State<ShipHomePage> {
  String? _lastShownError;

  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_handleViewModelUpdates);
    if (widget.viewModel.status == ShipTrackingStatus.initial) {
      widget.viewModel.loadShips();
    }
  }

  @override
  void didUpdateWidget(covariant ShipHomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      oldWidget.viewModel.removeListener(_handleViewModelUpdates);
      widget.viewModel.addListener(_handleViewModelUpdates);
    }
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_handleViewModelUpdates);
    super.dispose();
  }

  void _handleViewModelUpdates() {
    final vm = widget.viewModel;
    final message = vm.errorMessage;
    if (vm.status == ShipTrackingStatus.loaded &&
        message != null &&
        message != _lastShownError) {
      _lastShownError = message;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
        vm.clearError();
        _lastShownError = null;
      });
    }
  }

  Future<void> _openShipDetail(ShipPosition ship) async {
    final focusedShip = await Navigator.of(context).push<ShipPosition>(
      MaterialPageRoute<ShipPosition>(
        builder: (_) => ShipDetailPage(
          repository: widget.repository,
          identifier: ship.identifier,
          initialPosition: ship,
        ),
      ),
    );

    if (focusedShip != null && mounted) {
      widget.viewModel.focusShipOnMap(focusedShip);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        return Scaffold(
          body: IndexedStack(
            index: widget.viewModel.activeTabIndex,
            children: [
              ShipMapPage(
                viewModel: widget.viewModel,
                onOpenDetail: _openShipDetail,
              ),
              ShipListPage(
                viewModel: widget.viewModel,
                onOpenDetail: _openShipDetail,
              ),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: widget.viewModel.activeTabIndex,
            onDestinationSelected: widget.viewModel.setActiveTab,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.map_outlined),
                selectedIcon: Icon(Icons.map_rounded),
                label: 'Peta',
              ),
              NavigationDestination(
                icon: Icon(Icons.directions_boat_outlined),
                selectedIcon: Icon(Icons.directions_boat_rounded),
                label: 'Daftar Kapal',
              ),
            ],
          ),
        );
      },
    );
  }
}
