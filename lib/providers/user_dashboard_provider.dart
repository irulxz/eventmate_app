import 'package:flutter/foundation.dart' hide Category;

import '../config/json_helper.dart';
import '../models/category.dart';
import '../models/item.dart';
import '../models/transaction.dart';
import '../services/api_exception.dart';
import '../services/dashboard_service.dart';

/// Provider untuk Dashboard Peserta (GET /api/dashboard).
class UserDashboardProvider extends ChangeNotifier {
  final DashboardService _dashboardService;

  UserDashboardProvider({required this._dashboardService});

  bool _isLoading = false;
  String? _errorMessage;
  int _unreadNotifications = 0;
  List<Category> _categories = [];
  List<Item> _upcomingEvents = [];
  List<Transaction> _activeRegistrations = [];

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get unreadNotifications => _unreadNotifications;
  List<Category> get categories => _categories;
  List<Item> get upcomingEvents => _upcomingEvents;
  List<Transaction> get activeRegistrations => _activeRegistrations;

  Future<void> loadDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await _dashboardService.getDashboard();
      _unreadNotifications = JsonHelper.parseInt(data['unread_notifications']);

      final rawCategories = data['categories'];
      _categories = rawCategories is List
          ? rawCategories
              .whereType<Map<String, dynamic>>()
              .map(Category.fromJson)
              .toList()
          : [];

      final rawEvents = data['upcoming_events'];
      _upcomingEvents = rawEvents is List
          ? rawEvents
              .whereType<Map<String, dynamic>>()
              .map(Item.fromJson)
              .toList()
          : [];

      final rawRegs = data['active_registrations'];
      _activeRegistrations = rawRegs is List
          ? rawRegs
              .whereType<Map<String, dynamic>>()
              .map(Transaction.fromJson)
              .toList()
          : [];
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void reset() {
    _unreadNotifications = 0;
    _categories = [];
    _upcomingEvents = [];
    _activeRegistrations = [];
    _errorMessage = null;
    notifyListeners();
  }
}
