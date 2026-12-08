import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/models/order.dart';
import 'package:flutter_application_1/models/product.dart';
import 'package:flutter_application_1/providers/auth_provider.dart';
import 'package:flutter_application_1/providers/cart_provider.dart';
import 'package:flutter_application_1/providers/order_provider.dart';
import 'package:flutter_application_1/screens/reset_password_screen.dart';
import 'package:flutter_application_1/services/product_service.dart';
import 'package:flutter_application_1/services/ridge_regression_service.dart';
import 'package:flutter_application_1/widgets/product_card.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Home screen renders Rentify layout, tabs, and product detail', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const RentifyApp());
    await tester.pumpAndSettle();

    // Header & tagline
    expect(find.text('Rentify'), findsOneWidget);
    expect(find.text('Sewa alat outdoor'), findsOneWidget);

    // Search bar
    expect(
      find.text('Cari tenda, carrier, sleeping bag...'),
      findsOneWidget,
    );

    // Hero banner
    expect(find.text('Cek ketersediaan real-time'), findsOneWidget);
    expect(find.text('Petualangan\ndimulai dari sini'), findsOneWidget);
    expect(
      find.text('Sewa perlengkapan muncak & camping, bebas ribet.'),
      findsOneWidget,
    );
    expect(find.text('Mulai sewa'), findsOneWidget);

    // 3 Kategori
    expect(find.text('Kategori'), findsOneWidget);
    expect(find.text('Muncak'), findsOneWidget);
    expect(find.text('Camping'), findsOneWidget);
    expect(find.text('Paket Hemat'), findsOneWidget);

    // Pilihan untukmu & 5 Bottom Navigation items
    expect(find.text('Pilihan untukmu'), findsOneWidget);
    expect(find.text('Lihat semua'), findsOneWidget);

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Katalog'), findsOneWidget);
    expect(find.text('Pesanan'), findsOneWidget);
    expect(find.text('Wishlist'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);

    // Tap "Mulai sewa" -> switches to Katalog tab
    await tester.tap(find.text('Mulai sewa'));
    await tester.pumpAndSettle();
    expect(find.text('Katalog Perlengkapan'), findsOneWidget);
    final catalogImages = tester.widgetList<Image>(find.byType(Image)).toList();
    expect(catalogImages, isNotEmpty);
    expect(catalogImages.every((img) => img.fit == BoxFit.contain), isTrue);
    expect(find.byType(ProductGearIllustration), findsNothing);

    // Scroll Katalog sampai bawah agar semua produk dimuat tanpa placeholder ikon
    await tester.scrollUntilVisible(
      find.text('Headlamp Waterproof 500Lm'),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(find.byType(ProductGearIllustration), findsNothing);

    // Tap Pesanan, Wishlist, Profil tabs
    await tester.tap(find.text('Pesanan'));
    await tester.pumpAndSettle();
    expect(find.text('Pesanan & Pengembalian'), findsOneWidget);

    await tester.tap(find.text('Wishlist'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Wishlist ('), findsOneWidget);

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Profil Saya'), findsOneWidget);

    // Back to Home, scroll ke Pilihan untukmu, verifikasi Image.asset, lalu buka Detail Produk
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Trekking Pole Carbon Pro'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    final homeImages = tester.widgetList<Image>(find.byType(Image)).toList();
    expect(homeImages, isNotEmpty);
    expect(homeImages.every((img) => img.fit == BoxFit.contain), isTrue);
    expect(find.byType(ProductGearIllustration), findsNothing);

    await tester.tap(find.text('Trekking Pole Carbon Pro'));
    await tester.pumpAndSettle();
    expect(find.text('Jadwal Sewa & Ketersediaan Stok'), findsOneWidget);
    expect(
      find.text('Estimasi Biaya (Ridge Linear Regression)'),
      findsOneWidget,
    );
    final detailImage = tester.widget<Image>(find.byType(Image).first);
    expect(detailImage.fit, BoxFit.contain);
    expect(
      detailImage.image,
      const AssetImage('assets/images/Trekking Pole Carbon.jpg'),
    );
    final heroSize = tester.getSize(find.byType(ProductImageView).first);
    expect(heroSize.height, greaterThanOrEqualTo(300));
  });

  testWidgets('All product assets decode cleanly and fallback works', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      for (final product in ProductService.fallbackProducts) {
        expect(product.assetImage, isNotNull);
        final data = await rootBundle.load(product.assetImage!);
        expect(data.lengthInBytes, greaterThan(0));

        final codec = await ui.instantiateImageCodec(
          data.buffer.asUint8List(),
        );
        final frame = await codec.getNextFrame();
        expect(frame.image.width, greaterThan(0));
        expect(frame.image.height, greaterThan(0));
        frame.image.dispose();
        codec.dispose();
      }
    });

    // Uji fallback saat path asset tidak ditemukan
    const missingProduct = Product(
      id: 'missing',
      name: 'Produk Uji',
      category: 'Camping',
      description: 'Uji fallback',
      pricePerDay: 10000,
      stock: 1,
      rating: 4.5,
      reviewCount: 1,
      assetImage: 'assets/images/tidak_ada.jpg',
      gearType: 'tent',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 160,
            height: 120,
            child: ProductImageView(product: missingProduct),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ProductGearIllustration), findsOneWidget);
  });

  testWidgets('ResetPasswordScreen validates matching passwords', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthProvider(),
        child: const MaterialApp(home: ResetPasswordScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'secret123');
    await tester.enterText(find.byType(TextFormField).at(1), 'different');
    await tester.tap(find.text('Simpan Password Baru'));
    await tester.pump();

    expect(find.text('Konfirmasi password tidak cocok'), findsOneWidget);
  });

  test('CartProvider computes duration, quantity, subtotal, discount, and total', () {
    final cart = CartProvider();
    final product = ProductService.fallbackProducts.first; // Rp 20.000/hari
    final start = DateTime(2026, 12, 10);
    final end = DateTime(2026, 12, 13); // 3 hari

    cart.addToCart(
      product: product,
      quantity: 2,
      startDate: start,
      endDate: end,
    );

    expect(cart.items.first.durationDays, 3);
    expect(cart.subtotal, 120000);
    expect(cart.discount, 0);
    expect(cart.totalAmount, 120000);

    expect(cart.applyPromoCode('RENTIFY10'), isTrue);
    expect(cart.discount, 12000);
    expect(cart.totalAmount, 108000);

    cart.updateDates(product.id, start, DateTime(2026, 12, 14)); // 4 hari
    expect(cart.subtotal, 160000);
    expect(cart.discount, 16000);
    expect(cart.totalAmount, 144000);
  });

  test('Order models distinguish paymentStatus and orderStatus cleanly', () async {
    final order = RentalOrder.fromJson({
      'id': 'ord-123',
      'order_number': 'RNT-12345',
      'base44_user_id': 'user-1',
      'start_date': '2026-12-10',
      'return_date': '2026-12-12',
      'subtotal': 100000,
      'discount': 10000,
      'total_amount': 90000,
      'payment_status': 'pending',
      'order_status': 'confirmed',
      'order_items': [
        {
          'id': 'item-1',
          'product_id': 'prod-1',
          'product_name': 'Tenda 4P',
          'daily_rate': 50000,
          'quantity': 1,
          'rental_days': 2,
          'line_total': 100000,
        },
      ],
    });

    expect(order.paymentStatus, PaymentStatus.pending);
    expect(order.status, RentalStatus.confirmed);
    expect(order.effectiveSubtotal, 100000);
    expect(order.discount, 10000);
    expect(order.totalPrice, 90000);

    // Uji persistensi lokal order di OrderProvider saat offline mode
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
      pickupMethod: 'Ambil di Basecamp Rentify',
      paymentMethod: 'QRIS',
    );
    expect(created.paymentStatus, PaymentStatus.pending);
    expect(created.status, RentalStatus.pending);

    final reloaded = OrderProvider();
    await reloaded.loadOrders('local-user');
    expect(reloaded.orders.any((o) => o.orderCode == created.orderCode), isTrue);
  });

  test('Responsive catalog grid specs match mobile, tablet, and desktop', () {
    expect(ResponsiveProductGridSpec.fromWidth(390).crossAxisCount, 2);
    expect(ResponsiveProductGridSpec.fromWidth(768).crossAxisCount, 3);
    expect(ResponsiveProductGridSpec.fromWidth(1120).crossAxisCount, 4);
  });

  test('RidgeRegressionService estimates cost and marks baseline status', () {
    const service = RidgeRegressionService();
    final standard = service.estimate(
      durationDays: 2,
      quantity: 1,
      pricePerDay: 50000,
      isPackage: false,
    );
    final package = service.estimate(
      durationDays: 2,
      quantity: 1,
      pricePerDay: 50000,
      isPackage: true,
    );

    expect(standard.isValidatedWithRealData, isFalse);
    expect(standard.contributions.length, 5);
    expect(standard.estimatedTotal, greaterThan(0));
    expect(package.estimatedTotal, lessThan(standard.estimatedTotal));
  });
}
