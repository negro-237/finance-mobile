import '../../../core/config/api_config.dart';
import '../../../core/network/api_client.dart';
import '../../accounts/models/account.dart';
import '../models/transaction.dart';

class TransactionRepository {
  final ApiClient apiClient;

  TransactionRepository({
    required this.apiClient,
  });

  Future<List<TransactionModel>>
      getTransactions() async {
    final response =
        await apiClient.dio.get(
      ApiConfig.transactions,
    );

    final data = response.data;

    if (data is! List) {
      throw Exception(
        'Format de réponse invalide.',
      );
    }

    return data
        .map(
          (item) =>
              TransactionModel.fromJson(
            item as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  Future<TransactionModel>
      getTransaction(int id) async {
    final response =
        await apiClient.dio.get(
      '${ApiConfig.transactions}/$id',
    );

    return TransactionModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<TransactionModel>
      createTransaction({
    required double amount,
    required String type,
    String? description,
    DateTime? date,
    required AccountModel account,
    required int categoryId,
  }) async {
    final response =
        await apiClient.dio.post(
      ApiConfig.transactions,
      data: {
        'amount': amount,
        'type': type,
        'description': description,
        'date': date?.toIso8601String(),
        'accountId': account.id,
        'categoryId': categoryId,
      },
    );

    return TransactionModel.fromJson(
      response.data as Map<String, dynamic>,
      selectedAccount: account,
    );
  }

  Future<TransactionModel>
      updateTransaction({
    required int id,
    double? amount,
    String? type,
    String? description,
    DateTime? date,
    int? categoryId,
  }) async {
    final response =
        await apiClient.dio.patch(
      '${ApiConfig.transactions}/$id',
      data: {
        if (amount != null)
          'amount': amount,

        if (type != null)
          'type': type,

        if (description != null)
          'description': description,

        if (date != null)
          'date': date.toIso8601String(),

        if (categoryId != null)
          'categoryId': categoryId,
      },
    );

    return TransactionModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<void> deleteTransaction(
    int id,
  ) async {
    await apiClient.dio.delete(
      '${ApiConfig.transactions}/$id',
    );
  }
}
