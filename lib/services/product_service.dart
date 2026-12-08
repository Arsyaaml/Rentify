import 'package:flutter/foundation.dart';
import '../constants/supabase_config.dart';
import '../models/product.dart';
import 'supabase_service.dart';

class ProductFetchResult {
  const ProductFetchResult({
    required this.products,
    required this.fromSupabase,
  });

  final List<Product> products;
  final bool fromSupabase;
}

class ProductService {
  Future<ProductFetchResult> fetchProducts() async {
    final client = SupabaseService.clientOrNull;
    if (client != null) {
      try {
        final rows = await client
            .from(SupabaseConfig.productsTable)
            .select()
            .order('created_at', ascending: false);

        final parsed = (rows as List)
            .whereType<Map<String, dynamic>>()
            .map(Product.fromJson)
            .toList();
        if (parsed.isNotEmpty) {
          return ProductFetchResult(products: parsed, fromSupabase: true);
        }
      } catch (e) {
        debugPrint('[Rentify] Gagal mengambil produk dari Supabase: $e');
      }
    }

    return ProductFetchResult(
      products: fallbackProducts,
      fromSupabase: false,
    );
  }

  /// Cek ketersediaan stok real-time untuk rentang tanggal tertentu.
  /// Mengurangi jumlah stok produk dengan item yang aktif disewa pada rentang
  /// [startDate]..[endDate] dari tabel `order_items` + `orders`.
  Future<int> checkAvailableStock({
    required Product product,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final client = SupabaseService.clientOrNull;
    if (client == null) {
      return product.stock;
    }

    try {
      final startIso = startDate.toIso8601String().split('T').first;
      final endIso = endDate.toIso8601String().split('T').first;

      final rows = await client
          .from(SupabaseConfig.orderItemsTable)
          .select('quantity, orders!inner(start_date, return_date, order_status)')
          .eq('product_id', product.id)
          .neq('orders.order_status', 'cancelled')
          .neq('orders.order_status', 'completed')
          .neq('orders.order_status', 'returned')
          .lte('orders.start_date', endIso)
          .gte('orders.return_date', startIso);

      int booked = 0;
      for (final row in (rows as List)) {
        if (row is Map<String, dynamic>) {
          booked += (row['quantity'] as num?)?.toInt() ?? 0;
        }
      }
      final available = product.stock - booked;
      return available < 0 ? 0 : available;
    } catch (e) {
      debugPrint('[Rentify] Fallback pengecekan stok lokal: $e');
      return product.stock;
    }
  }

  static const List<Product> fallbackProducts = [
    Product(
      id: 'prod-trekking-pole',
      name: 'Trekking Pole Carbon Pro',
      category: 'Muncak',
      brand: 'Eiger Alpine',
      description:
          'Sepasang trekking pole berbahan carbon ringan dengan quick-lock system dan grip EVA anti-slip untuk jalur pendakian curam.',
      pricePerDay: 20000,
      stock: 8,
      rating: 4.9,
      reviewCount: 64,
      assetImage: 'assets/images/Trekking Pole Carbon.jpg',
      gearType: 'pole',
      specs: [
        'Material Carbon 7075 ringan (210g/pcs)',
        'Panjang adjustable 65 - 135 cm',
        'Grip EVA ergonomis + wrist strap',
        'Sudah termasuk mud & snow basket',
      ],
    ),
    Product(
      id: 'prod-tenda-4p',
      name: 'Tenda Dome Ultralight 4P',
      category: 'Camping',
      brand: 'Naturehike Cloud',
      description:
          'Tenda double layer tahan hujan deras (PU 3000mm) dengan frame aluminium alloy yang kokoh dan mudah dipasang dalam 5 menit.',
      pricePerDay: 55000,
      stock: 6,
      rating: 4.9,
      reviewCount: 112,
      assetImage: 'assets/images/Tenda Dome 4 Orang.jpg',
      gearType: 'tent',
      specs: [
        'Kapasitas 3-4 orang dewasa',
        'Double layer waterproof PU 3000mm',
        'Frame Alloy 7001 + 12 pasak Y-peg',
        'Berat total 2.4 kg dengan footprint',
      ],
    ),
    Product(
      id: 'prod-carrier-60l',
      name: 'Carrier Gunung 60L',
      category: 'Muncak',
      brand: 'Consina Tarebbi',
      description:
          'Tas gunung kapasitas 60 liter dengan backsystem breathable, torso adjustable, dan raincover terintegrasi.',
      pricePerDay: 35000,
      stock: 7,
      rating: 4.8,
      reviewCount: 89,
      assetImage: 'assets/images/Carrier Eiger 60L.jpg',
      gearType: 'carrier',
      specs: [
        'Kapasitas 60L + 5L top lid',
        'Backsystem sirkulasi udara + frame plat',
        'Termasuk raincover waterproof',
        'Saku hipbelt kanan & kiri',
      ],
    ),
    Product(
      id: 'prod-paket-muncak',
      name: 'Paket Hemat Muncak 2 Orang',
      category: 'Paket Hemat',
      brand: 'Rentify Bundle',
      description:
          'Paket lengkap muncak hemat untuk 2 orang: 1 Tenda 2P, 2 Carrier 60L, 2 Sleeping Bag, 2 Matras Foil, dan 1 Set Kompor Nesting.',
      pricePerDay: 115000,
      stock: 4,
      rating: 5.0,
      reviewCount: 47,
      isPackage: true,
      assetImage: 'assets/images/Paket Muncak Pemula.jpg',
      gearType: 'package',
      specs: [
        '1x Tenda Dome 2P Double Layer',
        '2x Carrier 60L + Raincover',
        '2x Sleeping Bag Polar + 2x Matras',
        '1x Kompor Portable + Nesting Set',
      ],
    ),
    Product(
      id: 'prod-sleeping-bag',
      name: 'Sleeping Bag Polar Dacron',
      category: 'Muncak',
      brand: 'Arei Thermal',
      description:
          'Sleeping bag model mummy dengan lapisan dalam polar hangat untuk suhu gunung hingga 5°C. Dicuci higienis setiap selesai sewa.',
      pricePerDay: 22000,
      stock: 12,
      rating: 4.8,
      reviewCount: 73,
      assetImage: 'assets/images/Sleeping Bag Polar.jpg',
      gearType: 'sleeping',
      specs: [
        'Comfort rating 5°C - 15°C',
        'Inner polar halus & breathable',
        'Compression sack ringkas',
        'Steril & wangi setiap penyewaan',
      ],
    ),
    Product(
      id: 'prod-kompor-nesting',
      name: 'Kompor Windproof & Nesting',
      category: 'Camping',
      brand: 'Dhaulagiri Camp',
      description:
          'Set alat masak outdoor berisi kompor lipat anti angin dan panci nesting aluminium anodized untuk 2-3 orang.',
      pricePerDay: 25000,
      stock: 9,
      rating: 4.7,
      reviewCount: 51,
      assetImage: 'assets/images/Kompor Portable.jpg',
      gearType: 'cook',
      specs: [
        'Kompor bunga windproof pemantik piezo',
        '2 panci + 1 wajan anti lengket',
        'Termasuk adaptor tabung hi-cook',
        'Tas jaring penyimpanan praktis',
      ],
    ),
    Product(
      id: 'prod-paket-camping',
      name: 'Paket Camping Ceria 4P',
      category: 'Paket Hemat',
      brand: 'Rentify Bundle',
      description:
          'Paket camping santai untuk 4 orang lengkap dengan tenda besar, lampu lentera, kursi lipat 2 unit, dan alat masak.',
      pricePerDay: 135000,
      stock: 3,
      rating: 4.9,
      reviewCount: 38,
      isPackage: true,
      assetImage: 'assets/images/Paket Camping Keluarga 4 Orang.jpg',
      gearType: 'package',
      specs: [
        '1x Tenda Dome 4P + Footprint',
        '4x Matras Camping + 2x Lampu Lentera',
        '2x Kursi Lipat Portable',
        '1x Set Kompor & Nesting',
      ],
    ),
    Product(
      id: 'prod-headlamp',
      name: 'Headlamp Waterproof 500Lm',
      category: 'Muncak',
      brand: 'Nitecore Trail',
      description:
          'Headlamp LED terang 500 lumens dengan mode SOS, baterai rechargeable USB-C tahan hingga 18 jam pemakaian.',
      pricePerDay: 15000,
      stock: 14,
      rating: 4.8,
      reviewCount: 42,
      assetImage: 'assets/images/Headlamp Petzl.jpg',
      gearType: 'lamp',
      specs: [
        'Output maksimal 500 Lumens',
        'IPX6 tahan cipratan & hujan',
        'USB-C rechargeable (kabel disertakan)',
        'Strap kepala elastis & ringan',
      ],
    ),
  ];
}
