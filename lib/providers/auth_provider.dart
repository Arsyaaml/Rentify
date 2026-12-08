import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? authService})
      : _authService = authService ?? AuthService();

  static const _reminderPrefKey = 'rentify_return_reminder_enabled';

  final AuthService _authService;
  StreamSubscription<AuthState>? _authSub;

  UserProfile? _profile;
  bool _isLoading = false;
  String? _error;
  bool _reminderEnabled = true;
  bool _isPasswordRecovery = false;
  bool _awaitingOAuthCallback = false;

  UserProfile? get profile => _profile;
  bool get isLoggedIn => _profile != null;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get reminderEnabled => _reminderEnabled;
  bool get isPasswordRecovery => _isPasswordRecovery;
  bool get awaitingOAuthCallback => _awaitingOAuthCallback;
  String get currentUserId => _profile?.id ?? 'local-user';

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _reminderEnabled = prefs.getBool(_reminderPrefKey) ?? true;

    _profile = _authService.getCurrentProfile();
    _authSub?.cancel();
    _authSub = _authService.authStateChanges?.listen((state) async {
      if (state.event == AuthChangeEvent.passwordRecovery) {
        _isPasswordRecovery = true;
        _awaitingOAuthCallback = false;
        final user = state.session?.user;
        if (user != null) {
          _profile = await _authService.fetchOrSyncProfile(user);
        }
        notifyListeners();
        return;
      }

      final user = state.session?.user;
      if (user == null) {
        _profile = null;
        _isPasswordRecovery = false;
      } else {
        _awaitingOAuthCallback = false;
        _profile = await _authService.fetchOrSyncProfile(user);
      }
      notifyListeners();
    });
    notifyListeners();
  }

  Future<bool> signInWithEmail(String email, String password) async {
    _setLoading(true);
    _error = null;
    _awaitingOAuthCallback = false;
    try {
      _profile = await _authService.signInWithEmail(
        email: email,
        password: password,
      );
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<AuthActionResult?> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
    String phone = '',
  }) async {
    _setLoading(true);
    _error = null;
    try {
      final result = await _authService.registerWithEmail(
        fullName: fullName,
        email: email,
        password: password,
        phone: phone,
      );
      if (result.profile != null) {
        _profile = result.profile;
      }
      return result;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      return null;
    } finally {
      _setLoading(false);
    }
  }

  Future<AuthActionResult?> signInWithGoogle() async {
    _setLoading(true);
    _error = null;
    try {
      final res = await _authService.signInWithGoogle();
      if (res.profile != null) {
        _profile = res.profile;
        _awaitingOAuthCallback = false;
      } else if (res.awaitingOAuthCallback) {
        _awaitingOAuthCallback = true;
      }
      return res;
    } catch (e) {
      _awaitingOAuthCallback = false;
      _error = e.toString().replaceFirst('Exception: ', '');
      return null;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> sendPasswordResetEmail(String email) async {
    _setLoading(true);
    _error = null;
    try {
      await _authService.sendPasswordResetEmail(email: email);
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> updatePassword(String newPassword) async {
    _setLoading(true);
    _error = null;
    try {
      await _authService.updatePassword(newPassword: newPassword);
      _isPasswordRecovery = false;
      // Sign out agar pengguna bisa login ulang dengan password baru secara eksplisit.
      await _authService.signOut();
      _profile = null;
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void cancelPasswordRecovery() {
    _isPasswordRecovery = false;
    notifyListeners();
  }

  void cancelWaitingOAuth() {
    _awaitingOAuthCallback = false;
    notifyListeners();
  }

  Future<void> updateProfile({
    required String fullName,
    required String phone,
    required String address,
  }) async {
    final current = _profile;
    if (current == null) return;
    final updated = current.copyWith(
      fullName: fullName.trim(),
      phone: phone.trim(),
      address: address.trim(),
    );
    _profile = updated;
    notifyListeners();
    await _authService.updateProfile(updated);
  }

  Future<void> setReminderEnabled(bool value) async {
    _reminderEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_reminderPrefKey, value);
    notifyListeners();
  }

  Future<void> signOut() async {
    _setLoading(true);
    try {
      await _authService.signOut();
      _profile = null;
      _isPasswordRecovery = false;
      _awaitingOAuthCallback = false;
    } finally {
      _setLoading(false);
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
