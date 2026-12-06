import 'api_client.dart';

/// Service untuk mengambil ringkasan dashboard sesuai role (GET /api/dashboard).
class DashboardService {
  final ApiClient _apiClient;

  DashboardService({required this._apiClient});

  Future<Map<String, dynamic>> getDashboard() async {
    final res = await _apiClient.get('/dashboard', withAuth: true);
    return (res['data'] as Map<String, dynamic>?) ?? {};
  }
}
