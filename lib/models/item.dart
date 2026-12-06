import '../config/date_helper.dart';
import '../config/json_helper.dart';
import 'category.dart';
import 'user.dart';

/// Model kegiatan kampus (items).
class Item {
  final int id;
  final int categoryId;
  final int? createdBy;
  final String title;
  final String? description;
  final String? speaker;
  final String location;
  final String eventDate;
  final String startTime;
  final String? endTime;
  final int quota;
  final String registrationDeadline;
  final String? poster;
  final String status;
  final int? approvedCount;
  final int? remainingQuota;
  final Category? category;
  final User? creator;
  final String? createdAt;
  final String? updatedAt;

  const Item({
    required this.id,
    required this.categoryId,
    this.createdBy,
    required this.title,
    this.description,
    this.speaker,
    required this.location,
    required this.eventDate,
    required this.startTime,
    this.endTime,
    required this.quota,
    required this.registrationDeadline,
    this.poster,
    required this.status,
    this.approvedCount,
    this.remainingQuota,
    this.category,
    this.creator,
    this.createdAt,
    this.updatedAt,
  });

  /// Mengembalikan waktu mulai dalam format HH:mm (untuk form) atau HH.mm (tampilan).
  String get normalizedStartTime => DateHelper.normalizeTimeColon(startTime);
  String? get normalizedEndTime =>
      endTime != null ? DateHelper.normalizeTimeColon(endTime) : null;

  factory Item.fromJson(Map<String, dynamic> json) {
    final rawCategory = json['category'];
    final rawCreator = json['creator'];

    return Item(
      id: JsonHelper.parseInt(json['id']),
      categoryId: JsonHelper.parseInt(json['category_id']),
      createdBy: JsonHelper.parseNullableInt(json['created_by']),
      title: JsonHelper.parseNullableString(json['title']) ?? '',
      description: JsonHelper.parseNullableString(json['description']),
      speaker: JsonHelper.parseNullableString(json['speaker']),
      location: JsonHelper.parseNullableString(json['location']) ?? '',
      eventDate: JsonHelper.parseNullableString(json['event_date']) ?? '',
      startTime: DateHelper.normalizeTimeColon(
        JsonHelper.parseNullableString(json['start_time']),
      ),
      endTime: json['end_time'] != null
          ? DateHelper.normalizeTimeColon(
              JsonHelper.parseNullableString(json['end_time']),
            )
          : null,
      quota: JsonHelper.parseInt(json['quota']),
      registrationDeadline:
          JsonHelper.parseNullableString(json['registration_deadline']) ?? '',
      poster: JsonHelper.parseNullableString(json['poster']),
      status: JsonHelper.parseNullableString(json['status']) ?? 'open',
      approvedCount: JsonHelper.parseNullableInt(json['approved_count']),
      remainingQuota: JsonHelper.parseNullableInt(json['remaining_quota']),
      category: rawCategory is Map<String, dynamic>
          ? Category.fromJson(rawCategory)
          : null,
      creator:
          rawCreator is Map<String, dynamic> ? User.fromJson(rawCreator) : null,
      createdAt: JsonHelper.parseNullableString(json['created_at']),
      updatedAt: JsonHelper.parseNullableString(json['updated_at']),
    );
  }
}
