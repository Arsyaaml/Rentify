import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/supabase_config.dart';
import '../models/user_profile.dart';
import 'supabase_service.dart';

class AuthActionResult {
  const AuthActionResult({
    this.profile,
    this.requiresEmailConfirmation = false,
    this.awaitingOAuthCallback = false,
  });

  final UserProfile? profile;
  final bool requiresEmailConfirmation;
  final bool awaitingOAuthCallback;
}

class AuthService {
  bool _googleInitialized = false;

  UserProfile? getCurrentProfile() {
    final client = SupabaseService.clientOrNull;
    final session = client?.auth.currentSession;
    final user = session?.user ?? client?.auth.currentUser;

    if (user == null || session == null) return null;

    final meta = user.userMetadata ?? {};

    return UserProfile(
      id: user.id,
      email: user.email ?? '',
      fullName: (meta['full_name'] ??
              meta['name'] ??
              user.email?.split('@').first ??
              'Pendaki Rentify')
          .toString(),
      phone: (meta['phone'] ?? '').toString(),
      address: (meta['address'] ?? '').toString(),
      avatarUrl: meta['avatar_url']?.toString(),
    );
  }

  Stream<AuthState>? get authStateChanges =>
      SupabaseService.clientOrNull?.auth.onAuthStateChange;

  String _mapAuthError(Object error) {
    if (error is AuthException) {
      final msg = error.message.toLowerCase();
      if (msg.contains('invalid login credentials')) {
        return 'Email atau password salah.';
      }
      if (msg.contains('email not confirmed')) {
        return 'Email belum diverifikasi. Silakan periksa inbox atau folder spam.';
      }
      if (msg.contains('user already registered')) {
        return 'Email sudah terdaftar. Silakan login.';
      }
      if (msg.contains('password should be at least')) {
        return 'Password minimal 6 karakter.';
      }
      if (msg.contains('rate limit')) {
        return 'Terlalu banyak percobaan. Coba beberapa saat lagi.';
      }
      return error.message;
    }
    return error.toString().replaceFirst('Exception: ', '');
  }

  // LOGIN EMAIL
  Future<UserProfile> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final client = SupabaseService.clientOrNull;

    if (client == null) {
      return UserProfile(
        id: 'local-user',
        email: email.trim(),
        fullName: email.trim().split('@').first,
        isGuestFallback: true,
      );
    }

