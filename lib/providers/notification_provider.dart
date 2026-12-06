import 'package:flutter/foundation.dart';

import '../models/app_notification.dart';
import '../services/api_exception.dart';
import '../services/notification_service.dart';

/// Provider untuk notifikasi pengguna.
class NotificationProvider extends ChangeNotifier {
  final NotificationService _notificationService;

  NotificationProvider({required this._notificationService});

  List<AppNotification> _notifications = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  String? _errorMessage;
  int _currentPage = 1;
  int _lastPage = 1;
  int? _isReadFilter;

  List<AppNotification> get notifications => _notifications;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  String? get errorMessage => _errorMessage;
  bool get hasMore => _currentPage < _lastPage;
  int? get isReadFilter => _isReadFilter;

  Future<void> loadInitial() async {
    _isLoading = true;
    _errorMessage = null;
    _currentPage = 1;
    notifyListeners();

    try {
      final result = await _notificationService.getNotifications(
        isRead: _isReadFilter,
        page: 1,
      );
      _notifications = result.data;
      _currentPage = result.currentPage;
      _lastPage = result.lastPage;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (_isLoadingMore || !hasMore) return;
    _isLoadingMore = true;
    notifyListeners();

    try {
      final result = await _notificationService.getNotifications(
        isRead: _isReadFilter,
        page: _currentPage + 1,
      );
      _notifications = [..._notifications, ...result.data];
      _currentPage = result.currentPage;
      _lastPage = result.lastPage;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<void> setFilter(int? isRead) async {
    _isReadFilter = isRead;
    await loadInitial();
  }

  Future<String?> markAsRead(int id) async {
    try {
      final updated = await _notificationService.markAsRead(id);
      _notifications = _notifications.map((n) {
        if (n.id == id) {
          return AppNotification(
            id: n.id,
            userId: n.userId,
            itemId: n.itemId,
            transactionId: n.transactionId,
            title: n.title,
            message: n.message,
            type: n.type,
            isRead: updated.isRead,
            createdAt: n.createdAt,
            updatedAt: n.updatedAt,
            item: n.item,
            transaction: n.transaction,
          );
        }
        return n;
      }).toList();
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<String?> markAllAsRead() async {
    try {
      final msg = await _notificationService.markAllAsRead();
      await loadInitial();
      return msg;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  void reset() {
    _notifications = [];
    _isReadFilter = null;
    _currentPage = 1;
    _lastPage = 1;
    _errorMessage = null;
    notifyListeners();
  }
}
