import '../../../core/config/api_config.dart';
import '../../../core/network/api_client.dart';
import '../models/transfer.dart';

class TransferRepository {
  final ApiClient apiClient;

  TransferRepository({
    required this.apiClient,
  });

  Future<List<TransferModel>> getTransfers() async {
    final response = await apiClient.dio.get(
      ApiConfig.transfers,
    );

    final data = response.data;

    if (data is! List) {
      throw Exception(
        'Format de réponse des transferts invalide.',
      );
    }

    return data
        .map(
          (item) => TransferModel.fromJson(
            item as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  Future<TransferModel> getTransfer(
    int id,
  ) async {
    final response = await apiClient.dio.get(
      '${ApiConfig.transfers}/$id',
    );

    return TransferModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<TransferModel> createTransfer({
    required double amount,
    required int sourceAccountId,
    required int destinationAccountId,
    String? description,
    DateTime? date,
  }) async {
    final response = await apiClient.dio.post(
      ApiConfig.transfers,
      data: {
        'amount': amount,
        'sourceAccountId': sourceAccountId,
        'destinationAccountId':
            destinationAccountId,
        'description': description,
        'date': date?.toIso8601String(),
      },
    );

    return TransferModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<void> deleteTransfer(
    int id,
  ) async {
    await apiClient.dio.delete(
      '${ApiConfig.transfers}/$id',
    );
  }
}