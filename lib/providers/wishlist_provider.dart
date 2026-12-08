import 'package:flutter/foundation.dart';
import '../models/product.dart';
import '../services/wishlist_service.dart';

class WishlistProvider extends ChangeNotifier {
  WishlistProvider({WishlistService? wishlistService})
      : _wishlistService = wishlistService ?? WishlistService();

  final WishlistService _wishlistService;
  Set<String> _wishlistedIds = {};

  Set<String> get wishlistedIds => _wishlistedIds;
  int get count => _wishlistedIds.length;

  bool isWishlisted(String productId) => _wishlistedIds.contains(productId);

  List<Product> filterWishlisted(List<Product> allProducts) {
    return allProducts.where((p) => _wishlistedIds.contains(p.id)).toList();
  }

  Future<void> load({String? userId}) async {
    _wishlistedIds = await _wishlistService.loadWishlists(userId: userId);
    notifyListeners();
  }

  Future<void> toggle(String productId, {String? userId}) async {
    final willAdd = !_wishlistedIds.contains(productId);
    if (willAdd) {
      _wishlistedIds = {..._wishlistedIds, productId};
    } else {
      _wishlistedIds = _wishlistedIds.where((id) => id != productId).toSet();
    }
    notifyListeners();

    await _wishlistService.toggleWishlist(
      productId: productId,
      shouldAdd: willAdd,
      userId: userId,
    );
  }
}
