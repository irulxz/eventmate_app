import '../config/json_helper.dart';

/// Model pengguna (admin maupun peserta/user).
class User {
  final int id;
  final String name;
  final String email;
  final String? phone;
  final String? nim;
  final String role;
  final String? avatar;
  final String? createdAt;
  final String? updatedAt;

  const User({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.nim,
    required this.role,
    this.avatar,
    this.createdAt,
    this.updatedAt,
  });

  bool get isAdmin => role.toLowerCase() == 'admin';

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: JsonHelper.parseInt(json['id']),
      name: JsonHelper.parseNullableString(json['name']) ?? '',
      email: JsonHelper.parseNullableString(json['email']) ?? '',
      phone: JsonHelper.parseNullableString(json['phone']),
      nim: JsonHelper.parseNullableString(json['nim']),
      role: JsonHelper.parseNullableString(json['role']) ?? 'user',
      avatar: JsonHelper.parseNullableString(json['avatar']),
      createdAt: JsonHelper.parseNullableString(json['created_at']),
      updatedAt: JsonHelper.parseNullableString(json['updated_at']),
    );
  }
}
