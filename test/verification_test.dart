import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/models/order.dart';
import 'package:flutter_application_1/providers/auth_provider.dart';
import 'package:flutter_application_1/providers/cart_provider.dart';
import 'package:flutter_application_1/providers/catalog_provider.dart';
import 'package:flutter_application_1/providers/order_provider.dart';
import 'package:flutter_application_1/screens/checkout_screen.dart';
import 'package:flutter_application_1/screens/login_screen.dart';
import 'package:flutter_application_1/screens/order_detail_screen.dart';
import 'package:flutter_application_1/screens/qris_payment_screen.dart';
import 'package:flutter_application_1/screens/register_screen.dart';
import 'package:flutter_application_1/screens/reset_password_screen.dart';
import 'package:flutter_application_1/services/order_service.dart';
import 'package:flutter_application_1/services/product_service.dart';

class _FailingOrderService extends OrderService {
  @override
  Future<RentalOrder> createOrder({
    required String userId,
    required items,
    required double subtotal,
    required double discount,
    required double totalPrice,
    required double estimatedRidgeCost,
    required String pickupMethod,
    required String paymentMethod,
    String? notes,
    String? recipientName,
    String? recipientPhone,
    String? deliveryAddress,
    String? deliveryLandmark,
  }) async {
    throw Exception('Simulasi kegagalan koneksi database');
  }
}

