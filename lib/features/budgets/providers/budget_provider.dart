import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../auth/providers/auth_provider.dart';
import '../models/budget.dart';
import '../data/budget_repository.dart';

class BudgetState {
  final bool isLoading;
  final List<BudgetModel> budgets;
  final String? error;

  const BudgetState({
    this.isLoading = false,
    this.budgets = const [],
    this.error,
  });

  BudgetState copyWith({
    bool? isLoading,
    List<BudgetModel>? budgets,
    String? error,
    bool clearError = false,
  }) {
    return BudgetState(
      isLoading: isLoading ?? this.isLoading,
      budgets: budgets ?? this.budgets,
      error: clearError ? null : error ?? this.error,
    );
  }
}

final budgetRepositoryProvider = Provider<BudgetRepository>((ref) {
  return BudgetRepository(
    apiClient: ref.read(apiClientProvider),
  );
});

class BudgetNotifier extends StateNotifier<BudgetState> {
  final BudgetRepository repository;

  BudgetNotifier({
    required this.repository,
  }) : super(const BudgetState());

  /// Charger le résumé des budgets pour un mois donné
  Future<void> loadBudgets({
    required int month,
    required int year,
  }) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
    );

    try {
      final budgets = await repository.getSummary(
        month: month,
        year: year,
      );

      state = state.copyWith(
        isLoading: false,
        budgets: budgets,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  /// Recharger les budgets
  Future<void> refresh({
    required int month,
    required int year,
  }) async {
    await loadBudgets(
      month: month,
      year: year,
    );
  }

  /// Créer un budget
  Future<BudgetModel?> createBudget({
    required int categoryId,
    required double amount,
    required int month,
    required int year,
  }) async {
    try {
      final budget = await repository.createBudget(
        categoryId: categoryId,
        amount: amount,
        month: month,
        year: year,
      );

      state = state.copyWith(
        budgets: [
          ...state.budgets,
          budget,
        ],
        clearError: true,
      );

      return budget;
    } catch (e) {
      state = state.copyWith(
        error: e.toString(),
      );

      return null;
    }
  }

  /// Modifier un budget
  Future<BudgetModel?> updateBudget({
    required int id,
    double? amount,
    int? month,
    int? year,
  }) async {
    try {
      final updatedBudget = await repository.updateBudget(
        id: id,
        amount: amount,
        month: month,
        year: year,
      );

      final updatedBudgets = state.budgets.map((budget) {
        if (budget.id == id) {
          return updatedBudget;
        }

        return budget;
      }).toList();

      state = state.copyWith(
        budgets: updatedBudgets,
        clearError: true,
      );

      return updatedBudget;
    } catch (e) {
      state = state.copyWith(
        error: e.toString(),
      );

      return null;
    }
  }

  /// Supprimer un budget
  Future<bool> deleteBudget(int id) async {
    try {
      await repository.deleteBudget(id);

      state = state.copyWith(
        budgets: state.budgets
            .where(
              (budget) => budget.id != id,
            )
            .toList(),
        clearError: true,
      );

      return true;
    } catch (e) {
      state = state.copyWith(
        error: e.toString(),
      );

      return false;
    }
  }

  /// Effacer l'erreur
  void clearError() {
    state = state.copyWith(
      clearError: true,
    );
  }
}

final budgetProvider =
    StateNotifierProvider<BudgetNotifier, BudgetState>((ref) {
  return BudgetNotifier(
    repository: ref.read(budgetRepositoryProvider),
  );
});