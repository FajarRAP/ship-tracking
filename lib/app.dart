import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:ship_tracking/core/config/app_config.dart';
import 'package:ship_tracking/core/theme/app_theme.dart';
import 'package:ship_tracking/features/ship_tracking/data/data_sources/ship_remote_data_source.dart';
import 'package:ship_tracking/features/ship_tracking/data/repositories/ship_mapper.dart';
import 'package:ship_tracking/features/ship_tracking/data/repositories/ship_repository_impl.dart';
import 'package:ship_tracking/features/ship_tracking/domain/repositories/ship_repository.dart';
import 'package:ship_tracking/features/ship_tracking/presentation/pages/ship_home_page.dart';
import 'package:ship_tracking/features/ship_tracking/presentation/viewmodel/ship_tracking_view_model.dart';

/// Root application widget acting as the composition root for dependency
/// injection.
class ShipTrackingApp extends StatefulWidget {
  const ShipTrackingApp({
    super.key,
    this.repository,
    this.config,
  });

  /// Optional repository override, primarily for widget testing.
  final ShipRepository? repository;

  /// Optional configuration override.
  final AppConfig? config;

  @override
  State<ShipTrackingApp> createState() => _ShipTrackingAppState();
}

class _ShipTrackingAppState extends State<ShipTrackingApp> {
  http.Client? _httpClient;
  late final ShipRepository _repository;
  late final ShipTrackingViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    final externalRepo = widget.repository;
    if (externalRepo != null) {
      _repository = externalRepo;
    } else {
      final config = widget.config ?? AppConfig.fromEnvironment();
      final client = http.Client();
      _httpClient = client;
      final dataSource = ShipRemoteDataSource(
        client: client,
        config: config,
      );
      _repository = ShipRepositoryImpl(
        remoteDataSource: dataSource,
        mapper: ShipMapper(config),
      );
    }

    _viewModel = ShipTrackingViewModel(repository: _repository);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    _httpClient?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ship Tracking',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: ShipHomePage(
        viewModel: _viewModel,
        repository: _repository,
      ),
    );
  }
}
