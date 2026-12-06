import '../config/json_helper.dart';
import 'item.dart';
import 'transaction.dart';

/// Model detail pendaftaran yang menyimpan status kehadiran peserta.
class TransactionDetail {
  final int id;
  final int transactionId;
  final int itemId;
  final String attendanceStatus;
  final String? checkinAt;
  final Item? item;
  final Transaction? transaction;

  const TransactionDetail({
    required this.id,
    required this.transactionId,
    required this.itemId,
    required this.attendanceStatus,
    this.checkinAt,
    this.item,
    this.transaction,
  });

  factory TransactionDetail.fromJson(Map<String, dynamic> json) {
    final rawItem = json['item'];
    final rawTransaction = json['transaction'];

    return TransactionDetail(
      id: JsonHelper.parseInt(json['id']),
      transactionId: JsonHelper.parseInt(json['transaction_id']),
      itemId: JsonHelper.parseInt(json['item_id']),
      attendanceStatus:
          JsonHelper.parseNullableString(json['attendance_status']) ??
              'belum_hadir',
      checkinAt: JsonHelper.parseNullableString(json['checkin_at']),
      item: rawItem is Map<String, dynamic> ? Item.fromJson(rawItem) : null,
      transaction: rawTransaction is Map<String, dynamic>
          ? Transaction.fromJson(rawTransaction)
          : null,
    );
  }
}
