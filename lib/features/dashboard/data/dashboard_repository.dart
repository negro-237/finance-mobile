import '../../../core/config/api_config.dart';
import '../../../core/network/api_client.dart';
import '../models/dashboard.dart';

class DashboardRepository {
  final ApiClient apiClient;

  DashboardRepository({
    required this.apiClient,
  });

  Future<Dashboard> getDashboard(String currency) async {
    final response = await apiClient.dio.get(
      ApiConfig.dashboard,
      queryParameters: {'currency': currency},
    );

    return Dashboard.fromJson(
      response.data as Map<String, dynamic>,
    );
  }
}
