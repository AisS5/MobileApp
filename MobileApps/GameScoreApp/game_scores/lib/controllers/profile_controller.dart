import 'package:flutter/foundation.dart';
import '../models/user_profiles.dart';
import '../repositories/profile_repo.dart';

class ProfileController extends ChangeNotifier {
  final ProfileRepository _profileRepository;

  ProfileController(this._profileRepository);

  UserProfile? _userProfile;
  bool _isLoading = false;
  String? _errorMessage;

  UserProfile? get userProfile => _userProfile;
  String? get username => _userProfile?.username;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetchUserProfile() async {
    _userProfile = await _profileRepository.fetchProfile();
    notifyListeners();
  }

  Future<void> loadUserProfile() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await fetchUserProfile();
    } catch (e) {
      _errorMessage = 'Failed to load user profile: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> isUsernameTaken(String username) async {
    return await _profileRepository.isUsernameTaken(username);
  }

  Future<void> updateUsername(String username) async {
    if (_userProfile == null) return;
    _userProfile = await _profileRepository.updateUsername(
      userId: _userProfile!.id,
      username: username,
    );
    notifyListeners();
  }

  void clear() {
    _userProfile = null;
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }
}