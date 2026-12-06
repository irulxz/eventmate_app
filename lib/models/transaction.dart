import '../config/json_helper.dart';
import 'transaction_detail.dart';
import 'user.dart';

/// Model transaksi pendaftaran kegiatan.
class Transaction {
  final int id;
  final int userId;
  final int? verifiedBy;
  final String registrationCode;
  final String? registeredAt;
  final String status;
  final String? notes;
  final String? adminNote;
  final String? verifiedAt;
  final User? user;
  final User? verifier;
  final List<TransactionDetail> details;

  const Transaction({
    required this.id,
    required this.userId,
    this.verifiedBy,
    required this.registrationCode,
    this.registeredAt,
    required this.status,
    this.notes,
    this.adminNote,
    this.verifiedAt,
    this.user,
    this.verifier,
    required this.details,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) {
    final rawUser = json['user'];
    final rawVerifier = json['verifier'];
    final rawDetails = json['details'];

    final details = rawDetails is List
        ? rawDetails
            .whereType<Map<String, dynamic>>()
            .map(TransactionDetail.fromJson)
            .toList()
        : <TransactionDetail>[];

    return Transaction(
      id: JsonHelper.parseInt(json['id']),
      userId: JsonHelper.parseInt(json['user_id']),
      verifiedBy: JsonHelper.parseNullableInt(json['verified_by']),
      registrationCode:
          JsonHelper.parseNullableString(json['registration_code']) ?? '',
      registeredAt: JsonHelper.parseNullableString(json['registered_at']),
      status: JsonHelper.parseNullableString(json['status']) ?? 'pending',
      notes: JsonHelper.parseNullableString(json['notes']),
      adminNote: JsonHelper.parseNullableString(json['admin_note']),
      verifiedAt: JsonHelper.parseNullableString(json['verified_at']),
      user: rawUser is Map<String, dynamic> ? User.fromJson(rawUser) : null,
      verifier: rawVerifier is Map<String, dynamic>
          ? User.fromJson(rawVerifier)
          : null,
      details: details,
    );
  }
}
