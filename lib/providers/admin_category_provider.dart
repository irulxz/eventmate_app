import 'package:flutter/foundation.dart' hide Category;

import '../models/category.dart';
import '../services/api_exception.dart';
import '../services/category_service.dart';

/// Provider untuk CRUD Kategori oleh Admin.
class AdminCategoryProvider extends ChangeNotifier {
  final CategoryService _categoryService;

  AdminCategoryProvider({required this._categoryService});

  List<Category> _categories = [];
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  Map<String, List<String>> _fieldErrors = const {};

  List<Category> get categories => _categories;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  Map<String, List<String>> get fieldErrors => _fieldErrors;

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
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _categories = await _categoryService.getCategories();
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createCategory({
    required String name,
    String? description,
  }) async {
    _isSubmitting = true;
    clearErrors();
    notifyListeners();

    try {
      await _categoryService.createCategory(
        name: name,
        description: description,
      );
      await loadCategories();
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

  Future<bool> updateCategory({
    required int id,
    required String name,
    String? description,
  }) async {
    _isSubmitting = true;
    clearErrors();
    notifyListeners();

    try {
      await _categoryService.updateCategory(
        id: id,
        name: name,
        description: description,
      );
      await loadCategories();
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

  Future<String?> deleteCategory(int id) async {
    _isSubmitting = true;
    notifyListeners();

    try {
      final msg = await _categoryService.deleteCategory(id);
      await loadCategories();
      return msg;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
