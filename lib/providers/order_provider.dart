import 'package:flutter/foundation.dart';
import '../models/cart_item.dart';
import '../models/order.dart';
import '../services/order_service.dart';

class OrderProvider extends ChangeNotifier {
  OrderProvider({OrderService? orderService})
      : _orderService = orderService ?? OrderService();

  final OrderService _orderService;
  List<RentalOrder> _orders = [];
  bool _isLoading = false;
  bool _isSubmitting = false;
  bool _isUploadingProof = false;
  bool _isCancelling = false;
  String? _error;

  List<RentalOrder> get orders => List.unmodifiable(_orders);
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  bool get isUploadingProof => _isUploadingProof;
  bool get isCancelling => _isCancelling;
  String? get error => _error;

  List<RentalOrder> get activeOrders =>
      _orders.where((o) => o.status.isOngoing).toList();

  List<RentalOrder> get historyOrders =>
      _orders.where((o) => !o.status.isOngoing).toList();

  int get activeOrderCount => activeOrders.length;

  List<RentalOrder> get returnReminders =>
      _orders.where((o) => o.needsReturnReminder).toList();

  Future<void> loadOrders(String userId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _orders = await _orderService.fetchOrders(userId: userId);
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<RentalOrder> placeOrder({
    required String userId,
    required List<CartItem> items,
    required double subtotal,
    required double discount,
    required double totalPrice,
    required double estimatedRidgeCost,
    required String pickupMethod,
    required String paymentMethod,
    String? recipientName,
    String? recipientPhone,
    String? deliveryAddress,
    String? deliveryLandmark,
    String? notes,
  }) async {
    if (_isSubmitting) {
      throw Exception('Pesanan sedang diproses. Mohon tunggu sebentar.');
    }

    _isSubmitting = true;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final order = await _orderService.createOrder(
        userId: userId,
        items: items,
        subtotal: subtotal,
        discount: discount,
        totalPrice: totalPrice,
        estimatedRidgeCost: estimatedRidgeCost,
        pickupMethod: pickupMethod,
        paymentMethod: paymentMethod,
        recipientName: recipientName,
        recipientPhone: recipientPhone,
        deliveryAddress: deliveryAddress,
        deliveryLandmark: deliveryLandmark,
        notes: notes,
      );
      _orders = [order, ..._orders];
      return order;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      rethrow;
    } finally {
      _isSubmitting = false;
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String> uploadPaymentProof({
    required String orderId,
    required String userId,
    required Uint8List bytes,
    required String fileName,
  }) async {
    if (_isUploadingProof) {
      throw Exception('Sedang mengunggah bukti pembayaran...');
    }

    _isUploadingProof = true;
    _error = null;
    notifyListeners();
    try {
      final path = await _orderService.uploadPaymentProof(
        orderId: orderId,
        userId: userId,
        bytes: bytes,
        fileName: fileName,
      );
      _orders = _orders
          .map(
            (o) => o.id == orderId
                ? o.copyWith(
                    paymentStatus: PaymentStatus.waitingVerification,
                    paymentProofPath: path,
                  )
                : o,
          )
          .toList();
      return path;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      rethrow;
    } finally {
      _isUploadingProof = false;
      notifyListeners();
    }
  }

  Future<String?> getPaymentProofSignedUrl(String? storagePath) {
    return _orderService.getPaymentProofSignedUrl(storagePath);
  }

  Future<Uint8List?> getLocalPaymentProofBytes(String orderId) {
    return _orderService.getLocalPaymentProofBytes(orderId);
  }

  Future<void> markOrderReturned(String orderId, {required String userId}) async {
    await _orderService.markReturned(orderId, userId: userId);
    _orders = _orders
        .map(
          (o) => o.id == orderId ? o.copyWith(status: RentalStatus.returned) : o,
        )
        .toList();
    notifyListeners();
  }

  Future<void> cancelOrder(String orderId, {required String userId}) async {
    if (_isCancelling) return;

    _isCancelling = true;
    _error = null;
    notifyListeners();
    try {
      await _orderService.cancelOrder(orderId, userId: userId);
      _orders = _orders
          .map(
            (o) =>
                o.id == orderId ? o.copyWith(status: RentalStatus.cancelled) : o,
          )
          .toList();
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      rethrow;
    } finally {
      _isCancelling = false;
      notifyListeners();
    }
  }
}
