import 'package:flutter/foundation.dart';

import '../models/user.dart';
import '../services/api_exception.dart';
import '../services/auth_service.dart';
import '../services/token_storage.dart';

/// Status pengecekan sesi awal di SplashScreen.
enum SplashCheckResult {
  authenticated,
  unauthenticated,
  networkError,
}

/// Provider untuk mengelola status autentikasi, user aktif, dan error form.
class AuthProvider extends ChangeNotifier {
  final AuthService _authService;
  final TokenStorage _tokenStorage;

  AuthProvider({
    required this._authService,
    required this._tokenStorage,
  });

  User? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;
  Map<String, List<String>> _fieldErrors = const {};

  User? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  Map<String, List<String>> get fieldErrors => _fieldErrors;

  String? fieldError(String field) {
    final list = _fieldErrors[field];
    if (list == null || list.isEmpty) return null;
    return list.first;
  }

  void clearErrors() {
    _errorMessage = null;
    _fieldErrors = const {};
    notifyListeners();
  }

  /// Mengecek apakah ada token tersimpan dan masih valid via GET /api/profile.
  Future<SplashCheckResult> checkSession() async {
    _errorMessage = null;
    final token = await _tokenStorage.getToken();
    if (token == null || token.isEmpty) {
      _currentUser = null;
      return SplashCheckResult.unauthenticated;
    }

    try {
      _currentUser = await _authService.getProfile();
      notifyListeners();
      return SplashCheckResult.authenticated;
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        _currentUser = null;
        notifyListeners();
        return SplashCheckResult.unauthenticated;
      }
      _errorMessage = e.message;
      notifyListeners();
      return SplashCheckResult.networkError;
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _fieldErrors = const {};
    notifyListeners();

    try {
      _currentUser = await _authService.login(email: email, password: password);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _fieldErrors = e.fieldErrors;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> register({
    required String name,
    required String email,
    required String password,
    String? phone,
    String? nim,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _fieldErrors = const {};
    notifyListeners();

    try {
      return await _authService.register(
        name: name,
        email: email,
        password: password,
        phone: phone,
        nim: nim,
      );
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _fieldErrors = e.fieldErrors;
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();
    try {
      await _authService.logout();
      _currentUser = null;
      _errorMessage = null;
      _fieldErrors = const {};
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Dipanggil saat interceptor 401 mendeteksi token tidak valid di tengah sesi.
  void clearSessionLocally() {
    _currentUser = null;
    _errorMessage = null;
    _fieldErrors = const {};
    notifyListeners();
  }

  void updateUser(User user) {
    _currentUser = user;
    notifyListeners();
  }
}
