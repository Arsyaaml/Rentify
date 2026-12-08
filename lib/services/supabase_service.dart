import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/supabase_config.dart';

class SupabaseService {
  SupabaseService._();

  static bool _initialized = false;

  static bool get isAvailable =>
      SupabaseConfig.isConfigured && _initialized;

  static SupabaseClient? get clientOrNull =>
      isAvailable ? Supabase.instance.client : null;

  static Future<void> initialize() async {
    if (!SupabaseConfig.isConfigured) {
      debugPrint(
        '[Rentify] Supabase belum dikonfigurasi (--dart-define SUPABASE_URL & SUPABASE_ANON_KEY). '
        'Menggunakan data lokal sementara.',
      );
      return;
    }

    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.anonKey,
      );
      _initialized = true;
    } catch (e) {
      debugPrint('[Rentify] Gagal menginisialisasi Supabase: $e');
      _initialized = false;
    }
  }
}
