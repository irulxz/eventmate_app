import '../models/category.dart';
import 'api_client.dart';

/// Service untuk kategori kegiatan (publik & admin).
class CategoryService {
  final ApiClient _apiClient;

  CategoryService({required this._apiClient});

  Future<List<Category>> getCategories() async {
    final res = await _apiClient.get('/categories', withAuth: false);
    final rawList = res['data'];
    if (rawList is! List) return [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map(Category.fromJson)
        .toList();
  }

  Future<Category> getCategoryDetail(int id) async {
    final res = await _apiClient.get('/categories/$id', withAuth: false);
    return Category.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<Category> createCategory({
    required String name,
    String? description,
  }) async {
    final res = await _apiClient.post(
      '/admin/categories',
      body: {
        'name': name.trim(),
        if (description != null && description.trim().isNotEmpty)
          'description': description.trim(),
      },
      withAuth: true,
    );
    return Category.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<Category> updateCategory({
    required int id,
    required String name,
    String? description,
  }) async {
    final res = await _apiClient.put(
      '/admin/categories/$id',
      body: {
        'name': name.trim(),
        'description': description?.trim(),
      },
      withAuth: true,
    );
    return Category.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<String> deleteCategory(int id) async {
    final res = await _apiClient.delete('/admin/categories/$id', withAuth: true);
    return res['message']?.toString() ?? 'Kategori berhasil dihapus';
  }
}
