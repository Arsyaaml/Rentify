import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/supabase_config.dart';
import '../models/cart_item.dart';
import '../models/order.dart';
import 'supabase_service.dart';

class OrderService {
  static const _localOrdersKey = 'rentify_local_orders_v1';
  static const _localProofPrefix = 'rentify_local_proof_';

  Future<List<RentalOrder>> fetchOrders({
    required String userId,
  }) async {
    final client = SupabaseService.clientOrNull;

    if (client == null) {
      return _loadLocalOrders(userId);
    }

    final authUserId = client.auth.currentUser?.id;
    if (authUserId == null || authUserId.isEmpty) {
      return const [];
    }

    try {
      final rows = await client
          .from(SupabaseConfig.ordersTable)
          .select('*, order_items(*)')
          .eq('base44_user_id', authUserId)
          .order('created_at', ascending: false);

      return (rows as List)
          .whereType<Map<String, dynamic>>()
          .map(RentalOrder.fromJson)
          .toList();
    } catch (e) {
      debugPrint('[Rentify] Gagal mengambil pesanan: $e');
      rethrow;
    }
  }

  Future<RentalOrder> createOrder({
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
    if (items.isEmpty) {
      throw Exception('Keranjang masih kosong.');
    }

    final isCourier = pickupMethod.toLowerCase().contains('kurir');
    final cleanRecipientName = recipientName?.trim();
    final cleanRecipientPhone = recipientPhone?.trim();
    final cleanDeliveryAddress = deliveryAddress?.trim();
    final cleanDeliveryLandmark = deliveryLandmark?.trim();

    if (isCourier) {
      if (cleanRecipientName == null || cleanRecipientName.isEmpty) {
        throw Exception('Nama penerima wajib diisi untuk pengantaran kurir.');
      }
      final phoneDigits = (cleanRecipientPhone ?? '').replaceAll(
        RegExp(r'\D'),
        '',
      );
      if (phoneDigits.length < 9) {
        throw Exception('Nomor HP aktif wajib diisi untuk pengantaran kurir.');
      }
      if (cleanDeliveryAddress == null || cleanDeliveryAddress.isEmpty) {
        throw Exception('Alamat lengkap wajib diisi untuk pengantaran kurir.');
      }
    }

    final start = items
        .map((item) => item.startDate)
        .reduce((a, b) => a.isBefore(b) ? a : b);

    final end = items
        .map((item) => item.endDate)
        .reduce((a, b) => a.isAfter(b) ? a : b);

    final startDay = DateTime(start.year, start.month, start.day);
    final endDay = DateTime(end.year, end.month, end.day);
    final rentalDays = endDay.difference(startDay).inDays < 1
        ? 1
        : endDay.difference(startDay).inDays;

    final safeSubtotal = subtotal < 0 ? 0.0 : subtotal;
    final safeDiscount = discount < 0
        ? 0.0
        : (discount > safeSubtotal ? safeSubtotal : discount);
    final safeTotal = (safeSubtotal - safeDiscount) < 0
        ? 0.0
        : (safeSubtotal - safeDiscount);

    final now = DateTime.now();
    final orderCode = 'RNT-${now.millisecondsSinceEpoch}';

    final client = SupabaseService.clientOrNull;

    // Mode lokal hanya digunakan jika Supabase belum dikonfigurasi.
    if (client == null) {
      final localOrder = _createLocalOrder(
        userId: userId,
        orderCode: orderCode,
        items: items,
        subtotal: safeSubtotal,
        discount: safeDiscount,
        totalPrice: safeTotal,
        estimatedRidgeCost: estimatedRidgeCost,
        start: startDay,
        end: endDay,
        pickupMethod: pickupMethod,
        paymentMethod: paymentMethod,
        recipientName: isCourier ? cleanRecipientName : null,
        recipientPhone: isCourier ? cleanRecipientPhone : null,
        deliveryAddress: isCourier ? cleanDeliveryAddress : null,
        deliveryLandmark: isCourier &&
                cleanDeliveryLandmark != null &&
                cleanDeliveryLandmark.isNotEmpty
            ? cleanDeliveryLandmark
            : null,
        notes: notes,
      );
      await _saveLocalOrder(localOrder);
      return localOrder;
    }

    final authUserId = client.auth.currentUser?.id;
    if (authUserId == null || authUserId.isEmpty) {
      throw Exception(
        'Sesi login tidak ditemukan. Silakan login terlebih dahulu.',
      );
    }

    String? insertedOrderId;

    try {
      // 1. Simpan data utama pesanan (pembayaran selalu dimulai dari pending).
      final insertedOrder = await client
          .from(SupabaseConfig.ordersTable)
          .insert({
            'base44_user_id': authUserId,
            'order_number': orderCode,
            'start_date': startDay.toIso8601String().split('T').first,
            'return_date': endDay.toIso8601String().split('T').first,
            'subtotal': safeSubtotal,
            'discount': safeDiscount,
            'total_amount': safeTotal,
            'estimated_cost': estimatedRidgeCost,
            'payment_status': PaymentStatus.pending.dbValue,
            'order_status': RentalStatus.pending.dbValue,
            'rental_days': rentalDays,
            'pickup_method': pickupMethod,
            'payment_method': paymentMethod,
            'recipient_name': isCourier ? cleanRecipientName : null,
            'recipient_phone': isCourier ? cleanRecipientPhone : null,
            'delivery_address': isCourier ? cleanDeliveryAddress : null,
            'delivery_landmark': isCourier &&
                    cleanDeliveryLandmark != null &&
                    cleanDeliveryLandmark.isNotEmpty
                ? cleanDeliveryLandmark
                : null,
            'notes': notes,
          })
          .select()
          .single();

      final orderId = insertedOrder['id'].toString();
      insertedOrderId = orderId;

      // 2. Simpan detail setiap produk.
      final orderItemsPayload = items.map((item) {
        return {
          'order_id': orderId,
          'product_id': item.product.id,
          'product_name': item.product.name,
          'daily_rate': item.product.pricePerDay,
          'quantity': item.quantity,
          'rental_days': item.durationDays,
          'line_total': item.subtotal,
        };
      }).toList();

      await client
          .from(SupabaseConfig.orderItemsTable)
          .insert(orderItemsPayload);

      // 3. Kembalikan objek pesanan untuk ditampilkan di aplikasi.
      return RentalOrder(
        id: orderId,
        orderCode: orderCode,
        userId: authUserId,
        startDate: startDay,
        endDate: endDay,
        subtotal: safeSubtotal,
        discount: safeDiscount,
        totalPrice: safeTotal,
        estimatedRidgeCost: estimatedRidgeCost,
        status: RentalStatus.pending,
        paymentStatus: PaymentStatus.pending,
        createdAt: now,
        pickupMethod: pickupMethod,
        paymentMethod: paymentMethod,
        recipientName: isCourier ? cleanRecipientName : null,
        recipientPhone: isCourier ? cleanRecipientPhone : null,
        deliveryAddress: isCourier ? cleanDeliveryAddress : null,
        deliveryLandmark: isCourier &&
                cleanDeliveryLandmark != null &&
                cleanDeliveryLandmark.isNotEmpty
            ? cleanDeliveryLandmark
            : null,
        notes: notes,
        items: items.map((item) {
          return RentalOrderItem(
            id: '${orderId}_${item.product.id}',
            productId: item.product.id,
            productName: item.product.name,
            quantity: item.quantity,
            pricePerDay: item.product.pricePerDay,
            rentalDays: item.durationDays,
            subtotal: item.subtotal,
            isPackage: item.product.isPackage,
            product: item.product,
          );
        }).toList(),
      );
    } catch (e) {
      // Jika detail gagal disimpan, hapus pesanan utama.
      if (insertedOrderId != null) {
        try {
          await client
              .from(SupabaseConfig.ordersTable)
              .delete()
              .eq('id', insertedOrderId)
              .eq('base44_user_id', authUserId);
        } catch (rollbackError) {
          debugPrint('[Rentify] Rollback pesanan gagal: $rollbackError');
        }
      }

      debugPrint('[Rentify] Gagal menyimpan pesanan Supabase: $e');
      rethrow;
    }
  }

  /// Mengunggah gambar bukti pembayaran QRIS ke bucket private `payment-proofs`
  /// dan menyimpan path + status `waiting_verification` pada tabel `orders`.
  /// Tidak pernah mengubah status menjadi `paid` di sisi pelanggan.
  Future<String> uploadPaymentProof({
    required String orderId,
    required String userId,
    required Uint8List bytes,
    required String fileName,
  }) async {
    if (bytes.isEmpty) {
      throw Exception('File bukti pembayaran kosong.');
    }
    if (bytes.lengthInBytes > 5 * 1024 * 1024) {
      throw Exception('Ukuran gambar maksimal 5 MB.');
    }

    final ext = _safeImageExtension(fileName);
    final mimeType = _mimeTypeForExt(ext);
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final client = SupabaseService.clientOrNull;

    if (client == null || orderId.startsWith('local-')) {
      final localPath = 'local-proof/$orderId/proof_$timestamp.$ext';
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_localProofPrefix$orderId', base64Encode(bytes));
      await _updateLocalOrderPayment(
        orderId: orderId,
        paymentStatus: PaymentStatus.waitingVerification,
        paymentProofPath: localPath,
      );
      return localPath;
    }

    final authUserId = client.auth.currentUser?.id;
    if (authUserId == null || authUserId.isEmpty) {
      throw Exception('Silakan login terlebih dahulu untuk mengunggah bukti.');
    }

    // Pastikan pesanan benar-benar milik pengguna yang sedang login.
    final ownedOrder = await client
        .from(SupabaseConfig.ordersTable)
        .select('id, order_status, payment_status')
        .eq('id', orderId)
        .eq('base44_user_id', authUserId)
        .maybeSingle();

    if (ownedOrder == null) {
      throw Exception('Pesanan tidak ditemukan atau bukan milik akun Anda.');
    }

    final storagePath = '$authUserId/$orderId/proof_$timestamp.$ext';

    await client.storage.from(SupabaseConfig.paymentProofsBucket).uploadBinary(
          storagePath,
          bytes,
          fileOptions: FileOptions(
            contentType: mimeType,
            upsert: true,
          ),
        );

    try {
      await client
          .from(SupabaseConfig.ordersTable)
          .update({
            'payment_proof_path': storagePath,
            'payment_status': PaymentStatus.waitingVerification.dbValue,
          })
          .eq('id', orderId)
          .eq('base44_user_id', authUserId);
    } catch (e) {
      // Bersihkan file di storage bila update kolom orders gagal.
      try {
        await client.storage
            .from(SupabaseConfig.paymentProofsBucket)
            .remove([storagePath]);
      } catch (cleanupError) {
        debugPrint('[Rentify] Gagal rollback file bukti: $cleanupError');
      }
      rethrow;
    }

    return storagePath;
  }

  /// Membuat signed URL sementara (5 menit) untuk bukti pembayaran di bucket private.
  Future<String?> getPaymentProofSignedUrl(String? storagePath) async {
    if (storagePath == null ||
        storagePath.isEmpty ||
        storagePath.startsWith('local-proof/')) {
      return null;
    }
    final client = SupabaseService.clientOrNull;
    if (client == null) return null;

    try {
      return await client.storage
          .from(SupabaseConfig.paymentProofsBucket)
          .createSignedUrl(storagePath, 300);
    } catch (e) {
      debugPrint('[Rentify] Gagal membuat signed URL bukti bayar: $e');
      return null;
    }
  }

  Future<Uint8List?> getLocalPaymentProofBytes(String orderId) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = prefs.getString('$_localProofPrefix$orderId');
    if (encoded == null || encoded.isEmpty) return null;
    try {
      return base64Decode(encoded);
    } catch (_) {
      return null;
    }
  }

