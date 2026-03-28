import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mini_taskhub/services/supabase_service.dart';
import 'package:mini_taskhub/models/profile_model.dart';
import 'package:mini_taskhub/main.dart';
import 'package:mini_taskhub/screens/reset_password_screen.dart';

class AuthProvider extends ChangeNotifier {
  final SupabaseService _service = SupabaseService.instance;

  bool _isEmailLoading = false;
  bool _isGoogleLoading = false;
  String? _error;
  Profile? _profile;
  StreamSubscription<AuthState>? _authSub;

  bool get isEmailLoading => _isEmailLoading;
  bool get isGoogleLoading => _isGoogleLoading;
  String? get error => _error;
  Profile? get profile => _profile;
  User? get user => _service.currentUser;
  bool get isAuthenticated => user != null;
  String get displayName =>
      _profile?.fullName ?? user?.email?.split('@').first ?? 'User';

  AuthProvider() {
    _authSub = _service.authStateChanges.listen((state) {
      if (state.event == AuthChangeEvent.passwordRecovery) {
        // App opened via password recovery deep link.
        final context = navigatorKey.currentContext;
        if (context != null) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const ResetPasswordScreen()),
            (route) => false,
          );
        }
      }

      if (state.session != null) {
        _loadProfile();
      } else {
        _profile = null;
      }
      notifyListeners();
    });
    if (isAuthenticated) _loadProfile();
  }

  Future<void> _loadProfile() async {
    final userId = _service.currentUserId;
    if (userId == null) return;
    _profile = await _service.getProfile(userId);
    notifyListeners();
  }

  Future<bool> signIn(String email, String password) async {
    _setEmailLoading(true);
    _error = null;
    try {
      await _service.signIn(email: email, password: password);
      await _loadProfile();
      _setEmailLoading(false);
      return true;
    } on AuthException catch (e) {
      _error = e.message;
      _setEmailLoading(false);
      return false;
    } catch (e) {
      _error = 'An unexpected error occurred';
      _setEmailLoading(false);
      return false;
    }
  }

  Future<bool> signUp(
    String email,
    String password,
    String fullName, {
    String? username,
  }) async {
    _setEmailLoading(true);
    _error = null;
    try {
      await _service.signUp(
        email: email,
        password: password,
        fullName: fullName,
        username: username,
      );
      await _loadProfile();
      _setEmailLoading(false);
      return true;
    } on AuthException catch (e) {
      _error = e.message;
      _setEmailLoading(false);
      return false;
    } catch (e) {
      _error = 'An unexpected error occurred';
      _setEmailLoading(false);
      return false;
    }
  }

  Future<bool> updateUsername(String username) async {
    final userId = _service.currentUserId;
    if (userId == null) return false;
    try {
      await _service.updateUsername(userId, username);
      await _loadProfile();
      return true;
    } catch (e) {
      _error = 'Failed to set username';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateProfileUrl(String url) async {
    final userId = _service.currentUserId;
    if (userId == null) return false;
    try {
      await _service.updateAvatar(userId, url);
      await _loadProfile();
      return true;
    } catch (e) {
      _error = 'Failed to set avatar';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateProfileData({String? fullName, String? username, String? avatarUrl}) async {
    final userId = _service.currentUserId;
    if (userId == null) return false;
    try {
      await _service.updateProfileData(userId, fullName: fullName, username: username, avatarUrl: avatarUrl);
      await _loadProfile();
      return true;
    } catch (e) {
      _error = 'Failed to update profile data';
      notifyListeners();
      return false;
    }
  }

  Future<bool> isUsernameAvailable(String username) async {
    return _service.isUsernameAvailable(username);
  }

  Future<bool> signInWithGoogle() async {
    if (_isGoogleLoading) return false;
    _setGoogleLoading(true);
    _error = null;
    try {
      final success = await _service.signInWithGoogle();
      if (success) {
        await _loadProfile();
      }
      _setGoogleLoading(false);
      return success;
    } catch (e) {
      _error = 'Google sign-in failed';
      _setGoogleLoading(false);
      return false;
    }
  }

  Future<void> signOut() async {
    await _service.signOut();
    _profile = null;
    notifyListeners();
  }

  /// Sends a Supabase password-reset email for [email].
  /// Returns true on success, false on error (sets [error]).
  Future<bool> sendPasswordReset(String email) async {
    _error = null;
    _isEmailLoading = true;
    notifyListeners();
    try {
      await _service.sendPasswordReset(email);
      _isEmailLoading = false;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _error = e.message;
      _isEmailLoading = false;
      notifyListeners();
      return false;
    } catch (_) {
      _error = 'Failed to send reset email. Please try again.';
      _isEmailLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Updates the current user's password in-session (used after recovery link).
  Future<bool> updatePassword(String newPassword) async {
    _error = null;
    notifyListeners();
    try {
      await SupabaseService.instance.updatePassword(newPassword);
      return true;
    } on AuthException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    } catch (_) {
      _error = 'Failed to update password. Please try again.';
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void _setEmailLoading(bool value) {
    _isEmailLoading = value;
    notifyListeners();
  }

  void _setGoogleLoading(bool value) {
    _isGoogleLoading = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
