import 'package:flutter/foundation.dart' hide Category;

import '../models/category.dart';
import '../models/item.dart';
import '../services/api_exception.dart';
import '../services/category_service.dart';
import '../services/item_service.dart';

/// Provider untuk CRUD Kegiatan + Upload Poster oleh Admin.
class AdminItemProvider extends ChangeNotifier {
  final ItemService _itemService;
  final CategoryService _categoryService;

  AdminItemProvider({
    required this._itemService,
    required this._categoryService,
  });

  List<Item> _items = [];
  List<Category> _categories = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  Map<String, List<String>> _fieldErrors = const {};
  int _currentPage = 1;
  int _lastPage = 1;

  String _search = '';
  int? _categoryId;
  String? _status;

  List<Item> get items => _items;
  List<Category> get categories => _categories;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  Map<String, List<String>> get fieldErrors => _fieldErrors;
  bool get hasMore => _currentPage < _lastPage;
  String get search => _search;
  int? get categoryId => _categoryId;
  String? get status => _status;

  String? fieldError(String field) {
    final list = _fieldErrors[field];
    if (list == null || list.isEmpty) return null;
    return list.first;
  }

  void clearErrors() {
    _errorMessage = null;
    _fieldErrors = const {};
  }

  Future<void> loadCategories() async {
    try {
      _categories = await _categoryService.getCategories();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> loadInitial() async {
    _isLoading = true;
    _errorMessage = null;
    _currentPage = 1;
    notifyListeners();

    try {
      if (_categories.isEmpty) {
        await loadCategories();
      }
      final res = await _itemService.getItems(
        search: _search,
        categoryId: _categoryId,
        status: _status,
        page: 1,
      );
      _items = res.data;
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
      final res = await _itemService.getItems(
        search: _search,
        categoryId: _categoryId,
        status: _status,
        page: _currentPage + 1,
      );
      _items = [..._items, ...res.data];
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
    String? search,
    int? categoryId,
    bool clearCategory = false,
    String? status,
    bool clearStatus = false,
  }) async {
    if (search != null) _search = search;
    if (clearCategory) {
      _categoryId = null;
    } else if (categoryId != null) {
      _categoryId = categoryId;
    }
    if (clearStatus) {
      _status = null;
    } else if (status != null) {
      _status = status;
    }
    await loadInitial();
  }

  Future<bool> createItem({
    required int categoryId,
    required String title,
    String? description,
    String? speaker,
    required String location,
    required String eventDate,
    required String startTime,
    String? endTime,
    required int quota,
    required String registrationDeadline,
    required String status,
    String? posterPath,
  }) async {
    _isSubmitting = true;
    clearErrors();
    notifyListeners();

    try {
      await _itemService.createItem(
        categoryId: categoryId,
        title: title,
        description: description,
        speaker: speaker,
        location: location,
        eventDate: eventDate,
        startTime: startTime,
        endTime: endTime,
        quota: quota,
        registrationDeadline: registrationDeadline,
        status: status,
        posterPath: posterPath,
      );
      await loadInitial();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _fieldErrors = e.fieldErrors;
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> updateItem({
    required int id,
    required int categoryId,
    required String title,
    String? description,
    String? speaker,
    required String location,
    required String eventDate,
    required String startTime,
    String? endTime,
    required int quota,
    required String registrationDeadline,
    required String status,
    String? posterPath,
  }) async {
    _isSubmitting = true;
    clearErrors();
    notifyListeners();

    try {
      await _itemService.updateItem(
        id: id,
        categoryId: categoryId,
        title: title,
        description: description,
        speaker: speaker,
        location: location,
        eventDate: eventDate,
        startTime: startTime,
        endTime: endTime,
        quota: quota,
        registrationDeadline: registrationDeadline,
        status: status,
        posterPath: posterPath,
      );
      await loadInitial();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _fieldErrors = e.fieldErrors;
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<String?> deleteItem(int id) async {
    _isSubmitting = true;
    notifyListeners();

    try {
      final msg = await _itemService.deleteItem(id);
      await loadInitial();
      return msg;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<Item?> deletePoster(int id) async {
    _isSubmitting = true;
    clearErrors();
    notifyListeners();

    try {
      final updated = await _itemService.deletePoster(id);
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
}