  Future<void> markReturned(String orderId, {required String userId}) async {
    final client = SupabaseService.clientOrNull;

    if (client == null || orderId.startsWith('local-')) {
      await _updateLocalOrderStatus(orderId, RentalStatus.returned);
      return;
    }

    final authUserId = client.auth.currentUser?.id;
    if (authUserId == null || authUserId.isEmpty) {
      throw Exception('Sesi login tidak valid.');
    }

    await client
        .from(SupabaseConfig.ordersTable)
        .update({'order_status': RentalStatus.returned.dbValue})
        .eq('id', orderId)
        .eq('base44_user_id', authUserId);
  }

  Future<void> cancelOrder(String orderId, {required String userId}) async {
    final client = SupabaseService.clientOrNull;

    if (client == null || orderId.startsWith('local-')) {
      final orders = await _loadLocalOrders(userId);
      final idx = orders.indexWhere((o) => o.id == orderId);
      if (idx < 0) {
        throw Exception('Pesanan tidak ditemukan.');
      }
      final target = orders[idx];
      if (target.userId != userId) {
        throw Exception(
          'Pesanan tidak ditemukan atau Anda tidak memiliki akses untuk membatalkannya.',
        );
      }
      if (target.paymentStatus == PaymentStatus.paid) {
        throw Exception('Pesanan yang sudah dibayar tidak dapat dibatalkan.');
      }
      if (!target.status.canCancel) {
        throw Exception(
          'Pesanan dengan status "${target.status.label}" tidak dapat dibatalkan.',
        );
      }
      await _updateLocalOrderStatus(orderId, RentalStatus.cancelled);
      return;
    }

    final authUserId = client.auth.currentUser?.id;
    if (authUserId == null || authUserId.isEmpty) {
      throw Exception('Sesi login tidak valid. Silakan login kembali.');
    }

    final existing = await client
        .from(SupabaseConfig.ordersTable)
        .select('id, base44_user_id, order_status, payment_status')
        .eq('id', orderId)
        .eq('base44_user_id', authUserId)
        .maybeSingle();

    if (existing == null) {
      throw Exception(
        'Pesanan tidak ditemukan atau Anda tidak memiliki akses untuk membatalkannya.',
      );
    }

    final currentStatus = RentalStatusX.fromString(
      existing['order_status']?.toString(),
    );
    final currentPayment = PaymentStatusX.fromString(
      existing['payment_status']?.toString(),
    );

    if (currentPayment == PaymentStatus.paid) {
      throw Exception('Pesanan yang sudah dibayar tidak dapat dibatalkan.');
    }
    if (!currentStatus.canCancel) {
      throw Exception(
        'Pesanan dengan status "${currentStatus.label}" tidak dapat dibatalkan.',
      );
    }

    final updated = await client
        .from(SupabaseConfig.ordersTable)
        .update({'order_status': RentalStatus.cancelled.dbValue})
        .eq('id', orderId)
        .eq('base44_user_id', authUserId)
        .eq('order_status', RentalStatus.pending.dbValue)
        .neq('payment_status', PaymentStatus.paid.dbValue)
        .select('id, order_status')
        .maybeSingle();

    if (updated == null) {
      throw Exception(
        'Gagal memperbarui status pesanan di database. Pastikan policy RLS UPDATE pada tabel orders mengizinkan pemilik pesanan membatalkan pesanan pending.',
      );
    }
  }

