import 'package:flutter/foundation.dart' hide Category;

import '../models/category.dart';
import '../models/item.dart';
import '../services/api_exception.dart';
import '../services/category_service.dart';
import '../services/item_service.dart';

/// Provider untuk daftar kegiatan, pencarian, filter, dan paginasi.
class ItemProvider extends ChangeNotifier {
  final ItemService _itemService;
  final CategoryService _categoryService;

  ItemProvider({
    required this._itemService,
    required this._categoryService,
  });

  List<Item> _items = [];
  List<Category> _categories = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  String? _errorMessage;
  int _currentPage = 1;
  int _lastPage = 1;

  String _search = '';
  int? _categoryId;
  String? _status;
  String? _eventDate;

  List<Item> get items => _items;
  List<Category> get categories => _categories;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  String? get errorMessage => _errorMessage;
  bool get hasMore => _currentPage < _lastPage;

  String get search => _search;
  int? get categoryId => _categoryId;
  String? get status => _status;
  String? get eventDate => _eventDate;

  bool get hasActiveFilters =>
      _search.trim().isNotEmpty ||
      _categoryId != null ||
      (_status != null && _status!.isNotEmpty) ||
      (_eventDate != null && _eventDate!.isNotEmpty);

  Future<void> loadCategories() async {
    try {
      _categories = await _categoryService.getCategories();
      notifyListeners();
    } catch (_) {
      // Abaikan jika kategori gagal dimuat di background; daftar utama tetap jalan.
    }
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
      final result = await _itemService.getItems(
        search: _search,
        categoryId: _categoryId,
        status: _status,
        eventDate: _eventDate,
        page: 1,
      );
      _items = result.data;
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
      final result = await _itemService.getItems(
        search: _search,
        categoryId: _categoryId,
        status: _status,
        eventDate: _eventDate,
        page: _currentPage + 1,
      );
      _items = [..._items, ...result.data];
      _currentPage = result.currentPage;
      _lastPage = result.lastPage;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  Future<void> applyFilters({
    String? search,
    int? categoryId,
    bool clearCategory = false,
    String? status,
    bool clearStatus = false,
    String? eventDate,
    bool clearEventDate = false,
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
    if (clearEventDate) {
      _eventDate = null;
    } else if (eventDate != null) {
      _eventDate = eventDate;
    }
    await loadInitial();
  }

  Future<void> resetFilters() async {
    _search = '';
    _categoryId = null;
    _status = null;
    _eventDate = null;
    await loadInitial();
  }
}
