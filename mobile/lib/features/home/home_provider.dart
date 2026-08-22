import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/remote/api_client.dart';

// ── State ─────────────────────────────────────────────────────────────────────

/// The possible states for the backend health ping.
sealed class HealthState {
  const HealthState();
}

class HealthInitial extends HealthState {
  const HealthInitial();
}

class HealthLoading extends HealthState {
  const HealthLoading();
}

class HealthSuccess extends HealthState {
  const HealthSuccess({required this.status, required this.service});
  final String status;
  final String service;
}

class HealthError extends HealthState {
  const HealthError({required this.message});
  final String message;
}

// ── Providers ─────────────────────────────────────────────────────────────────



/// [StateNotifier] that manages the backend health ping lifecycle.
class HomeNotifier extends StateNotifier<HealthState> {
  HomeNotifier(this._client) : super(const HealthInitial());

  final ApiClient _client;

  /// Ping [GET /health] and update state accordingly.
  Future<void> pingHealth() async {
    state = const HealthLoading();
    try {
      final data = await _client.getHealth();
      state = HealthSuccess(
        status: data['status'] as String? ?? 'unknown',
        service: data['service'] as String? ?? 'unknown',
      );
    } catch (e) {
      state = HealthError(message: e.toString());
    }
  }
}

/// Provider for [HomeNotifier].
final homeNotifierProvider =
    StateNotifierProvider<HomeNotifier, HealthState>((ref) {
  return HomeNotifier(ref.watch(apiClientProvider));
});
