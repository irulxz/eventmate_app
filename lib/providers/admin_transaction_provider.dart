import 'package:flutter/foundation.dart';

import '../models/transaction.dart';
import '../services/api_exception.dart';
import '../services/transaction_service.dart';

/// Provider untuk daftar pendaftar, verifikasi, dan pembaruan kehadiran (Admin).
class AdminTransactionProvider extends ChangeNotifier {
  final TransactionService _transactionService;

  AdminTransactionProvider({required this._transactionService});

  List<Transaction> _transactions = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  int _currentPage = 1;
  int _lastPage = 1;

  String? _statusFilter;
  int? _itemIdFilter;
  String _registrationCode = '';

  List<Transaction> get transactions => _transactions;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  bool get hasMore => _currentPage < _lastPage;
  String? get statusFilter => _statusFilter;
  int? get itemIdFilter => _itemIdFilter;
  String get registrationCode => _registrationCode;

  Future<void> loadInitial() async {
    _isLoading = true;
    _errorMessage = null;
    _currentPage = 1;
    notifyListeners();

    try {
      final res = await _transactionService.getTransactions(
        status: _statusFilter,
        itemId: _itemIdFilter,
        registrationCode: _registrationCode,
        page: 1,
      );
      _transactions = res.data;
      _currentPage = res.currentPage;
      _lastPage = res.lastPage;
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
      final res = await _transactionService.getTransactions(
        status: _statusFilter,
        itemId: _itemIdFilter,
        registrationCode: _registrationCode,
        page: _currentPage + 1,
      );
      _transactions = [..._transactions, ...res.data];
      _currentPage = res.currentPage;
      _lastPage = res.lastPage;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<void> setFilters({
    String? status,
    bool clearStatus = false,
    int? itemId,
    bool clearItem = false,
    String? registrationCode,
  }) async {
    if (clearStatus) {
      _statusFilter = null;
    } else if (status != null) {
      _statusFilter = status;
    }
    if (clearItem) {
      _itemIdFilter = null;
    } else if (itemId != null) {
      _itemIdFilter = itemId;
    }
    if (registrationCode != null) {
      _registrationCode = registrationCode;
    }
    await loadInitial();
  }

  Future<Transaction?> verifyTransaction({
    required int id,
    required String status,
    String? adminNote,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _transactionService.verifyTransaction(
        id: id,
        status: status,
        adminNote: adminNote,
      );
      await loadInitial();
      return updated;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  void reset() {
    _transactions = [];
    _statusFilter = null;
    _itemIdFilter = null;
    _registrationCode = '';
    _currentPage = 1;
    _lastPage = 1;
    _errorMessage = null;
    notifyListeners();
  }
}
