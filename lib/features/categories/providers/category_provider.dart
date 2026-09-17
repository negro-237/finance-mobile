import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../auth/providers/auth_provider.dart';
import '../data/category_repository.dart';
import '../models/category.dart';

final categoryRepositoryProvider =
    Provider<CategoryRepository>((ref) {
  return CategoryRepository(
    apiClient: ref.read(apiClientProvider),
  );
});

class CategoryState {
  final bool isLoading;
  final List<CategoryModel> categories;
  final String? error;

  const CategoryState({
    this.isLoading = false,
    this.categories = const [],
    this.error,
  });

  CategoryState copyWith({
    bool? isLoading,
    List<CategoryModel>? categories,
    String? error,
    bool clearError = false,
  }) {
    return CategoryState(
      isLoading: isLoading ?? this.isLoading,
      categories: categories ?? this.categories,
      error: clearError
          ? null
          : error ?? this.error,
    );
  }
}

class CategoryNotifier
    extends StateNotifier<CategoryState> {
  final CategoryRepository repository;

  CategoryNotifier({
    required this.repository,
  }) : super(const CategoryState());

  Future<void> loadCategories() async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
    );

    try {
      final categories =
          await repository.getCategories();

      state = state.copyWith(
        isLoading: false,
        categories: categories,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> refresh() async {
    await loadCategories();
  }

  Future<CategoryModel?> createCategory({
    required String name,
    required String type,
    String? icon,
    String? color,
  }) async {
    try {
      final category =
          await repository.createCategory(
        name: name,
        type: type,
        icon: icon,
        color: color,
      );

      state = state.copyWith(
        categories: [
          ...state.categories,
          category,
        ],
        clearError: true,
      );

      return category;
    } catch (e) {
      state = state.copyWith(
        error: e.toString(),
      );

      return null;
    }
  }

  Future<CategoryModel?> updateCategory({
    required int id,
    String? name,
    String? type,
    String? icon,
    String? color,
    bool? isActive,
  }) async {
    try {
      final category =
          await repository.updateCategory(
        id: id,
        name: name,
        type: type,
        icon: icon,
        color: color,
        isActive: isActive,
      );

      final categories =
          state.categories.map((item) {
        if (item.id == id) {
          return category;
        }

        return item;
      }).toList();

      state = state.copyWith(
        categories: categories,
        clearError: true,
      );

      return category;
    } catch (e) {
      state = state.copyWith(
        error: e.toString(),
      );

      return null;
    }
  }

  Future<bool> deleteCategory(
    int id,
  ) async {
    try {
      await repository.deleteCategory(id);

      state = state.copyWith(
        categories: state.categories
            .where(
              (category) => category.id != id,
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

  void clearError() {
    state = state.copyWith(
      clearError: true,
    );
  }
}

final categoryProvider =
    StateNotifierProvider<
        CategoryNotifier,
        CategoryState>((ref) {
  return CategoryNotifier(
    repository: ref.read(
      categoryRepositoryProvider,
    ),
  );
});