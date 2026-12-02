import '../../../core/config/api_config.dart';
import '../../../core/network/api_client.dart';
import '../models/account.dart';

class AccountRepository {
  final ApiClient apiClient;

  AccountRepository({
    required this.apiClient,
  });

  Future<List<AccountModel>> getAccounts() async {
    final response = await apiClient.dio.get(
      ApiConfig.accounts,
    );

    final data = response.data;

    if (data is! List) {
      throw Exception(
        'Format de réponse des comptes invalide.',
      );
    }

    return data
        .map(
          (item) => AccountModel.fromJson(
            item as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  Future<AccountModel> getAccount(int id) async {
    final response = await apiClient.dio.get(
      '${ApiConfig.accounts}/$id',
    );

    return AccountModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<AccountModel> createAccount({
    required String name,
    required String type,
    String? description,
    String? currency,
  }) async {
    final response = await apiClient.dio.post(
      ApiConfig.accounts,
      data: {
        'name': name,
        'type': type,
        'description': description,
        'currency': currency ?? AccountModel.defaultCurrency,
      },
    );

    return AccountModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<AccountModel> updateAccount({
    required int id,
    String? name,
    String? type,
    String? description,
    String? currency,
  }) async {
    final response = await apiClient.dio.patch(
      '${ApiConfig.accounts}/$id',
      data: {
        if (name != null) 'name': name,
        if (type != null) 'type': type,
        if (description != null) 'description': description,
        if (currency != null) 'currency': currency,
      },
    );

    return AccountModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<void> deleteAccount(int id) async {
    await apiClient.dio.delete(
      '${ApiConfig.accounts}/$id',
    );
  }
}
