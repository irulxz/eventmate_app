import 'package:flutter/foundation.dart';

import '../config/json_helper.dart';
import '../models/item.dart';
import '../models/transaction.dart';
import '../services/api_exception.dart';
import '../services/dashboard_service.dart';

/// Provider untuk Dashboard Admin (GET /api/dashboard).
class AdminDashboardProvider extends ChangeNotifier {
  final DashboardService _dashboardService;

  AdminDashboardProvider({required this._dashboardService});

  bool _isLoading = false;
  String? _errorMessage;
  int totalEvents = 0;
  int pendingRegistrations = 0;
  int approvedRegistrations = 0;
  int openEvents = 0;
  int finishedEvents = 0;
  int totalParticipants = 0;
  List<Transaction> recentRegistrations = [];
  List<Item> upcomingEvents = [];

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await _dashboardService.getDashboard();
      final stats = (data['statistics'] as Map<String, dynamic>?) ?? {};
      totalEvents = JsonHelper.parseInt(stats['total_events']);
      pendingRegistrations =
          JsonHelper.parseInt(stats['pending_registrations']);
      approvedRegistrations =
          JsonHelper.parseInt(stats['approved_registrations']);
      openEvents = JsonHelper.parseInt(stats['open_events']);
      finishedEvents = JsonHelper.parseInt(stats['finished_events']);
      totalParticipants = JsonHelper.parseInt(stats['total_participants']);

      final rawRegs = data['recent_registrations'];
      recentRegistrations = rawRegs is List
          ? rawRegs
              .whereType<Map<String, dynamic>>()
              .map(Transaction.fromJson)
              .toList()
          : [];

      final rawEvents = data['upcoming_events'];
      upcomingEvents = rawEvents is List
          ? rawEvents
              .whereType<Map<String, dynamic>>()
              .map(Item.fromJson)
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
    totalEvents = 0;
    pendingRegistrations = 0;
    approvedRegistrations = 0;
    openEvents = 0;
    finishedEvents = 0;
    totalParticipants = 0;
    recentRegistrations = [];
    upcomingEvents = [];
    _errorMessage = null;
    notifyListeners();
  }
}
