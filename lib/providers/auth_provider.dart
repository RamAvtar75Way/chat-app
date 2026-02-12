
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/user_service.dart';

class AuthProvider with ChangeNotifier {
  final AuthService _authService = AuthService();
  final NotificationService _notificationService = NotificationService();
  final UserService _userService = UserService();
  User? _user;
  bool _isLoading = false;

  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _user != null;

  AuthProvider() {
    _init();
  }

  Future<void> _init() async {
    await _notificationService.initialize();
    _authService.authStateChanges.listen((User? user) async {
      _user = user;
      if (user != null) {
        try {
          String? token = await _notificationService.getDeviceToken();
          await _userService.saveToken(user.uid, token);
          await _userService.updateUserStatus(user.uid, true);
        } catch (e) {
          debugPrint('Error getting device token: $e');
          // Start status updates even if token fails
          await _userService.updateUserStatus(user.uid, true);
        }
      }
      notifyListeners();
    });
  }

  void setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  Future<void> signIn(String email, String password) async {
    try {
      setLoading(true);
      await _authService.signIn(email, password);
    } catch (e) {
      rethrow;
    } finally {
      setLoading(false);
    }
  }

  Future<void> signUp(String email, String password) async {
    try {
      setLoading(true);
      await _authService.signUp(email, password);
    } catch (e) {
      rethrow;
    } finally {
      setLoading(false);
    }
  }

  Future<void> signOut() async {
    if (_user != null) {
      try {
        await _userService.updateUserStatus(_user!.uid, false);
      } catch (e) {
        debugPrint('Error updating user status: $e');
      }
    }
    await _authService.signOut();
  }
}
