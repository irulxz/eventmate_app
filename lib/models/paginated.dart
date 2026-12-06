import '../config/json_helper.dart';

/// Pembungkus hasil paginasi standar Laravel (`data.data`, `current_page`, `last_page`).
class Paginated<T> {
  final List<T> data;
  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;

  const Paginated({
    required this.data,
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
  });

  bool get hasMore => currentPage < lastPage;

  factory Paginated.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromItemJson,
  ) {
    final rawList = json['data'];
    final items = rawList is List
        ? rawList
            .whereType<Map<String, dynamic>>()
            .map(fromItemJson)
            .toList()
        : <T>[];

    return Paginated<T>(
      data: items,
      currentPage: JsonHelper.parseInt(json['current_page'], defaultValue: 1),
      lastPage: JsonHelper.parseInt(json['last_page'], defaultValue: 1),
      perPage: JsonHelper.parseInt(json['per_page'], defaultValue: 10),
      total: JsonHelper.parseInt(json['total']),
    );
  }
}
