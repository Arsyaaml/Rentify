import 'product.dart';

class CartItem {
  const CartItem({
    required this.product,
    required this.quantity,
    required this.startDate,
    required this.endDate,
  });

  final Product product;
  final int quantity;
  final DateTime startDate;
  final DateTime endDate;

  int get durationDays {
    final s = DateTime(startDate.year, startDate.month, startDate.day);
    final e = DateTime(endDate.year, endDate.month, endDate.day);
    final diff = e.difference(s).inDays;
    return diff < 1 ? 1 : diff;
  }

  double get subtotal => product.pricePerDay * quantity * durationDays;

  CartItem copyWith({
    Product? product,
    int? quantity,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    return CartItem(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
    );
  }
}
