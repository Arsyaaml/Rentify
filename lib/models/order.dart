import 'product.dart';

enum PaymentStatus {
  pending,
  waitingVerification,
  paid,
  rejected,
}

extension PaymentStatusX on PaymentStatus {
  String get dbValue {
    switch (this) {
      case PaymentStatus.pending:
        return 'pending';
      case PaymentStatus.waitingVerification:
        return 'waiting_verification';
      case PaymentStatus.paid:
        return 'paid';
      case PaymentStatus.rejected:
        return 'rejected';
    }
  }

  String get label {
    switch (this) {
      case PaymentStatus.pending:
        return 'Menunggu Pembayaran';
      case PaymentStatus.waitingVerification:
        return 'Menunggu Verifikasi';
      case PaymentStatus.paid:
        return 'Lunas';
      case PaymentStatus.rejected:
        return 'Bukti Ditolak';
    }
  }

  static PaymentStatus fromString(String? raw) {
    switch ((raw ?? '').toLowerCase()) {
      case 'waiting_verification':
      case 'waiting':
      case 'verifying':
        return PaymentStatus.waitingVerification;
      case 'paid':
      case 'settled':
        return PaymentStatus.paid;
      case 'rejected':
      case 'failed':
      case 'expired':
        return PaymentStatus.rejected;
      default:
        return PaymentStatus.pending;
    }
  }
}

enum RentalStatus {
  pending,
  confirmed,
  rented,
  returned,
  completed,
  cancelled,
}

extension RentalStatusX on RentalStatus {
  String get label {
    switch (this) {
      case RentalStatus.pending:
        return 'Menunggu Konfirmasi';
      case RentalStatus.confirmed:
        return 'Dikonfirmasi';
      case RentalStatus.rented:
        return 'Sedang Disewa';
      case RentalStatus.returned:
        return 'Menunggu Verifikasi Kembali';
      case RentalStatus.completed:
        return 'Selesai';
      case RentalStatus.cancelled:
        return 'Dibatalkan';
    }
  }

  String get dbValue {
    switch (this) {
      case RentalStatus.pending:
        return 'pending';
      case RentalStatus.confirmed:
        return 'confirmed';
      case RentalStatus.rented:
        return 'rented';
      case RentalStatus.returned:
        return 'returned';
      case RentalStatus.completed:
        return 'completed';
      case RentalStatus.cancelled:
        return 'cancelled';
    }
  }

  bool get isOngoing =>
      this == RentalStatus.pending ||
      this == RentalStatus.confirmed ||
      this == RentalStatus.rented ||
      this == RentalStatus.returned;

  bool get canCancel => this == RentalStatus.pending;

  bool get canMarkReturned =>
      this == RentalStatus.confirmed || this == RentalStatus.rented;

  static RentalStatus fromString(String? raw) {
    switch ((raw ?? '').toLowerCase()) {
      case 'confirmed':
      case 'active':
        return RentalStatus.confirmed;
      case 'rented':
      case 'due_return':
        return RentalStatus.rented;
      case 'returned':
        return RentalStatus.returned;
      case 'completed':
      case 'done':
        return RentalStatus.completed;
      case 'cancelled':
        return RentalStatus.cancelled;
      default:
        return RentalStatus.pending;
    }
  }
}

// MODEL DETAIL PESANAN
class RentalOrderItem {
  const RentalOrderItem({
    required this.id,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.pricePerDay,
    required this.subtotal,
    this.rentalDays = 1,
    this.isPackage = false,
    this.product,
  });

