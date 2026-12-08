import 'package:flutter/foundation.dart';
import '../models/cart_item.dart';
import '../models/cost_estimation.dart';
import '../models/product.dart';
import '../services/ridge_regression_service.dart';

class CartProvider extends ChangeNotifier {
  CartProvider({RidgeRegressionService? ridgeService})
      : _ridgeService = ridgeService ?? const RidgeRegressionService();

  final RidgeRegressionService _ridgeService;
  final List<CartItem> _items = [];
  String _promoCode = '';

  List<CartItem> get items => List.unmodifiable(_items);
  int get totalUnitCount => _items.fold(0, (sum, item) => sum + item.quantity);
  int get uniqueProductCount => _items.length;
  bool get isEmpty => _items.isEmpty;
  String get promoCode => _promoCode;

  double get subtotal => _items.fold(0, (sum, item) => sum + item.subtotal);

  /// Diskon dihitung secara deterministik untuk paket/promo yang valid.
  /// Saat ini hanya berlaku jika kode promo 'RENTIFY10' dipakai (10%, maks Rp 25.000)
  /// atau 0 jika tidak ada promo.
  double get discount {
    if (_items.isEmpty) return 0;
    if (_promoCode.trim().toUpperCase() == 'RENTIFY10') {
      final raw = subtotal * 0.10;
      return raw > 25000 ? 25000 : raw;
    }
    return 0;
  }

  double get totalAmount {
    final net = subtotal - discount;
    return net < 0 ? 0 : net;
  }

  bool applyPromoCode(String code) {
    final normalized = code.trim().toUpperCase();
    if (normalized.isEmpty) {
      _promoCode = '';
      notifyListeners();
      return true;
    }
    if (normalized == 'RENTIFY10') {
      _promoCode = normalized;
      notifyListeners();
      return true;
    }
    return false;
  }

  CostEstimationResult? get cartRidgeEstimation {
    if (_items.isEmpty) return null;

    double totalEstimated = 0;
    double totalStandard = 0;
    int maxDuration = 1;
    int totalQty = 0;
    bool hasPackage = false;

    for (final item in _items) {
      final res = _ridgeService.estimate(
        durationDays: item.durationDays,
        quantity: item.quantity,
        pricePerDay: item.product.pricePerDay,
        isPackage: item.product.isPackage,
      );
      totalEstimated += res.estimatedTotal;
      totalStandard += res.standardTotal;
      if (item.durationDays > maxDuration) maxDuration = item.durationDays;
      totalQty += item.quantity;
      if (item.product.isPackage) hasPackage = true;
    }

    final avgPricePerDay = totalQty > 0 ? subtotal / (maxDuration * totalQty) : 0.0;
    return CostEstimationResult(
      estimatedTotal: totalEstimated,
      standardTotal: totalStandard,
      durationDays: maxDuration,
      quantity: totalQty,
      pricePerDay: avgPricePerDay,
      isPackage: hasPackage,
      contributions: const [],
    );
  }

  void addToCart({
    required Product product,
    required int quantity,
    required DateTime startDate,
    required DateTime endDate,
  }) {
    final normalizedStart = DateTime(
      startDate.year,
      startDate.month,
      startDate.day,
    );
    var normalizedEnd = DateTime(endDate.year, endDate.month, endDate.day);
    if (!normalizedEnd.isAfter(normalizedStart)) {
      normalizedEnd = normalizedStart.add(const Duration(days: 1));
    }

    final safeMaxStock = product.stock > 0 ? product.stock : 1;
    final index = _items.indexWhere((e) => e.product.id == product.id);
    if (index >= 0) {
      final existing = _items[index];
      final nextQty = (existing.quantity + quantity).clamp(1, safeMaxStock);
      _items[index] = existing.copyWith(
        quantity: nextQty,
        startDate: normalizedStart,
        endDate: normalizedEnd,
      );
    } else {
      _items.add(
        CartItem(
          product: product,
          quantity: quantity.clamp(1, safeMaxStock),
          startDate: normalizedStart,
          endDate: normalizedEnd,
        ),
      );
    }
    notifyListeners();
  }

  void updateQuantity(String productId, int quantity) {
    final index = _items.indexWhere((e) => e.product.id == productId);
    if (index < 0) return;
    if (quantity <= 0) {
      _items.removeAt(index);
    } else {
      final maxStock = _items[index].product.stock;
      _items[index] = _items[index].copyWith(
        quantity: quantity.clamp(1, maxStock > 0 ? maxStock : 1),
      );
    }
    notifyListeners();
  }

  void updateDates(String productId, DateTime startDate, DateTime endDate) {
    final index = _items.indexWhere((e) => e.product.id == productId);
    if (index < 0) return;
    final normalizedStart = DateTime(
      startDate.year,
      startDate.month,
      startDate.day,
    );
    var normalizedEnd = DateTime(endDate.year, endDate.month, endDate.day);
    if (!normalizedEnd.isAfter(normalizedStart)) {
      normalizedEnd = normalizedStart.add(const Duration(days: 1));
    }
    _items[index] = _items[index].copyWith(
      startDate: normalizedStart,
      endDate: normalizedEnd,
    );
    notifyListeners();
  }

  void removeItem(String productId) {
    _items.removeWhere((e) => e.product.id == productId);
    if (_items.isEmpty) _promoCode = '';
    notifyListeners();
  }

  void clear() {
    _items.clear();
    _promoCode = '';
    notifyListeners();
  }
}
