import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';

import '../../accounts/models/account.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/dashboard_repository.dart';
import '../models/dashboard.dart';

final dashboardRepositoryProvider =
    Provider<DashboardRepository>((ref) {
  return DashboardRepository(
    apiClient: ref.read(apiClientProvider),
  );
});

class DashboardState {
  final bool isLoading;
  final Dashboard? dashboard;
  final String? error;

  const DashboardState({
    this.isLoading = false,
    this.dashboard,
    this.error,
  });

  DashboardState copyWith({
    bool? isLoading,
    Dashboard? dashboard,
    String? error,
  }) {
    return DashboardState(
      isLoading: isLoading ?? this.isLoading,
      dashboard: dashboard ?? this.dashboard,
      error: error,
    );
  }
}

class DashboardNotifier
    extends Notifier<DashboardState> {
  late final DashboardRepository _repository;

  @override
  DashboardState build() {
    _repository =
        ref.read(dashboardRepositoryProvider);

    return const DashboardState();
  }

  Future<void> loadDashboard({String? currency}) async {
    if (state.isLoading) return;
    final requestedCurrency =
        currency ?? state.dashboard?.currency ?? AccountModel.defaultCurrency;
    state = state.copyWith(
      isLoading: true,
      error: null,
    );

    try {
      final dashboard =
          await _repository.getDashboard(requestedCurrency);

      state = state.copyWith(
        isLoading: false,
        dashboard: dashboard,
        error: null,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: _getErrorMessage(e),
      );
    }
  }

  Future<void> refresh() async {
    await loadDashboard();
  }

  String _getErrorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;

      if (data is Map<String, dynamic> &&
          data['message'] != null) {
        final message = data['message'];

        if (message is List) {
          return message.join('\n');
        }

        return message.toString();
      }

      if (error.response?.statusCode == 401) {
        return 'Session expirée.';
      }

      return 'Impossible de charger le tableau de bord.';
    }

    return 'Une erreur est survenue.';
  }
}

final dashboardProvider =
    NotifierProvider<
      DashboardNotifier,
      DashboardState
    >(
      DashboardNotifier.new,
    );
