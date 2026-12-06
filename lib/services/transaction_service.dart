import '../models/paginated.dart';
import '../models/transaction.dart';
import '../models/transaction_detail.dart';
import 'api_client.dart';

/// Service untuk pendaftaran kegiatan, verifikasi admin, dan kehadiran peserta.
class TransactionService {
  final ApiClient _apiClient;

  TransactionService({required this._apiClient});

  Future<Paginated<Transaction>> getTransactions({
    int? userId,
    String? status,
    String? registrationCode,
    int? itemId,
    int perPage = 10,
    int page = 1,
  }) async {
    final res = await _apiClient.get(
      '/transactions',
      queryParams: {
        'user_id': ?userId,
        if (status != null && status.isNotEmpty) 'status': status,
        if (registrationCode != null && registrationCode.trim().isNotEmpty)
          'registration_code': registrationCode.trim(),
        'item_id': ?itemId,
        'per_page': perPage,
        'page': page,
      },
      withAuth: true,
    );

    return Paginated.fromJson(
      res['data'] as Map<String, dynamic>,
      Transaction.fromJson,
    );
  }

  Future<Transaction> createTransaction({
    required int itemId,
    String? notes,
  }) async {
    final res = await _apiClient.post(
      '/transactions',
      body: {
        'item_id': itemId,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
      withAuth: true,
    );
    return Transaction.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<Transaction> getTransactionDetail(int id) async {
    final res = await _apiClient.get('/transactions/$id', withAuth: true);
    return Transaction.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<Transaction> cancelTransaction(int id) async {
    final res = await _apiClient.post(
      '/transactions/$id/cancel',
      withAuth: true,
    );
    return Transaction.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<Transaction> verifyTransaction({
    required int id,
    required String status,
    String? adminNote,
  }) async {
    final res = await _apiClient.post(
      '/admin/transactions/$id/verify',
      body: {
        'status': status,
        if (adminNote != null && adminNote.trim().isNotEmpty)
          'admin_note': adminNote.trim(),
      },
      withAuth: true,
    );
    return Transaction.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<TransactionDetail> updateAttendance({
    required int detailId,
    required String attendanceStatus,
  }) async {
    final res = await _apiClient.patch(
      '/admin/transaction-details/$detailId/attendance',
      body: {'attendance_status': attendanceStatus},
      withAuth: true,
    );
    return TransactionDetail.fromJson(res['data'] as Map<String, dynamic>);
  }
}