    try {
      final response = await client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      final user = response.user;
      if (user == null || response.session == null) {
        throw Exception('Login gagal. Periksa kembali email dan password.');
      }

      return await fetchOrSyncProfile(user);
    } catch (e) {
      throw Exception(_mapAuthError(e));
    }
  }

  // REGISTRASI EMAIL
  Future<AuthActionResult> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
    String phone = '',
  }) async {
    final client = SupabaseService.clientOrNull;

    if (client == null) {
      return AuthActionResult(
        profile: UserProfile(
          id: 'local-user',
          email: email.trim(),
          fullName: fullName.trim(),
          phone: phone.trim(),
          isGuestFallback: true,
        ),
      );
    }

    try {
      final response = await client.auth.signUp(
        email: email.trim(),
        password: password,
        emailRedirectTo:
            kIsWeb ? Uri.base.origin : SupabaseConfig.oauthRedirectUrl,
        data: {
          'full_name': fullName.trim(),
          'phone': phone.trim(),
        },
      );

      final user = response.user;
      if (user == null) {
        throw Exception('Registrasi gagal. Silakan coba beberapa saat lagi.');
      }

      // Jika konfirmasi email aktif di Supabase, session masih null sampai email diklik.
      if (response.session == null) {
        return const AuthActionResult(
          requiresEmailConfirmation: true,
        );
      }

      final profile = await fetchOrSyncProfile(
        user,
        fallbackName: fullName,
        phone: phone,
      );
      return AuthActionResult(profile: profile);
    } catch (e) {
      throw Exception(_mapAuthError(e));
    }
  }

  // LUPA PASSWORD (KIRIM EMAIL RESET DENGAN REDIRECT KEMBALI KE APP)
  Future<void> sendPasswordResetEmail({
    required String email,
  }) async {
    final client = SupabaseService.clientOrNull;

    if (client == null) {
      throw Exception(
        'Supabase belum dikonfigurasi. Isi SUPABASE_URL dan SUPABASE_ANON_KEY.',
      );
    }

    final trimmed = email.trim();
    if (trimmed.isEmpty || !trimmed.contains('@')) {
      throw Exception('Masukkan alamat email yang valid.');
    }

    try {
      await client.auth.resetPasswordForEmail(
        trimmed,
        redirectTo:
            kIsWeb ? Uri.base.origin : SupabaseConfig.oauthRedirectUrl,
      );
    } catch (e) {
      throw Exception(_mapAuthError(e));
    }
  }

  // UPDATE PASSWORD BARU SETELAH RECOVERY
  Future<void> updatePassword({required String newPassword}) async {
    final client = SupabaseService.clientOrNull;
    if (client == null) {
      throw Exception('Supabase belum dikonfigurasi.');
    }

    if (client.auth.currentSession == null) {
      throw Exception(
        'Sesi pemulihan password tidak ditemukan. Buka ulang link dari email reset password.',
      );
    }

    try {
      await client.auth.updateUser(
        UserAttributes(password: newPassword),
      );
    } catch (e) {
      throw Exception(_mapAuthError(e));
    }
  }

  // GOOGLE LOGIN (OAUTH BROWSER / NATIVE ID TOKEN)
  Future<AuthActionResult> signInWithGoogle() async {
    final client = SupabaseService.clientOrNull;

    if (client == null) {
      throw Exception(
        'Supabase belum dikonfigurasi. Tambahkan SUPABASE_URL dan SUPABASE_ANON_KEY.',
      );
    }

    try {
      final useBrowserOAuth =
          kIsWeb ||
          defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.linux ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          SupabaseConfig.googleWebClientId.isEmpty;

      if (useBrowserOAuth) {
        final launched = await client.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo:
              kIsWeb ? Uri.base.origin : SupabaseConfig.oauthRedirectUrl,
          authScreenLaunchMode: LaunchMode.externalApplication,
        );
        if (!launched) {
          throw Exception('Gagal membuka halaman login Google.');
        }

        // Session akan diterima asinkron via onAuthStateChange setelah redirect callback.
        final existing = getCurrentProfile();
        if (existing != null) {
          return AuthActionResult(profile: existing);
        }
        return const AuthActionResult(awaitingOAuthCallback: true);
      }

      if (!_googleInitialized) {
        await GoogleSignIn.instance.initialize(
          serverClientId: SupabaseConfig.googleWebClientId,
        );
        _googleInitialized = true;
      }

      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;

      if (idToken == null) {
        throw Exception('Token Google ID tidak ditemukan.');
      }

      final authResponse = await client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
      );

      final user = authResponse.user;
      if (user == null || authResponse.session == null) {
        throw Exception('Autentikasi Google ke Supabase gagal.');
      }

      final profile = await fetchOrSyncProfile(user);
      return AuthActionResult(profile: profile);
    } catch (e) {
      throw Exception(_mapAuthError(e));
    }
  }

  // AMBIL DAN SINKRONKAN PROFIL
  Future<UserProfile> fetchOrSyncProfile(
    User user, {
    String? fallbackName,
    String? phone,
  }) async {
    final client = SupabaseService.clientOrNull;
    final meta = user.userMetadata ?? {};

    final defaultName = (fallbackName ??
            meta['full_name'] ??
            meta['name'] ??
            user.email?.split('@').first ??
            'Pendaki Rentify')
        .toString();

    if (client == null) {
      return UserProfile(
        id: user.id,
        email: user.email ?? '',
        fullName: defaultName,
        phone: phone ?? '',
      );
    }

    try {
      final existing = await client
          .from(SupabaseConfig.profilesTable)
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (existing != null) {
        final existingPhone = (existing['phone'] ?? '').toString().trim();
        final metaPhone = (phone ?? meta['phone'] ?? '').toString().trim();
        if (existingPhone.isEmpty && metaPhone.isNotEmpty) {
          try {
            await client
                .from(SupabaseConfig.profilesTable)
                .update({'phone': metaPhone})
                .eq('id', user.id);
          } catch (e) {
            debugPrint('[Rentify] Sync phone fallback: $e');
          }
        }

        return UserProfile.fromJson({
          ...existing,
          'email': user.email ?? existing['email'] ?? '',
          if (existingPhone.isEmpty && metaPhone.isNotEmpty)
            'phone': metaPhone,
        });
      }

      final payload = {
        'id': user.id,
        'email': user.email ?? '',
        'full_name': defaultName,
        'phone': phone ?? (meta['phone'] ?? '').toString(),
        'avatar_url': meta['avatar_url'],
      };

      await client.from(SupabaseConfig.profilesTable).upsert(payload);

      return UserProfile.fromJson(payload);
    } catch (e) {
      debugPrint('[Rentify] Sync profile fallback: $e');

      return UserProfile(
        id: user.id,
        email: user.email ?? '',
        fullName: defaultName,
        phone: phone ?? '',
        avatarUrl: meta['avatar_url']?.toString(),
      );
    }
  }

  // UPDATE PROFIL
  Future<void> updateProfile(UserProfile profile) async {
    final client = SupabaseService.clientOrNull;
    final authUserId = client?.auth.currentUser?.id;

    if (client == null ||
        profile.isGuestFallback ||
        authUserId == null ||
        authUserId.isEmpty) {
      return;
    }

    await client.from(SupabaseConfig.profilesTable).upsert({
      'id': authUserId,
      'email': profile.email,
      'full_name': profile.fullName,
      'phone': profile.phone,
      'address': profile.address,
      'avatar_url': profile.avatarUrl,
    });
  }

  // LOGOUT
  Future<void> signOut() async {
    final client = SupabaseService.clientOrNull;

    if (client != null) {
      await client.auth.signOut();
    }
  }
}
