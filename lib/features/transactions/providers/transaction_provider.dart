import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../accounts/models/account.dart';
import '../../auth/providers/auth_provider.dart';
import '../../budgets/notifications/budget_notifications.dart';
import '../../budgets/widgets/budget_home_widget.dart';
import '../data/transaction_repository.dart';
import '../models/transaction.dart';

final transactionRepositoryProvider =
    Provider<TransactionRepository>((ref) {
  return TransactionRepository(
    apiClient: ref.read(apiClientProvider),
  );
});

enum TransactionFilter {
  all,
  income,
  expense,
}

class TransactionState {
  final bool isLoading;
  final List<TransactionModel> transactions;
  final String? error;
  final TransactionFilter filter;
  final String searchQuery;

  const TransactionState({
    this.isLoading = false,
    this.transactions = const [],
    this.error,
    this.filter = TransactionFilter.all,
    this.searchQuery = '',
  });

  List<TransactionModel> get filteredTransactions {
    var result = transactions;

    switch (filter) {
      case TransactionFilter.income:
        result = result
            .where(
              (transaction) => transaction.isIncome,
            )
            .toList();
        break;

      case TransactionFilter.expense:
        result = result
            .where(
              (transaction) => transaction.isExpense,
            )
            .toList();
        break;

      case TransactionFilter.all:
        break;
    }

    final query = searchQuery.trim().toLowerCase();

    if (query.isNotEmpty) {
      result = result.where((transaction) {
        final description =
            transaction.description?.toLowerCase() ?? '';

        final category =
            transaction.categoryName.toLowerCase();

        final account =
            transaction.accountName.toLowerCase();

        return description.contains(query) ||
            category.contains(query) ||
            account.contains(query);
      }).toList();
    }

    return result;
  }

  TransactionState copyWith({
    bool? isLoading,
    List<TransactionModel>? transactions,
    String? error,
    TransactionFilter? filter,
    String? searchQuery,
  }) {
    return TransactionState(
      isLoading: isLoading ?? this.isLoading,
      transactions:
          transactions ?? this.transactions,
      error: error,
      filter: filter ?? this.filter,
      searchQuery:
          searchQuery ?? this.searchQuery,
    );
  }
}

class TransactionNotifier
    extends Notifier<TransactionState> {
  late final TransactionRepository _repository;

  @override
  TransactionState build() {
    _repository =
        ref.read(transactionRepositoryProvider);

    return const TransactionState();
  }

  Future<void> loadTransactions() async {
    state = state.copyWith(
      isLoading: true,
      error: null,
    );

    try {
      final transactions =
          await _repository.getTransactions();

      state = state.copyWith(
        isLoading: false,
        transactions: transactions,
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
    await loadTransactions();
  }

  void setFilter(
    TransactionFilter filter,
  ) {
    state = state.copyWith(
      filter: filter,
    );
  }

  void setSearchQuery(String query) {
    state = state.copyWith(
      searchQuery: query,
    );
  }

  Future<TransactionModel> createTransaction({
    required double amount,
    required String type,
    String? description,
    DateTime? date,
    required AccountModel account,
    required int categoryId,
  }) async {
    try {
      final transaction =
          await _repository.createTransaction(
        amount: amount,
        type: type,
        description: description,
        date: date,
        account: account,
        categoryId: categoryId,
      );

      // On ajoute directement la nouvelle transaction
      // à la liste locale.
      state = state.copyWith(
        transactions: [
          transaction,
          ...state.transactions,
        ],
        error: null,
      );

      if (transaction.isExpense) {
        unawaited(ref.read(budgetHomeWidgetProvider).refresh());
        unawaited(ref.read(budgetNotificationsProvider).check());
      }
      return transaction;
    } catch (e) {
      state = state.copyWith(
        error: _getErrorMessage(e),
      );

      rethrow;
    }
  }

  Future<void> deleteTransaction(int id) async {
    try {
      await _repository.deleteTransaction(id);

      state = state.copyWith(
        transactions: state.transactions
            .where(
              (transaction) =>
                  transaction.id != id,
            )
            .toList(),
        error: null,
      );
      unawaited(ref.read(budgetHomeWidgetProvider).refresh());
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
    }

    return 'Une erreur est survenue.';
  }
}

final transactionProvider =
    NotifierProvider<
        TransactionNotifier,
        TransactionState>(
  TransactionNotifier.new,
);
