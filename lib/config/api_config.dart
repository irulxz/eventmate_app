/// Konfigurasi alamat API dan host untuk gambar.
class ApiConfig {
  ApiConfig._();

  /// Host server Laravel untuk emulator Android (10.0.2.2 mengarah ke localhost host).
  static const String hostUrl = 'http://192.168.0.104:8000';

  /// Base URL seluruh endpoint REST API.
  static const String baseUrl = '$hostUrl/api';

  /// Membentuk URL lengkap untuk file gambar (poster/avatar) dari path relatif Laravel.
  /// Mengembalikan null jika path kosong agar UI bisa menampilkan placeholder.
  static String? imageUrl(String? path) {
    if (path == null) return null;
    final trimmed = path.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final cleanPath = trimmed.startsWith('/') ? trimmed.substring(1) : trimmed;
    return '$hostUrl/storage/$cleanPath';
  }
}
