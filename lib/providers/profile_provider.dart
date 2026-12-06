import 'package:flutter/foundation.dart';

import '../models/user.dart';
import '../services/api_exception.dart';
import '../services/profile_service.dart';

/// Provider untuk pembaruan profil dan upload avatar.
class ProfileProvider extends ChangeNotifier {
  final ProfileService _profileService;

  ProfileProvider({required this._profileService});

  bool _isLoading = false;
  String? _errorMessage;
  Map<String, List<String>> _fieldErrors = const {};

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

  Future<User?> updateProfile({
    required String name,
    String? phone,
    String? nim,
    String? password,
    String? avatarPath,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _fieldErrors = const {};
    notifyListeners();

    try {
      return await _profileService.updateProfile(
        name: name,
        phone: phone,
        nim: nim,
        password: password,
        avatarPath: avatarPath,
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

  Future<User?> deleteAvatar() async {
    _isLoading = true;
    _errorMessage = null;
    _fieldErrors = const {};
    notifyListeners();

    try {
      return await _profileService.deleteAvatar();
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
