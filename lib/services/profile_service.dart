import '../models/user.dart';
import 'api_client.dart';

/// Service untuk pembaruan profil dan upload avatar (POST /api/profile).
class ProfileService {
  final ApiClient _apiClient;

  ProfileService({required this._apiClient});

  Future<User> updateProfile({
    required String name,
    String? phone,
    String? nim,
    String? password,
    String? avatarPath,
  }) async {
    final fields = <String, String>{
      'name': name.trim(),
      'phone': phone?.trim() ?? '',
      'nim': nim?.trim() ?? '',
      if (password != null && password.isNotEmpty) 'password': password,
    };

    final res = await _apiClient.postMultipart(
      '/profile',
      fields: fields,
      fileField: avatarPath != null ? 'avatar' : null,
      filePath: avatarPath,
      withAuth: true,
    );

    return User.fromJson(res['data'] as Map<String, dynamic>);
  }

  /// Menghapus foto avatar profil dari server (DELETE /api/profile/avatar).
  Future<User> deleteAvatar() async {
    final res = await _apiClient.delete('/profile/avatar', withAuth: true);
    return User.fromJson(res['data'] as Map<String, dynamic>);
  }
}
