import '../models/user.dart';
import 'api_client.dart';
import 'token_storage.dart';

/// Service untuk autentikasi (login, register, logout, dan cek profil).
class AuthService {
  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  AuthService({
    required this._apiClient,
    required this._tokenStorage,
  });

  /// Login ke POST /api/login, menyimpan token, dan mengembalikan data User.
  Future<User> login({
    required String email,
    required String password,
  }) async {
    final res = await _apiClient.post(
      '/login',
      body: {
        'email': email.trim(),
        'password': password,
      },
      withAuth: false,
    );

    final data = res['data'] as Map<String, dynamic>;
    final token = data['token']?.toString() ?? '';
    if (token.isNotEmpty) {
      await _tokenStorage.saveToken(token);
    }
    return User.fromJson(data['user'] as Map<String, dynamic>);
  }

  /// Register akun baru ke POST /api/register (tidak menyimpan token / tidak login otomatis).
  Future<String> register({
    required String name,
    required String email,
    required String password,
    String? phone,
    String? nim,
  }) async {
    final body = <String, dynamic>{
      'name': name.trim(),
      'email': email.trim(),
      'password': password,
    };
    if (phone != null && phone.trim().isNotEmpty) {
      body['phone'] = phone.trim();
    }
    if (nim != null && nim.trim().isNotEmpty) {
      body['nim'] = nim.trim();
    }

    final res = await _apiClient.post(
      '/register',
      body: body,
      withAuth: false,
    );

    return res['message']?.toString() ?? 'Registrasi berhasil. Silakan login.';
  }

  /// Mengambil profil pengguna aktif dari GET /api/profile.
  Future<User> getProfile() async {
    final res = await _apiClient.get('/profile', withAuth: true);
    return User.fromJson(res['data'] as Map<String, dynamic>);
  }

  /// Logout ke POST /api/logout lalu menghapus token lokal apa pun hasil API-nya.
  Future<void> logout() async {
    try {
      await _apiClient.post('/logout', withAuth: true);
    } catch (_) {
      // Tetap hapus token lokal meskipun request logout gagal/token sudah kedaluwarsa.
    } finally {
      await _tokenStorage.clearToken();
    }
  }
}
