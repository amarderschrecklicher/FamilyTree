import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/app_user.dart';

class AuthProvider extends ChangeNotifier {
  final _uuid = const Uuid();
  AppUser? _currentUser;
  final Map<String, AppUser> _users = {};
  final Map<String, String> _credentials = {}; // email -> password

  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  Future<String?> register({
    required String displayName,
    required String email,
    required String password,
    String? phone,
    DateTime? dateOfBirth,
    String? bio,
  }) async {
    if (_credentials.containsKey(email)) {
      return 'Email already registered';
    }
    final id = _uuid.v4();
    final user = AppUser(
      id: id,
      displayName: displayName,
      email: email,
      phone: phone,
      dateOfBirth: dateOfBirth,
      bio: bio,
      createdAt: DateTime.now(),
    );
    _users[id] = user;
    _credentials[email] = password;
    _currentUser = user;
    notifyListeners();
    return null;
  }

  Future<String?> login(String email, String password) async {
    if (!_credentials.containsKey(email)) {
      return 'No account found with this email';
    }
    if (_credentials[email] != password) {
      return 'Invalid password';
    }
    _currentUser = _users.values.firstWhere((u) => u.email == email);
    notifyListeners();
    return null;
  }

  void logout() {
    _currentUser = null;
    notifyListeners();
  }

  void updateProfile({
    String? displayName,
    String? phone,
    String? bio,
    DateTime? dateOfBirth,
  }) {
    if (_currentUser == null) return;
    if (displayName != null) _currentUser!.displayName = displayName;
    if (phone != null) _currentUser!.phone = phone;
    if (bio != null) _currentUser!.bio = bio;
    if (dateOfBirth != null) _currentUser!.dateOfBirth = dateOfBirth;
    notifyListeners();
  }

  AppUser? getUserById(String id) => _users[id];
}