  final String id;
  final String productId;
  final String productName;
  final int quantity;
  final double pricePerDay;
  final double subtotal;
  final int rentalDays;
  final bool isPackage;
  final Product? product;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'product_id': productId,
      'product_name': productName,
      'quantity': quantity,
      'daily_rate': pricePerDay,
      'rental_days': rentalDays,
      'line_total': subtotal,
    };
  }

  factory RentalOrderItem.fromJson(Map<String, dynamic> json) {
    final productMap = json['products'] is Map<String, dynamic>
        ? json['products'] as Map<String, dynamic>
        : null;

    final parsedProduct =
        productMap != null ? Product.fromJson(productMap) : null;

    return RentalOrderItem(
      id: (json['id'] ?? '').toString(),
      productId: (json['product_id'] ?? '').toString(),
      productName: (json['product_name'] ??
              parsedProduct?.name ??
              'Perlengkapan Outdoor')
          .toString(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      pricePerDay: (json['daily_rate'] ?? json['price_per_day'] as num?)
              ?.toDouble() ??
          0,
      subtotal: (json['line_total'] ?? json['subtotal'] as num?)?.toDouble() ??
          0,
      rentalDays: (json['rental_days'] as num?)?.toInt() ?? 1,
      isPackage: parsedProduct?.isPackage ?? false,
      product: parsedProduct,
    );
  }
}

// MODEL PESANAN UTAMA
class RentalOrder {
  const RentalOrder({
    required this.id,
    required this.orderCode,
    required this.userId,
    required this.startDate,
    required this.endDate,
    required this.totalPrice,
    required this.status,
    required this.createdAt,
    required this.items,
    this.subtotal,
    this.discount = 0,
    this.paymentStatus = PaymentStatus.pending,
    this.estimatedRidgeCost,
    this.pickupMethod = 'Ambil di Basecamp',
    this.paymentMethod = 'QRIS',
    this.recipientName,
    this.recipientPhone,
    this.deliveryAddress,
    this.deliveryLandmark,
    this.paymentProofPath,
    this.paymentReference,
    this.notes,
  });

  static const String basecampLocationInfo =
      'Basecamp Rentify Outdoor — Jl. Kaliurang KM 10, Sleman, Yogyakarta (Buka 07.00 – 21.00 WIB)';

  final String id;
  final String orderCode;
  final String userId;
  final DateTime startDate;
  final DateTime endDate;
  final double? subtotal;
  final double discount;
  final double totalPrice;
  final double? estimatedRidgeCost;
  final RentalStatus status;
  final PaymentStatus paymentStatus;
  final DateTime createdAt;
  final List<RentalOrderItem> items;
  final String pickupMethod;
  final String paymentMethod;
  final String? recipientName;
  final String? recipientPhone;
  final String? deliveryAddress;
  final String? deliveryLandmark;
  final String? paymentProofPath;
  final String? paymentReference;
  final String? notes;

  double get effectiveSubtotal => subtotal ?? (totalPrice + discount);

  bool get isQris => paymentMethod.toLowerCase().contains('qris');

  bool get isLocalCourierDelivery =>
      pickupMethod.toLowerCase().contains('kurir');

  bool get canBeCancelled =>
      status == RentalStatus.pending && paymentStatus != PaymentStatus.paid;

  bool get canUploadPaymentProof =>
      isQris &&
      status != RentalStatus.cancelled &&
      (paymentStatus == PaymentStatus.pending ||
          paymentStatus == PaymentStatus.rejected);

  int get durationDays {
    final s = DateTime(startDate.year, startDate.month, startDate.day);
    final e = DateTime(endDate.year, endDate.month, endDate.day);
    final diff = e.difference(s).inDays;
    return diff < 1 ? 1 : diff;
  }

  int get daysUntilReturn {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(endDate.year, endDate.month, endDate.day);
    return due.difference(today).inDays;
  }

  bool get needsReturnReminder {
    if (status != RentalStatus.confirmed && status != RentalStatus.rented) {
      return false;
    }
    return daysUntilReturn <= 1;
  }

