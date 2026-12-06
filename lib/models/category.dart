import '../config/json_helper.dart';
import 'item.dart';

/// Model kategori kegiatan kampus.
class Category {
  final int id;
  final String name;
  final String? description;
  final int? itemsCount;
  final List<Item>? items;
  final String? createdAt;
  final String? updatedAt;

  const Category({
    required this.id,
    required this.name,
    this.description,
    this.itemsCount,
    this.items,
    this.createdAt,
    this.updatedAt,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    List<Item>? parsedItems;
    if (rawItems is List) {
      parsedItems = rawItems
          .whereType<Map<String, dynamic>>()
          .map(Item.fromJson)
          .toList();
    }

    return Category(
      id: JsonHelper.parseInt(json['id']),
      name: JsonHelper.parseNullableString(json['name']) ?? '',
      description: JsonHelper.parseNullableString(json['description']),
      itemsCount: JsonHelper.parseNullableInt(json['items_count']),
      items: parsedItems,
      createdAt: JsonHelper.parseNullableString(json['created_at']),
      updatedAt: JsonHelper.parseNullableString(json['updated_at']),
    );
  }
}
