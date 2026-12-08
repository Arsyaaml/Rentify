/// Konfigurasi koneksi ke project Supabase Rentify yang sudah tersedia.
///
/// PENTING: Jangan pernah menaruh `service_role` key di aplikasi Flutter.
/// Hanya gunakan Project URL dan Publishable / Anon Key dengan RLS aktif.
///
/// Jalankan dengan `--dart-define`:
/// flutter run \
///   --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///   --dart-define=SUPABASE_ANON_KEY=eyJ... \
///   --dart-define=GOOGLE_WEB_CLIENT_ID=xxxx.apps.googleusercontent.com
class SupabaseConfig {
  SupabaseConfig._();

  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '',
  );

  static const String oauthRedirectUrl = String.fromEnvironment(
    'SUPABASE_REDIRECT_URL',
    defaultValue: 'io.rentify.app://login-callback',
  );

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;

  // Nama tabel & bucket acuan pada Supabase Rentify
  static const String productsTable = 'products';
  static const String ordersTable = 'orders';
  static const String orderItemsTable = 'order_items';
  static const String wishlistsTable = 'wishlists';
  static const String profilesTable = 'profiles';
  static const String paymentProofsBucket = 'payment-proofs';
}