  String _safeImageExtension(String fileName) {
    final dot = fileName.lastIndexOf('.');
    if (dot < 0 || dot == fileName.length - 1) return 'jpg';
    final ext = fileName.substring(dot + 1).toLowerCase();
    switch (ext) {
      case 'png':
      case 'webp':
      case 'jpeg':
      case 'jpg':
        return ext;
      default:
        return 'jpg';
    }
  }

  String _mimeTypeForExt(String ext) {
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }

  RentalOrder _createLocalOrder({
    required String userId,
    required String orderCode,
    required List<CartItem> items,
    required double subtotal,
    required double discount,
    required double totalPrice,
    required double estimatedRidgeCost,
    required DateTime start,
    required DateTime end,
    required String pickupMethod,
    required String paymentMethod,
    String? recipientName,
    String? recipientPhone,
    String? deliveryAddress,
    String? deliveryLandmark,
    String? notes,
  }) {
    return RentalOrder(
      id: 'local-$orderCode',
      orderCode: orderCode,
      userId: userId,
      startDate: start,
      endDate: end,
      subtotal: subtotal,
      discount: discount,
      totalPrice: totalPrice,
      estimatedRidgeCost: estimatedRidgeCost,
      status: RentalStatus.pending,
      paymentStatus: PaymentStatus.pending,
      createdAt: DateTime.now(),
      pickupMethod: pickupMethod,
      paymentMethod: paymentMethod,
      recipientName: recipientName,
      recipientPhone: recipientPhone,
      deliveryAddress: deliveryAddress,
      deliveryLandmark: deliveryLandmark,
      notes: notes,
      items: items.map((item) {
        return RentalOrderItem(
          id: '${orderCode}_${item.product.id}',
          productId: item.product.id,
          productName: item.product.name,
          quantity: item.quantity,
          pricePerDay: item.product.pricePerDay,
          rentalDays: item.durationDays,
          subtotal: item.subtotal,
          isPackage: item.product.isPackage,
          product: item.product,
        );
      }).toList(),
    );
  }

