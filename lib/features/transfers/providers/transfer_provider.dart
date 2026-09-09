import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../data/transfer_repository.dart';
import '../models/transfer.dart';

final transferRepositoryProvider =
    Provider<TransferRepository>((ref) {
  return TransferRepository(
    apiClient: ref.read(apiClientProvider),
  );
});

class TransferState {
  final bool isLoading;
  final List<TransferModel> transfers;
  final String? error;

  const TransferState({
    this.isLoading = false,
    this.transfers = const [],
    this.error,
  });

  TransferState copyWith({
    bool? isLoading,
    List<TransferModel>? transfers,
    String? error,
  }) {
    return TransferState(
      isLoading: isLoading ?? this.isLoading,
      transfers: transfers ?? this.transfers,
      error: error,
    );
  }
}

class TransferNotifier
    extends Notifier<TransferState> {
  late final TransferRepository _repository;

  @override
  TransferState build() {
    _repository =
        ref.read(transferRepositoryProvider);

    return const TransferState();
  }

  Future<void> loadTransfers() async {
    state = state.copyWith(
      isLoading: true,
      error: null,
    );

    try {
      final transfers =
          await _repository.getTransfers();

      state = state.copyWith(
        isLoading: false,
        transfers: transfers,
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
    await loadTransfers();
  }

  Future<TransferModel> createTransfer({
    required double amount,
    required int sourceAccountId,
    required int destinationAccountId,
    String? description,
    DateTime? date,
  }) async {
    try {
      final transfer =
          await _repository.createTransfer(
        amount: amount,
        sourceAccountId: sourceAccountId,
        destinationAccountId:
            destinationAccountId,
        description: description,
        date: date,
      );

      state = state.copyWith(
        transfers: [
          transfer,
          ...state.transfers,
        ],
        error: null,
      );

      return transfer;
    } catch (e) {
      state = state.copyWith(
        error: _getErrorMessage(e),
      );

      rethrow;
    }
  }

  Future<void> deleteTransfer(int id) async {
    try {
      await _repository.deleteTransfer(id);

      state = state.copyWith(
        transfers: state.transfers
            .where(
              (transfer) => transfer.id != id,
            )
            .toList(),
        error: null,
      );
    } catch (e) {
      state = state.copyWith(
        error: _getErrorMessage(e),
      );

      rethrow;
    }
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

      return 'Une erreur est survenue.';
    }

    return 'Une erreur est survenue.';
  }
}

final transferProvider =
    NotifierProvider<
        TransferNotifier,
        TransferState>(
  TransferNotifier.new,
);