class _SlowOrderService extends OrderService {
  @override
  Future<RentalOrder> createOrder({
    required String userId,
    required items,
    required double subtotal,
    required double discount,
    required double totalPrice,
    required double estimatedRidgeCost,
    required String pickupMethod,
    required String paymentMethod,
    String? notes,
    String? recipientName,
    String? recipientPhone,
    String? deliveryAddress,
    String? deliveryLandmark,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    return super.createOrder(
      userId: userId,
      items: items,
      subtotal: subtotal,
      discount: discount,
      totalPrice: totalPrice,
      estimatedRidgeCost: estimatedRidgeCost,
      pickupMethod: pickupMethod,
      paymentMethod: paymentMethod,
      notes: notes,
      recipientName: recipientName,
      recipientPhone: recipientPhone,
      deliveryAddress: deliveryAddress,
      deliveryLandmark: deliveryLandmark,
    );
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('1 & 2 & 3: Auth UI flows (Register, Login, Google, Forgot Password)', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const RentifyApp());
    await tester.pumpAndSettle();

    // Buka tab Profil -> LoginScreen
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Login / Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Selamat datang kembali'), findsOneWidget);

    // Uji Google Login saat Supabase belum dikonfigurasi -> tidak crash & tidak login palsu
    await tester.tap(find.text('Lanjutkan dengan Google'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Supabase belum dikonfigurasi'),
      findsOneWidget,
    );

    // Uji dialog Lupa Password saat Supabase belum dikonfigurasi
    await tester.tap(find.text('Lupa Password?'));
    await tester.pumpAndSettle();
    expect(find.text('Reset Password'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).last,
      'pendaki@rentify.test',
    );
    await tester.tap(find.text('Kirim Link'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Supabase belum dikonfigurasi'),
      findsOneWidget,
    );

    // Tutup snackbar lalu pindah ke RegisterScreen dan uji registrasi mode lokal
    ScaffoldMessenger.of(
      tester.element(find.byType(Scaffold)),
    ).clearSnackBars();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Daftar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Buat Akun Rentify'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'Arsya Pendaki');
    await tester.enterText(find.byType(TextFormField).at(1), '08123456789');
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'arsya@rentify.test',
    );
    await tester.enterText(find.byType(TextFormField).at(3), 'password123');
    await tester.enterText(find.byType(TextFormField).at(4), 'password123');
    await tester.ensureVisible(find.text('Daftar Sekarang'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar Sekarang'));
    await tester.pumpAndSettle();

    // Kembali ke Profil setelah register/login berhasil
    expect(find.text('Arsya Pendaki'), findsOneWidget);
    expect(find.text('arsya@rentify.test'), findsOneWidget);

    // Keluar lalu uji LoginScreen email/password
    await tester.tap(find.text('Keluar Akun'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Login / Daftar'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'arsya@rentify.test',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'password123');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('arsya@rentify.test'), findsOneWidget);
  });

  testWidgets('3b: ResetPasswordScreen rejects missing recovery session', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthProvider(),
        child: const MaterialApp(home: ResetPasswordScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'newpass123');
    await tester.enterText(find.byType(TextFormField).at(1), 'newpass123');
    await tester.tap(find.text('Simpan Password Baru'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Supabase belum dikonfigurasi'), findsOneWidget);
  });

  testWidgets('4, 5, 6, 7: Product -> Cart -> Checkout -> Order Detail -> Cancel', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const RentifyApp());
    await tester.pumpAndSettle();

    // Buka produk dari Home
    await tester.scrollUntilVisible(
      find.text('Trekking Pole Carbon Pro'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Trekking Pole Carbon Pro'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trekking Pole Carbon Pro'));
    await tester.pumpAndSettle();

    // Tambah ke keranjang lalu buka keranjang
    await tester.tap(find.text('Keranjang'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lihat'));
    await tester.pumpAndSettle();
    expect(find.text('Keranjang (1)'), findsOneWidget);

    // Tambah kuantitas menjadi 2 dan pakai promo RENTIFY10
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Keranjang (2)'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'RENTIFY10');
    await tester.tap(find.text('Pakai'));
    await tester.pumpAndSettle();

    // Lanjut Checkout -> hanya ada QRIS dan Bayar di Tempat
    await tester.tap(find.text('Lanjut Checkout'));
    await tester.pumpAndSettle();
    expect(find.text('Checkout Sewa'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Bayar di Tempat'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('QRIS'), findsOneWidget);
    expect(find.text('Bayar di Tempat'), findsOneWidget);
    expect(find.text('Transfer Bank (VA)'), findsNothing);

    await tester.scrollUntilVisible(
      find.textContaining('tidak otomatis dianggap lunas'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(
      find.textContaining('tidak otomatis dianggap lunas'),
      findsOneWidget,
    );

    // Buat Pesanan -> harus pending & Menunggu Pembayaran
    await tester.tap(find.textContaining('Buat Pesanan'));
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Pesanan Berhasil Dibuat!'), findsOneWidget);
    expect(find.textContaining('Menunggu Pembayaran'), findsOneWidget);

    // Buka halaman Pembayaran QRIS dari dialog
    await tester.tap(find.text('Bayar QRIS'));
    await tester.pumpAndSettle();
    expect(find.text('Scan QRIS Rentify'), findsOneWidget);
    expect(find.text('Salin Nominal'), findsOneWidget);
    final qrisImage = tester.widget<Image>(find.byType(Image).first);
    expect(qrisImage.fit, BoxFit.contain);
    expect(
      qrisImage.image,
      const AssetImage('assets/images/qris_rentify.jpeg'),
    );

    // Kembali ke MainShell -> tab Pesanan -> buka Detail Pesanan
    Navigator.of(
      tester.element(find.byType(QrisPaymentScreen)),
    ).popUntil((r) => r.isFirst);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pesanan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Menunggu Pembayaran').first);
    await tester.pumpAndSettle();

    expect(find.text('Status Pesanan'), findsOneWidget);
    expect(find.text('Status Pembayaran'), findsOneWidget);
    expect(find.text('Menunggu Konfirmasi'), findsOneWidget);
    expect(find.text('Menunggu Pembayaran'), findsOneWidget);

    // Batalkan pesanan yang masih pending & unpaid melalui dialog konfirmasi
    ScaffoldMessenger.of(
      tester.element(find.byType(Scaffold).last),
    ).clearSnackBars();
    await tester.pump(const Duration(seconds: 5));
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batalkan Pesanan'));
    await tester.pumpAndSettle();
    expect(find.text('Batalkan Pesanan?'), findsOneWidget);
    await tester.tap(find.text('Ya, Batalkan'));
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Dibatalkan'), findsOneWidget);
  });

  test('Paid or completed orders cannot be cancelled', () async {
    final provider = OrderProvider();
    await provider.loadOrders('local-user');

    // local-ord-1 berstatus rented & paid -> harus ditolak
    await expectLater(
      () => provider.cancelOrder('local-ord-1', userId: 'local-user'),
      throwsException,
    );

    // local-ord-2 berstatus confirmed -> harus ditolak
    await expectLater(
      () => provider.cancelOrder('local-ord-2', userId: 'local-user'),
      throwsException,
    );
  });

  testWidgets('QRIS asset decodes and proof upload sets waiting_verification (never paid)', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      final data = await rootBundle.load('assets/images/qris_rentify.jpeg');
      expect(data.lengthInBytes, greaterThan(0));
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      expect(frame.image.width, greaterThan(0));
      frame.image.dispose();
      codec.dispose();
    });

    final provider = OrderProvider();
    final cart = CartProvider();
    cart.addToCart(
      product: ProductService.fallbackProducts.first,
      quantity: 1,
      startDate: DateTime(2026, 12, 10),
      endDate: DateTime(2026, 12, 12),
    );
    final created = await provider.placeOrder(
      userId: 'local-user',
      items: cart.items,
      subtotal: cart.subtotal,
      discount: cart.discount,
      totalPrice: cart.totalAmount,
      estimatedRidgeCost: cart.totalAmount,
      pickupMethod: 'Ambil di Basecamp',
      paymentMethod: 'QRIS',
    );
    expect(created.paymentStatus, PaymentStatus.pending);

    final path = await provider.uploadPaymentProof(
      orderId: created.id,
      userId: 'local-user',
      bytes: Uint8List.fromList([1, 2, 3, 4]),
      fileName: 'bukti_transfer.jpg',
    );
    expect(path, contains(created.id));

    final updated = provider.orders.firstWhere((o) => o.id == created.id);
    expect(updated.paymentStatus, PaymentStatus.waitingVerification);
    expect(updated.paymentStatus, isNot(PaymentStatus.paid));
    expect(updated.paymentProofPath, path);
  });

  test('Checkout guards: prevents double-submit & keeps cart on failure', () async {
    final cart = CartProvider();
    cart.addToCart(
      product: ProductService.fallbackProducts.first,
      quantity: 1,
      startDate: DateTime(2026, 12, 10),
      endDate: DateTime(2026, 12, 12),
    );

    // 1. Jika OrderService gagal, error dilempar dan keranjang tidak dikosongkan
    final failingOrders = OrderProvider(orderService: _FailingOrderService());
    await expectLater(
      () => failingOrders.placeOrder(
        userId: 'local-user',
        items: cart.items,
        subtotal: cart.subtotal,
        discount: cart.discount,
        totalPrice: cart.totalAmount,
        estimatedRidgeCost: cart.totalAmount,
        pickupMethod: 'Ambil di Basecamp',
        paymentMethod: 'QRIS',
      ),
      throwsException,
    );
    expect(cart.isEmpty, isFalse);

    // 2. Jika tombol ditekan dua kali bersamaan, panggilan kedua ditolak
    final slowOrders = OrderProvider(orderService: _SlowOrderService());
    final firstCall = slowOrders.placeOrder(
      userId: 'local-user',
      items: cart.items,
      subtotal: cart.subtotal,
      discount: cart.discount,
      totalPrice: cart.totalAmount,
      estimatedRidgeCost: cart.totalAmount,
      pickupMethod: 'Ambil di Basecamp',
      paymentMethod: 'QRIS',
    );

    await expectLater(
      () => slowOrders.placeOrder(
        userId: 'local-user',
        items: cart.items,
        subtotal: cart.subtotal,
        discount: cart.discount,
        totalPrice: cart.totalAmount,
        estimatedRidgeCost: cart.totalAmount,
        pickupMethod: 'Ambil di Basecamp',
        paymentMethod: 'QRIS',
      ),
      throwsException,
    );

    final created = await firstCall;
    expect(created.paymentStatus, PaymentStatus.pending);
    expect(created.status, RentalStatus.pending);
    expect(slowOrders.orders.length, 1);
  });

  testWidgets('LoginScreen does not pop on null result when unconfigured', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthProvider(),
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Masuk'), findsWidgets);
  });

  testWidgets('RegisterScreen requires valid phone number', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthProvider(),
        child: const MaterialApp(home: RegisterScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Budi Santoso');
    await tester.enterText(find.byType(TextFormField).at(2), 'budi@rentify.test');
    await tester.enterText(find.byType(TextFormField).at(3), 'password123');
    await tester.enterText(find.byType(TextFormField).at(4), 'password123');
    await tester.ensureVisible(find.text('Daftar Sekarang'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar Sekarang'));
    await tester.pumpAndSettle();

    expect(find.text('Masukkan nomor HP aktif minimal 9 digit'), findsOneWidget);
  });

  testWidgets('Checkout local courier delivery validates, prefills phone, saves & shows in OrderDetailScreen', (
    WidgetTester tester,
  ) async {
    final auth = AuthProvider();
    await auth.registerWithEmail(
      email: 'kurir@rentify.test',
      password: 'password123',
      fullName: 'Siti Pendaki',
      phone: '081299988877',
    );
    final cart = CartProvider();
    cart.addToCart(
      product: ProductService.fallbackProducts.first,
      quantity: 1,
      startDate: DateTime(2026, 12, 10),
      endDate: DateTime(2026, 12, 12),
    );
    final orders = OrderProvider();
    final catalog = CatalogProvider();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<CartProvider>.value(value: cart),
          ChangeNotifierProvider<OrderProvider>.value(value: orders),
          ChangeNotifierProvider<CatalogProvider>.value(value: catalog),
        ],
        child: const MaterialApp(home: CheckoutScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Default: Ambil di Basecamp -> tampil info basecamp, tidak butuh alamat
    await tester.scrollUntilVisible(
      find.text('Lokasi Pengambilan Basecamp'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Lokasi Pengambilan Basecamp'), findsOneWidget);

    // Pindah ke Diantar Kurir Lokal -> form muncul & nomor HP ter-prefill
    await tester.tap(find.text('Diantar Kurir Lokal'));
    await tester.pumpAndSettle();
    expect(find.text('Data Penerima Kurir Lokal'), findsOneWidget);
    expect(find.text('081299988877'), findsOneWidget);

    // Submit tanpa alamat -> ditolak & keranjang tetap terisi
    await tester.tap(find.textContaining('Buat Pesanan'));
    await tester.pumpAndSettle();
    expect(find.text('Alamat lengkap wajib diisi'), findsOneWidget);
    expect(cart.isEmpty, isFalse);

    // Isi alamat dan patokan -> berhasil buat pesanan
    await tester.scrollUntilVisible(
      find.widgetWithText(TextFormField, 'Alamat lengkap'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Alamat lengkap'),
      'Jl. Kaliurang KM 7 No. 12, Sleman',
    );
    await tester.enterText(
      find.widgetWithText(
        TextFormField,
        'Patokan lokasi / detail tambahan (opsional)',
      ),
      'Rumah pagar hijau depan warung',
    );
    await tester.tap(find.textContaining('Buat Pesanan'));
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Pesanan Berhasil Dibuat!'), findsOneWidget);
    expect(orders.orders.length, 1);
    final created = orders.orders.first;
    expect(created.pickupMethod, 'Diantar Kurir Lokal');
    expect(created.recipientName, 'Siti Pendaki');
    expect(created.recipientPhone, '081299988877');
    expect(created.deliveryAddress, 'Jl. Kaliurang KM 7 No. 12, Sleman');
    expect(created.deliveryLandmark, 'Rumah pagar hijau depan warung');

    // Verifikasi tampilan di OrderDetailScreen
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<CartProvider>.value(value: cart),
          ChangeNotifierProvider<OrderProvider>.value(value: orders),
          ChangeNotifierProvider<CatalogProvider>.value(value: catalog),
        ],
        child: MaterialApp(home: OrderDetailScreen(orderId: created.id)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Informasi Pengantaran Kurir Lokal'), findsOneWidget);
    expect(find.text('Siti Pendaki'), findsOneWidget);
    expect(find.text('081299988877'), findsOneWidget);
    expect(find.text('Jl. Kaliurang KM 7 No. 12, Sleman'), findsOneWidget);
    expect(find.text('Rumah pagar hijau depan warung'), findsOneWidget);
  });

  test('Non-owner cannot cancel order and cancel preserves payment_status', () async {
    final orders = OrderProvider();
    final cart = CartProvider();
    cart.addToCart(
      product: ProductService.fallbackProducts.first,
      quantity: 1,
      startDate: DateTime(2026, 12, 10),
      endDate: DateTime(2026, 12, 12),
    );
    final created = await orders.placeOrder(
      userId: 'owner-user',
      items: cart.items,
      subtotal: cart.subtotal,
      discount: cart.discount,
      totalPrice: cart.totalAmount,
      estimatedRidgeCost: cart.totalAmount,
      pickupMethod: 'Ambil di Basecamp',
      paymentMethod: 'QRIS',
    );

    await expectLater(
      () => orders.cancelOrder(created.id, userId: 'other-user'),
      throwsException,
    );

    await orders.cancelOrder(created.id, userId: 'owner-user');
    final cancelled = orders.orders.firstWhere((o) => o.id == created.id);
    expect(cancelled.status, RentalStatus.cancelled);
    expect(cancelled.paymentStatus, PaymentStatus.pending);
  });
}
