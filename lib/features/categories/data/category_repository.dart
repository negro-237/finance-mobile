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

  Future<CategoryModel> getCategory(int id) async {
    final response = await apiClient.dio.get(
      '${ApiConfig.categories}/$id',
    );

    return CategoryModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }
}