  RentalOrder copyWith({
    RentalStatus? status,
    PaymentStatus? paymentStatus,
    String? paymentProofPath,
  }) {
    return RentalOrder(
      id: id,
      orderCode: orderCode,
      userId: userId,
      startDate: startDate,
      endDate: endDate,
      subtotal: subtotal,
      discount: discount,
      totalPrice: totalPrice,
      estimatedRidgeCost: estimatedRidgeCost,
      status: status ?? this.status,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      createdAt: createdAt,
      items: items,
      pickupMethod: pickupMethod,
      paymentMethod: paymentMethod,
      recipientName: recipientName,
      recipientPhone: recipientPhone,
      deliveryAddress: deliveryAddress,
      deliveryLandmark: deliveryLandmark,
      paymentProofPath: paymentProofPath ?? this.paymentProofPath,
      paymentReference: paymentReference,
      notes: notes,
    );
  }

  Map<String, dynamic> toLocalJson() {
    return {
      'id': id,
      'order_number': orderCode,
      'base44_user_id': userId,
      'start_date': startDate.toIso8601String(),
      'return_date': endDate.toIso8601String(),
      'subtotal': effectiveSubtotal,
      'discount': discount,
      'total_amount': totalPrice,
      'estimated_cost': estimatedRidgeCost,
      'order_status': status.dbValue,
      'payment_status': paymentStatus.dbValue,
      'created_at': createdAt.toIso8601String(),
      'pickup_method': pickupMethod,
      'payment_method': paymentMethod,
      'recipient_name': recipientName,
      'recipient_phone': recipientPhone,
      'delivery_address': deliveryAddress,
      'delivery_landmark': deliveryLandmark,
      'payment_proof_path': paymentProofPath,
      'payment_reference': paymentReference,
      'notes': notes,
      'order_items': items.map((e) => e.toJson()).toList(),
    };
  }

  factory RentalOrder.fromJson(Map<String, dynamic> json) {
    final rawItems = json['order_items'];
    final itemsList = <RentalOrderItem>[];

    if (rawItems is List) {
      for (final item in rawItems) {
        if (item is Map<String, dynamic>) {
          itemsList.add(RentalOrderItem.fromJson(item));
        }
      }
    }

    final id = (json['id'] ?? '').toString();
    final fallbackOrderCode = id.isEmpty
        ? 'RNT-UNKNOWN'
        : 'RNT-${id.substring(0, id.length >= 6 ? 6 : id.length)}';

    final parsedTotal =
        (json['total_amount'] ?? json['total_price'] as num?)?.toDouble() ?? 0;
    final parsedSubtotal = (json['subtotal'] as num?)?.toDouble();
    final parsedDiscount = (json['discount'] as num?)?.toDouble() ?? 0;

    return RentalOrder(
      id: id,
      orderCode:
          (json['order_number'] ?? json['order_code'] ?? fallbackOrderCode)
              .toString(),
      userId: (json['base44_user_id'] ?? json['user_id'] ?? '').toString(),
      startDate:
          DateTime.tryParse((json['start_date'] ?? '').toString()) ??
          DateTime.now(),
      endDate:
          DateTime.tryParse(
            (json['return_date'] ?? json['end_date'] ?? '').toString(),
          ) ??
          DateTime.now().add(const Duration(days: 2)),
      subtotal: parsedSubtotal,
      discount: parsedDiscount,
      totalPrice: parsedTotal,
      estimatedRidgeCost: (json['estimated_cost'] as num?)?.toDouble(),
      status: RentalStatusX.fromString(
        (json['order_status'] ?? json['status'])?.toString(),
      ),
      paymentStatus: PaymentStatusX.fromString(
        json['payment_status']?.toString(),
      ),
      createdAt:
          DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
      items: itemsList,
      pickupMethod:
          (json['pickup_method'] ?? 'Ambil di Basecamp').toString(),
      paymentMethod: (json['payment_method'] ?? 'QRIS').toString(),
      recipientName: json['recipient_name']?.toString(),
      recipientPhone: json['recipient_phone']?.toString(),
      deliveryAddress: json['delivery_address']?.toString(),
      deliveryLandmark: json['delivery_landmark']?.toString(),
      paymentProofPath: json['payment_proof_path']?.toString(),
      paymentReference: json['payment_reference']?.toString(),
      notes: json['notes']?.toString(),
    );
  }
}