  Future<List<RentalOrder>> _loadLocalOrders(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localOrdersKey);
    if (raw == null || raw.isEmpty) {
      final initial = sampleOrders(userId);
      await prefs.setString(
        _localOrdersKey,
        jsonEncode(initial.map((e) => e.toLocalJson()).toList()),
      );
      return initial;
    }

    try {
      final decoded = jsonDecode(raw) as List;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(RentalOrder.fromJson)
          .toList();
    } catch (_) {
      return sampleOrders(userId);
    }
  }

  Future<void> _saveLocalOrder(RentalOrder order) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await _loadLocalOrders(order.userId);
    final updated = [order, ...current];
    await prefs.setString(
      _localOrdersKey,
      jsonEncode(updated.map((e) => e.toLocalJson()).toList()),
    );
  }

  Future<void> _updateLocalOrderStatus(
    String orderId,
    RentalStatus nextStatus,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await _loadLocalOrders('local-user');
    final updated = current
        .map((o) => o.id == orderId ? o.copyWith(status: nextStatus) : o)
        .toList();
    await prefs.setString(
      _localOrdersKey,
      jsonEncode(updated.map((e) => e.toLocalJson()).toList()),
    );
  }

  Future<void> _updateLocalOrderPayment({
    required String orderId,
    required PaymentStatus paymentStatus,
    required String paymentProofPath,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await _loadLocalOrders('local-user');
    final updated = current
        .map(
          (o) => o.id == orderId
              ? o.copyWith(
                  paymentStatus: paymentStatus,
                  paymentProofPath: paymentProofPath,
                )
              : o,
        )
        .toList();
    await prefs.setString(
      _localOrdersKey,
      jsonEncode(updated.map((e) => e.toLocalJson()).toList()),
    );
  }

  static List<RentalOrder> sampleOrders(String userId) {
    final now = DateTime.now();

    return [
      RentalOrder(
        id: 'local-ord-1',
        orderCode: 'RNT-24081',
        userId: userId,
        startDate: now.subtract(const Duration(days: 1)),
        endDate: now.add(const Duration(days: 1)),
        subtotal: 150000,
        totalPrice: 150000,
        estimatedRidgeCost: 148500,
        status: RentalStatus.rented,
        paymentStatus: PaymentStatus.paid,
        paymentMethod: 'QRIS',
        createdAt: now.subtract(const Duration(days: 2)),
        items: const [
          RentalOrderItem(
            id: 'oi-1',
            productId: 'prod-tenda-4p',
            productName: 'Tenda Dome Ultralight 4P',
            quantity: 1,
            pricePerDay: 55000,
            rentalDays: 2,
            subtotal: 110000,
          ),
          RentalOrderItem(
            id: 'oi-2',
            productId: 'prod-trekking-pole',
            productName: 'Trekking Pole Carbon Pro',
            quantity: 1,
            pricePerDay: 20000,
            rentalDays: 2,
            subtotal: 40000,
          ),
        ],
      ),
      RentalOrder(
        id: 'local-ord-2',
        orderCode: 'RNT-24075',
        userId: userId,
        startDate: now,
        endDate: now.add(const Duration(days: 3)),
        subtotal: 105000,
        totalPrice: 105000,
        estimatedRidgeCost: 106500,
        status: RentalStatus.confirmed,
        paymentStatus: PaymentStatus.pending,
        paymentMethod: 'QRIS',
        createdAt: now.subtract(const Duration(hours: 6)),
        items: const [
          RentalOrderItem(
            id: 'oi-3',
            productId: 'prod-carrier-60l',
            productName: 'Carrier Gunung 60L',
            quantity: 1,
            pricePerDay: 35000,
            rentalDays: 3,
            subtotal: 105000,
          ),
        ],
      ),
    ];
  }
}
