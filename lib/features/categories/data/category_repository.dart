import '../../../core/config/api_config.dart';
import '../../../core/network/api_client.dart';
import '../models/category.dart';

class CategoryRepository {
  final ApiClient apiClient;

  CategoryRepository({
    required this.apiClient,
  });

  Future<List<CategoryModel>> getCategories() async {
    final response = await apiClient.dio.get(
      ApiConfig.categories,
    );

    final data = response.data;

    if (data is! List) {
      throw Exception(
        'Format de réponse des catégories invalide.',
      );
    }

    return data
        .map(
          (item) => CategoryModel.fromJson(
            item as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  Future<CategoryModel> getCategory(
    int id,
  ) async {
    final response = await apiClient.dio.get(
      '${ApiConfig.categories}/$id',
    );

    return CategoryModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<CategoryModel> createCategory({
    required String name,
    required String type,
    String? icon,
    String? color,
  }) async {
    final response = await apiClient.dio.post(
      ApiConfig.categories,
      data: {
        'name': name,
        'type': type,
        if (icon != null && icon.isNotEmpty)
          'icon': icon,
        if (color != null && color.isNotEmpty)
          'color': color,
      },
    );

    return CategoryModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<CategoryModel> updateCategory({
    required int id,
    String? name,
    String? type,
    String? icon,
    String? color,
    bool? isActive,
  }) async {
    final response = await apiClient.dio.patch(
      '${ApiConfig.categories}/$id',
      data: {
        if (name != null) 'name': name,
        if (type != null) 'type': type,
        if (icon != null) 'icon': icon,
        if (color != null) 'color': color,
        if (isActive != null) 'isActive': isActive,
      },
    );

    return CategoryModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<void> deleteCategory(
    int id,
  ) async {
    await apiClient.dio.delete(
      '${ApiConfig.categories}/$id',
    );
  }
}