import 'package:flutter/foundation.dart';

import '../models/transaction.dart';
import '../services/api_exception.dart';
import '../services/transaction_service.dart';

/// Provider untuk riwayat pendaftaran peserta (dan pembuatan/pembatalan pendaftaran).
class TransactionProvider extends ChangeNotifier {
  final TransactionService _transactionService;

  TransactionProvider({required this._transactionService});

  List<Transaction> _transactions = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  int _currentPage = 1;
  int _lastPage = 1;

  String? _statusFilter;
  String _registrationCode = '';

  List<Transaction> get transactions => _transactions;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  bool get hasMore => _currentPage < _lastPage;
  String? get statusFilter => _statusFilter;
  String get registrationCode => _registrationCode;

  Future<void> loadInitial() async {
    _isLoading = true;
    _errorMessage = null;
    _currentPage = 1;
    notifyListeners();

    try {
      final result = await _transactionService.getTransactions(
        status: _statusFilter,
        registrationCode: _registrationCode,
        page: 1,
      );
      _transactions = result.data;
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
      final result = await _transactionService.getTransactions(
        status: _statusFilter,
        registrationCode: _registrationCode,
        page: _currentPage + 1,
      );
      _transactions = [..._transactions, ...result.data];
      _currentPage = result.currentPage;
      _lastPage = result.lastPage;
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
    String? registrationCode,
  }) async {
    if (clearStatus) {
      _statusFilter = null;
    } else if (status != null) {
      _statusFilter = status;
    }
    if (registrationCode != null) {
      _registrationCode = registrationCode;
    }
    await loadInitial();
  }

  Future<Transaction?> registerEvent({
    required int itemId,
    String? notes,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final created = await _transactionService.createTransaction(
        itemId: itemId,
        notes: notes,
      );
      return created;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<Transaction?> cancelTransaction(int id) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _transactionService.cancelTransaction(id);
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
    _registrationCode = '';
    _currentPage = 1;
    _lastPage = 1;
    _errorMessage = null;
    notifyListeners();
  }
}
