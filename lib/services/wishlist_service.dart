import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/supabase_config.dart';
import 'supabase_service.dart';

class WishlistService {
  static const _prefsKey = 'rentify_wishlist_ids';

  Future<Set<String>> loadWishlists({String? userId}) async {
    final client = SupabaseService.clientOrNull;
    final authUserId = client?.auth.currentUser?.id;
    if (client != null && authUserId != null && authUserId.isNotEmpty) {
      try {
        final rows = await client
            .from(SupabaseConfig.wishlistsTable)
            .select('product_id')
            .eq('user_id', authUserId);
        return (rows as List)
            .whereType<Map<String, dynamic>>()
            .map((e) => e['product_id'].toString())
            .toSet();
      } catch (e) {
        debugPrint('[Rentify] Fallback wishlist lokal: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_prefsKey) ?? const []).toSet();
  }

  Future<void> toggleWishlist({
    required String productId,
    required bool shouldAdd,
    String? userId,
  }) async {
    final client = SupabaseService.clientOrNull;
    final authUserId = client?.auth.currentUser?.id;
    if (client != null && authUserId != null && authUserId.isNotEmpty) {
      try {
        if (shouldAdd) {
          await client.from(SupabaseConfig.wishlistsTable).upsert({
            'user_id': authUserId,
            'product_id': productId,
          });
        } else {
          await client
              .from(SupabaseConfig.wishlistsTable)
              .delete()
              .eq('user_id', authUserId)
              .eq('product_id', productId);
        }
        return;
      } catch (e) {
        debugPrint('[Rentify] Gagal sinkron wishlist ke Supabase: $e');
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final current = (prefs.getStringList(_prefsKey) ?? const []).toSet();
    if (shouldAdd) {
      current.add(productId);
    } else {
      current.remove(productId);
    }
    await prefs.setStringList(_prefsKey, current.toList());
  }
}
