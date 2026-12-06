import '../models/item.dart';
import '../models/paginated.dart';
import 'api_client.dart';

/// Service untuk daftar, detail, dan pengelolaan kegiatan kampus (items).
class ItemService {
  final ApiClient _apiClient;

  ItemService({required this._apiClient});

  Future<Paginated<Item>> getItems({
    String? search,
    int? categoryId,
    String? status,
    String? eventDate,
    String sortBy = 'event_date',
    String sortOrder = 'asc',
    int perPage = 10,
    int page = 1,
  }) async {
    final res = await _apiClient.get(
      '/items',
      queryParams: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        'category_id': ?categoryId,
        if (status != null && status.isNotEmpty) 'status': status,
        if (eventDate != null && eventDate.isNotEmpty) 'event_date': eventDate,
        'sort_by': sortBy,
        'sort_order': sortOrder,
        'per_page': perPage,
        'page': page,
      },
      withAuth: false,
    );

    return Paginated.fromJson(
      res['data'] as Map<String, dynamic>,
      Item.fromJson,
    );
  }

  Future<Item> getItemDetail(int id) async {
    final res = await _apiClient.get('/items/$id', withAuth: false);
    return Item.fromJson(res['data'] as Map<String, dynamic>);
  }

  /// Tambah kegiatan baru (Admin) menggunakan multipart agar bisa mengunggah poster.
  Future<Item> createItem({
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
    String status = 'open',
    String? posterPath,
  }) async {
    final fields = <String, String>{
      'category_id': categoryId.toString(),
      'title': title.trim(),
      'location': location.trim(),
      'event_date': eventDate,
      'start_time': startTime,
      'quota': quota.toString(),
      'registration_deadline': registrationDeadline,
      'status': status,
      if (description != null && description.trim().isNotEmpty)
        'description': description.trim(),
      if (speaker != null && speaker.trim().isNotEmpty)
        'speaker': speaker.trim(),
      if (endTime != null && endTime.trim().isNotEmpty) 'end_time': endTime,
    };

    final res = await _apiClient.postMultipart(
      '/admin/items',
      fields: fields,
      fileField: posterPath != null ? 'poster' : null,
      filePath: posterPath,
      withAuth: true,
    );
    return Item.fromJson(res['data'] as Map<String, dynamic>);
  }

  /// Perbarui kegiatan (Admin) menggunakan POST multipart agar poster bisa diunggah.
  Future<Item> updateItem({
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
    final fields = <String, String>{
      'category_id': categoryId.toString(),
      'title': title.trim(),
      'description': description?.trim() ?? '',
      'speaker': speaker?.trim() ?? '',
      'location': location.trim(),
      'event_date': eventDate,
      'start_time': startTime,
      if (endTime != null && endTime.trim().isNotEmpty) 'end_time': endTime,
      'quota': quota.toString(),
      'registration_deadline': registrationDeadline,
      'status': status,
    };

    final res = await _apiClient.postMultipart(
      '/admin/items/$id',
      fields: fields,
      fileField: posterPath != null ? 'poster' : null,
      filePath: posterPath,
      withAuth: true,
    );
    return Item.fromJson(res['data'] as Map<String, dynamic>);
  }

  Future<String> deleteItem(int id) async {
    final res = await _apiClient.delete('/admin/items/$id', withAuth: true);
    return res['message']?.toString() ?? 'Kegiatan berhasil dihapus';
  }

  /// Menghapus poster kegiatan dari server (DELETE /api/admin/items/{id}/poster).
  Future<Item> deletePoster(int id) async {
    final res =
        await _apiClient.delete('/admin/items/$id/poster', withAuth: true);
    return Item.fromJson(res['data'] as Map<String, dynamic>);
  }
}
