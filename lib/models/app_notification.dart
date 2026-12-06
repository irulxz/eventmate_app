import '../config/json_helper.dart';
import 'item.dart';
import 'transaction.dart';

/// Model notifikasi pengguna.
class AppNotification {
  final int id;
  final int userId;
  final int? itemId;
  final int? transactionId;
  final String title;
  final String message;
  final String? type;
  final bool isRead;
  final String? createdAt;
  final String? updatedAt;
  final Item? item;
  final Transaction? transaction;

  const AppNotification({
    required this.id,
    required this.userId,
    this.itemId,
    this.transactionId,
    required this.title,
    required this.message,
    this.type,
    required this.isRead,
    this.createdAt,
    this.updatedAt,
    this.item,
    this.transaction,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final rawItem = json['item'];
    final rawTransaction = json['transaction'];

    return AppNotification(
      id: JsonHelper.parseInt(json['id']),
      userId: JsonHelper.parseInt(json['user_id']),
      itemId: JsonHelper.parseNullableInt(json['item_id']),
      transactionId: JsonHelper.parseNullableInt(json['transaction_id']),
      title: JsonHelper.parseNullableString(json['title']) ?? '',
      message: JsonHelper.parseNullableString(json['message']) ?? '',
      type: JsonHelper.parseNullableString(json['type']),
      isRead: JsonHelper.parseBool(json['is_read']),
      createdAt: JsonHelper.parseNullableString(json['created_at']),
      updatedAt: JsonHelper.parseNullableString(json['updated_at']),
      item: rawItem is Map<String, dynamic> ? Item.fromJson(rawItem) : null,
      transaction: rawTransaction is Map<String, dynamic>
          ? Transaction.fromJson(rawTransaction)
          : null,
    );
  }
}
