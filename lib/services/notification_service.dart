import '../models/app_notification.dart';
import '../models/paginated.dart';
import 'api_client.dart';

/// Service untuk membaca notifikasi dan broadcast notifikasi (Admin).
class NotificationService {
  final ApiClient _apiClient;

  NotificationService({required this._apiClient});

  Future<Paginated<AppNotification>> getNotifications({
    int? isRead,
    int perPage = 15,
    int page = 1,
  }) async {
    final res = await _apiClient.get(
      '/notifications',
      queryParams: {
        'is_read': ?isRead,
        'per_page': perPage,
        'page': page,
      },
      withAuth: true,
    );

    return Paginated.fromJson(
      res['data'] as Map<String, dynamic>,
      AppNotification.fromJson,
    );
  }

  Future<AppNotification> markAsRead(int id) async {
    final res = await _apiClient.patch(
      '/notifications/$id/read',
      withAuth: true,
    );
    return AppNotification.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<String> markAllAsRead() async {
    final res = await _apiClient.post(
      '/notifications/read-all',
      withAuth: true,
    );
    return res['message']?.toString() ?? 'Semua notifikasi ditandai dibaca';
  }

  /// Broadcast notifikasi (Admin): ke semua user, peserta kegiatan (item_id), atau 1 user (user_id).
  Future<String> broadcast({
    required String title,
    required String message,
    int? itemId,
    int? userId,
  }) async {
    final res = await _apiClient.post(
      '/admin/notifications/broadcast',
      body: {
        'title': title.trim(),
        'message': message.trim(),
        'item_id': ?itemId,
        'user_id': ?userId,
      },
      withAuth: true,
    );

    final msg = res['message']?.toString() ?? 'Notifikasi berhasil dikirim';
    final count = res['recipient_count'];
    if (count != null) {
      return '$msg ($count penerima)';
    }
    return msg;
  }
}
