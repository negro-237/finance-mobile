import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../data/account_repository.dart';
import '../models/account.dart';

final accountRepositoryProvider =
    Provider<AccountRepository>((ref) {
  return AccountRepository(
    apiClient: ref.read(apiClientProvider),
  );
});

class AccountState {
  final bool isLoading;
  final bool hasLoaded;
  final List<AccountModel> accounts;
  final String? error;

  const AccountState({
    this.isLoading = false,
    this.hasLoaded = false,
    this.accounts = const [],
    this.error,
  });

  Map<String, double> get balancesByCurrency {
    final balances = <String, double>{};
    for (final account in accounts.where((account) => account.isActive)) {
      balances.update(
        account.currency,
        (total) => total + account.balance,
        ifAbsent: () => account.balance,
      );
    }
    return balances;
  }

  String? get budgetCurrency {
    if (!hasLoaded || isLoading || error != null) return null;
    final currencies = accounts.map((account) => account.currency).toSet();
    return switch (currencies.length) {
      0 => AccountModel.defaultCurrency,
      1 => currencies.single,
      _ => null,
    };
  }

  int get activeAccountsCount {
    return accounts
        .where((account) => account.isActive)
        .length;
  }

  AccountState copyWith({
    bool? isLoading,
    bool? hasLoaded,
    List<AccountModel>? accounts,
    String? error,
  }) {
    return AccountState(
      isLoading: isLoading ?? this.isLoading,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      accounts: accounts ?? this.accounts,
      error: error,
    );
  }
}

class AccountNotifier extends Notifier<AccountState> {
  late final AccountRepository _repository;

  @override
  AccountState build() {
    _repository = ref.read(accountRepositoryProvider);

    return const AccountState();
  }

  Future<void> loadAccounts() async {
    state = state.copyWith(
      isLoading: true,
      error: null,
    );

    try {
      final accounts = await _repository.getAccounts();

      state = state.copyWith(
        isLoading: false,
        accounts: accounts,
        hasLoaded: true,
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
    await loadAccounts();
  }

  Future<AccountModel> createAccount({
    required String name,
    required String type,
    String? description,
    String? currency,
  }) async {
    try {
      final account = await _repository.createAccount(
        name: name,
        type: type,
        description: description,
        currency: currency,
      );

      state = state.copyWith(
        accounts: [
          account,
          ...state.accounts,
        ],
        error: null,
      );

      return account;
    } catch (e) {
      state = state.copyWith(
        error: _getErrorMessage(e),
      );

      rethrow;
    }
  }

  Future<AccountModel> updateAccount({
    required int id,
    String? name,
    String? type,
    String? description,
    String? currency,
  }) async {
    try {
      final updatedAccount =
          await _repository.updateAccount(
        id: id,
        name: name,
        type: type,
        description: description,
        currency: currency,
      );

      final updatedAccounts =
          state.accounts.map((account) {
        if (account.id == id) {
          return updatedAccount;
        }

        return account;
      }).toList();

      state = state.copyWith(
        accounts: updatedAccounts,
        error: null,
      );

      return updatedAccount;
    } catch (e) {
      state = state.copyWith(
        error: _getErrorMessage(e),
      );

      rethrow;
    }
  }

  Future<void> deleteAccount(int id) async {
    try {
      await _repository.deleteAccount(id);

      state = state.copyWith(
        accounts: state.accounts
            .where(
              (account) => account.id != id,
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

      if (error.response?.statusCode == 404) {
        return 'Compte introuvable.';
      }

      return 'Une erreur est survenue.';
    }

    return 'Une erreur est survenue.';
  }
}

final accountProvider =
    NotifierProvider<AccountNotifier, AccountState>(
  AccountNotifier.new,
);
